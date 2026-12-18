import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/sync/data_refresh_bus.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/repositories/category_repository.dart';
import '../../../../shared/repositories/preferences_repository.dart';
import '../../../../shared/repositories/transaction_repository.dart';
import '../../domain/analytics_calculator.dart';
import 'analytics_state.dart';

/// Loads category breakdown and 6-month trend analytics for a selected month
/// and keeps them synchronized with [DataRefreshBus] (PRD Section 5.6 & 8.4).
class AnalyticsCubit extends Cubit<AnalyticsState> {
  AnalyticsCubit({
    required this._transactionRepository,
    required this._categoryRepository,
    required this._preferencesRepository,
    required this._refreshBus,
    String? initialMonthKey,
    DateTime Function()? clock,
  }) : super(
         AnalyticsState(
           monthKey:
               initialMonthKey ??
               AppDateUtils.toMonthKey((clock ?? DateTime.now)()),
         ),
       ) {
    _subscription = _refreshBus.stream.listen((change) {
      if (change == DataChangeType.transactionChanged ||
          change == DataChangeType.settingsChanged ||
          change == DataChangeType.allDataCleared) {
        unawaited(loadAnalytics(silent: true));
      }
    });
  }

  final TransactionRepository _transactionRepository;
  final CategoryRepository _categoryRepository;
  final PreferencesRepository _preferencesRepository;
  final DataRefreshBus _refreshBus;

  StreamSubscription<DataChangeType>? _subscription;

  Future<void> loadAnalytics({bool silent = false}) async {
    if (isClosed) return;
    if (!silent) {
      emit(
        state.copyWith(
          status: AnalyticsStatus.loading,
          failure: () => null,
        ),
      );
    }

    final targetMonthKey = state.monthKey;
    try {
      final storedCurrency =
          await _preferencesRepository.getBaseCurrencyCode();
      final baseCurrencyCode = storedCurrency.trim().isEmpty
          ? AppConstants.defaultBaseCurrencyCode
          : storedCurrency.trim().toUpperCase();

      final transactions = await _transactionRepository.getTransactions();
      final categories = await _categoryRepository.getCategories();

      if (isClosed || targetMonthKey != state.monthKey) return;

      final summary = AnalyticsCalculator.summarize(
        monthKey: targetMonthKey,
        baseCurrencyCode: baseCurrencyCode,
        allTransactions: transactions,
        categories: categories,
      );

      emit(
        state.copyWith(
          status: AnalyticsStatus.loaded,
          baseCurrencyCode: baseCurrencyCode,
          summary: () => summary,
          failure: () => null,
        ),
      );
    } catch (error) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: AnalyticsStatus.failure,
          failure: () => ErrorMapper.toFailure(error),
        ),
      );
    }
  }

  Future<void> changePeriod(String monthKey) async {
    if (isClosed || monthKey == state.monthKey) return;
    emit(state.copyWith(monthKey: monthKey));
    await loadAnalytics();
  }

  Future<void> goToPreviousMonth() =>
      changePeriod(AppDateUtils.previousMonthKey(state.monthKey));

  Future<void> goToNextMonth() =>
      changePeriod(AppDateUtils.nextMonthKey(state.monthKey));

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
