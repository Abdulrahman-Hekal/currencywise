import 'dart:math' as math;

import '../../../core/utils/date_utils.dart';
import '../../../core/utils/money_utils.dart';
import '../../../shared/models/budget_model.dart';
import '../../../shared/models/category_model.dart';
import '../../../shared/models/transaction_model.dart';

abstract final class BudgetCalculator {
  static BudgetProgressModel progressFor({
    required BudgetModel budget,
    CategoryModel? category,
    required List<TransactionModel> transactions,
  }) {
    var spent = 0;
    var pending = 0;

    for (final t in transactions) {
      if (AppDateUtils.toMonthKey(t.occurredOn) != budget.monthKey) continue;
      if (!budget.isOverall && t.categoryId != budget.categoryId) continue;

      if (t.isPending) {
        pending++;
      } else if (t.isConverted &&
          t.baseCurrencyCode.toUpperCase() ==
              budget.currencyCode.toUpperCase()) {
        spent += t.baseAmountMinor!;
      }
    }

    return BudgetProgressModel(
      budget: budget,
      category: category,
      spentMinor: spent,
      remainingMinor: math.max(0, budget.amountMinor - spent),
      overBudgetMinor: math.max(0, spent - budget.amountMinor),
      percentageUsed: MoneyUtils.calculateUsagePercentage(
        spentMinor: spent,
        budgetMinor: budget.amountMinor,
      ),
      pendingExpenseCount: pending,
    );
  }
}
