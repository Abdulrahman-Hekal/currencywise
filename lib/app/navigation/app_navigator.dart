import 'package:material_ui/material_ui.dart';

import '../../features/analytics/presentation/screens/analytics_screen.dart';
import '../../features/budgets/presentation/screens/budgets_screen.dart';
import '../../features/currency_converter/presentation/screens/currency_converter_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/transactions/presentation/screens/add_edit_expense_screen.dart';
import '../../features/transactions/presentation/screens/expense_details_screen.dart';
import '../../shared/models/transaction_model.dart';
import '../shell/main_shell_screen.dart';

/// Centralized `Navigator` + `MaterialPageRoute` helper (PRD Section 6.1 & 8.6).
///
/// Do not introduce `go_router` or `auto_route`, and never call [Navigator]
/// from inside a Cubit.
abstract final class AppNavigator {
  static Future<bool?> toAddExpense(BuildContext context) {
    return Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => const AddEditExpenseScreen(),
      ),
    );
  }

  static Future<bool?> toEditExpense(
    BuildContext context,
    TransactionModel transaction,
  ) {
    return Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => AddEditExpenseScreen(initialTransaction: transaction),
      ),
    );
  }

  static Future<void> toExpenseDetails(
    BuildContext context,
    TransactionModel transaction,
  ) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ExpenseDetailsScreen(transaction: transaction),
      ),
    );
  }

  static Future<void> toCurrencyConverter(BuildContext context) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const CurrencyConverterScreen(),
      ),
    );
  }

  static Future<void> toBudgets(BuildContext context) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const BudgetsScreen(embedded: false),
      ),
    );
  }

  static Future<void> toAnalytics(BuildContext context) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const AnalyticsScreen(embedded: false),
      ),
    );
  }

  static Future<void> replaceWithMainShell(BuildContext context) {
    return Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute<void>(
        builder: (_) => const MainShellScreen(),
      ),
    );
  }

  static Future<void> replaceWithOnboarding(BuildContext context) {
    return Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute<void>(
        builder: (_) => const OnboardingScreen(),
      ),
    );
  }
}
