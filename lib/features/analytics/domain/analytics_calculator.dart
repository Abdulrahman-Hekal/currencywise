import '../../../core/utils/date_utils.dart';
import '../../../shared/models/analytics_models.dart';
import '../../../shared/models/category_model.dart';
import '../../../shared/models/transaction_model.dart';

/// Pure aggregation helpers for spending analytics (PRD Section 5.6 & 11.5).
abstract final class AnalyticsCalculator {
  /// Builds an [AnalyticsSummary] for [monthKey] using only converted
  /// transactions matching [baseCurrencyCode] (`ANA-07`, `ANA-08`).
  static AnalyticsSummary summarize({
    required String monthKey,
    required String baseCurrencyCode,
    required List<TransactionModel> allTransactions,
    required List<CategoryModel> categories,
    int trendMonthCount = 6,
  }) {
    final normalizedBase = baseCurrencyCode.trim().toUpperCase();
    final previousKey = AppDateUtils.previousMonthKey(monthKey);
    final selectedMonthDate = AppDateUtils.parseMonthKey(monthKey);
    final trendKeys = AppDateUtils.lastNMonthKeys(
      selectedMonthDate,
      trendMonthCount,
    );

    final categoriesById = {for (final c in categories) c.id: c};
    final fallbackCategory = CategoryModel(
      id: 'other',
      name: 'Other',
      iconKey: 'category',
      colorHex: '#64748B',
      isDefault: true,
      createdAt: DateTime.utc(2026, 1, 1),
    );

    var selectedTotalMinor = 0;
    var previousTotalMinor = 0;
    var selectedPendingCount = 0;

    final categoryTotals = <String, int>{};
    final categoryCounts = <String, int>{};
    final monthlyConverted = <String, int>{
      for (final key in trendKeys) key: 0,
    };
    final monthlyPending = <String, int>{
      for (final key in trendKeys) key: 0,
    };

    for (final tx in allTransactions) {
      final txMonth = AppDateUtils.toMonthKey(tx.occurredOn);

      if (tx.isPending) {
        if (txMonth == monthKey) {
          selectedPendingCount++;
        }
        if (monthlyPending.containsKey(txMonth)) {
          monthlyPending[txMonth] = monthlyPending[txMonth]! + 1;
        }
        continue;
      }

      if (!tx.isConverted ||
          tx.baseCurrencyCode.trim().toUpperCase() != normalizedBase) {
        continue;
      }

      final baseMinor = tx.baseAmountMinor!;

      if (txMonth == monthKey) {
        selectedTotalMinor += baseMinor;
        categoryTotals.update(
          tx.categoryId,
          (v) => v + baseMinor,
          ifAbsent: () => baseMinor,
        );
        categoryCounts.update(
          tx.categoryId,
          (v) => v + 1,
          ifAbsent: () => 1,
        );
      } else if (txMonth == previousKey) {
        previousTotalMinor += baseMinor;
      }

      if (monthlyConverted.containsKey(txMonth)) {
        monthlyConverted[txMonth] = monthlyConverted[txMonth]! + baseMinor;
      }
    }

    final breakdown = <CategorySpendingSummary>[
      for (final entry in categoryTotals.entries)
        CategorySpendingSummary(
          category: categoriesById[entry.key] ?? fallbackCategory,
          totalBaseMinor: entry.value,
          transactionCount: categoryCounts[entry.key] ?? 0,
          percentageOfTotal: selectedTotalMinor > 0
              ? (entry.value / selectedTotalMinor) * 100.0
              : 0.0,
        ),
    ]..sort((a, b) => b.totalBaseMinor.compareTo(a.totalBaseMinor));

    final monthlyTrend = [
      for (final key in trendKeys)
        MonthlySpendingPoint(
          monthKey: key,
          totalBaseMinor: monthlyConverted[key] ?? 0,
          pendingCount: monthlyPending[key] ?? 0,
        ),
    ];

    return AnalyticsSummary(
      monthKey: monthKey,
      baseCurrencyCode: normalizedBase,
      totalBaseMinor: selectedTotalMinor,
      previousMonthBaseMinor: previousTotalMinor,
      pendingCount: selectedPendingCount,
      categoryBreakdown: List.unmodifiable(breakdown),
      monthlyTrend: List.unmodifiable(monthlyTrend),
      highestCategory: breakdown.isEmpty ? null : breakdown.first,
    );
  }
}
