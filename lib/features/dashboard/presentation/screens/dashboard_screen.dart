import 'package:material_ui/material_ui.dart';

import '../../../../app/navigation/app_navigator.dart';

/// Home / Dashboard tab (PRD Section 5.2 & 7.3).
///
/// Owned by Member 6 (Dashboard Developer).
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    this.onOpenTransactionsTab,
    this.onOpenBudgets,
    this.onOpenAnalytics,
    this.onOpenSettingsTab,
  });

  final VoidCallback? onOpenTransactionsTab;
  final VoidCallback? onOpenBudgets;
  final VoidCallback? onOpenAnalytics;
  final VoidCallback? onOpenSettingsTab;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CurrencyWise'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: onOpenSettingsTab,
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Dashboard (Phase 6 — Member 6)'),
                  SizedBox(height: 8),
                  Text(
                    'Connect DashboardCubit here to display monthly totals, '
                    'overall budget progress, category summary, recent 5 expenses, '
                    'and pending conversion notices.',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => AppNavigator.toAddExpense(context),
                icon: const Icon(Icons.add),
                label: const Text('Add Expense'),
              ),
              OutlinedButton.icon(
                onPressed: () => AppNavigator.toCurrencyConverter(context),
                icon: const Icon(Icons.currency_exchange),
                label: const Text('Converter'),
              ),
              OutlinedButton.icon(
                onPressed:
                    onOpenBudgets ?? () => AppNavigator.toBudgets(context),
                icon: const Icon(Icons.pie_chart_outline),
                label: const Text('Budgets'),
              ),
              OutlinedButton.icon(
                onPressed:
                    onOpenAnalytics ?? () => AppNavigator.toAnalytics(context),
                icon: const Icon(Icons.bar_chart_rounded),
                label: const Text('Analytics'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
