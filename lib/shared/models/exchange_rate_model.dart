import 'package:equatable/equatable.dart';

import '../../core/errors/app_failure.dart';
import '../../core/utils/date_utils.dart';

/// Exchange rate record persisted in the SQLite `exchange_rates` table.
///
/// [rate] is decimal text representing how many [toCurrency] (`quote_code`)
/// units equal 1 unit of [fromCurrency] (`base_code`).
class ExchangeRateModel extends Equatable {
  const ExchangeRateModel({
    this.id,
    required this.fromCurrency,
    required this.toCurrency,
    required this.rate,
    required this.observationDate,
    required this.fetchedAt,
    required this.provider,
  });

  final int? id;
  final String fromCurrency;
  final String toCurrency;
  final String rate;
  final DateTime observationDate;
  final DateTime fetchedAt;
  final String provider;

  factory ExchangeRateModel.fromMap(Map<String, Object?> map) {
    return ExchangeRateModel(
      id: map['id'] as int?,
      fromCurrency: map['base_code']! as String,
      toCurrency: map['quote_code']! as String,
      rate: map['rate']! as String,
      observationDate:
          AppDateUtils.parseIsoDate(map['observation_date']! as String),
      fetchedAt: DateTime.parse(map['fetched_at']! as String).toUtc(),
      provider: map['provider']! as String,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'base_code': fromCurrency.toUpperCase(),
      'quote_code': toCurrency.toUpperCase(),
      'rate': rate,
      'observation_date': AppDateUtils.toIsoDateString(observationDate),
      'fetched_at': fetchedAt.toUtc().toIso8601String(),
      'provider': provider,
    };
  }

  @override
  List<Object?> get props => [
        id,
        fromCurrency,
        toCurrency,
        rate,
        observationDate,
        fetchedAt,
        provider,
      ];
}

/// Currency item returned by Frankfurter `/v2/currencies` or fallback registry.
class CurrencyInfoModel extends Equatable {
  const CurrencyInfoModel({
    required this.code,
    required this.name,
    required this.symbol,
    required this.fractionDigits,
  });

  final String code;
  final String name;
  final String symbol;
  final int fractionDigits;

  @override
  List<Object?> get props => [code, name, symbol, fractionDigits];
}

/// Indicates where an exchange rate came from so the UI never mislabels a
/// cached rate as live (PRD DATA-05).
enum RateSource {
  identity,
  liveApi,
  cacheFresh,
  cacheStale,
}

/// Typed lookup outcome returned by [ExchangeRateRepository].
sealed class RateLookupResult extends Equatable {
  const RateLookupResult();
}

class RateLookupSuccess extends RateLookupResult {
  const RateLookupSuccess({
    required this.exchangeRate,
    required this.source,
  });

  final ExchangeRateModel exchangeRate;
  final RateSource source;

  bool get isCached =>
      source == RateSource.cacheFresh || source == RateSource.cacheStale;

  bool get isStale => source == RateSource.cacheStale;

  @override
  List<Object?> get props => [exchangeRate, source];
}

class RateLookupUnavailable extends RateLookupResult {
  const RateLookupUnavailable({required this.failure});

  final AppFailure failure;

  @override
  List<Object?> get props => [failure];
}
