import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';

/// Amber banner shown while some expenses still have no exchange rate
/// (DASH-07). The totals on screen exclude them, and this says so.
class PendingConversionNotice extends StatelessWidget {
  const PendingConversionNotice({
    super.key,
    required this.pendingCount,
  });

  final int pendingCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isSingle = pendingCount == 1;
    final message = isSingle
        ? '1 expense is waiting for an exchange rate and is not in this total.'
        : '$pendingCount expenses are waiting for an exchange rate and are '
            'not in this total.';

    return Semantics(
      container: true,
      label: message,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          color: AppColors.softTint(AppColors.warning, isDark: isDark),
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          border: Border.all(
            color: AppColors.warning.withValues(alpha: isDark ? 0.4 : 0.25),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.schedule_rounded,
              size: 18,
              color: AppColors.warning,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: isDark
                      ? const Color(0xFFFBBF24)
                      : const Color(0xFF92400E),
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
