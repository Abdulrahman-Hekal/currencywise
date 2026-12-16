import 'package:material_ui/material_ui.dart';

import '../../../../shared/models/transaction_model.dart';

/// Single expense detail screen showing original amount, base equivalent,
/// exchange-rate snapshot, and edit/delete actions (PRD Section 6.2).
///
/// Owned by Member 5 (Expense Management Developer).
class ExpenseDetailsScreen extends StatelessWidget {
  const ExpenseDetailsScreen({super.key, required this.transaction});

  final TransactionModel transaction;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Expense Details')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Expense Details: ${transaction.title} (Member 5)'),
        ),
      ),
    );
  }
}
