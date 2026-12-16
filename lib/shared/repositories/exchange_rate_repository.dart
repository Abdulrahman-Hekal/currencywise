import '../models/exchange_rate_model.dart';

/// Coordinates remote Frankfurter API lookups with local SQLite caching.
abstract interface class ExchangeRateRepository {
  Future<RateLookupResult> getLatestRate({
    required String fromCurrency,
    required String toCurrency,
  });

  Future<RateLookupResult> getRateForDate({
    required String fromCurrency,
    required String toCurrency,
    required DateTime date,
  });

  Future<List<CurrencyInfoModel>> getSupportedCurrencies();

  Future<DateTime?> getLastSuccessfulFetchTime();

  Future<void> clearCache();
}
