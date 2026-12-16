import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/sync/data_refresh_bus.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../shared/models/app_settings_model.dart';
import '../../../../shared/repositories/budget_repository.dart';
import '../../../../shared/repositories/category_repository.dart';
import '../../../../shared/repositories/csv_export_service.dart';
import '../../../../shared/repositories/exchange_rate_repository.dart';
import '../../../../shared/repositories/preferences_repository.dart';
import '../../../../shared/repositories/transaction_repository.dart';
import 'settings_state.dart';

/// Manages application preferences (theme, base currency rule SET-05,
/// CSV export SET-04, and full local data reset SET-03).
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit({
    required this._preferencesRepository,
    required this._transactionRepository,
    required this._categoryRepository,
    required this._budgetRepository,
    required this._exchangeRateRepository,
    required this._csvExportService,
    required this._refreshBus,
  }) : super(const SettingsState()) {
    _refreshSubscription = _refreshBus.stream.listen((change) {
      if (change == DataChangeType.transactionChanged ||
          change == DataChangeType.allDataCleared) {
        unawaited(loadSettings());
      }
    });
  }

  final PreferencesRepository _preferencesRepository;
  final TransactionRepository _transactionRepository;
  final CategoryRepository _categoryRepository;
  final BudgetRepository _budgetRepository;
  final ExchangeRateRepository _exchangeRateRepository;
  final CsvExportService _csvExportService;
  final DataRefreshBus _refreshBus;
  StreamSubscription<DataChangeType>? _refreshSubscription;

  Future<void> loadSettings() async {
    emit(state.copyWith(
      status: SettingsStatus.loading,
      failure: () => null,
      infoMessage: () => null,
    ));
    try {
      final settings = await _preferencesRepository.loadSettings();
      final count = await _transactionRepository.getTransactionCount();
      emit(state.copyWith(
        status: SettingsStatus.loaded,
        settings: settings,
        transactionCount: count,
      ));
    } catch (error) {
      emit(state.copyWith(
        status: SettingsStatus.failure,
        failure: () => ErrorMapper.toFailure(error),
      ));
    }
  }

  Future<void> changeTheme(AppThemePreference preference) async {
    try {
      await _preferencesRepository.setThemePreference(preference);
      emit(state.copyWith(
        status: SettingsStatus.loaded,
        settings: state.settings.copyWith(themePreference: preference),
        failure: () => null,
        infoMessage: () => null,
      ));
    } catch (error) {
      emit(state.copyWith(
        status: SettingsStatus.failure,
        failure: () => ErrorMapper.toFailure(error),
      ));
    }
  }

  /// Changes the base currency only when no transactions exist (PRD SET-05).
  Future<void> changeBaseCurrency(String currencyCode) async {
    final normalized = currencyCode.trim().toUpperCase();
    try {
      final count = await _transactionRepository.getTransactionCount();
      if (count > 0) {
        emit(state.copyWith(
          status: SettingsStatus.failure,
          transactionCount: count,
          failure: () => const ValidationFailure(
            userMessage:
                'Base currency cannot be changed while expenses exist. '
                'Export your expenses and clear local data first.',
          ),
        ));
        return;
      }
      await _preferencesRepository.setBaseCurrencyCode(normalized);
      emit(state.copyWith(
        status: SettingsStatus.loaded,
        settings: state.settings.copyWith(baseCurrencyCode: normalized),
        transactionCount: 0,
        failure: () => null,
        infoMessage: () => 'Base currency updated to $normalized.',
      ));
      _refreshBus.notify(DataChangeType.settingsChanged);
    } catch (error) {
      emit(state.copyWith(
        status: SettingsStatus.failure,
        failure: () => ErrorMapper.toFailure(error),
      ));
    }
  }

  Future<void> exportExpensesToCsv() async {
    emit(state.copyWith(
      status: SettingsStatus.actionInProgress,
      failure: () => null,
      infoMessage: () => null,
    ));
    try {
      final transactions = await _transactionRepository.getTransactions();
      final categories = await _categoryRepository.getCategories();
      final categoriesById = {for (final c in categories) c.id: c};
      final path = await _csvExportService.exportTransactionsToCsvFile(
        transactions: transactions,
        categoriesById: categoriesById,
      );
      await _csvExportService.shareCsvFile(path);
      emit(state.copyWith(
        status: SettingsStatus.exportSuccess,
        lastExportedFilePath: () => path,
        infoMessage: () => 'Expenses exported successfully.',
      ));
    } catch (error) {
      emit(state.copyWith(
        status: SettingsStatus.failure,
        failure: () => ErrorMapper.toFailure(error),
      ));
    }
  }

  Future<void> clearAllData() async {
    emit(state.copyWith(
      status: SettingsStatus.actionInProgress,
      failure: () => null,
      infoMessage: () => null,
    ));
    try {
      await _transactionRepository.clearAllTransactions();
      await _budgetRepository.clearAllBudgets();
      await _exchangeRateRepository.clearCache();
      await _preferencesRepository.clearAllPreferences();
      emit(state.copyWith(
        status: SettingsStatus.dataCleared,
        settings: const AppSettingsModel.defaults(),
        transactionCount: 0,
        infoMessage: () => 'All local data has been cleared.',
      ));
      _refreshBus.notify(DataChangeType.allDataCleared);
    } catch (error) {
      emit(state.copyWith(
        status: SettingsStatus.failure,
        failure: () => ErrorMapper.toFailure(error),
      ));
    }
  }

  @override
  Future<void> close() async {
    await _refreshSubscription?.cancel();
    return super.close();
  }
}
