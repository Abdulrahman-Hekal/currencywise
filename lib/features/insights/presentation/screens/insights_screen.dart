import 'package:material_ui/material_ui.dart';

import '../../../../app/navigation/app_navigator.dart';
import '../../../analytics/presentation/screens/analytics_screen.dart';
import '../../../budgets/presentation/screens/budgets_screen.dart';

enum InsightsSection {
  budgets,
  analytics,
}

/// Hosts the Budgets (Member 8) and Analytics (Member 9) views under the
/// Insights bottom-navigation tab (PRD Section 6.1).
class InsightsScreen extends StatelessWidget {
  const InsightsScreen({
    super.key,
    required this.selectedSection,
    required this.onSectionChanged,
  });

  final InsightsSection selectedSection;
  final ValueChanged<InsightsSection> onSectionChanged;

  @override
  Widget build(BuildContext context) {
    final activeIndex = selectedSection == InsightsSection.budgets ? 0 : 1;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Insights'),
        actions: [
          IconButton(
            tooltip: 'Currency Converter',
            onPressed: () => AppNavigator.toCurrencyConverter(context),
            icon: const Icon(Icons.currency_exchange_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<InsightsSection>(
                segments: const [
                  ButtonSegment(
                    value: InsightsSection.budgets,
                    icon: Icon(Icons.account_balance_wallet_outlined),
                    label: Text('Budgets'),
                  ),
                  ButtonSegment(
                    value: InsightsSection.analytics,
                    icon: Icon(Icons.bar_chart_rounded),
                    label: Text('Analytics'),
                  ),
                ],
                selected: {selectedSection},
                onSelectionChanged: (selection) {
                  onSectionChanged(selection.first);
                },
              ),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: activeIndex,
              children: const [
                BudgetsScreen(embedded: true),
                AnalyticsScreen(embedded: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
