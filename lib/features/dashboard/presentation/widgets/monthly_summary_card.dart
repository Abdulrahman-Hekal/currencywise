import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/money_utils.dart';
import '../../../../shared/models/dashboard_summary_model.dart';

/// The dark card at the top of the dashboard: this month's total (DASH-01).
///
/// The amount comes straight from [DashboardSummaryModel.totalSpentMinor],
/// which already excludes expenses waiting for an exchange rate.
class MonthlySummaryCard extends StatelessWidget {
  const MonthlySummaryCard({
    super.key,
    required this.summary,
  });

  final DashboardSummaryModel summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final background =
        isDark ? const Color(0xFF1E293B) : const Color(0xFF172A40);

    final totalText = MoneyUtils.formatMinorUnits(
      summary.totalSpentMinor,
      currencyCode: summary.baseCurrencyCode,
      fractionDigits: summary.baseFractionDigits,
    );

    final countLabel = summary.expenseCount == 0
        ? 'No expenses logged yet'
        : 'Across ${summary.expenseCount} '
            '${summary.expenseCount == 1 ? 'expense' : 'expenses'}';

    return Semantics(
      container: true,
      label: 'Spent this month $totalText, $countLabel',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Spent this month',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                ),
                Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 18,
                  color: Colors.white.withValues(alpha: 0.5),
                ),
              ],
            ),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                totalText,
                maxLines: 1,
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              countLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.62),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
