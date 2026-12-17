import 'package:currencywise/core/constants/app_constants.dart';
import 'package:currencywise/core/constants/currency_metadata.dart';
import 'package:currencywise/core/errors/app_failure.dart';
import 'package:currencywise/data/repositories/exchange_rate_repository_impl.dart';
import 'package:currencywise/shared/models/exchange_rate_model.dart';
import 'package:currencywise/shared/repositories/exchange_rate_cache_data_source.dart';
import 'package:currencywise/shared/repositories/exchange_rate_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockExchangeRateDataSource extends Mock
    implements ExchangeRateDataSource {}

class _MockExchangeRateCacheDataSource extends Mock
    implements ExchangeRateCacheDataSource {}

void main() {
  late _MockExchangeRateDataSource remote;
  late _MockExchangeRateCacheDataSource cache;
  late DateTime currentNow;
  late ExchangeRateRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue(
      ExchangeRateModel(
        fromCurrency: 'USD',
        toCurrency: 'EGP',
        rate: '1',
        observationDate: DateTime(2026, 12, 17),
        fetchedAt: DateTime.utc(2026, 12, 17),
        provider: AppConstants.frankfurterProviderName,
      ),
    );
  });

  setUp(() {
    remote = _MockExchangeRateDataSource();
    cache = _MockExchangeRateCacheDataSource();
    currentNow = DateTime.utc(2026, 12, 17, 12, 0);
    repository = ExchangeRateRepositoryImpl(
      remoteDataSource: remote,
      cacheDataSource: cache,
      nowProvider: () => currentNow,
    );
  });

  ExchangeRateModel makeRate({
    String from = 'USD',
    String to = 'EGP',
    String rate = '54.188',
    required DateTime observationDate,
    required DateTime fetchedAt,
  }) {
    return ExchangeRateModel(
      fromCurrency: from,
      toCurrency: to,
      rate: rate,
      observationDate: observationDate,
      fetchedAt: fetchedAt,
      provider: AppConstants.frankfurterProviderName,
    );
  }

  group('ExchangeRateRepositoryImpl.getLatestRate', () {
    test('returns identity rate 1 without calling cache or remote', () async {
      final result = await repository.getLatestRate(
        fromCurrency: ' egp ',
        toCurrency: 'EGP',
      );

      expect(result, isA<RateLookupSuccess>());
      final success = result as RateLookupSuccess;
      expect(success.source, RateSource.identity);
      expect(success.exchangeRate.rate, '1');
      expect(success.exchangeRate.fromCurrency, 'EGP');
      expect(success.exchangeRate.toCurrency, 'EGP');

      verifyZeroInteractions(remote);
      verifyZeroInteractions(cache);
    });

    test('returns cacheFresh when cached latest rate is within TTL', () async {
      final cached = makeRate(
        observationDate: DateTime(2026, 12, 17),
        fetchedAt: currentNow.subtract(const Duration(hours: 2)),
      );
      when(
        () => cache.getLatestCachedRate(baseCode: 'USD', quoteCode: 'EGP'),
      ).thenAnswer((_) async => cached);

      final result = await repository.getLatestRate(
        fromCurrency: 'USD',
        toCurrency: 'EGP',
      );

      expect(result, isA<RateLookupSuccess>());
      final success = result as RateLookupSuccess;
      expect(success.source, RateSource.cacheFresh);
      expect(success.exchangeRate, cached);
      expect(success.isCached, isTrue);
      expect(success.isStale, isFalse);

      verifyZeroInteractions(remote);
    });

    test('calls remote and upserts cache when cached rate is expired', () async {
      final stale = makeRate(
        rate: '53.900',
        observationDate: DateTime(2026, 12, 16),
        fetchedAt: currentNow.subtract(const Duration(hours: 8)),
      );
      final live = makeRate(
        rate: '54.188',
        observationDate: DateTime(2026, 12, 17),
        fetchedAt: currentNow,
      );

      when(
        () => cache.getLatestCachedRate(baseCode: 'USD', quoteCode: 'EGP'),
      ).thenAnswer((_) async => stale);
      when(
        () => remote.getLatestRate(base: 'USD', quote: 'EGP'),
      ).thenAnswer((_) async => live);
      when(() => cache.upsertRate(live)).thenAnswer((_) async {});

      final result = await repository.getLatestRate(
        fromCurrency: 'USD',
        toCurrency: 'EGP',
      );

      expect(result, isA<RateLookupSuccess>());
      final success = result as RateLookupSuccess;
      expect(success.source, RateSource.liveApi);
      expect(success.exchangeRate, live);

      verify(() => cache.upsertRate(live)).called(1);
    });

    test('falls back to cacheStale when remote fails and cache exists', () async {
      final stale = makeRate(
        rate: '53.900',
        observationDate: DateTime(2026, 12, 16),
        fetchedAt: currentNow.subtract(const Duration(days: 2)),
      );

      when(
        () => cache.getLatestCachedRate(baseCode: 'USD', quoteCode: 'EGP'),
      ).thenAnswer((_) async => stale);
      when(
        () => remote.getLatestRate(base: 'USD', quote: 'EGP'),
      ).thenThrow(const AppException(NetworkFailure()));

      final result = await repository.getLatestRate(
        fromCurrency: 'USD',
        toCurrency: 'EGP',
      );

      expect(result, isA<RateLookupSuccess>());
      final success = result as RateLookupSuccess;
      expect(success.source, RateSource.cacheStale);
      expect(success.isCached, isTrue);
      expect(success.isStale, isTrue);
      expect(success.exchangeRate.observationDate, DateTime(2026, 12, 16));
      verifyNever(() => cache.upsertRate(any()));
    });

    test('returns RateLookupUnavailable when remote fails and cache is empty', () async {
      when(
        () => cache.getLatestCachedRate(baseCode: 'USD', quoteCode: 'EGP'),
      ).thenAnswer((_) async => null);
      when(
        () => remote.getLatestRate(base: 'USD', quote: 'EGP'),
      ).thenThrow(const AppException(TimeoutFailure()));

      final result = await repository.getLatestRate(
        fromCurrency: 'USD',
        toCurrency: 'EGP',
      );

      expect(result, isA<RateLookupUnavailable>());
      final unavailable = result as RateLookupUnavailable;
      expect(unavailable.failure, isA<TimeoutFailure>());
    });
  });

  group('ExchangeRateRepositoryImpl.getRateForDate', () {
    test('returns identity rate 1 for matching currencies', () async {
      final targetDate = DateTime(2026, 12, 1, 14, 20);
      final result = await repository.getRateForDate(
        fromCurrency: 'USD',
        toCurrency: 'usd',
        date: targetDate,
      );

      expect(result, isA<RateLookupSuccess>());
      final success = result as RateLookupSuccess;
      expect(success.source, RateSource.identity);
      expect(success.exchangeRate.rate, '1');
      expect(success.exchangeRate.observationDate, DateTime(2026, 12, 1));
      verifyZeroInteractions(remote);
      verifyZeroInteractions(cache);
    });

    test('returns cacheFresh when exact observationDate exists in cache', () async {
      final targetDate = DateTime(2026, 12, 1);
      final exactCached = makeRate(
        rate: '54.362',
        observationDate: targetDate,
        fetchedAt: DateTime.utc(2026, 12, 2),
      );

      when(
        () => cache.getCachedRateOnOrBefore(
          baseCode: 'USD',
          quoteCode: 'EGP',
          targetDate: targetDate,
          maxLookbackDays: AppConstants.historicalFallbackLookbackDays,
        ),
      ).thenAnswer((_) async => exactCached);

      final result = await repository.getRateForDate(
        fromCurrency: 'USD',
        toCurrency: 'EGP',
        date: targetDate,
      );

      expect(result, isA<RateLookupSuccess>());
      final success = result as RateLookupSuccess;
      expect(success.source, RateSource.cacheFresh);
      expect(success.exchangeRate, exactCached);
      verifyZeroInteractions(remote);
    });

    test(
      'falls back to 7-day range lookup when exact historical date returns 404',
      () async {
        final sunday = DateTime(2026, 12, 6);
        final expectedFrom = DateTime(2026, 11, 29);
        final fridayRate = makeRate(
          rate: '54.100',
          observationDate: DateTime(2026, 12, 4),
          fetchedAt: currentNow,
        );

        when(
          () => cache.getCachedRateOnOrBefore(
            baseCode: 'USD',
            quoteCode: 'EGP',
            targetDate: sunday,
            maxLookbackDays: AppConstants.historicalFallbackLookbackDays,
          ),
        ).thenAnswer((_) async => null);
        when(
          () => remote.getRateForDate(
            base: 'USD',
            quote: 'EGP',
            date: sunday,
          ),
        ).thenThrow(const AppException(RateUnavailableFailure()));
        when(
          () => remote.getMostRecentRateInRange(
            base: 'USD',
            quote: 'EGP',
            fromDate: expectedFrom,
            toDate: sunday,
          ),
        ).thenAnswer((_) async => fridayRate);
        when(() => cache.upsertRate(fridayRate)).thenAnswer((_) async {});

        final result = await repository.getRateForDate(
          fromCurrency: 'USD',
          toCurrency: 'EGP',
          date: sunday,
        );

        expect(result, isA<RateLookupSuccess>());
        final success = result as RateLookupSuccess;
        expect(success.source, RateSource.liveApi);
        expect(success.exchangeRate, fridayRate);
        verify(() => cache.upsertRate(fridayRate)).called(1);
      },
    );

    test(
      'falls back to prior cached rate as cacheStale when offline without calling range endpoint',
      () async {
        final sunday = DateTime(2026, 12, 6);
        final priorCached = makeRate(
          rate: '54.050',
          observationDate: DateTime(2026, 12, 4),
          fetchedAt: DateTime.utc(2026, 12, 4),
        );

        when(
          () => cache.getCachedRateOnOrBefore(
            baseCode: 'USD',
            quoteCode: 'EGP',
            targetDate: sunday,
            maxLookbackDays: AppConstants.historicalFallbackLookbackDays,
          ),
        ).thenAnswer((_) async => priorCached);
        when(
          () => remote.getRateForDate(
            base: 'USD',
            quote: 'EGP',
            date: sunday,
          ),
        ).thenThrow(const AppException(NetworkFailure()));

        final result = await repository.getRateForDate(
          fromCurrency: 'USD',
          toCurrency: 'EGP',
          date: sunday,
        );

        expect(result, isA<RateLookupSuccess>());
        final success = result as RateLookupSuccess;
        expect(success.source, RateSource.cacheStale);
        expect(success.exchangeRate, priorCached);
        verifyNever(
          () => remote.getMostRecentRateInRange(
            base: any(named: 'base'),
            quote: any(named: 'quote'),
            fromDate: any(named: 'fromDate'),
            toDate: any(named: 'toDate'),
          ),
        );
      },
    );

    test(
      'returns RateLookupUnavailable when exact date and lookback range find no rate and cache is empty',
      () async {
        final date = DateTime(2026, 12, 6);

        when(
          () => cache.getCachedRateOnOrBefore(
            baseCode: 'USD',
            quoteCode: 'EGP',
            targetDate: date,
            maxLookbackDays: AppConstants.historicalFallbackLookbackDays,
          ),
        ).thenAnswer((_) async => null);
        when(
          () => remote.getRateForDate(
            base: 'USD',
            quote: 'EGP',
            date: date,
          ),
        ).thenThrow(const AppException(RateUnavailableFailure()));
        when(
          () => remote.getMostRecentRateInRange(
            base: 'USD',
            quote: 'EGP',
            fromDate: DateTime(2026, 11, 29),
            toDate: date,
          ),
        ).thenAnswer((_) async => null);

        final result = await repository.getRateForDate(
          fromCurrency: 'USD',
          toCurrency: 'EGP',
          date: date,
        );

      expect(result, isA<RateLookupUnavailable>());
      final unavailable = result as RateLookupUnavailable;
      expect(unavailable.failure, isA<RateUnavailableFailure>());
    });

    test(
      'falls back to range lookup if remote date returns future observation',
      () async {
        final targetDate = DateTime(2026, 12, 6);
        final futureRate = makeRate(
          rate: '55.000',
          observationDate: DateTime(2026, 12, 8),
          fetchedAt: currentNow,
        );
        final validRate = makeRate(
          rate: '54.100',
          observationDate: DateTime(2026, 12, 4),
          fetchedAt: currentNow,
        );

        when(
          () => cache.getCachedRateOnOrBefore(
            baseCode: 'USD',
            quoteCode: 'EGP',
            targetDate: targetDate,
            maxLookbackDays: AppConstants.historicalFallbackLookbackDays,
          ),
        ).thenAnswer((_) async => null);
        when(
          () => remote.getRateForDate(
            base: 'USD',
            quote: 'EGP',
            date: targetDate,
          ),
        ).thenAnswer((_) async => futureRate);
        when(
          () => remote.getMostRecentRateInRange(
            base: 'USD',
            quote: 'EGP',
            fromDate: DateTime(2026, 11, 29),
            toDate: targetDate,
          ),
        ).thenAnswer((_) async => validRate);
        when(() => cache.upsertRate(validRate)).thenAnswer((_) async {});

        final result = await repository.getRateForDate(
          fromCurrency: 'USD',
          toCurrency: 'EGP',
          date: targetDate,
        );

        expect(result, isA<RateLookupSuccess>());
        final success = result as RateLookupSuccess;
        expect(success.source, RateSource.liveApi);
        expect(success.exchangeRate, validRate);
        verifyNever(() => cache.upsertRate(futureRate));
      },
    );

    test(
      'still succeeds with liveApi when cache read or write throws',
      () async {
        final liveRate = makeRate(
          rate: '54.362',
          observationDate: DateTime(2026, 12, 1),
          fetchedAt: currentNow,
        );

        when(
          () => cache.getCachedRateOnOrBefore(
            baseCode: 'USD',
            quoteCode: 'EGP',
            targetDate: DateTime(2026, 12, 1),
            maxLookbackDays: AppConstants.historicalFallbackLookbackDays,
          ),
        ).thenThrow(Exception('DB read failed'));
        when(
          () => remote.getRateForDate(
            base: 'USD',
            quote: 'EGP',
            date: DateTime(2026, 12, 1),
          ),
        ).thenAnswer((_) async => liveRate);
        when(() => cache.upsertRate(liveRate)).thenThrow(Exception('DB write failed'));

        final result = await repository.getRateForDate(
          fromCurrency: 'USD',
          toCurrency: 'EGP',
          date: DateTime(2026, 12, 1),
        );

        expect(result, isA<RateLookupSuccess>());
        final success = result as RateLookupSuccess;
        expect(success.source, RateSource.liveApi);
        expect(success.exchangeRate, liveRate);
      },
    );
  });

  group('ExchangeRateRepositoryImpl metadata and cache forwarding', () {
    test('getSupportedCurrencies returns API list when available', () async {
      const apiCurrencies = [
        CurrencyInfoModel(
          code: 'EGP',
          name: 'Egyptian Pound',
          symbol: 'EGP',
          fractionDigits: 2,
        ),
        CurrencyInfoModel(
          code: 'USD',
          name: 'United States Dollar',
          symbol: r'$',
          fractionDigits: 2,
        ),
      ];
      when(
        () => remote.getSupportedCurrencies(),
      ).thenAnswer((_) async => apiCurrencies);

      final result = await repository.getSupportedCurrencies();

      expect(result, apiCurrencies);
    });

    test('getSupportedCurrencies falls back to built-in list when API fails', () async {
      when(
        () => remote.getSupportedCurrencies(),
      ).thenThrow(const AppException(NetworkFailure()));

      final result = await repository.getSupportedCurrencies();

      expect(
        result.length,
        CurrencyMetadataRegistry.fallbackCurrencies.length,
      );
      expect(
        result.map((c) => c.code),
        containsAll(['EGP', 'USD', 'EUR', 'GBP', 'SAR', 'AED']),
      );
    });

    test('getLastSuccessfulFetchTime and clearCache delegate to cache', () async {
      when(
        () => cache.getLastSuccessfulFetchTime(),
      ).thenAnswer((_) async => currentNow);
      when(() => cache.clearCache()).thenAnswer((_) async {});

      expect(await repository.getLastSuccessfulFetchTime(), currentNow);
      await repository.clearCache();

      verify(() => cache.getLastSuccessfulFetchTime()).called(1);
      verify(() => cache.clearCache()).called(1);
    });
  });
}
