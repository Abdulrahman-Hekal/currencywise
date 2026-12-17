import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../app/sync/data_refresh_bus.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/currency_metadata.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/utils/money_utils.dart';
import '../../../../shared/models/exchange_rate_model.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/repositories/category_repository.dart';
import '../../../../shared/repositories/exchange_rate_repository.dart';
import '../../../../shared/repositories/preferences_repository.dart';
import '../../../../shared/repositories/transaction_repository.dart';
import 'expense_form_state.dart';

/// Form validation, conversion preview, and create/update for one expense.
class ExpenseFormCubit extends Cubit<ExpenseFormState> {
  ExpenseFormCubit({
    required this._transactionRepository,
    required this._categoryRepository,
    required this._exchangeRateRepository,
    required this._preferencesRepository,
    required this._refreshBus,
    TransactionModel? initialTransaction,
    DateTime? today,
  })  : _initialTransaction = initialTransaction,
        super(
          ExpenseFormState(
            isEditing: initialTransaction != null,
            occurredOn: _dayOnly(today ?? DateTime.now()),
          ),
        );

  static const Uuid _uuid = Uuid();

  final TransactionRepository _transactionRepository;
  final CategoryRepository _categoryRepository;
  final ExchangeRateRepository _exchangeRateRepository;
  final PreferencesRepository _preferencesRepository;
  final DataRefreshBus _refreshBus;
  final TransactionModel? _initialTransaction;

  /// Prevents older preview requests from overwriting newer results.
  int _previewRequestId = 0;

  /// Stores successful exchange-rate lookups for this form session.
  ///
  /// The rate depends on the currency pair and date, not the amount.
  final Map<String, RateLookupSuccess> _rateCache = {};

  /// Tracks exchange-rate requests currently in progress.
  ///
  /// This prevents duplicate requests when multiple preview updates happen
  /// before the first request finishes.
  final Map<String, Future<RateLookupResult>> _pendingRateRequests = {};

  static DateTime _dayOnly(DateTime value) {
    return DateTime(value.year, value.month, value.day);
  }

  static bool _sameDay(DateTime first, DateTime second) {
    return _dayOnly(first) == _dayOnly(second);
  }

  /// Creates a consistent key for a currency pair and date.
  String _rateCacheKey({
    required String fromCurrency,
    required String toCurrency,
    required DateTime date,
  }) {
    final normalizedDate = _dayOnly(date);

    return '${fromCurrency.toUpperCase()}>'
        '${toCurrency.toUpperCase()}|'
        '${normalizedDate.toIso8601String()}';
  }

  /// Retrieves an exchange rate while avoiding duplicate requests.
  ///
  /// Successful results are cached for the lifetime of this Cubit.
  /// Unavailable results and thrown errors are not cached.
  Future<RateLookupResult> _getRateForDate({
    required String fromCurrency,
    required String toCurrency,
    required DateTime date,
  }) async {
    final normalizedFrom = fromCurrency.trim().toUpperCase();
    final normalizedTo = toCurrency.trim().toUpperCase();
    final normalizedDate = _dayOnly(date);

    final key = _rateCacheKey(
      fromCurrency: normalizedFrom,
      toCurrency: normalizedTo,
      date: normalizedDate,
    );

    // 1. Reuse a previously successful result.
    final cached = _rateCache[key];

    if (cached != null) {
      return cached;
    }

    // 2. Reuse a request that is already running.
    final pending = _pendingRateRequests[key];

    if (pending != null) {
      return pending;
    }

    // 3. Start a new repository request.
    final request = _exchangeRateRepository.getRateForDate(
      fromCurrency: normalizedFrom,
      toCurrency: normalizedTo,
      date: normalizedDate,
    );

    _pendingRateRequests[key] = request;

    try {
      final result = await request;

      // 4. Cache successful results only.
      if (result is RateLookupSuccess) {
        _rateCache[key] = result;
      }

      return result;
    } finally {
      // 5. Remove the completed request.
      unawaited(_pendingRateRequests.remove(key));
    }
  }

  /// Loads currencies, categories, base currency, and existing form values.
  Future<void> initialize() async {
    if (isClosed) return;

    // Reset failure state when retrying initialization.
    emit(
      state.copyWith(
        status: ExpenseFormStatus.initial,
        failure: () => null,
      ),
    );

    try {
      final baseCurrency =
          await _preferencesRepository.getBaseCurrencyCode();

      final categories = await _categoryRepository.getCategories();

      final supported =
          await _exchangeRateRepository.getSupportedCurrencies();

      final currencies =
          supported.isEmpty ? _fallbackCurrencies : supported;

      if (isClosed) return;

      if (currencies.isEmpty) {
        throw StateError('No supported currencies are available.');
      }

      final baseCode = baseCurrency.trim().toUpperCase();

      final baseDigits =
          CurrencyMetadataRegistry.fractionDigitsFor(baseCode);

      final initial = _initialTransaction;

      if (initial == null) {
        final defaultCurrency = currencies.firstWhere(
          (currency) => currency.code.toUpperCase() == baseCode,
          orElse: () => currencies.first,
        );

        emit(
          state.copyWith(
            status: ExpenseFormStatus.ready,
            categories: categories,
            currencies: currencies,
            baseCurrencyCode: baseCode,
            baseFractionDigits: baseDigits,
            currencyCode: defaultCurrency.code.toUpperCase(),
            fractionDigits: defaultCurrency.fractionDigits,
            failure: () => null,
          ),
        );

        unawaited(previewConversion());
        return;
      }

      emit(
        state.copyWith(
          status: ExpenseFormStatus.ready,
          categories: categories,
          currencies: currencies,
          baseCurrencyCode: baseCode,
          baseFractionDigits: baseDigits,
          title: initial.title,
          amountText: MoneyUtils.formatMinorUnits(
            initial.amountMinor,
            currencyCode: initial.currencyCode,
            fractionDigits: initial.fractionDigits,
            includeCurrencyCode: false,
          ),
          note: initial.note ?? '',
          currencyCode: initial.currencyCode.toUpperCase(),
          fractionDigits: initial.fractionDigits,
          categoryId: () => initial.categoryId,
          occurredOn: _dayOnly(initial.occurredOn),
          isDirty: false,
          failure: () => null,
        ),
      );

      unawaited(previewConversion());
    } catch (error) {
      if (isClosed) return;

      emit(
        state.copyWith(
          status: ExpenseFormStatus.failure,
          failure: () => ErrorMapper.toFailure(error),
        ),
      );
    }
  }

  void updateTitle(String value) {
    if (state.isSaving) return;

    emit(
      state.copyWith(
        title: value,
        isDirty: true,
        fieldErrors: _withoutError('title'),
        failure: () => null,
      ),
    );
  }

  void updateAmount(String value) {
    if (state.isSaving) return;

    emit(
      state.copyWith(
        amountText: value,
        isDirty: true,
        fieldErrors: _withoutError('amount'),
        failure: () => null,
      ),
    );

    unawaited(previewConversion());
  }

  void updateNote(String value) {
    if (state.isSaving) return;

    emit(
      state.copyWith(
        note: value,
        isDirty: true,
        fieldErrors: _withoutError('note'),
        failure: () => null,
      ),
    );
  }

  void selectCategory(String categoryId) {
    if (state.isSaving) return;

    emit(
      state.copyWith(
        categoryId: () => categoryId,
        isDirty: true,
        fieldErrors: _withoutError('category'),
        failure: () => null,
      ),
    );
  }

  void selectCurrency(CurrencyInfoModel currency) {
    if (state.isSaving) return;

    final code = currency.code.trim().toUpperCase();

    if (code == state.currencyCode) return;

    emit(
      state.copyWith(
        currencyCode: code,
        fractionDigits: currency.fractionDigits,
        isDirty: true,
        fieldErrors: _withoutError('amount'),
        preview: () => null,
        failure: () => null,
      ),
    );

    unawaited(previewConversion());
  }

  void updateDate(DateTime date) {
    if (state.isSaving) return;

    final day = _dayOnly(date);

    if (day == state.occurredOn) return;

    emit(
      state.copyWith(
        occurredOn: day,
        isDirty: true,
        failure: () => null,
      ),
    );

    unawaited(previewConversion());
  }

  /// Recalculates the estimate using the current amount, currency, and date.
  Future<void> previewConversion() async {
    // Every new preview invalidates older requests.
    final requestId = ++_previewRequestId;

    final snapshot = state;
    final amountMinor = snapshot.amountMinor;

    if (amountMinor == null) {
      emit(
        state.copyWith(
          preview: () => null,
          isPreviewLoading: false,
          previewMessage: () => null,
        ),
      );
      return;
    }

    // No external lookup is needed when both currencies are identical.
    if (snapshot.isSameAsBaseCurrency) {
      emit(
        state.copyWith(
          isPreviewLoading: false,
          previewMessage: () => null,
          preview: () => ConversionPreview(
            baseAmountMinor: MoneyUtils.convertMinorUnits(
              amountMinor: amountMinor,
              fromFractionDigits: snapshot.fractionDigits,
              fxRate: '1',
              toFractionDigits: snapshot.baseFractionDigits,
            ),
            baseCurrencyCode: snapshot.baseCurrencyCode,
            baseFractionDigits: snapshot.baseFractionDigits,
            fxRate: '1',
            rateDate: snapshot.occurredOn,
          ),
        ),
      );
      return;
    }

    final cacheKey = _rateCacheKey(
      fromCurrency: snapshot.currencyCode,
      toCurrency: snapshot.baseCurrencyCode,
      date: snapshot.occurredOn,
    );

    // Only show the loading indicator when a real lookup is needed. A cached
    // rate resolves immediately, so typing the amount never flashes it.
    if (!_rateCache.containsKey(cacheKey)) {
      emit(
        state.copyWith(
          isPreviewLoading: true,
          previewMessage: () => null,
        ),
      );
    }

    try {
      // Uses the cache and shares any identical request already in progress.
      final result = await _getRateForDate(
        fromCurrency: snapshot.currencyCode,
        toCurrency: snapshot.baseCurrencyCode,
        date: snapshot.occurredOn,
      );

      // Ignore stale results.
      if (isClosed || requestId != _previewRequestId) return;

      if (result is RateLookupSuccess) {
        final rate = result.exchangeRate;

        emit(
          state.copyWith(
            isPreviewLoading: false,
            previewMessage: () => null,
            preview: () => ConversionPreview(
              baseAmountMinor: MoneyUtils.convertMinorUnits(
                amountMinor: amountMinor,
                fromFractionDigits: snapshot.fractionDigits,
                fxRate: rate.rate,
                toFractionDigits: snapshot.baseFractionDigits,
              ),
              baseCurrencyCode: snapshot.baseCurrencyCode,
              baseFractionDigits: snapshot.baseFractionDigits,
              fxRate: rate.rate,
              rateDate: rate.observationDate,
              provider: rate.provider,
            ),
          ),
        );
      } else if (result is RateLookupUnavailable) {
        emit(
          state.copyWith(
            isPreviewLoading: false,
            preview: () => null,
            previewMessage: () => result.failure.userMessage,
          ),
        );
      }
    } catch (error) {
      if (isClosed || requestId != _previewRequestId) return;

      emit(
        state.copyWith(
          isPreviewLoading: false,
          preview: () => null,
          previewMessage: () => ErrorMapper.toFailure(error).userMessage,
        ),
      );
    }
  }

  /// Validates all form fields and stores field-level errors.
  bool validate() {
    final errors = <String, String>{};
    final title = state.title.trim();

    if (title.length < AppConstants.minExpenseTitleLength) {
      errors['title'] =
          'Enter a title of at least '
          '${AppConstants.minExpenseTitleLength} characters.';
    } else if (title.length > AppConstants.maxExpenseTitleLength) {
      errors['title'] =
          'Title must be ${AppConstants.maxExpenseTitleLength} '
          'characters or fewer.';
    }

    if (state.amountMinor == null) {
      errors['amount'] = state.amountText.trim().isEmpty
          ? 'Enter an amount greater than zero.'
          : 'Enter a valid amount greater than zero, with at most '
              '${state.fractionDigits} decimal places.';
    }

    if (state.categoryId == null) {
      errors['category'] = 'Choose a category.';
    }

    if (state.note.trim().length > AppConstants.maxExpenseNoteLength) {
      errors['note'] =
          'Note must be ${AppConstants.maxExpenseNoteLength} '
          'characters or fewer.';
    }

    emit(state.copyWith(fieldErrors: errors));

    return errors.isEmpty;
  }

  /// Saves a new expense or updates an existing expense.
  ///
  /// When conversion lookup is unavailable or throws, the expense is still
  /// saved with pending conversion status.
  Future<bool> saveExpense() async {
    if (state.isSaving) return false;

    if (!validate()) return false;

    final form = state;

    emit(
      state.copyWith(
        status: ExpenseFormStatus.saving,
        failure: () => null,
      ),
    );

    try {
      final amountMinor = form.amountMinor!;
      final existing = _initialTransaction;
      final now = DateTime.now().toUtc();

      // Preserve the old conversion snapshot if only descriptive fields
      // changed. Recalculate only when amount, currency, or date changes.
      final conversionInputsChanged = existing == null ||
          amountMinor != existing.amountMinor ||
          form.currencyCode != existing.currencyCode ||
          !_sameDay(form.occurredOn, existing.occurredOn);

      late final String baseCode;
      late final int baseDigits;

      int? baseAmountMinor;
      String? fxRate;
      DateTime? fxRateDate;
      String? fxProvider;

      var conversionStatus = ConversionStatus.pending;

      if (existing != null && !conversionInputsChanged) {
        // Keep the original conversion snapshot unchanged.
        baseCode = existing.baseCurrencyCode;
        baseDigits = existing.baseFractionDigits;
        baseAmountMinor = existing.baseAmountMinor;
        fxRate = existing.fxRate;
        fxRateDate = existing.fxRateDate;
        fxProvider = existing.fxProvider;
        conversionStatus = existing.conversionStatus;
      } else {
        baseCode = form.baseCurrencyCode;
        baseDigits = form.baseFractionDigits;

        if (form.currencyCode == baseCode) {
          // Same-currency conversion needs no external exchange-rate lookup.
          fxRate = '1';
          fxRateDate = form.occurredOn;

          baseAmountMinor = MoneyUtils.convertMinorUnits(
            amountMinor: amountMinor,
            fromFractionDigits: form.fractionDigits,
            fxRate: '1',
            toFractionDigits: baseDigits,
          );

          conversionStatus = ConversionStatus.converted;
        } else {
          // A failed lookup must not prevent saving the original expense.
          try {
            final result = await _getRateForDate(
              fromCurrency: form.currencyCode,
              toCurrency: baseCode,
              date: form.occurredOn,
            );

            if (isClosed) return false;

            if (result is RateLookupSuccess) {
              final rate = result.exchangeRate;

              fxRate = rate.rate;
              fxRateDate = rate.observationDate;
              fxProvider = rate.provider;

              baseAmountMinor = MoneyUtils.convertMinorUnits(
                amountMinor: amountMinor,
                fromFractionDigits: form.fractionDigits,
                fxRate: rate.rate,
                toFractionDigits: baseDigits,
              );

              conversionStatus = ConversionStatus.converted;
            }
          } catch (_) {
            // Keep null conversion fields and pending status.
          }
        }
      }

      final trimmedNote = form.note.trim();

      final transaction = TransactionModel(
        id: existing?.id ?? _uuid.v4(),
        title: form.title.trim(),
        amountMinor: amountMinor,
        currencyCode: form.currencyCode,
        fractionDigits: form.fractionDigits,
        categoryId: form.categoryId!,
        note: trimmedNote.isEmpty ? null : trimmedNote,
        occurredOn: form.occurredOn,
        baseCurrencyCode: baseCode,
        baseAmountMinor: baseAmountMinor,
        baseFractionDigits: baseDigits,
        fxRate: fxRate,
        fxRateDate: fxRateDate,
        fxProvider: fxProvider,
        conversionStatus: conversionStatus,
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      );

      await _transactionRepository.saveTransaction(transaction);

      if (isClosed) return false;

      emit(
        state.copyWith(
          status: ExpenseFormStatus.saved,
          isDirty: false,
          savedTransaction: () => transaction,
        ),
      );

      _refreshBus.notify(DataChangeType.transactionChanged);

      return true;
    } catch (error) {
      if (isClosed) return false;

      emit(
        state.copyWith(
          status: ExpenseFormStatus.ready,
          failure: () => ErrorMapper.toFailure(error),
        ),
      );

      return false;
    }
  }

  Map<String, String> _withoutError(String field) {
    if (!state.fieldErrors.containsKey(field)) {
      return state.fieldErrors;
    }

    return Map<String, String>.from(state.fieldErrors)..remove(field);
  }

  static final List<CurrencyInfoModel> _fallbackCurrencies =
      CurrencyMetadataRegistry.fallbackCurrencies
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