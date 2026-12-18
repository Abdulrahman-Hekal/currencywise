import 'package:currencywise/app/app.dart';
import 'package:currencywise/app/app_dependencies.dart';
import 'package:currencywise/core/constants/app_constants.dart';
import 'package:currencywise/core/constants/category_constants.dart';
import 'package:currencywise/core/errors/app_failure.dart';
import 'package:currencywise/shared/models/exchange_rate_model.dart';
import 'package:currencywise/shared/repositories/exchange_rate_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockExchangeRateRepository extends Mock
    implements ExchangeRateRepository {}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(DateTime(2026, 12, 18));
  });

  testWidgets('core CurrencyWise user journeys pass offline and online',
      (tester) async {
    final mockRateRepo = _MockExchangeRateRepository();
    when(() => mockRateRepo.getSupportedCurrencies()).thenAnswer(
      (_) async => const [
        CurrencyInfoModel(
          code: 'EGP',
          name: 'Egyptian Pound',
          symbol: 'EGP',
          fractionDigits: 2,
        ),
        CurrencyInfoModel(
          code: 'USD',
          name: 'US Dollar',
          symbol: r'$',
          fractionDigits: 2,
        ),
      ],
    );
    when(() => mockRateRepo.getLastSuccessfulFetchTime())
        .thenAnswer((_) async => DateTime.utc(2026, 12, 18));
    when(
      () => mockRateRepo.getRateForDate(
        fromCurrency: 'USD',
        toCurrency: 'EGP',
        date: any(named: 'date'),
      ),
    ).thenAnswer(
      (_) async => RateLookupSuccess(
        exchangeRate: ExchangeRateModel(
          fromCurrency: 'USD',
          toCurrency: 'EGP',
          rate: '50.00',
          observationDate: DateTime(2026, 12, 18),
          fetchedAt: DateTime.utc(2026, 12, 18),
          provider: AppConstants.frankfurterProviderName,
        ),
        source: RateSource.liveApi,
      ),
    );
    when(
      () => mockRateRepo.getLatestRate(
        fromCurrency: 'USD',
        toCurrency: 'EGP',
      ),
    ).thenAnswer(
      (_) async => const RateLookupUnavailable(failure: NetworkFailure()),
    );

    final deps = AppDependencies.inMemory(exchangeRateRepository: mockRateRepo);
    addTearDown(deps.dispose);

    // 1. Onboarding -> select EGP -> Home dashboard
    await tester.pumpWidget(CurrencyWiseApp(dependencies: deps));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);

    // 2. Add local EGP expense via FAB -> appears in dashboard
    await tester.tap(find.text('Add Expense').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('expense_amount_field')),
      '120',
    );
    await tester.enterText(
      find.byKey(const Key('expense_title_field')),
      'Campus Coffee',
    );
    await tester.tap(find.text('Food & Drinks'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('expense_save_button')));
    await tester.pumpAndSettle();

    expect(find.text('EGP 120.00'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Campus Coffee'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Campus Coffee'), findsWidgets);

    // 3. Create a monthly budget in Insights -> Budgets
    await tester.tap(find.text('Insights'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add budget').first);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      '1000',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Overall Monthly Budget'), findsOneWidget);
    expect(find.textContaining('12% used'), findsOneWidget);

    // 4. Verify Analytics tab updates with the recorded expense
    await tester.tap(find.text('Analytics'));
    await tester.pumpAndSettle();
    expect(find.text('Spending by category'), findsOneWidget);
    expect(
      find.textContaining(CategoryConstants.seedCategories.first.name),
      findsWidgets,
    );

    // 5. Open Converter and verify offline error state does not crash app
    await tester.tap(find.byTooltip('Currency Converter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Convert'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No internet connection'), findsOneWidget);
  });
}
