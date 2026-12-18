import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/models/dashboard_summary_model.dart';

/// Greeting, month label, and the last successful rate refresh (DASH-08).
class DashboardHeader extends StatelessWidget {
  const DashboardHeader({
    super.key,
    required this.summary,
    this.isRefreshing = false,
    this.now,
  });

  final DashboardSummaryModel summary;

  /// Shows a small spinner while a silent reload is running.
  final bool isRefreshing;

  /// Injectable clock so the greeting can be tested.
  final DateTime? now;

  /// Time-of-day greeting.
  static String greetingFor(DateTime moment) {
    final hour = moment.hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    if (hour < 22) return 'Good evening';
    return 'Good night';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final moment = now ?? DateTime.now();
    final lastRateFetchTime = summary.lastRateFetchTime;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    greetingFor(moment),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppDateUtils.formatMonthLabel(summary.monthKey),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            if (isRefreshing)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
        if (lastRateFetchTime != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Icon(
                Icons.currency_exchange_rounded,
                size: 13,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Text(
                'Rates updated ${AppDateUtils.formatDisplayDate(lastRateFetchTime)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
