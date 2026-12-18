import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/sync/data_refresh_bus.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/repositories/dashboard_repository.dart';
import '../../../../shared/repositories/preferences_repository.dart';
import 'dashboard_state.dart';

/// The brain of the Home tab: loads the month summary, keeps the last good
/// data when a refresh fails, and reloads itself when another screen changes
/// something the dashboard shows (DASH-09).
class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit({
    required this._repository,
    required this._preferencesRepository,
    required this._refreshBus,
    DateTime Function()? clock,
  })  : _clock = clock ?? DateTime.now,
        super(
          DashboardState(
            monthKey: AppDateUtils.toMonthKey((clock ?? DateTime.now)()),
          ),
        ) {
    _refreshSubscription = _refreshBus.stream.listen((change) {
      if (_watchedChanges.contains(change)) {
        unawaited(loadDashboard(showLoading: false));
      }
    });
  }

  final DashboardRepository _repository;
  final PreferencesRepository _preferencesRepository;
  final DataRefreshBus _refreshBus;
  final DateTime Function() _clock;

  StreamSubscription<DataChangeType>? _refreshSubscription;

  /// Changes that can move a number on the dashboard.
  static const Set<DataChangeType> _watchedChanges = {
    DataChangeType.transactionChanged,
    DataChangeType.budgetChanged,
    DataChangeType.settingsChanged,
    DataChangeType.exchangeRatesUpdated,
    DataChangeType.allDataCleared,
  };

  /// Loads the current month.
  ///
  /// With [showLoading] true and no data yet, the screen shows a loader. When
  /// data is already on screen, the reload is silent and only sets
  /// [DashboardState.isRefreshing], so the cards never flash empty.
  Future<void> loadDashboard({bool showLoading = true}) async {
    if (isClosed) return;

    final hasData = state.summary != null;

    emit(
      state.copyWith(
        monthKey: AppDateUtils.toMonthKey(_clock()),
        status: showLoading && !hasData
            ? DashboardStatus.loading
            : (hasData ? DashboardStatus.ready : state.status),
        isRefreshing: hasData,
        clearFailure: true,
      ),
    );

    try {
      final storedCurrency = await _preferencesRepository.getBaseCurrencyCode();
      final baseCurrencyCode = storedCurrency.trim().isEmpty
          ? AppConstants.defaultBaseCurrencyCode
          : storedCurrency.trim().toUpperCase();

      final summary = await _repository.loadDashboard(
        monthKey: state.monthKey,
        baseCurrencyCode: baseCurrencyCode,
      );

      if (isClosed) return;

      emit(
        state.copyWith(
          status: DashboardStatus.ready,
          summary: summary,
          baseCurrencyCode: baseCurrencyCode,
          isRefreshing: false,
          clearFailure: true,
        ),
      );
    } catch (error) {
      if (isClosed) return;

      emit(
        state.copyWith(
          status: DashboardStatus.failure,
          failure: () => ErrorMapper.toFailure(error),
          isRefreshing: false,
        ),
      );
    }
  }

  /// Pull-to-refresh: reload without showing the full-page loader.
  Future<void> refresh() => loadDashboard(showLoading: false);

  @override
  Future<void> close() async {
    await _refreshSubscription?.cancel();
    return super.close();
  }
}
