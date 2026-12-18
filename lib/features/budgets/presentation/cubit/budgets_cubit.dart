import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../app/sync/data_refresh_bus.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/models/budget_model.dart';
import '../../../../shared/repositories/budget_repository.dart';
import '../../../../shared/repositories/category_repository.dart';
import '../../../../shared/repositories/transaction_repository.dart';
import '../../domain/budget_calculator.dart';
import 'budgets_state.dart';

class BudgetsCubit extends Cubit<BudgetsState> {
  BudgetsCubit({
    required this.budgetRepository,
    required this.transactionRepository,
    required this.categoryRepository,
    required this.refreshBus,
    String? initialMonthKey,
  }) : super(BudgetsState(
          monthKey: initialMonthKey ?? AppDateUtils.toMonthKey(DateTime.now()),
        )) {
    _subscription = refreshBus.stream.listen((change) {
      if (change == DataChangeType.transactionChanged ||
          change == DataChangeType.budgetChanged ||
          change == DataChangeType.settingsChanged ||
          change == DataChangeType.exchangeRatesUpdated ||
          change == DataChangeType.allDataCleared) {
        unawaited(load(silent: true));
      }
    });
  }

  final BudgetRepository budgetRepository;
  final TransactionRepository transactionRepository;
  final CategoryRepository categoryRepository;
  final DataRefreshBus refreshBus;

  static const Uuid _uuid = Uuid();
  StreamSubscription<DataChangeType>? _subscription;

  Future<void> load({bool silent = false}) async {
    if (isClosed) return;
    if (!silent) {
      emit(state.copyWith(
        status: BudgetsStatus.loading,
        failure: () => null,
      ));
    }

    final key = state.monthKey;
    try {
      final budgets = await budgetRepository.getBudgetsForMonth(key);
      final transactions =
          await transactionRepository.getTransactionsForMonth(key);
      final categories = await categoryRepository.getCategories();
      final byId = {for (final c in categories) c.id: c};

      final progress = [
        for (final b in budgets)
          BudgetCalculator.progressFor(
            budget: b,
            category: b.categoryId == null ? null : byId[b.categoryId],
            transactions: transactions,
          ),
      ]..sort((a, b) {
          if (a.budget.isOverall != b.budget.isOverall) {
            return a.budget.isOverall ? -1 : 1;
          }
          return (a.category?.name ?? '').compareTo(b.category?.name ?? '');
        });

      if (isClosed || key != state.monthKey) return;

      emit(state.copyWith(
        status: BudgetsStatus.loaded,
        progress: progress,
        categories: categories,
        failure: () => null,
      ));
    } catch (error) {
      if (isClosed) return;
      emit(state.copyWith(
        status: BudgetsStatus.failure,
        failure: () => ErrorMapper.toFailure(error),
      ));
    }
  }

  Future<void> goToPreviousMonth() =>
      _setMonth(AppDateUtils.previousMonthKey(state.monthKey));

  Future<void> goToNextMonth() =>
      _setMonth(AppDateUtils.nextMonthKey(state.monthKey));

  Future<void> _setMonth(String monthKey) async {
    emit(state.copyWith(monthKey: monthKey));
    await load();
  }

  /// Creates a budget, or edits the existing one of the same month and scope.
  Future<void> saveBudget({
    required String? categoryId,
    required int amountMinor,
    required String currencyCode,
  }) async {
    final scope = categoryId ?? BudgetModel.overallScopeKey;
    final now = DateTime.now().toUtc();

    try {
      final existing = state.progress
          .map((p) => p.budget)
          .where((b) => b.scopeKey == scope)
          .firstOrNull;

      final budget = existing != null
          ? existing.copyWith(
              amountMinor: amountMinor,
              currencyCode: currencyCode,
              updatedAt: now,
            )
          : BudgetModel(
              id: _uuid.v4(),
              monthKey: state.monthKey,
              scopeKey: scope,
              categoryId: categoryId,
              amountMinor: amountMinor,
              currencyCode: currencyCode,
              createdAt: now,
              updatedAt: now,
            );

      await budgetRepository.saveBudget(budget);
      refreshBus.notify(DataChangeType.budgetChanged);
      await load(silent: true);
      _message(existing != null ? 'Budget updated' : 'Budget created');
    } catch (error) {
      _message(ErrorMapper.toFailure(error).userMessage);
    }
  }

  Future<void> deleteBudget(String id) async {
    try {
      await budgetRepository.deleteBudget(id);
      refreshBus.notify(DataChangeType.budgetChanged);
      await load(silent: true);
      _message('Budget deleted');
    } catch (error) {
      _message(ErrorMapper.toFailure(error).userMessage);
    }
  }

  void clearMessage() {
    if (!isClosed && state.actionMessage != null) {
      emit(state.copyWith(actionMessage: () => null));
    }
  }

  void _message(String text) {
    if (!isClosed) emit(state.copyWith(actionMessage: () => text));
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
