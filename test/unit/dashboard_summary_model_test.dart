import 'package:currencywise/core/constants/category_constants.dart';
import 'package:currencywise/shared/models/budget_model.dart';
import 'package:currencywise/shared/models/category_model.dart';
import 'package:currencywise/shared/models/dashboard_summary_model.dart';
import 'package:currencywise/shared/models/transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final categories = <CategoryModel>[
    _category(CategoryConstants.foodDrinksId, 'Food & Drinks', '#EA580C'),
    _category(CategoryConstants.shoppingId, 'Shopping', '#9333EA'),
    _category(CategoryConstants.transportationId, 'Transportation', '#2563EB'),
    _category(CategoryConstants.educationId, 'Education', '#7C3AED'),
  ];

  group('DashboardSummaryModel.from', () {
    test('adds converted expenses and keeps pending ones out of the total', () {
      final summary = DashboardSummaryModel.from(
        monthKey: '2026-12',
        baseCurrencyCode: 'egp',
        categories: categories,
        monthTransactions: [
          _expense(
            id: '1',
            title: 'Groceries',
            amountMinor: 84500,
            categoryId: CategoryConstants.foodDrinksId,
          ),
          _expense(
            id: '2',
            title: 'Winter jacket',
            amountMinor: 129900,
            categoryId: CategoryConstants.shoppingId,
          ),
          _expense(
            id: '3',
            title: 'Metro and taxi',
            amountMinor: 32000,
            categoryId: CategoryConstants.transportationId,
          ),
          _pendingExpense(
            id: '4',
            title: 'Online course (USD)',
            amountMinor: 1500,
            categoryId: CategoryConstants.educationId,
          ),
        ],
        recentTransactions: const <TransactionModel>[],
      );

      expect(summary.baseCurrencyCode, 'EGP');
      expect(summary.baseFractionDigits, 2);
      expect(summary.totalSpentMinor, 246400);
      expect(summary.expenseCount, 4);
      expect(summary.pendingCount, 1);
      expect(summary.isIncomplete, isTrue);
      expect(
        summary.categorySpends.map((spend) => spend.category.id),
        [
          CategoryConstants.shoppingId,
          CategoryConstants.foodDrinksId,
          CategoryConstants.transportationId,
        ],
        reason: 'categories are ordered by amount, largest first',
      );
      expect(summary.categoryFor(CategoryConstants.educationId), isNotNull);
    });

    test('computes each category share once, and percents from it', () {
      final summary = DashboardSummaryModel.from(
        monthKey: '2026-12',
        baseCurrencyCode: 'EGP',
        categories: categories,
        monthTransactions: [
          _expense(
            id: '1',
            title: 'Groceries',
            amountMinor: 7500,
            categoryId: CategoryConstants.foodDrinksId,
          ),
          _expense(
            id: '2',
            title: 'Winter jacket',
            amountMinor: 2500,
            categoryId: CategoryConstants.shoppingId,
          ),
        ],
        recentTransactions: const <TransactionModel>[],
      );

      final food = summary.categorySpends.firstWhere(
        (spend) => spend.category.id == CategoryConstants.foodDrinksId,
      );
      final shopping = summary.categorySpends.firstWhere(
        (spend) => spend.category.id == CategoryConstants.shoppingId,
      );

      expect(food.share, closeTo(0.75, 1e-9));
      expect(food.percent, 75);
      expect(shopping.share, closeTo(0.25, 1e-9));
      expect(shopping.percent, 25);
    });

    test('builds budget progress against the month total', () {
      final budget = _budget(amountMinor: 500000);

      final summary = DashboardSummaryModel.from(
        monthKey: '2026-12',
        baseCurrencyCode: 'EGP',
        categories: categories,
        budget: budget,
        monthTransactions: [
          _expense(
            id: '1',
            title: 'Groceries',
            amountMinor: 310000,
            categoryId: CategoryConstants.foodDrinksId,
          ),
          _pendingExpense(
            id: '2',
            title: 'Online course (USD)',
            amountMinor: 1500,
            categoryId: CategoryConstants.educationId,
          ),
        ],
        recentTransactions: const <TransactionModel>[],
      );

      final progress = summary.budgetProgress;
      expect(summary.hasBudget, isTrue);
      expect(progress, isNotNull);
      expect(progress!.spentMinor, 310000);
      expect(progress.remainingMinor, 190000);
      expect(progress.overBudgetMinor, 0);
      expect(progress.percentageUsed, closeTo(62.0, 0.001));
      expect(progress.alertLevel, BudgetAlertLevel.normal);
      expect(progress.pendingExpenseCount, 1);
      expect(progress.hasPendingExpenses, isTrue);
    });

    test('reports an over-budget month without a negative remaining amount', () {
      final summary = DashboardSummaryModel.from(
        monthKey: '2026-12',
        baseCurrencyCode: 'EGP',
        categories: categories,
        budget: _budget(amountMinor: 100000),
        monthTransactions: [
          _expense(
            id: '1',
            title: 'Groceries',
            amountMinor: 150000,
            categoryId: CategoryConstants.foodDrinksId,
          ),
        ],
        recentTransactions: const <TransactionModel>[],
      );

      final progress = summary.budgetProgress!;
      expect(progress.remainingMinor, 0);
      expect(progress.overBudgetMinor, 50000);
      expect(progress.isExceeded, isTrue);
      expect(progress.alertLevel, BudgetAlertLevel.exceeded);
    });

    test('an empty month is empty, with no categories and no budget', () {
      final summary = DashboardSummaryModel.from(
        monthKey: '2026-12',
        baseCurrencyCode: 'EGP',
        categories: categories,
        monthTransactions: const <TransactionModel>[],
        recentTransactions: const <TransactionModel>[],
      );

      expect(summary.isEmpty, isTrue);
      expect(summary.totalSpentMinor, 0);
      expect(summary.expenseCount, 0);
      expect(summary.pendingCount, 0);
      expect(summary.isIncomplete, isFalse);
      expect(summary.categorySpends, isEmpty);
      expect(summary.budgetProgress, isNull);
      expect(summary.hasBudget, isFalse);
    });

    test('keeps money visible when its category row is missing', () {
      final summary = DashboardSummaryModel.from(
        monthKey: '2026-12',
        baseCurrencyCode: 'EGP',
        categories: const <CategoryModel>[],
        monthTransactions: [
          _expense(
            id: '1',
            title: 'Mystery',
            amountMinor: 12000,
            categoryId: 'deleted_category',
          ),
        ],
        recentTransactions: const <TransactionModel>[],
      );

      expect(summary.totalSpentMinor, 12000);
      expect(summary.categorySpends.single.category.name, 'Other');
      expect(summary.categorySpends.single.percent, 100);
    });

    test('topCategories limits the legend and never mutates the full list', () {
      final summary = DashboardSummaryModel.from(
        monthKey: '2026-12',
        baseCurrencyCode: 'EGP',
        categories: [
          ...categories,
          _category(CategoryConstants.healthId, 'Health', '#DC2626'),
          _category(CategoryConstants.billsUtilitiesId, 'Bills', '#0D9488'),
        ],
        monthTransactions: [
          _expense(
            id: '1',
            title: 'A',
            amountMinor: 5000,
            categoryId: CategoryConstants.foodDrinksId,
          ),
          _expense(
            id: '2',
            title: 'B',
            amountMinor: 4000,
            categoryId: CategoryConstants.shoppingId,
          ),
          _expense(
            id: '3',
            title: 'C',
            amountMinor: 3000,
            categoryId: CategoryConstants.transportationId,
          ),
          _expense(
            id: '4',
            title: 'D',
            amountMinor: 2000,
            categoryId: CategoryConstants.healthId,
          ),
          _expense(
            id: '5',
            title: 'E',
            amountMinor: 1000,
            categoryId: CategoryConstants.billsUtilitiesId,
          ),
        ],
        recentTransactions: const <TransactionModel>[],
      );

      expect(summary.categorySpends, hasLength(5));
      expect(summary.topCategories(4), hasLength(4));
      expect(summary.topCategories(4).first.category.id,
          CategoryConstants.foodDrinksId);
      expect(summary.topCategories(0), isEmpty);
    });
  });

}

CategoryModel _category(String id, String name, String colorHex) {
  return CategoryModel(
    id: id,
    name: name,
    iconKey: 'category',
    colorHex: colorHex,
    isDefault: true,
    createdAt: DateTime.utc(2026, 1, 1),
  );
}

TransactionModel _expense({
  required String id,
  required String title,
  required int amountMinor,
  required String categoryId,
}) {
  final occurredOn = DateTime(2026, 12, 10);
  return TransactionModel(
    id: id,
    title: title,
    amountMinor: amountMinor,
    currencyCode: 'EGP',
    fractionDigits: 2,
    categoryId: categoryId,
    occurredOn: occurredOn,
    baseCurrencyCode: 'EGP',
    baseAmountMinor: amountMinor,
    baseFractionDigits: 2,
    fxRate: '1',
    fxRateDate: occurredOn,
    fxProvider: 'Frankfurter',
    conversionStatus: ConversionStatus.converted,
    createdAt: DateTime.utc(2026, 12, 10),
    updatedAt: DateTime.utc(2026, 12, 10),
  );
}

TransactionModel _pendingExpense({
  required String id,
  required String title,
  required int amountMinor,
  required String categoryId,
}) {
  return TransactionModel(
    id: id,
    title: title,
    amountMinor: amountMinor,
    currencyCode: 'USD',
    fractionDigits: 2,
    categoryId: categoryId,
    occurredOn: DateTime(2026, 12, 11),
    baseCurrencyCode: 'EGP',
    baseFractionDigits: 2,
    conversionStatus: ConversionStatus.pending,
    createdAt: DateTime.utc(2026, 12, 11),
    updatedAt: DateTime.utc(2026, 12, 11),
  );
}

BudgetModel _budget({required int amountMinor}) {
  return BudgetModel(
    id: 'budget-1',
    monthKey: '2026-12',
    scopeKey: BudgetModel.overallScopeKey,
    amountMinor: amountMinor,
    currencyCode: 'EGP',
    createdAt: DateTime.utc(2026, 12, 1),
    updatedAt: DateTime.utc(2026, 12, 1),
  );
}
