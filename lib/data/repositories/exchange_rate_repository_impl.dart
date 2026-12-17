import '../../core/constants/app_constants.dart';
import '../../core/constants/currency_metadata.dart';
import '../../core/errors/app_failure.dart';
import '../../shared/models/exchange_rate_model.dart';
import '../../shared/repositories/exchange_rate_cache_data_source.dart';
import '../../shared/repositories/exchange_rate_data_source.dart';
import '../../shared/repositories/exchange_rate_repository.dart';

/// Coordinates Frankfurter API v2 lookups with the local SQLite rate cache
/// according to PRD Section 9.5.
class ExchangeRateRepositoryImpl implements ExchangeRateRepository {
  ExchangeRateRepositoryImpl({
    required this._remoteDataSource,
    required this._cacheDataSource,
    DateTime Function()? nowProvider,
    this._latestRateCacheTtl = AppConstants.latestRateCacheTtl,
    this._historicalFallbackLookbackDays =
        AppConstants.historicalFallbackLookbackDays,
  }) : _nowProvider = nowProvider ?? _defaultNowUtc;

  final ExchangeRateDataSource _remoteDataSource;
  final ExchangeRateCacheDataSource _cacheDataSource;
  final DateTime Function() _nowProvider;
  final Duration _latestRateCacheTtl;
  final int _historicalFallbackLookbackDays;

  static DateTime _defaultNowUtc() => DateTime.now().toUtc();

  @override
  Future<RateLookupResult> getLatestRate({
    required String fromCurrency,
    required String toCurrency,
  }) async {
    final normalizedFrom = fromCurrency.trim().toUpperCase();
    final normalizedTo = toCurrency.trim().toUpperCase();

    if (normalizedFrom.isEmpty || normalizedTo.isEmpty) {
      return const RateLookupUnavailable(
        failure: ValidationFailure(
          userMessage: 'Please select valid source and target currencies.',
        ),
      );
    }

    final now = _nowProvider();
    if (normalizedFrom == normalizedTo) {
      return RateLookupSuccess(
        exchangeRate: _identityRate(
          currencyCode: normalizedFrom,
          observationDate: DateTime(now.year, now.month, now.day),
          fetchedAt: now.toUtc(),
        ),
        source: RateSource.identity,
      );
    }

    final cached = await _safeGetLatestCachedRate(
      baseCode: normalizedFrom,
      quoteCode: normalizedTo,
    );

    if (cached != null && _isFreshLatestCache(cached, now.toUtc())) {
      return RateLookupSuccess(
        exchangeRate: cached,
        source: RateSource.cacheFresh,
      );
    }

    try {
      final liveRate = await _remoteDataSource.getLatestRate(
        base: normalizedFrom,
        quote: normalizedTo,
      );
      await _safeUpsertRate(liveRate);
      return RateLookupSuccess(
        exchangeRate: liveRate,
        source: RateSource.liveApi,
      );
    } catch (error) {
      if (cached != null) {
        return RateLookupSuccess(
          exchangeRate: cached,
          source: RateSource.cacheStale,
        );
      }
      return RateLookupUnavailable(
        failure: ErrorMapper.toFailure(error),
      );
    }
  }

  @override
  Future<RateLookupResult> getRateForDate({
    required String fromCurrency,
    required String toCurrency,
    required DateTime date,
  }) async {
    final normalizedFrom = fromCurrency.trim().toUpperCase();
    final normalizedTo = toCurrency.trim().toUpperCase();
    final targetDate = DateTime(date.year, date.month, date.day);

    if (normalizedFrom.isEmpty || normalizedTo.isEmpty) {
      return const RateLookupUnavailable(
        failure: ValidationFailure(
          userMessage: 'Please select valid source and target currencies.',
        ),
      );
    }

    if (normalizedFrom == normalizedTo) {
      return RateLookupSuccess(
        exchangeRate: _identityRate(
          currencyCode: normalizedFrom,
          observationDate: targetDate,
          fetchedAt: _nowProvider().toUtc(),
        ),
        source: RateSource.identity,
      );
    }

    final cached = await _safeGetCachedRateOnOrBefore(
      baseCode: normalizedFrom,
      quoteCode: normalizedTo,
      targetDate: targetDate,
    );

    if (cached != null &&
        _isSameCalendarDay(cached.observationDate, targetDate)) {
      return RateLookupSuccess(
        exchangeRate: cached,
        source: RateSource.cacheFresh,
      );
    }

    try {
      final liveRate = await _fetchHistoricalOrLookbackRate(
        base: normalizedFrom,
        quote: normalizedTo,
        targetDate: targetDate,
      );
      if (liveRate == null ||
          _toDateOnly(liveRate.observationDate).isAfter(targetDate)) {
        throw const AppException(RateUnavailableFailure());
      }
      await _safeUpsertRate(liveRate);
      return RateLookupSuccess(
        exchangeRate: liveRate,
        source: RateSource.liveApi,
      );
    } catch (error) {
      if (cached != null) {
        return RateLookupSuccess(
          exchangeRate: cached,
          source: RateSource.cacheStale,
        );
      }
      return RateLookupUnavailable(
        failure: ErrorMapper.toFailure(error),
      );
    }
  }

  @override
  Future<List<CurrencyInfoModel>> getSupportedCurrencies() async {
    try {
      final currencies = await _remoteDataSource.getSupportedCurrencies();
      if (currencies.isNotEmpty) {
        return currencies;
      }
    } catch (_) {
      // Fall back to the built-in currency list when offline or unavailable.
    }
    return CurrencyMetadataRegistry.fallbackCurrencies
        .map(
          (c) => CurrencyInfoModel(
            code: c.code,
            name: c.name,
            symbol: c.symbol,
            fractionDigits: c.fractionDigits,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<DateTime?> getLastSuccessfulFetchTime() {
    return _cacheDataSource.getLastSuccessfulFetchTime();
  }

  @override
  Future<void> clearCache() {
    return _cacheDataSource.clearCache();
  }

  Future<ExchangeRateModel?> _fetchHistoricalOrLookbackRate({
    required String base,
    required String quote,
    required DateTime targetDate,
  }) async {
    try {
      final exact = await _remoteDataSource.getRateForDate(
        base: base,
        quote: quote,
        date: targetDate,
      );
      if (!_toDateOnly(exact.observationDate).isAfter(targetDate)) {
        return exact;
      }
    } on AppException catch (error) {
      if (error.failure is! RateUnavailableFailure) {
        rethrow;
      }
    }

    final fromDate = targetDate.subtract(
      Duration(days: _historicalFallbackLookbackDays),
    );
    return _remoteDataSource.getMostRecentRateInRange(
      base: base,
      quote: quote,
      fromDate: fromDate,
      toDate: targetDate,
    );
  }

  Future<ExchangeRateModel?> _safeGetLatestCachedRate({
    required String baseCode,
    required String quoteCode,
  }) async {
    try {
      return await _cacheDataSource.getLatestCachedRate(
        baseCode: baseCode,
        quoteCode: quoteCode,
      );
    } catch (_) {
      return null;
    }
  }

  Future<ExchangeRateModel?> _safeGetCachedRateOnOrBefore({
    required String baseCode,
    required String quoteCode,
    required DateTime targetDate,
  }) async {
    try {
      return await _cacheDataSource.getCachedRateOnOrBefore(
        baseCode: baseCode,
        quoteCode: quoteCode,
        targetDate: targetDate,
        maxLookbackDays: _historicalFallbackLookbackDays,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _safeUpsertRate(ExchangeRateModel rate) async {
    try {
      await _cacheDataSource.upsertRate(rate);
    } catch (_) {
      // Cache write failure should not discard a valid remote rate.
    }
  }

  DateTime _toDateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  bool _isFreshLatestCache(ExchangeRateModel cached, DateTime nowUtc) {
    final age = nowUtc.difference(cached.fetchedAt.toUtc());
    return !age.isNegative && age <= _latestRateCacheTtl;
  }

  bool _isSameCalendarDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  ExchangeRateModel _identityRate({
    required String currencyCode,
    required DateTime observationDate,
    required DateTime fetchedAt,
  }) {
    return ExchangeRateModel(
      fromCurrency: currencyCode,
      toCurrency: currencyCode,
      rate: '1',
      observationDate: observationDate,
      fetchedAt: fetchedAt,
      provider: AppConstants.frankfurterProviderName,
    );
  }
}
