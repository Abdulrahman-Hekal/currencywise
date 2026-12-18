import 'package:equatable/equatable.dart';

import '../../core/constants/currency_metadata.dart';
import '../../core/utils/money_utils.dart';
import 'budget_model.dart';
import 'category_model.dart';
import 'transaction_model.dart';

/// One category's share of a month's converted spending (DASH-03).
///
/// [share] is computed once, in [DashboardSummaryModel.from]. No widget
/// recomputes a percentage, so every card on the dashboard speaks with the
/// same numbers.
class CategorySpendModel extends Equatable {
  const CategorySpendModel({
    required this.category,
    required this.amountMinor,
    required this.share,
  });

  final CategoryModel category;

  /// Converted total for this category, in base-currency minor units.
  final int amountMinor;

  /// Fraction of the month total, between 0 and 1.
  final double share;

  /// Rounded percentage for the legend (`42` means 42%).
  int get percent => (share * 100).round();

  @override
  List<Object?> get props => [category, amountMinor, share];
}

/// Everything the dashboard shows for one month, computed once (DASH-01..DASH-08).
///
/// The dashboard never reads the database itself: the repository hands raw
/// rows to [DashboardSummaryModel.from], and this class turns them into the
/// numbers every widget displays.
class DashboardSummaryModel extends Equatable {
  const DashboardSummaryModel({
    required this.monthKey,
    required this.baseCurrencyCode,
    required this.baseFractionDigits,
    required this.totalSpentMinor,
    required this.expenseCount,
    required this.pendingCount,
    required this.categorySpends,
    required this.recentTransactions,
    required this.categoriesById,
    this.budgetProgress,
    this.lastRateFetchTime,
  });

  /// Month being shown, as a `YYYY-MM` key.
  final String monthKey;

  /// The user's base currency, uppercased.
  final String baseCurrencyCode;

  /// Decimal digits of [baseCurrencyCode] (EGP 2, JPY 0, KWD 3).
  final int baseFractionDigits;

  /// Sum of converted expenses only. Pending expenses are excluded.
  final int totalSpentMinor;

  /// Every expense logged in the month, converted and pending alike.
  final int expenseCount;

  /// Expenses in the month that still have no exchange rate.
  final int pendingCount;

  /// Converted spending per category, largest first.
  final List<CategorySpendModel> categorySpends;

  /// Most recent expenses (DASH-04), newest first.
  final List<TransactionModel> recentTransactions;

  final Map<String, CategoryModel> categoriesById;

  /// Progress against the month's overall budget, or `null` when the month
  /// has no budget yet.
  final BudgetProgressModel? budgetProgress;

  /// When rates were last fetched successfully (DASH-08).
  final DateTime? lastRateFetchTime;

  bool get isEmpty => expenseCount == 0 && recentTransactions.isEmpty;

  /// True when the totals are incomplete because of pending conversions
  /// (DASH-07).
  bool get isIncomplete => pendingCount > 0;

  bool get hasBudget => budgetProgress != null;

  /// The largest [max] categories, already ordered by [from].
  List<CategorySpendModel> topCategories([int max = 4]) {
    if (max <= 0) return const <CategorySpendModel>[];
    return List<CategorySpendModel>.unmodifiable(categorySpends.take(max));
  }

  CategoryModel? categoryFor(String categoryId) => categoriesById[categoryId];

  /// Builds the month summary from raw rows.
  ///
  /// Expenses that are pending, or that have no converted base amount, are
  /// counted in [pendingCount] and left out of the total, the category split
  /// and the budget, because two currencies must never be added together
  /// (PRD 11.4).
  factory DashboardSummaryModel.from({
    required String monthKey,
    required String baseCurrencyCode,
    required List<TransactionModel> monthTransactions,
    required List<TransactionModel> recentTransactions,
    required List<CategoryModel> categories,
    BudgetModel? budget,
    DateTime? lastRateFetchTime,
  }) {
    final normalizedBase = baseCurrencyCode.trim().toUpperCase();
    final fractionDigits =
        CurrencyMetadataRegistry.fractionDigitsFor(normalizedBase);
    final categoriesById = <String, CategoryModel>{
      for (final category in categories) category.id: category,
    };

    var totalSpentMinor = 0;
    var pendingCount = 0;
    final totalsByCategory = <String, int>{};

    for (final transaction in monthTransactions) {
      final baseAmount = transaction.baseAmountMinor;
      if (transaction.isPending || baseAmount == null) {
        pendingCount++;
        continue;
      }

      totalSpentMinor += baseAmount;
      totalsByCategory.update(
        transaction.categoryId,
        (current) => current + baseAmount,
        ifAbsent: () => baseAmount,
      );
    }

    final categorySpends = totalsByCategory.entries
        .map(
          (entry) => CategorySpendModel(
            category: categoriesById[entry.key] ?? _unknownCategory(entry.key),
            amountMinor: entry.value,
            share: totalSpentMinor == 0 ? 0 : entry.value / totalSpentMinor,
          ),
        )
        .toList()
      ..sort((a, b) {
        final byAmount = b.amountMinor.compareTo(a.amountMinor);
        return byAmount != 0 ? byAmount : a.category.name.compareTo(b.category.name);
      });

    BudgetProgressModel? budgetProgress;
    if (budget != null) {
      final remaining = budget.amountMinor - totalSpentMinor;
      budgetProgress = BudgetProgressModel(
        budget: budget,
        category:
            budget.categoryId == null ? null : categoriesById[budget.categoryId],
        spentMinor: totalSpentMinor,
        remainingMinor: remaining > 0 ? remaining : 0,
        overBudgetMinor: remaining < 0 ? -remaining : 0,
        percentageUsed: MoneyUtils.calculateUsagePercentage(
          spentMinor: totalSpentMinor,
          budgetMinor: budget.amountMinor,
        ),
        pendingExpenseCount: pendingCount,
      );
    }

    return DashboardSummaryModel(
      monthKey: monthKey,
      baseCurrencyCode: normalizedBase,
      baseFractionDigits: fractionDigits,
      totalSpentMinor: totalSpentMinor,
      expenseCount: monthTransactions.length,
      pendingCount: pendingCount,
      categorySpends: List<CategorySpendModel>.unmodifiable(categorySpends),
      recentTransactions:
          List<TransactionModel>.unmodifiable(recentTransactions),
      categoriesById: Map<String, CategoryModel>.unmodifiable(categoriesById),
      budgetProgress: budgetProgress,
      lastRateFetchTime: lastRateFetchTime,
    );
  }

  DashboardSummaryModel copyWith({
    String? monthKey,
    String? baseCurrencyCode,
    int? baseFractionDigits,
    int? totalSpentMinor,
    int? expenseCount,
    int? pendingCount,
    List<CategorySpendModel>? categorySpends,
    List<TransactionModel>? recentTransactions,
    Map<String, CategoryModel>? categoriesById,
    BudgetProgressModel? Function()? budgetProgress,
    DateTime? Function()? lastRateFetchTime,
  }) {
    return DashboardSummaryModel(
      monthKey: monthKey ?? this.monthKey,
      baseCurrencyCode: baseCurrencyCode ?? this.baseCurrencyCode,
      baseFractionDigits: baseFractionDigits ?? this.baseFractionDigits,
      totalSpentMinor: totalSpentMinor ?? this.totalSpentMinor,
      expenseCount: expenseCount ?? this.expenseCount,
      pendingCount: pendingCount ?? this.pendingCount,
      categorySpends: categorySpends ?? this.categorySpends,
      recentTransactions: recentTransactions ?? this.recentTransactions,
      categoriesById: categoriesById ?? this.categoriesById,
      budgetProgress:
          budgetProgress != null ? budgetProgress() : this.budgetProgress,
      lastRateFetchTime: lastRateFetchTime != null
          ? lastRateFetchTime()
          : this.lastRateFetchTime,
    );
  }

  @override
  List<Object?> get props => [
        monthKey,
        baseCurrencyCode,
        baseFractionDigits,
        totalSpentMinor,
        expenseCount,
        pendingCount,
        categorySpends,
        recentTransactions,
        categoriesById,
        budgetProgress,
        lastRateFetchTime,
      ];
}

/// Stand-in category for an expense whose category row is missing, so a
/// summary never drops money from the split.
CategoryModel _unknownCategory(String id) {
  return CategoryModel(
    id: id,
    name: 'Other',
    iconKey: 'category',
    colorHex: '#64748B',
    isDefault: false,
    createdAt: DateTime.utc(2000),
  );
}
