import 'package:currencywise/app/app_dependencies.dart';
import 'package:currencywise/core/constants/category_constants.dart';
import 'package:currencywise/features/analytics/presentation/screens/analytics_screen.dart';
import 'package:currencywise/shared/models/transaction_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
      'AnalyticsScreen shows category chart, 6-month trend, and pending notice',
      (tester) async {
    final now = DateTime.now();
    final deps = AppDependencies.inMemory();
    addTearDown(deps.dispose);

    await deps.preferencesRepository.completeOnboarding(
      baseCurrencyCode: 'EGP',
    );
    await deps.transactionRepository.saveTransaction(
      TransactionModel(
        id: 'a-1',
        title: 'Supermarket',
        amountMinor: 35000,
        currencyCode: 'EGP',
        fractionDigits: 2,
        categoryId: CategoryConstants.foodDrinksId,
        occurredOn: now,
        baseCurrencyCode: 'EGP',
        baseAmountMinor: 35000,
        baseFractionDigits: 2,
        fxRate: '1',
        fxRateDate: now,
        fxProvider: 'Frankfurter',
        conversionStatus: ConversionStatus.converted,
        createdAt: now.toUtc(),
        updatedAt: now.toUtc(),
      ),
    );
    await deps.transactionRepository.saveTransaction(
      TransactionModel(
        id: 'a-2',
        title: 'Unconverted Purchase',
        amountMinor: 1200,
        currencyCode: 'USD',
        fractionDigits: 2,
        categoryId: CategoryConstants.shoppingId,
        occurredOn: now,
        baseCurrencyCode: 'EGP',
        baseAmountMinor: null,
        baseFractionDigits: 2,
        fxRate: null,
        fxRateDate: null,
        fxProvider: null,
        conversionStatus: ConversionStatus.pending,
        createdAt: now.toUtc(),
        updatedAt: now.toUtc(),
      ),
    );

    await tester.pumpWidget(
      RepositoryProvider<AppDependencies>.value(
        value: deps,
        child: const MaterialApp(
          home: AnalyticsScreen(embedded: false),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Analytics'), findsOneWidget);
    expect(
      find.text('Totals exclude 1 expense awaiting conversion'),
      findsOneWidget,
    );
    expect(find.text('Spending by category'), findsOneWidget);
    expect(find.text('Food & Drinks'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Last 6 months trend (EGP)'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Last 6 months trend (EGP)'), findsOneWidget);
  });
}
