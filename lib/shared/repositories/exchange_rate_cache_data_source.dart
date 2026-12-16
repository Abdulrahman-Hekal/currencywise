import '../models/exchange_rate_model.dart';

/// Local SQLite cache contract for `exchange_rates` implemented by Member 3
/// and consumed by Member 4's `ExchangeRateRepository`.
abstract interface class ExchangeRateCacheDataSource {
  Future<ExchangeRateModel?> getLatestCachedRate({
    required String baseCode,
    required String quoteCode,
  });

  /// Returns the exact observation for [targetDate], or the most recent
  /// cached observation on or before [targetDate] within [maxLookbackDays].
  Future<ExchangeRateModel?> getCachedRateOnOrBefore({
    required String baseCode,
    required String quoteCode,
    required DateTime targetDate,
    int maxLookbackDays = 7,
  });

  Future<void> upsertRate(ExchangeRateModel rate);

  Future<DateTime?> getLastSuccessfulFetchTime();

  Future<void> clearCache();
}
