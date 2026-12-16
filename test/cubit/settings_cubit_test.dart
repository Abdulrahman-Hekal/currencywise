import 'package:bloc_test/bloc_test.dart';
import 'package:currencywise/app/placeholders/in_memory_repositories.dart';
import 'package:currencywise/app/sync/data_refresh_bus.dart';
import 'package:currencywise/core/errors/app_failure.dart';
import 'package:currencywise/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:currencywise/features/settings/presentation/cubit/settings_state.dart';
import 'package:currencywise/shared/models/app_settings_model.dart';
import 'package:currencywise/shared/models/transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late InMemoryPreferencesRepository preferencesRepository;
  late InMemoryTransactionRepository transactionRepository;
  late InMemoryCategoryRepository categoryRepository;
  late InMemoryBudgetRepository budgetRepository;
  late StubExchangeRateRepository exchangeRateRepository;
  late StubCsvExportService csvExportService;
  late DataRefreshBus refreshBus;

  setUp(() {
    preferencesRepository = InMemoryPreferencesRepository();
    transactionRepository = InMemoryTransactionRepository();
    categoryRepository = InMemoryCategoryRepository();
    budgetRepository = InMemoryBudgetRepository();
    exchangeRateRepository = StubExchangeRateRepository();
    csvExportService = StubCsvExportService();
    refreshBus = DataRefreshBus();
  });

  tearDown(() async {
    await refreshBus.dispose();
  });

  SettingsCubit buildCubit() {
    return SettingsCubit(
      preferencesRepository: preferencesRepository,
      transactionRepository: transactionRepository,
      categoryRepository: categoryRepository,
      budgetRepository: budgetRepository,
      exchangeRateRepository: exchangeRateRepository,
      csvExportService: csvExportService,
      refreshBus: refreshBus,
    );
  }

  group('SettingsCubit', () {
    blocTest<SettingsCubit, SettingsState>(
      'changes theme preference and updates state',
      build: buildCubit,
      act: (cubit) async {
        await cubit.loadSettings();
        await cubit.changeTheme(AppThemePreference.dark);
      },
      expect: () => [
        const SettingsState(status: SettingsStatus.loading),
        const SettingsState(
          status: SettingsStatus.loaded,
          settings: AppSettingsModel.defaults(),
          transactionCount: 0,
        ),
        SettingsState(
          status: SettingsStatus.loaded,
          settings: const AppSettingsModel.defaults().copyWith(
            themePreference: AppThemePreference.dark,
          ),
          transactionCount: 0,
        ),
      ],
    );

    test('blocks base currency change when transactions exist (SET-05)',
        () async {
      await transactionRepository.saveTransaction(
        TransactionModel(
          id: 'tx-1',
          title: 'Lunch',
          amountMinor: 12000,
          currencyCode: 'EGP',
          fractionDigits: 2,
          categoryId: 'food_drinks',
          occurredOn: DateTime(2026, 12, 10),
          baseCurrencyCode: 'EGP',
          baseAmountMinor: 12000,
          baseFractionDigits: 2,
          fxRate: '1',
          fxRateDate: DateTime(2026, 12, 10),
          fxProvider: 'Frankfurter',
          conversionStatus: ConversionStatus.converted,
          createdAt: DateTime.utc(2026, 12, 10),
          updatedAt: DateTime.utc(2026, 12, 10),
        ),
      );

      final cubit = buildCubit();
      await cubit.loadSettings();
      await cubit.changeBaseCurrency('USD');

      expect(cubit.state.status, SettingsStatus.failure);
      expect(cubit.state.failure, isA<ValidationFailure>());
      expect(cubit.state.settings.baseCurrencyCode, 'EGP');
      await cubit.close();
    });
  });
}
