import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/money_utils.dart';
import '../../../../shared/models/dashboard_summary_model.dart';

/// Top spending categories for the month (DASH-03).
///
/// A dark card holding a donut of the month's converted spending with the
/// total in the middle, and a legend of the biggest categories with their
/// share. Every number comes from [DashboardSummaryModel]; nothing is
/// recomputed here.
class CategorySummaryCard extends StatelessWidget {
  const CategorySummaryCard({
    super.key,
    required this.summary,
    this.maxCategories = 4,
  });

  final DashboardSummaryModel summary;

  /// Legend rows before the "+N more" line.
  final int maxCategories;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final background = isDark ? const Color(0xFF1E293B) : const Color(0xFF172A40);
    final top = summary.topCategories(maxCategories);
    final hiddenCount = summary.categorySpends.length - top.length;
    final totalText = MoneyUtils.formatMinorUnits(
      summary.totalSpentMinor,
      currencyCode: summary.baseCurrencyCode,
      fractionDigits: summary.baseFractionDigits,
      includeCurrencyCode: false,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Where it went',
            style: theme.textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          if (top.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Category totals appear once you log an expense in the '
                '${summary.baseCurrencyCode}.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.66),
                ),
              ),
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _SpendingDonut(
                  spends: top,
                  totalText: totalText,
                  currencyCode: summary.baseCurrencyCode,
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final spend in top)
                        _LegendRow(spend: spend, theme: theme),
                      if (hiddenCount > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 6, left: 18),
                          child: Text(
                            '+$hiddenCount more',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.5),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Thick donut with a small gap between segments and the month total centred.
class _SpendingDonut extends StatelessWidget {
  const _SpendingDonut({
    required this.spends,
    required this.totalText,
    required this.currencyCode,
  });

  final List<CategorySpendModel> spends;
  final String totalText;
  final String currencyCode;

  static const double _size = 140;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      container: true,
      label: 'Spending by category, total $currencyCode $totalText',
      child: SizedBox(
        width: _size,
        height: _size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            PieChart(
              PieChartData(
                sectionsSpace: 3,
                centerSpaceRadius: 40,
                startDegreeOffset: -90,
                borderData: FlBorderData(show: false),
                pieTouchData: PieTouchData(enabled: false),
                sections: [
                  for (final spend in spends)
                    PieChartSectionData(
                      value: spend.share * 100,
                      color: AppColors.fromHex(spend.category.colorHex),
                      radius: 26,
                      showTitle: false,
                    ),
                ],
              ),
            ),
            SizedBox(
              width: 74,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Total',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.55),
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      totalText,
                      maxLines: 1,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.spend, required this.theme});

  final CategorySpendModel spend;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: AppColors.fromHex(spend.category.colorHex),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              spend.category.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withValues(alpha: 0.9),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${spend.percent}%',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.7),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
