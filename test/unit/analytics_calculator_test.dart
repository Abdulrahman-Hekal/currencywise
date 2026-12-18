import 'package:currencywise/core/constants/category_constants.dart';
import 'package:currencywise/features/analytics/domain/analytics_calculator.dart';
import 'package:currencywise/shared/models/category_model.dart';
import 'package:currencywise/shared/models/transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final categories = CategoryConstants.seedCategories
      .map(
        (c) => CategoryModel(
          id: c.id,
          name: c.name,
          iconKey: c.iconKey,
          colorHex: c.colorHex,
          isDefault: true,
          createdAt: DateTime.utc(2026, 1, 1),
        ),
      )
      .toList(growable: false);

  TransactionModel makeTx({
    required String id,
    required String categoryId,
    required DateTime occurredOn,
    int? baseAmountMinor,
    String baseCurrencyCode = 'EGP',
    ConversionStatus status = ConversionStatus.converted,
  }) {
    return TransactionModel(
      id: id,
      title: 'Expense $id',
      amountMinor: baseAmountMinor ?? 1000,
      currencyCode: status == ConversionStatus.pending ? 'USD' : baseCurrencyCode,
      fractionDigits: 2,
      categoryId: categoryId,
      occurredOn: occurredOn,
      baseCurrencyCode: baseCurrencyCode,
      baseAmountMinor:
          status == ConversionStatus.converted ? baseAmountMinor : null,
      baseFractionDigits: 2,
      fxRate: status == ConversionStatus.converted ? '1' : null,
      fxRateDate: status == ConversionStatus.converted ? occurredOn : null,
      fxProvider: status == ConversionStatus.converted ? 'Frankfurter' : null,
      conversionStatus: status,
      createdAt: DateTime.utc(2026, 12, 1),
      updatedAt: DateTime.utc(2026, 12, 1),
    );
  }

  group('AnalyticsCalculator', () {
    test('excludes pending transactions, identifies top category, and builds 6-month trend',
        () {
      final transactions = [
        // Dec 2026
        makeTx(
          id: '1',
          categoryId: CategoryConstants.foodDrinksId,
          occurredOn: DateTime(2026, 12, 5),
          baseAmountMinor: 30000,
        ),
        makeTx(
          id: '2',
          categoryId: CategoryConstants.transportationId,
          occurredOn: DateTime(2026, 12, 10),
          baseAmountMinor: 10000,
        ),
        makeTx(
          id: '3',
          categoryId: CategoryConstants.shoppingId,
          occurredOn: DateTime(2026, 12, 12),
          status: ConversionStatus.pending,
        ),
        // Nov 2026
        makeTx(
          id: '4',
          categoryId: CategoryConstants.foodDrinksId,
          occurredOn: DateTime(2026, 11, 20),
          baseAmountMinor: 20000,
        ),
        // Jul 2026 (oldest month in 6-month window ending Dec 2026)
        makeTx(
          id: '5',
          categoryId: CategoryConstants.healthId,
          occurredOn: DateTime(2026, 7, 15),
          baseAmountMinor: 5000,
        ),
      ];

      final summary = AnalyticsCalculator.summarize(
        monthKey: '2026-12',
        baseCurrencyCode: 'EGP',
        allTransactions: transactions,
        categories: categories,
      );

      expect(summary.totalBaseMinor, 40000);
      expect(summary.previousMonthBaseMinor, 20000);
      expect(summary.monthOverMonthDeltaMinor, 20000);
      expect(summary.monthOverMonthChangePercent, closeTo(100.0, 0.01));
      expect(summary.pendingCount, 1);
      expect(summary.hasPendingExpenses, isTrue);

      expect(summary.highestCategory?.category.id, CategoryConstants.foodDrinksId);
      expect(summary.categoryBreakdown.length, 2);
      expect(summary.categoryBreakdown[0].percentageOfTotal, closeTo(75.0, 0.01));
      expect(summary.categoryBreakdown[1].percentageOfTotal, closeTo(25.0, 0.01));

      expect(summary.monthlyTrend.length, 6);
      expect(
        summary.monthlyTrend.map((m) => m.monthKey),
        ['2026-07', '2026-08', '2026-09', '2026-10', '2026-11', '2026-12'],
      );
      expect(summary.monthlyTrend.first.totalBaseMinor, 5000);
      expect(summary.monthlyTrend.last.totalBaseMinor, 40000);
      expect(summary.monthlyTrend.last.pendingCount, 1);
    });

    test('ignores records whose base currency does not match selected base', () {
      final summary = AnalyticsCalculator.summarize(
        monthKey: '2026-12',
        baseCurrencyCode: 'EGP',
        allTransactions: [
          makeTx(
            id: '1',
            categoryId: CategoryConstants.foodDrinksId,
            occurredOn: DateTime(2026, 12, 1),
            baseAmountMinor: 1000,
            baseCurrencyCode: 'USD',
          ),
        ],
        categories: categories,
      );

      expect(summary.totalBaseMinor, 0);
      expect(summary.categoryBreakdown, isEmpty);
      expect(summary.highestCategory, isNull);
    });
  });
}
