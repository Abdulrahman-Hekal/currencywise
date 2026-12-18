import 'package:material_ui/material_ui.dart';

import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/insights/presentation/screens/insights_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/transactions/presentation/screens/transactions_screen.dart';
import '../navigation/app_navigator.dart';

/// Main four-destination application shell using `NavigationBar` and
/// `IndexedStack` so each tab retains its scroll and filter state (PRD 6.1).
class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key, this.initialTabIndex = 0});

  final int initialTabIndex;

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  static const int _homeIndex = 0;
  static const int _transactionsIndex = 1;
  static const int _insightsIndex = 2;
  static const int _settingsIndex = 3;

  late int _selectedIndex = widget.initialTabIndex;
  InsightsSection _insightsSection = InsightsSection.budgets;

  void _selectTab(int index) {
    if (_selectedIndex != index) {
      setState(() => _selectedIndex = index);
    }
  }

  void _openInsights(InsightsSection section) {
    setState(() {
      _selectedIndex = _insightsIndex;
      _insightsSection = section;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          DashboardScreen(
            onOpenTransactionsTab: () => _selectTab(_transactionsIndex),
            onOpenBudgets: () => _openInsights(InsightsSection.budgets),
            onOpenAnalytics: () => _openInsights(InsightsSection.analytics),
            onOpenSettingsTab: () => _selectTab(_settingsIndex),
          ),
          const TransactionsScreen(),
          InsightsScreen(
            selectedSection: _insightsSection,
            onSectionChanged: (section) {
              setState(() => _insightsSection = section);
            },
          ),
          const SettingsScreen(),
        ],
      ),
      floatingActionButton: _selectedIndex == _homeIndex
          ? FloatingActionButton.extended(
              heroTag: 'main_shell_add_expense_fab',
              onPressed: () => AppNavigator.toAddExpense(context),
              icon: const Icon(Icons.add),
              label: const Text('Add Expense'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Transactions',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights_rounded),
            label: 'Insights',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
