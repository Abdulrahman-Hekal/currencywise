import 'package:material_ui/material_ui.dart';

import '../../../../app/navigation/app_navigator.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';

/// Three shortcuts under the category card (DASH-06).
///
/// Each shortcut takes an optional callback from the shell; without one it
/// opens the screen directly, so the row also works outside the main shell.
/// "Add expense" is deliberately not here: the shell already has a floating
/// button for it.
class QuickActionsRow extends StatelessWidget {
  const QuickActionsRow({
    super.key,
    this.onOpenConverter,
    this.onOpenBudgets,
    this.onOpenAnalytics,
  });

  final VoidCallback? onOpenConverter;
  final VoidCallback? onOpenBudgets;
  final VoidCallback? onOpenAnalytics;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _QuickAction(
            icon: Icons.currency_exchange_rounded,
            label: 'Converter',
            onTap: onOpenConverter ??
                () => AppNavigator.toCurrencyConverter(context),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _QuickAction(
            icon: Icons.pie_chart_outline_rounded,
            label: 'Budgets',
            onTap: onOpenBudgets ?? () => AppNavigator.toBudgets(context),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _QuickAction(
            icon: Icons.bar_chart_rounded,
            label: 'Analytics',
            onTap: onOpenAnalytics ?? () => AppNavigator.toAnalytics(context),
          ),
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.softTint(
                    theme.colorScheme.primary,
                    isDark: isDark,
                  ),
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 19, color: theme.colorScheme.primary),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
