
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/sync/data_refresh_bus.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/utils/money_utils.dart';
import '../../../../shared/models/exchange_rate_model.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/repositories/category_repository.dart';
import '../../../../shared/repositories/exchange_rate_repository.dart';
import '../../../../shared/repositories/transaction_repository.dart';
import 'expense_details_state.dart';

/// Loads one expense with its category, deletes it (EXP-04), and retries a
/// pending conversion (EXP-16) without touching the original amount, title,
/// date, or category (PRD Section 5.3).
class ExpenseDetailsCubit extends Cubit<ExpenseDetailsState> {
  ExpenseDetailsCubit({
    required this._transactionRepository,
    required this._categoryRepository,
    required this._exchangeRateRepository,
    required this._refreshBus,
    required TransactionModel initialTransaction,
  }) : super(ExpenseDetailsState(transaction: initialTransaction));

  final TransactionRepository _transactionRepository;
  final CategoryRepository _categoryRepository;
  final ExchangeRateRepository _exchangeRateRepository;
  final DataRefreshBus _refreshBus;

  /// Re-reads the expense so the screen always shows stored values rather than
  /// a stale copy passed through navigation.
  Future<void> load() async {
    final current = state.transaction;

    if (current == null) {
      emit(
        state.copyWith(
          status: ExpenseDetailsStatus.failure,
          failure: () => const ValidationFailure(
            userMessage: 'This expense is no longer available.',
          ),
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        status: ExpenseDetailsStatus.loading,
        failure: () => null,
        message: () => null,
      ),
    );

    try {
      final transaction = await _transactionRepository.getTransactionById(
        current.id,
      );

      final category = transaction == null
          ? null
          : await _categoryRepository.getCategoryById(
              transaction.categoryId,
            );

      if (isClosed) return;

      if (transaction == null) {
        emit(
          state.copyWith(
            status: ExpenseDetailsStatus.failure,
            transaction: () => null,
            failure: () => const ValidationFailure(
              userMessage: 'This expense was deleted.',
            ),
          ),
        );
        return;
      }

      emit(
        state.copyWith(
          status: ExpenseDetailsStatus.loaded,
          transaction: () => transaction,
          category: () => category,
          failure: () => null,
        ),
      );
    } catch (error) {
      if (isClosed) return;

      emit(
        state.copyWith(
          status: ExpenseDetailsStatus.failure,
          failure: () => ErrorMapper.toFailure(error),
        ),
      );
    }
  }

  /// Deletes the expense after the screen has confirmed with the user, then
  /// notifies [DataRefreshBus] so derived totals reload (DASH-09).
  Future<bool> deleteExpense() async {
    final transaction = state.transaction;

    if (transaction == null ||
        state.status == ExpenseDetailsStatus.deleting) {
      return false;
    }

    emit(
      state.copyWith(
        status: ExpenseDetailsStatus.deleting,
        failure: () => null,
        message: () => null,
      ),
    );

    try {
      await _transactionRepository.deleteTransaction(transaction.id);

      if (isClosed) return false;

      emit(state.copyWith(status: ExpenseDetailsStatus.deleted));

      _refreshBus.notify(DataChangeType.transactionChanged);

      return true;
    } catch (error) {
      if (isClosed) return false;

      emit(
        state.copyWith(
          status: ExpenseDetailsStatus.loaded,
          failure: () => ErrorMapper.toFailure(error),
        ),
      );

      return false;
    }
  }

  /// Re-attempts the conversion for a pending expense, updating only the
  /// conversion snapshot fields (EXP-16).
  Future<bool> retryConversion() async {
    final transaction = state.transaction;

    if (transaction == null ||
        !transaction.isPending ||
        state.isRetryingConversion) {
      return false;
    }

    emit(
      state.copyWith(
        isRetryingConversion: true,
        failure: () => null,
        message: () => null,
      ),
    );

    try {
      final result = await _exchangeRateRepository.getRateForDate(
        fromCurrency: transaction.currencyCode,
        toCurrency: transaction.baseCurrencyCode,
        date: transaction.occurredOn,
      );

      if (isClosed) return false;

      if (result is! RateLookupSuccess) {
        final failure = result is RateLookupUnavailable
            ? result.failure
            : const RateUnavailableFailure();

        emit(
          state.copyWith(
            isRetryingConversion: false,
            failure: () => failure,
          ),
        );

        return false;
      }

      final rate = result.exchangeRate;

      final updated = transaction.copyWith(
        baseAmountMinor: () => MoneyUtils.convertMinorUnits(
          amountMinor: transaction.amountMinor,
          fromFractionDigits: transaction.fractionDigits,
          fxRate: rate.rate,
          toFractionDigits: transaction.baseFractionDigits,
        ),
        fxRate: () => rate.rate,
        fxRateDate: () => rate.observationDate,
        fxProvider: () => rate.provider,
        conversionStatus: ConversionStatus.converted,
        updatedAt: DateTime.now().toUtc(),
      );

      await _transactionRepository.saveTransaction(updated);

      if (isClosed) return false;

      emit(
        state.copyWith(
          status: ExpenseDetailsStatus.loaded,
          transaction: () => updated,
          isRetryingConversion: false,
          message: () => 'Conversion updated.',
        ),
      );

      _refreshBus.notify(DataChangeType.transactionChanged);

      return true;
    } catch (error) {
      if (isClosed) return false;

      emit(
        state.copyWith(
          isRetryingConversion: false,
          failure: () => ErrorMapper.toFailure(error),
        ),
      );

      return false;
    }
  }
}
