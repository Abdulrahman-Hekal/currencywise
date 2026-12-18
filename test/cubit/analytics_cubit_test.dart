import 'package:currencywise/app/placeholders/in_memory_repositories.dart';
import 'package:currencywise/app/sync/data_refresh_bus.dart';
import 'package:currencywise/core/constants/category_constants.dart';
import 'package:currencywise/features/analytics/presentation/cubit/analytics_cubit.dart';
import 'package:currencywise/features/analytics/presentation/cubit/analytics_state.dart';
import 'package:currencywise/shared/models/transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late InMemoryTransactionRepository transactionRepository;
  late InMemoryCategoryRepository categoryRepository;
  late InMemoryPreferencesRepository preferencesRepository;
  late DataRefreshBus refreshBus;

  setUp(() async {
    transactionRepository = InMemoryTransactionRepository();
    categoryRepository = InMemoryCategoryRepository();
    preferencesRepository = InMemoryPreferencesRepository();
    await preferencesRepository.completeOnboarding(baseCurrencyCode: 'EGP');
    refreshBus = DataRefreshBus();
  });

  tearDown(() async {
    await refreshBus.dispose();
  });

  test('loads analytics, switches month, and reloads on transactionChanged',
      () async {
    await transactionRepository.saveTransaction(
      TransactionModel(
        id: 't-nov',
        title: 'Nov Lunch',
        amountMinor: 15000,
        currencyCode: 'EGP',
        fractionDigits: 2,
        categoryId: CategoryConstants.foodDrinksId,
        occurredOn: DateTime(2026, 11, 10),
        baseCurrencyCode: 'EGP',
        baseAmountMinor: 15000,
        baseFractionDigits: 2,
        fxRate: '1',
        fxRateDate: DateTime(2026, 11, 10),
        fxProvider: 'Frankfurter',
        conversionStatus: ConversionStatus.converted,
        createdAt: DateTime.utc(2026, 11, 10),
        updatedAt: DateTime.utc(2026, 11, 10),
      ),
    );

    final cubit = AnalyticsCubit(
      transactionRepository: transactionRepository,
      categoryRepository: categoryRepository,
      preferencesRepository: preferencesRepository,
      refreshBus: refreshBus,
      initialMonthKey: '2026-12',
    );
    await cubit.loadAnalytics();

    expect(cubit.state.status, AnalyticsStatus.loaded);
    expect(cubit.state.summary?.totalBaseMinor, 0);
    expect(cubit.state.summary?.previousMonthBaseMinor, 15000);

    await transactionRepository.saveTransaction(
      TransactionModel(
        id: 't-dec',
        title: 'Dec Taxi',
        amountMinor: 8000,
        currencyCode: 'EGP',
        fractionDigits: 2,
        categoryId: CategoryConstants.transportationId,
        occurredOn: DateTime(2026, 12, 18),
        baseCurrencyCode: 'EGP',
        baseAmountMinor: 8000,
        baseFractionDigits: 2,
        fxRate: '1',
        fxRateDate: DateTime(2026, 12, 18),
        fxProvider: 'Frankfurter',
        conversionStatus: ConversionStatus.converted,
        createdAt: DateTime.utc(2026, 12, 18),
        updatedAt: DateTime.utc(2026, 12, 18),
      ),
    );
    refreshBus.notify(DataChangeType.transactionChanged);
    await pumpEventQueue();

    expect(cubit.state.summary?.totalBaseMinor, 8000);
    expect(
      cubit.state.summary?.highestCategory?.category.id,
      CategoryConstants.transportationId,
    );

    await cubit.goToPreviousMonth();
    expect(cubit.state.monthKey, '2026-11');
    expect(cubit.state.summary?.totalBaseMinor, 15000);

    await cubit.close();
  });
}
