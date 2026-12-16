import 'package:material_ui/material_ui.dart';

import '../../../../app/navigation/app_navigator.dart';

/// Expense history tab with search, filters, and sorting (PRD Section 5.3).
///
/// Owned by Member 5 (Expense Management Developer).
class TransactionsScreen extends StatelessWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Transactions')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Transactions History (Phase 5 — Member 5)'),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => AppNavigator.toAddExpense(context),
                icon: const Icon(Icons.add),
                label: const Text('Add Expense'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
