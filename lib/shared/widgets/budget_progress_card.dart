import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/utils/money_utils.dart';
import '../models/budget_model.dart';
import 'category_icon_badge.dart';

/// Reusable budget progress card shared by Dashboard and Budgets screens
/// (PRD Sections 5.5 & 7.7).
class BudgetProgressCard extends StatelessWidget {
  const BudgetProgressCard({
    super.key,
    required this.progress,
    this.title,
    this.onTap,
    this.onEdit,
    this.onDelete,
  });

  final BudgetProgressModel progress;
  final String? title;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final budget = progress.budget;
    final currencyCode = budget.currencyCode;
    final category = progress.category;

    final resolvedTitle =
        title ?? (category != null ? category.name : 'Overall Monthly Budget');

    final (statusColor, statusIcon, statusLabel) = switch (progress.alertLevel) {
      BudgetAlertLevel.normal => (
          AppColors.success,
          Icons.check_circle_outline_rounded,
          'On track',
        ),
      BudgetAlertLevel.nearLimit => (
          AppColors.warning,
          Icons.warning_amber_rounded,
          'Near limit',
        ),
      BudgetAlertLevel.exceeded => (
          AppColors.danger,
          Icons.error_outline_rounded,
          'Over budget',
        ),
    };

    final spentText = MoneyUtils.formatMinorUnits(
      progress.spentMinor,
      currencyCode: currencyCode,
    );
    final limitText = MoneyUtils.formatMinorUnits(
      budget.amountMinor,
      currencyCode: currencyCode,
    );
    final remainingOrOverText = progress.isExceeded
        ? 'Over by ${MoneyUtils.formatMinorUnits(progress.overBudgetMinor, currencyCode: currencyCode)}'
        : '${MoneyUtils.formatMinorUnits(progress.remainingMinor, currencyCode: currencyCode)} left';

    final clampedRatio = (progress.percentageUsed / 100.0).clamp(0.0, 1.0);
    final percentageLabel = '${progress.percentageUsed.toStringAsFixed(0)}% used';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (category != null)
                    CategoryIconBadge.fromCategory(category, size: 38)
                  else
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.softTint(
                          theme.colorScheme.primary,
                          isDark: isDark,
                        ),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.account_balance_wallet_rounded,
                        size: 20,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          resolvedTitle,
                          style: theme.textTheme.titleSmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$spentText of $limitText',
                          style: theme.textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.softTint(statusColor, isDark: isDark),
                      borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon, size: 14, color: statusColor),
                        const SizedBox(width: 4),
                        Text(
                          statusLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: statusColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (onEdit != null)
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      tooltip: 'Edit budget',
                      onPressed: onEdit,
                    ),
                  if (onDelete != null)
                    IconButton(
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 20,
                        color: theme.colorScheme.error,
                      ),
                      tooltip: 'Delete budget',
                      onPressed: onDelete,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
                child: LinearProgressIndicator(
                  value: clampedRatio,
                  minHeight: 8,
                  backgroundColor: isDark
                      ? AppColors.darkSubtleSurface
                      : AppColors.lightSubtleSurface,
                  valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      remainingOrOverText,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: progress.isExceeded
                            ? AppColors.danger
                            : theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    percentageLabel,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              if (progress.hasPendingExpenses) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.softTint(AppColors.warning, isDark: isDark),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Totals exclude ${progress.pendingExpenseCount} '
                          '${progress.pendingExpenseCount == 1 ? 'expense' : 'expenses'} '
                          'awaiting conversion.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: isDark
                                ? const Color(0xFFFBBF24)
                                : const Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
