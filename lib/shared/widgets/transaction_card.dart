import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/utils/date_utils.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import 'category_icon_badge.dart';
import 'currency_amount_text.dart';

/// Reusable expense row card used by Dashboard and Transactions screens.
///
/// Displays category icon/name, title, transaction date, original amount,
/// converted base equivalent (or `Conversion pending` badge), and `Rate date`
/// metadata (PRD Section 7.4).
class TransactionCard extends StatelessWidget {
  const TransactionCard({
    super.key,
    required this.transaction,
    this.category,
    this.onTap,
    this.trailing,
    this.showFutureDateBadge = true,
  });

  final TransactionModel transaction;
  final CategoryModel? category;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool showFutureDateBadge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final categoryName = category?.name ?? 'Other';
    final iconKey = category?.iconKey ?? 'category';
    final colorHex = category?.colorHex ?? '#64748B';
    final isFuture =
        showFutureDateBadge && AppDateUtils.isFutureDate(transaction.occurredOn);
    final showRateDate =
        !transaction.isSameCurrency && transaction.fxRateDate != null;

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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CategoryIconBadge(
                    iconKey: iconKey,
                    colorHex: colorHex,
                    semanticLabel: categoryName,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          transaction.title,
                          style: theme.textTheme.titleSmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '$categoryName • ${AppDateUtils.formatDisplayDate(transaction.occurredOn)}',
                          style: theme.textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  CurrencyAmountText(
                    amountMinor: transaction.amountMinor,
                    currencyCode: transaction.currencyCode,
                    fractionDigits: transaction.fractionDigits,
                    baseAmountMinor: transaction.baseAmountMinor,
                    baseCurrencyCode: transaction.baseCurrencyCode,
                    baseFractionDigits: transaction.baseFractionDigits,
                    isPending: transaction.isPending,
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: AppSpacing.xs),
                    trailing!,
                  ],
                ],
              ),
              if (transaction.isPending || showRateDate || isFuture) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    if (transaction.isPending)
                      _StatusBadge(
                        icon: Icons.schedule_rounded,
                        label: 'Conversion pending',
                        color: AppColors.warning,
                        isDark: isDark,
                      ),
                    if (showRateDate)
                      _StatusBadge(
                        icon: Icons.currency_exchange_rounded,
                        label:
                            'Rate date: ${AppDateUtils.toIsoDateString(transaction.fxRateDate!)}',
                        color: theme.colorScheme.primary,
                        isDark: isDark,
                      ),
                    if (isFuture)
                      _StatusBadge(
                        icon: Icons.event_rounded,
                        label: 'Upcoming date',
                        color: theme.colorScheme.secondary,
                        isDark: isDark,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.icon,
    required this.label,
    required this.color,
    required this.isDark,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.softTint(color, isDark: isDark),
        borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
