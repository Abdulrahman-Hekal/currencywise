import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/errors/app_failure.dart';
import '../../shared/repositories/preferences_repository.dart';
import '../sync/data_refresh_bus.dart';
import 'app_startup_state.dart';

/// Determines whether the application launches into Onboarding or the
/// main 4-tab shell (PRD Section 6.1 & 8.4).
class AppStartupCubit extends Cubit<AppStartupState> {
  AppStartupCubit({
    required this._preferencesRepository,
    required this._refreshBus,
  }) : super(const AppStartupInitial()) {
    _refreshSubscription = _refreshBus.stream.listen((change) {
      if (change == DataChangeType.allDataCleared) {
        emit(const AppStartupOnboardingRequired());
      }
    });
  }

  final PreferencesRepository _preferencesRepository;
  final DataRefreshBus _refreshBus;
  StreamSubscription<DataChangeType>? _refreshSubscription;

  Future<void> initialize() async {
    emit(const AppStartupLoading());
    try {
      final completed = await _preferencesRepository.isOnboardingCompleted();
      if (!completed) {
        emit(const AppStartupOnboardingRequired());
        return;
      }
      final baseCurrency = await _preferencesRepository.getBaseCurrencyCode();
      emit(AppStartupReady(baseCurrencyCode: baseCurrency));
    } catch (error) {
      emit(AppStartupFailure(failure: ErrorMapper.toFailure(error)));
    }
  }

  Future<void> completeOnboarding({required String baseCurrencyCode}) async {
    final normalized = baseCurrencyCode.trim().toUpperCase();
    emit(const AppStartupLoading());
    try {
      await _preferencesRepository.completeOnboarding(
        baseCurrencyCode: normalized,
      );
      _refreshBus.notify(DataChangeType.settingsChanged);
      emit(AppStartupReady(baseCurrencyCode: normalized));
    } catch (error) {
      emit(AppStartupFailure(failure: ErrorMapper.toFailure(error)));
    }
  }

  @override
  Future<void> close() async {
    await _refreshSubscription?.cancel();
    return super.close();
  }
}
