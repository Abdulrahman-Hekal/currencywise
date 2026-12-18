import 'package:currencywise/features/budgets/domain/budget_calculator.dart';
import 'package:currencywise/shared/models/budget_model.dart';
import 'package:currencywise/shared/models/transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 1);

  BudgetModel budget({String? categoryId, int amount = 10000}) => BudgetModel(
        id: 'b',
        monthKey: '2026-12',
        scopeKey: categoryId ?? BudgetModel.overallScopeKey,
        categoryId: categoryId,
        amountMinor: amount,
        currencyCode: 'EGP',
        createdAt: now,
        updatedAt: now,
      );

  TransactionModel tx({
    int? baseMinor = 2000,
    String category = 'food',
    DateTime? date,
    String baseCurrency = 'EGP',
  }) =>
      TransactionModel(
        id: 't${baseMinor}_$category',
        title: 'x',
        amountMinor: 100,
        currencyCode: 'USD',
        fractionDigits: 2,
        categoryId: category,
        occurredOn: date ?? DateTime(2026, 12, 5),
        baseCurrencyCode: baseCurrency,
        baseAmountMinor: baseMinor,
        baseFractionDigits: 2,
        conversionStatus: baseMinor == null
            ? ConversionStatus.pending
            : ConversionStatus.converted,
        createdAt: now,
        updatedAt: now,
      );

  test('overall budget sums converted expenses and computes percentage', () {
    final p = BudgetCalculator.progressFor(
      budget: budget(),
      transactions: [
        tx(baseMinor: 3000),
        tx(baseMinor: 2000, category: 'bills'),
      ],
    );
    expect(p.spentMinor, 5000);
    expect(p.remainingMinor, 5000);
    expect(p.percentageUsed, 50);
    expect(p.alertLevel, BudgetAlertLevel.normal);
  });

  test('category budget ignores other categories and other months', () {
    final p = BudgetCalculator.progressFor(
      budget: budget(categoryId: 'food'),
      transactions: [
        tx(baseMinor: 1000),
        tx(baseMinor: 4000, category: 'bills'),
        tx(baseMinor: 9000, date: DateTime(2026, 11, 20)),
      ],
    );
    expect(p.spentMinor, 1000);
  });

  test('pending expenses are not counted but are reported', () {
    final p = BudgetCalculator.progressFor(
      budget: budget(),
      transactions: [tx(baseMinor: 1000), tx(baseMinor: null)],
    );
    expect(p.spentMinor, 1000);
    expect(p.pendingExpenseCount, 1);
    expect(p.hasPendingExpenses, isTrue);
  });

  test('80 percent is near limit and above 100 percent is exceeded', () {
    final near = BudgetCalculator.progressFor(
      budget: budget(),
      transactions: [tx(baseMinor: 8000)],
    );
    expect(near.alertLevel, BudgetAlertLevel.nearLimit);

    final over = BudgetCalculator.progressFor(
      budget: budget(),
      transactions: [tx(baseMinor: 12500)],
    );
    expect(over.alertLevel, BudgetAlertLevel.exceeded);
    expect(over.overBudgetMinor, 2500);
    expect(over.remainingMinor, 0);
  });

  test('expenses converted into another base currency are not mixed in', () {
    final p = BudgetCalculator.progressFor(
      budget: budget(),
      transactions: [tx(baseMinor: 5000, baseCurrency: 'USD')],
    );
    expect(p.spentMinor, 0);
  });
}
