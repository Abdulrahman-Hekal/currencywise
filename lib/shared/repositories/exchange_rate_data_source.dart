import '../models/exchange_rate_model.dart';

/// Remote exchange-rate API contract implemented by Member 4 (`FrankfurterApiService`).
abstract interface class ExchangeRateDataSource {
  Future<ExchangeRateModel> getLatestRate({
    required String base,
    required String quote,
  });

  Future<ExchangeRateModel> getRateForDate({
    required String base,
    required String quote,
    required DateTime date,
  });

  /// Requests a preceding date range `[fromDate, toDate]` and returns the most
  /// recent observation whose date is not after [toDate], or `null` if none exists.
  Future<ExchangeRateModel?> getMostRecentRateInRange({
    required String base,
    required String quote,
    required DateTime fromDate,
    required DateTime toDate,
  });

  Future<List<CurrencyInfoModel>> getSupportedCurrencies();
}
