import 'package:material_ui/material_ui.dart';

/// Monthly overall and category budgets screen (PRD Section 5.5 & 7.7).
///
/// Owned by Member 8 (Budget Management Developer).
/// When [embedded] is `true`, this widget is hosted inside [InsightsScreen]
/// and should omit a redundant outer [AppBar].
class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key, this.embedded = true});

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    const content = Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text('Budgets Management (Phase 8 — Member 8)'),
      ),
    );

    if (embedded) return content;

    return Scaffold(
      appBar: AppBar(title: const Text('Budgets')),
      body: content,
    );
  }
}
