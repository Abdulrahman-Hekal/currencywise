import 'package:equatable/equatable.dart';

import 'category_model.dart';

/// Aggregated converted spending for a single category in a reporting period.
class CategorySpendingSummary extends Equatable {
  const CategorySpendingSummary({
    required this.category,
    required this.totalBaseMinor,
    required this.transactionCount,
    required this.percentageOfTotal,
  });

  final CategoryModel category;
  final int totalBaseMinor;
  final int transactionCount;
  final double percentageOfTotal;

  @override
  List<Object?> get props => [
        category,
        totalBaseMinor,
        transactionCount,
        percentageOfTotal,
      ];
}

/// Aggregated converted spending for one calendar month (`YYYY-MM`).
class MonthlySpendingPoint extends Equatable {
  const MonthlySpendingPoint({
    required this.monthKey,
    required this.totalBaseMinor,
    required this.pendingCount,
  });

  final String monthKey;
  final int totalBaseMinor;
  final int pendingCount;

  @override
  List<Object?> get props => [monthKey, totalBaseMinor, pendingCount];
}

/// Complete analytics payload for a selected month (PRD Section 5.6).
class AnalyticsSummary extends Equatable {
  const AnalyticsSummary({
    required this.monthKey,
    required this.baseCurrencyCode,
    required this.totalBaseMinor,
    required this.previousMonthBaseMinor,
    required this.pendingCount,
    required this.categoryBreakdown,
    required this.monthlyTrend,
    this.highestCategory,
  });

  final String monthKey;
  final String baseCurrencyCode;
  final int totalBaseMinor;
  final int previousMonthBaseMinor;
  final int pendingCount;
  final List<CategorySpendingSummary> categoryBreakdown;
  final List<MonthlySpendingPoint> monthlyTrend;
  final CategorySpendingSummary? highestCategory;

  int get monthOverMonthDeltaMinor => totalBaseMinor - previousMonthBaseMinor;

  double? get monthOverMonthChangePercent {
    if (previousMonthBaseMinor <= 0) return null;
    return ((totalBaseMinor - previousMonthBaseMinor) /
            previousMonthBaseMinor) *
        100.0;
  }

  bool get hasPendingExpenses => pendingCount > 0;

  @override
  List<Object?> get props => [
        monthKey,
        baseCurrencyCode,
        totalBaseMinor,
        previousMonthBaseMinor,
        pendingCount,
        categoryBreakdown,
        monthlyTrend,
        highestCategory,
      ];
}
