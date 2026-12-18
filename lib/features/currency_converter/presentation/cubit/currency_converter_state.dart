import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';

import '../../../../shared/models/exchange_rate_model.dart';

sealed class CurrencyConverterState extends Equatable {
  const CurrencyConverterState();

  @override
  List<Object?> get props => [];
}

class CurrencyConverterInitial extends CurrencyConverterState {
  const CurrencyConverterInitial();
}

class CurrencyConverterLoading extends CurrencyConverterState {
  const CurrencyConverterLoading();
}

class CurrencyConverterSuccess extends CurrencyConverterState {
  const CurrencyConverterSuccess({
    required this.amount,
    required this.fromCurrency,
    required this.toCurrency,
    required this.convertedAmount,
    required this.exchangeRate,
    required this.observationDate,
    required this.source,
  });

  final Decimal amount;
  final CurrencyInfoModel fromCurrency;
  final CurrencyInfoModel toCurrency;
  final Decimal convertedAmount;
  final Decimal exchangeRate;
  final DateTime? observationDate;
  final RateSource source;

  @override
  List<Object?> get props => [
    amount,
    fromCurrency,
    toCurrency,
    convertedAmount,
    exchangeRate,
    observationDate,
    source,
  ];
}

class CurrencyConverterError extends CurrencyConverterState {
  const CurrencyConverterError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
