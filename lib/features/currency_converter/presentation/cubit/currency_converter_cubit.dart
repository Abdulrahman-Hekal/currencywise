import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/sync/data_refresh_bus.dart';
import '../../../../core/constants/currency_metadata.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/utils/money_utils.dart';
import '../../../../shared/models/exchange_rate_model.dart';
import '../../../../shared/repositories/exchange_rate_repository.dart';
import '../../../../shared/repositories/preferences_repository.dart';
import 'currency_converter_state.dart';

class CurrencyConverterCubit extends Cubit<CurrencyConverterState> {
  CurrencyConverterCubit({
    required this._exchangeRateRepository,
    this._preferencesRepository,
    this._refreshBus,
  }) : super(const CurrencyConverterInitial()) {
    unawaited(_initialize());
  }

  final ExchangeRateRepository _exchangeRateRepository;
  final PreferencesRepository? _preferencesRepository;
  final DataRefreshBus? _refreshBus;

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
  String _rawAmountInput = '1';

  List<CurrencyInfoModel> get currencies => _currencies;

  CurrencyInfoModel get fromCurrency => _fromCurrency;

  CurrencyInfoModel get toCurrency => _toCurrency;

  Decimal get amount => _amount;

  Future<void> _initialize() async {
    try {
      final loaded = await _exchangeRateRepository.getSupportedCurrencies();
      _currencies = loaded.isEmpty ? _buildFallbackCurrencies() : loaded;
    } catch (_) {
      _currencies = _buildFallbackCurrencies();
    }

    final prefs = _preferencesRepository;
    if (prefs != null) {
      try {
        final baseCode = (await prefs.getBaseCurrencyCode()).trim().toUpperCase();
        final matchedBase = _findCurrency(baseCode);
        if (matchedBase != null) {
          _toCurrency = matchedBase;
          if (_fromCurrency.code == _toCurrency.code) {
            _fromCurrency =
                _findCurrency(baseCode == 'USD' ? 'EUR' : 'USD') ??
                _currencies.first;
          }
        }
      } catch (_) {
        // Keep default USD -> EGP if preferences fail to load.
      }
    }

    if (!isClosed) {
      emit(const CurrencyConverterInitial());
    }
  }

  CurrencyInfoModel? _findCurrency(String code) {
    for (final currency in _currencies) {
      if (currency.code.toUpperCase() == code.toUpperCase()) {
        return currency;
      }
    }
    return null;
  }

  List<CurrencyInfoModel> _buildFallbackCurrencies() {
    return CurrencyMetadataRegistry.fallbackCurrencies
        .map(
          (currency) => CurrencyInfoModel(
            code: currency.code,
            name: currency.name,
            symbol: currency.symbol,
            fractionDigits: currency.fractionDigits,
          ),
        )
        .toList(growable: false);
  }

  /// Syncs typed text input without discarding valid partial numbers until
  /// validated on conversion or currency change.
  void setAmountText(String value) {
    _rawAmountInput = value;
  }

  bool updateAmount(String value) {
    _rawAmountInput = value;
    final minorUnits = MoneyUtils.parsePositiveAmountToMinorUnits(
      value,
      fractionDigits: _fromCurrency.fractionDigits,
    );

    if (minorUnits == null) {
      emit(
        const CurrencyConverterError(
          'Please enter a valid positive amount with the correct decimal precision.',
        ),
      );
      return false;
    }

    _amount = MoneyUtils.minorUnitsToDecimal(
      minorUnits,
      fractionDigits: _fromCurrency.fractionDigits,
    );

    emit(const CurrencyConverterInitial());
    return true;
  }

  void selectFromCurrency(CurrencyInfoModel currency) {
    _fromCurrency = currency;
    if (!updateAmount(_rawAmountInput)) {
      return;
    }
    unawaited(convert());
  }

  void selectToCurrency(CurrencyInfoModel currency) {
    _toCurrency = currency;
    if (!updateAmount(_rawAmountInput)) {
      return;
    }
    unawaited(convert());
  }

  void swapCurrencies() {
    final previousCurrency = _fromCurrency;
    _fromCurrency = _toCurrency;
    _toCurrency = previousCurrency;

    if (!updateAmount(_rawAmountInput)) {
      return;
    }

    unawaited(convert());
  }

  Future<void> refreshRate() => convert();

  Future<void> convert() async {
    final minorUnits = MoneyUtils.parsePositiveAmountToMinorUnits(
      _rawAmountInput,
      fractionDigits: _fromCurrency.fractionDigits,
    );
    if (minorUnits == null) {
      emit(
        const CurrencyConverterError(
          'Please enter a valid positive amount for the selected currency.',
        ),
      );
      return;
    }
    _amount = MoneyUtils.minorUnitsToDecimal(
      minorUnits,
      fractionDigits: _fromCurrency.fractionDigits,
    );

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

      if (isClosed) return;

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

        if (result.source == RateSource.liveApi) {
          _refreshBus?.notify(DataChangeType.exchangeRatesUpdated);
        }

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
      if (!isClosed) {
        final failure = ErrorMapper.toFailure(error);
        emit(CurrencyConverterError(failure.userMessage));
      }
    }
  }
}
