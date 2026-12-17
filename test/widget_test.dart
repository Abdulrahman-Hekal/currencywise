import 'package:currencywise/app/app.dart';
import 'package:currencywise/app/app_dependencies.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'launches into onboarding, completes setup to EGP, and navigates shell',
    (tester) async {
      final dependencies = await AppDependencies.create();
      addTearDown(dependencies.dispose);

      await tester.pumpWidget(CurrencyWiseApp(dependencies: dependencies));
      await tester.pumpAndSettle();

      // Onboarding is shown on first launch with EGP default
      expect(find.text('Welcome to CurrencyWise'), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);

      await tester.tap(find.text('Get Started'));
      await tester.pumpAndSettle();

      // Main shell displays 4 bottom destinations
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Transactions'), findsOneWidget);
      expect(find.text('Insights'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);

      // Switch to Insights tab and toggle between Budgets and Analytics
      await tester.tap(find.text('Insights'));
      await tester.pumpAndSettle();
      expect(find.text('Budgets Management (Phase 8 — Member 8)'), findsOneWidget);

      await tester.tap(find.text('Analytics'));
      await tester.pumpAndSettle();
      expect(find.text('Analytics & Charts (Phase 9 — Member 9)'), findsOneWidget);

      // Switch to Settings tab and verify base currency status
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.textContaining('EGP'), findsWidgets);

      // Switch back to Home tab and open Add Expense via FAB
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Expense').last);
      await tester.pumpAndSettle();
      expect(find.text('Add Expense'), findsWidgets);
      expect(find.text('Title'), findsOneWidget);
    },
  );
}
