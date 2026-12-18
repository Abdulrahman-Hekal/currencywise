import 'package:currencywise/app/placeholders/in_memory_repositories.dart';
import 'package:currencywise/app/sync/data_refresh_bus.dart';
import 'package:currencywise/core/constants/category_constants.dart';
import 'package:currencywise/features/budgets/presentation/cubit/budgets_cubit.dart';
import 'package:currencywise/features/budgets/presentation/cubit/budgets_state.dart';
import 'package:currencywise/shared/models/transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late InMemoryBudgetRepository budgetRepository;
  late InMemoryTransactionRepository transactionRepository;
  late InMemoryCategoryRepository categoryRepository;
  late DataRefreshBus refreshBus;

  setUp(() async {
    budgetRepository = InMemoryBudgetRepository();
    transactionRepository = InMemoryTransactionRepository();
    categoryRepository = InMemoryCategoryRepository();
    refreshBus = DataRefreshBus();
  });

  tearDown(() async {
    await refreshBus.dispose();
  });

  test('creates, updates, deletes budgets and reacts to transaction changes',
      () async {
    final events = <DataChangeType>[];
    final sub = refreshBus.stream.listen(events.add);
    addTearDown(sub.cancel);

    final cubit = BudgetsCubit(
      budgetRepository: budgetRepository,
      transactionRepository: transactionRepository,
      categoryRepository: categoryRepository,
      refreshBus: refreshBus,
      initialMonthKey: '2026-12',
    );
    await cubit.load();
    expect(cubit.state.status, BudgetsStatus.loaded);
    expect(cubit.state.progress, isEmpty);

    await cubit.saveBudget(
      categoryId: null,
      amountMinor: 100000,
      currencyCode: 'EGP',
    );
    await pumpEventQueue();

    expect(cubit.state.progress.length, 1);
    expect(cubit.state.progress.first.budget.isOverall, isTrue);
    expect(events, contains(DataChangeType.budgetChanged));

    // Add an expense and notify bus; budget spent must reload automatically.
    await transactionRepository.saveTransaction(
      TransactionModel(
        id: 'tx-b1',
        title: 'Dinner',
        amountMinor: 25000,
        currencyCode: 'EGP',
        fractionDigits: 2,
        categoryId: CategoryConstants.foodDrinksId,
        occurredOn: DateTime(2026, 12, 18),
        baseCurrencyCode: 'EGP',
        baseAmountMinor: 25000,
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

    expect(cubit.state.progress.first.spentMinor, 25000);
    expect(cubit.state.progress.first.remainingMinor, 75000);

    await cubit.deleteBudget(cubit.state.progress.first.budget.id);
    await pumpEventQueue();
    expect(cubit.state.progress, isEmpty);

    await cubit.close();
  });
}
