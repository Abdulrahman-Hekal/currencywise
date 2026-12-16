import 'package:material_ui/material_ui.dart';

import '../../../../shared/models/transaction_model.dart';

/// Add or edit expense form screen (PRD Section 5.3 & 7.5).
///
/// Returns `true` via `Navigator.pop(context, true)` when an expense is saved.
/// Owned by Member 5 (Expense Management Developer).
class AddEditExpenseScreen extends StatelessWidget {
  const AddEditExpenseScreen({super.key, this.initialTransaction});

  final TransactionModel? initialTransaction;

  bool get isEditing => initialTransaction != null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Expense' : 'Add Expense'),
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Add / Edit Expense Form (Phase 5 — Member 5)'),
        ),
      ),
    );
  }
}
