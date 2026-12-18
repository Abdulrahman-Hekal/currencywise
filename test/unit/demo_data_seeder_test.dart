import 'package:currencywise/app/demo/demo_data_seeder.dart';
import 'package:currencywise/app/placeholders/in_memory_repositories.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('DemoDataSeeder populates multi-month transactions, budgets, and rates idempotently',
      () async {
    final txRepo = InMemoryTransactionRepository();
    final budgetRepo = InMemoryBudgetRepository();
    final prefsRepo = InMemoryPreferencesRepository();
    final rateCache = InMemoryExchangeRateCacheDataSource();

    await DemoDataSeeder.seedIfEmpty(
      transactionRepository: txRepo,
      budgetRepository: budgetRepo,
      preferencesRepository: prefsRepo,
      rateCacheDataSource: rateCache,
      anchorDate: DateTime(2026, 12, 18),
    );

    expect(await txRepo.getTransactionCount(), 12);
    expect((await txRepo.getPendingTransactions()).length, 1);
    expect((await budgetRepo.getBudgetsForMonth('2026-12')).length, 4);
    expect(
      await rateCache.getLatestCachedRate(baseCode: 'USD', quoteCode: 'EGP'),
      isNotNull,
    );
    expect(await prefsRepo.isOnboardingCompleted(), isTrue);
    expect(await prefsRepo.getBaseCurrencyCode(), 'EGP');

    // Second run must not duplicate records.
    await DemoDataSeeder.seedIfEmpty(
      transactionRepository: txRepo,
      budgetRepository: budgetRepo,
      preferencesRepository: prefsRepo,
      rateCacheDataSource: rateCache,
      anchorDate: DateTime(2026, 12, 18),
    );
    expect(await txRepo.getTransactionCount(), 12);
  });
}
