import 'package:decimal/decimal.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/currency_metadata.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/utils/money_utils.dart';
import '../../../../shared/models/exchange_rate_model.dart';
import '../../../../shared/repositories/exchange_rate_repository.dart';
import 'currency_converter_state.dart';

class CurrencyConverterCubit extends Cubit<CurrencyConverterState> {
  CurrencyConverterCubit({required this._exchangeRateRepository})
    : super(const CurrencyConverterInitial()) {
    _loadCurrencies();
  }

  final ExchangeRateRepository _exchangeRateRepository;

  List<CurrencyInfoModel> _currencies = [];

  CurrencyInfoModel _fromCurrency = const CurrencyInfoModel(
    code: 'USD',
    name: 'US Dollar',
    symbol: r'$',
    fractionDigits: 2,
  );

  CurrencyInfoModel _toCurrency = const CurrencyInfoModel(
    code: 'EGP',
    name: 'Egyptian Pound',
    symbol: 'EGP',
    fractionDigits: 2,
  );

  Decimal _amount = Decimal.parse('1');

  List<CurrencyInfoModel> get currencies => _currencies;

  CurrencyInfoModel get fromCurrency => _fromCurrency;

  CurrencyInfoModel get toCurrency => _toCurrency;

  Decimal get amount => _amount;

  Future<void> _loadCurrencies() async {
    try {
      _currencies = await _exchangeRateRepository.getSupportedCurrencies();

      if (_currencies.isEmpty) {
        _loadFallbackCurrencies();
      }

      emit(const CurrencyConverterInitial());
    } catch (_) {
      _loadFallbackCurrencies();
      emit(const CurrencyConverterInitial());
    }
  }

  void _loadFallbackCurrencies() {
    _currencies = CurrencyMetadataRegistry.fallbackCurrencies
        .map(
          (currency) => CurrencyInfoModel(
            code: currency.code,
            name: currency.name,
            symbol: currency.symbol,
            fractionDigits: currency.fractionDigits,
          ),
        )
        .toList();
  }

  void updateAmount(String value) {
    final minorUnits = MoneyUtils.parsePositiveAmountToMinorUnits(
      value,
      fractionDigits: _fromCurrency.fractionDigits,
    );

    if (minorUnits == null) {
      emit(
        const CurrencyConverterError(
          'Please enter a valid amount with the correct decimal precision.',
        ),
      );
      return;
    }

    _amount = MoneyUtils.minorUnitsToDecimal(
      minorUnits,
      fractionDigits: _fromCurrency.fractionDigits,
    );

    emit(const CurrencyConverterInitial());
  }

  void selectFromCurrency(CurrencyInfoModel currency) {
    _fromCurrency = currency;

    final isValid =
        MoneyUtils.parsePositiveAmountToMinorUnits(
          _amount.toString(),
          fractionDigits: _fromCurrency.fractionDigits,
        ) !=
        null;

    if (!isValid) {
      emit(
        const CurrencyConverterError(
          'The amount has too many decimal places for the selected currency.',
        ),
      );
      return;
    }

    convert();
  }

  void selectToCurrency(CurrencyInfoModel currency) {
    _toCurrency = currency;
    convert();
  }

  void swapCurrencies() {
    final previousCurrency = _fromCurrency;
    _fromCurrency = _toCurrency;
    _toCurrency = previousCurrency;

    final isValid =
        MoneyUtils.parsePositiveAmountToMinorUnits(
          _amount.toString(),
          fractionDigits: _fromCurrency.fractionDigits,
        ) !=
        null;

    if (!isValid) {
      emit(
        const CurrencyConverterError(
          'The amount has too many decimal places for the selected currency.',
        ),
      );
      return;
    }

    convert();
  }

  Future<void> convert() async {
    if (MoneyUtils.parsePositiveAmountToMinorUnits(
          _amount.toString(),
          fractionDigits: _fromCurrency.fractionDigits,
        ) ==
        null) {
      emit(
        const CurrencyConverterError(
          'Please enter a valid amount for the selected currency.',
        ),
      );
      return;
    }

    if (_fromCurrency.code == _toCurrency.code) {
      emit(
        CurrencyConverterSuccess(
          amount: _amount,
          fromCurrency: _fromCurrency,
          toCurrency: _toCurrency,
          convertedAmount: _amount,
          exchangeRate: Decimal.parse('1'),
          observationDate: null,
          source: RateSource.identity,
        ),
      );
      return;
    }

    emit(const CurrencyConverterLoading());

    try {
      final result = await _exchangeRateRepository.getLatestRate(
        fromCurrency: _fromCurrency.code,
        toCurrency: _toCurrency.code,
      );

      if (result is RateLookupSuccess) {
        final rate = Decimal.tryParse(result.exchangeRate.rate);

        if (rate == null || rate <= Decimal.zero) {
          emit(
            const CurrencyConverterError(
              'The exchange rate returned is invalid.',
            ),
          );
          return;
        }

        final convertedAmount = MoneyUtils.convertDecimal(
          amount: _amount,
          fxRate: result.exchangeRate.rate,
          targetFractionDigits: _toCurrency.fractionDigits,
        );

        emit(
          CurrencyConverterSuccess(
            amount: _amount,
            fromCurrency: _fromCurrency,
            toCurrency: _toCurrency,
            convertedAmount: convertedAmount,
            exchangeRate: rate,
            observationDate: result.exchangeRate.observationDate,
            source: result.source,
          ),
        );
      } else if (result is RateLookupUnavailable) {
        emit(CurrencyConverterError(result.failure.userMessage));
      }
    } catch (error) {
      final failure = ErrorMapper.toFailure(error);
      emit(CurrencyConverterError(failure.userMessage));
    }
  }
}
