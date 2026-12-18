import 'package:currencywise/app/app_dependencies.dart';
import 'package:currencywise/app/placeholders/in_memory_repositories.dart';
import 'package:currencywise/app/sync/data_refresh_bus.dart';
import 'package:currencywise/core/constants/category_constants.dart';
import 'package:currencywise/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:currencywise/features/dashboard/presentation/widgets/category_summary_card.dart';
import 'package:currencywise/features/dashboard/presentation/widgets/dashboard_header.dart';
import 'package:currencywise/features/dashboard/presentation/widgets/monthly_summary_card.dart';
import 'package:currencywise/features/dashboard/presentation/widgets/pending_conversion_notice.dart';
import 'package:currencywise/shared/models/budget_model.dart';
import 'package:currencywise/shared/models/category_model.dart';
import 'package:currencywise/shared/models/dashboard_summary_model.dart';
import 'package:currencywise/shared/models/transaction_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('DashboardHeader', () {
    test('greetingFor follows the time of day', () {
      expect(DashboardHeader.greetingFor(DateTime(2026, 12, 18, 7)), 'Good morning');
      expect(DashboardHeader.greetingFor(DateTime(2026, 12, 18, 12)), 'Good afternoon');
      expect(DashboardHeader.greetingFor(DateTime(2026, 12, 18, 18)), 'Good evening');
      expect(DashboardHeader.greetingFor(DateTime(2026, 12, 18, 23)), 'Good night');
    });
  });

  group('MonthlySummaryCard', () {
    testWidgets('shows the month total and the expense count', (tester) async {
      final summary = _summary(totalSpentMinor: 310000, expenseCount: 6);

      await tester.pumpWidget(_wrap(MonthlySummaryCard(summary: summary)));

      expect(find.text('Spent this month'), findsOneWidget);
      expect(find.text('EGP 3,100.00'), findsOneWidget);
      expect(find.text('Across 6 expenses'), findsOneWidget);
    });

    testWidgets('says so when nothing has been logged', (tester) async {
      final summary = _summary(totalSpentMinor: 0, expenseCount: 0);

      await tester.pumpWidget(_wrap(MonthlySummaryCard(summary: summary)));

      expect(find.text('No expenses logged yet'), findsOneWidget);
    });
  });

  group('PendingConversionNotice', () {
    testWidgets('uses the singular for one expense', (tester) async {
      await tester.pumpWidget(
        _wrap(const PendingConversionNotice(pendingCount: 1)),
      );

      expect(
        find.textContaining('1 expense is waiting for an exchange rate'),
        findsOneWidget,
      );
    });

    testWidgets('uses the plural for several expenses', (tester) async {
      await tester.pumpWidget(
        _wrap(const PendingConversionNotice(pendingCount: 3)),
      );

      expect(
        find.textContaining('3 expenses are waiting for an exchange rate'),
        findsOneWidget,
      );
    });
  });

  group('CategorySummaryCard', () {
    testWidgets('shows the legend with model percentages and a +N more line',
        (tester) async {
      final summary = _summaryWithCategories();

      await tester.pumpWidget(_wrap(CategorySummaryCard(summary: summary)));

      expect(find.text('Where it went'), findsOneWidget);
      expect(find.text('Total'), findsOneWidget);
      expect(find.text('Shopping'), findsOneWidget);
      expect(find.text('52%'), findsOneWidget);
      expect(find.text('+1 more'), findsOneWidget);
    });
  });

  group('DashboardScreen', () {
    testWidgets(
        'renders the month from the shared repositories and updates when an '
        'expense is saved on another screen', (tester) async {
      final now = DateTime.now();
      final transactions = InMemoryTransactionRepository();
      final budgets = InMemoryBudgetRepository();
      final refreshBus = DataRefreshBus();

      for (final seed in <TransactionModel>[
        _expense(
          id: '1',
          title: 'Groceries',
          amountMinor: 84500,
          categoryId: CategoryConstants.foodDrinksId,
          occurredOn: now,
        ),
        _expense(
          id: '2',
          title: 'Winter jacket',
          amountMinor: 129900,
          categoryId: CategoryConstants.shoppingId,
          occurredOn: now,
        ),
        _expense(
          id: '3',
          title: 'Metro and taxi',
          amountMinor: 32000,
          categoryId: CategoryConstants.transportationId,
          occurredOn: now,
        ),
        _expense(
          id: '4',
          title: 'Internet bill',
          amountMinor: 45000,
          categoryId: CategoryConstants.billsUtilitiesId,
          occurredOn: now,
        ),
        _expense(
          id: '5',
          title: 'Pharmacy',
          amountMinor: 18600,
          categoryId: CategoryConstants.healthId,
          occurredOn: now,
        ),
      ]) {
        await transactions.saveTransaction(seed);
      }

      await budgets.saveBudget(
        BudgetModel(
          id: 'budget',
          monthKey: _monthKey(now),
          scopeKey: BudgetModel.overallScopeKey,
          amountMinor: 500000,
          currencyCode: 'EGP',
          createdAt: now.toUtc(),
          updatedAt: now.toUtc(),
        ),
      );

      final dependencies = AppDependencies.inMemory(
        refreshBus: refreshBus,
        transactionRepository: transactions,
        budgetRepository: budgets,
      );
      addTearDown(dependencies.dispose);

      await tester.pumpWidget(
        RepositoryProvider<AppDependencies>.value(
          value: dependencies,
          child: const MaterialApp(home: DashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('EGP 3,100.00'), findsOneWidget);
      expect(find.text('Across 5 expenses'), findsOneWidget);
      expect(find.textContaining('left'), findsOneWidget);

      // Another screen saves an expense and announces it (DASH-09).
      await transactions.saveTransaction(
        _expense(
          id: '6',
          title: 'Coffee',
          amountMinor: 10000,
          categoryId: CategoryConstants.foodDrinksId,
          occurredOn: now,
        ),
      );
      refreshBus.notify(DataChangeType.transactionChanged);
      await tester.pumpAndSettle();

      expect(find.text('EGP 3,200.00'), findsOneWidget);
      expect(find.text('Across 6 expenses'), findsOneWidget);
    });
  });
}

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: ThemeData(useMaterial3: true),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

String _monthKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}';

DashboardSummaryModel _summary({
  required int totalSpentMinor,
  required int expenseCount,
}) {
  return DashboardSummaryModel.from(
    monthKey: '2026-12',
    baseCurrencyCode: 'EGP',
    categories: const <CategoryModel>[],
    monthTransactions: const <TransactionModel>[],
    recentTransactions: const <TransactionModel>[],
  ).copyWith(
    totalSpentMinor: totalSpentMinor,
    expenseCount: expenseCount,
  );
}

DashboardSummaryModel _summaryWithCategories() {
  final categories = <CategoryModel>[
    _category(CategoryConstants.shoppingId, 'Shopping', '#9333EA'),
    _category(CategoryConstants.foodDrinksId, 'Food & Drinks', '#EA580C'),
    _category(CategoryConstants.transportationId, 'Transportation', '#2563EB'),
    _category(CategoryConstants.billsUtilitiesId, 'Bills & Utilities', '#0D9488'),
    _category(CategoryConstants.healthId, 'Health', '#DC2626'),
  ];
  final now = DateTime(2026, 12, 10);

  return DashboardSummaryModel.from(
    monthKey: '2026-12',
    baseCurrencyCode: 'EGP',
    categories: categories,
    monthTransactions: [
      _expense(
        id: '1',
        title: 'Winter jacket',
        amountMinor: 52000,
        categoryId: CategoryConstants.shoppingId,
        occurredOn: now,
      ),
      _expense(
        id: '2',
        title: 'Groceries',
        amountMinor: 27000,
        categoryId: CategoryConstants.foodDrinksId,
        occurredOn: now,
      ),
      _expense(
        id: '3',
        title: 'Metro',
        amountMinor: 15000,
        categoryId: CategoryConstants.transportationId,
        occurredOn: now,
      ),
      _expense(
        id: '4',
        title: 'Internet',
        amountMinor: 5000,
        categoryId: CategoryConstants.billsUtilitiesId,
        occurredOn: now,
      ),
      _expense(
        id: '5',
        title: 'Pharmacy',
        amountMinor: 1000,
        categoryId: CategoryConstants.healthId,
        occurredOn: now,
      ),
    ],
    recentTransactions: const <TransactionModel>[],
  );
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
  required DateTime occurredOn,
}) {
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
    createdAt: occurredOn.toUtc(),
    updatedAt: occurredOn.toUtc(),
  );
}
