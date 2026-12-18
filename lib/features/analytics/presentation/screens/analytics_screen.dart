import 'dart:async';
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/app_dependencies.dart';
import '../../../../app/navigation/app_navigator.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/constants/currency_metadata.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/money_utils.dart';
import '../../../../shared/models/analytics_models.dart';
import '../../../../shared/widgets/category_icon_badge.dart';
import '../../../../shared/widgets/empty_state_view.dart';
import '../../../../shared/widgets/error_state_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../cubit/analytics_cubit.dart';
import '../cubit/analytics_state.dart';

/// Spending analytics and charts screen (PRD Section 5.6 & 7.7).
///
/// Owned by Member 9 (Analytics & QA Developer).
/// When [embedded] is `true`, this widget is hosted inside [InsightsScreen]
/// and omits a redundant outer [AppBar].
class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key, this.embedded = true});

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();
    return BlocProvider<AnalyticsCubit>(
      create: (_) {
        final cubit = AnalyticsCubit(
          transactionRepository: dependencies.transactionRepository,
          categoryRepository: dependencies.categoryRepository,
          preferencesRepository: dependencies.preferencesRepository,
          refreshBus: dependencies.refreshBus,
        );
        unawaited(cubit.loadAnalytics());
        return cubit;
      },
      child: _AnalyticsView(embedded: embedded),
    );
  }
}

class _AnalyticsView extends StatelessWidget {
  const _AnalyticsView({required this.embedded});

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AnalyticsCubit, AnalyticsState>(
      builder: (context, state) {
        return Scaffold(
          backgroundColor: embedded ? Colors.transparent : null,
          appBar: embedded ? null : AppBar(title: const Text('Analytics')),
          body: Column(
            children: [
              _MonthSelectorBar(monthKey: state.monthKey),
              Expanded(child: _buildBody(context, state)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, AnalyticsState state) {
    switch (state.status) {
      case AnalyticsStatus.initial:
      case AnalyticsStatus.loading:
        return const LoadingView(message: 'Loading spending analytics...');
      case AnalyticsStatus.failure:
        return ErrorStateView(
          message: state.failure?.userMessage ?? 'Could not load analytics.',
          onRetry: () => context.read<AnalyticsCubit>().loadAnalytics(),
        );
      case AnalyticsStatus.loaded:
        final summary = state.summary;
        if (summary == null) {
          return const EmptyStateView(
            icon: Icons.bar_chart_rounded,
            title: 'No analytics data yet',
            message: 'Record expenses to explore your spending breakdown.',
          );
        }

        final hasAnyTrendData = summary.monthlyTrend.any(
          (point) => point.totalBaseMinor > 0,
        );
        if (summary.categoryBreakdown.isEmpty &&
            !summary.hasPendingExpenses &&
            !hasAnyTrendData) {
          return EmptyStateView(
            icon: Icons.insights_outlined,
            title:
                'No expenses in ${AppDateUtils.formatMonthLabel(summary.monthKey)}',
            message:
                'Add expenses to see category charts and 6-month spending trends.',
            actionLabel: 'Add expense',
            onAction: () => AppNavigator.toAddExpense(context),
          );
        }

        return RefreshIndicator(
          onRefresh: () =>
              context.read<AnalyticsCubit>().loadAnalytics(silent: true),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              96,
            ),
            children: [
              if (summary.hasPendingExpenses) ...[
                _IncompleteDataBanner(pendingCount: summary.pendingCount),
                const SizedBox(height: AppSpacing.md),
              ],
              _SummaryMetricsRow(summary: summary),
              const SizedBox(height: AppSpacing.md),
              _CategoryDistributionCard(summary: summary),
              const SizedBox(height: AppSpacing.md),
              _MonthlyTrendCard(summary: summary),
            ],
          ),
        );
    }
  }
}

class _MonthSelectorBar extends StatelessWidget {
  const _MonthSelectorBar({required this.monthKey});

  final String monthKey;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AnalyticsCubit>();
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            tooltip: 'Previous month',
            onPressed: cubit.goToPreviousMonth,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Text(
            AppDateUtils.formatMonthLabel(monthKey),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          IconButton(
            tooltip: 'Next month',
            onPressed: cubit.goToNextMonth,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

class _IncompleteDataBanner extends StatelessWidget {
  const _IncompleteDataBanner({required this.pendingCount});

  final int pendingCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final label = pendingCount == 1
        ? 'Totals exclude 1 expense awaiting conversion'
        : 'Totals exclude $pendingCount expenses awaiting conversion';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.softTint(AppColors.warning, isDark: isDark),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.warning.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.warning,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryMetricsRow extends StatelessWidget {
  const _SummaryMetricsRow({required this.summary});

  final AnalyticsSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final baseCode = summary.baseCurrencyCode;
    final totalFormatted = MoneyUtils.formatMinorUnits(
      summary.totalBaseMinor,
      currencyCode: baseCode,
    );
    final prevFormatted = MoneyUtils.formatMinorUnits(
      summary.previousMonthBaseMinor,
      currencyCode: baseCode,
    );

    final changePercent = summary.monthOverMonthChangePercent;
    final deltaMinor = summary.monthOverMonthDeltaMinor;
    final String comparisonText;
    final Color comparisonColor;

    if (changePercent == null) {
      comparisonText = summary.totalBaseMinor > 0
          ? 'No spending recorded in previous month'
          : 'Same as previous month';
      comparisonColor = theme.colorScheme.onSurfaceVariant;
    } else if (deltaMinor == 0) {
      comparisonText = '0% vs previous month ($prevFormatted)';
      comparisonColor = theme.colorScheme.onSurfaceVariant;
    } else {
      final sign = deltaMinor > 0 ? '+' : '';
      comparisonText =
          '$sign${changePercent.toStringAsFixed(1)}% vs previous ($prevFormatted)';
      comparisonColor = deltaMinor > 0 ? AppColors.danger : AppColors.success;
    }

    final top = summary.highestCategory;

    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total converted spending',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  totalFormatted,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  comparisonText,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: comparisonColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                if (top != null)
                  CategoryIconBadge.fromCategory(top.category, size: 42)
                else
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.category_outlined),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Highest-spending category',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        top == null
                            ? 'No converted expenses this month'
                            : '${top.category.name} • ${MoneyUtils.formatMinorUnits(top.totalBaseMinor, currencyCode: baseCode)} (${top.percentageOfTotal.toStringAsFixed(0)}%)',
                        style: theme.textTheme.titleSmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CategoryDistributionCard extends StatelessWidget {
  const _CategoryDistributionCard({required this.summary});

  final AnalyticsSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final breakdown = summary.categoryBreakdown;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Spending by category',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            if (breakdown.isEmpty)
              Text(
                'No converted expenses in this month to chart.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              )
            else ...[
              SizedBox(
                height: 200,
                child: PieChart(
                  PieChartData(
                    centerSpaceRadius: 44,
                    sectionsSpace: 2,
                    sections: [
                      for (final item in breakdown)
                        PieChartSectionData(
                          value: item.totalBaseMinor.toDouble(),
                          color: AppColors.fromHex(item.category.colorHex),
                          radius: 52,
                          title: item.percentageOfTotal >= 8
                              ? '${item.percentageOfTotal.toStringAsFixed(0)}%'
                              : '',
                          titleStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              for (final item in breakdown)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: AppColors.fromHex(item.category.colorHex),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          item.category.name,
                          style: theme.textTheme.bodyMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        '${MoneyUtils.formatMinorUnits(item.totalBaseMinor, currencyCode: summary.baseCurrencyCode)} (${item.percentageOfTotal.toStringAsFixed(0)}%)',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MonthlyTrendCard extends StatelessWidget {
  const _MonthlyTrendCard({required this.summary});

  final AnalyticsSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final trend = summary.monthlyTrend;
    final digits = CurrencyMetadataRegistry.fractionDigitsFor(
      summary.baseCurrencyCode,
    );
    final scale = math.pow(10, digits).toDouble();

    final majorValues = [
      for (final point in trend) point.totalBaseMinor / scale,
    ];
    final maxMajor = majorValues.fold<double>(0, math.max);
    final chartMaxY = maxMajor <= 0 ? 100.0 : maxMajor * 1.25;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Last 6 months trend (${summary.baseCurrencyCode})',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 210,
              child: BarChart(
                BarChartData(
                  maxY: chartMaxY,
                  minY: 0,
                  gridData: const FlGridData(show: true, drawVerticalLine: false),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 48,
                        getTitlesWidget: (value, meta) {
                          if (value == meta.max) {
                            return const SizedBox.shrink();
                          }
                          return Text(
                            value >= 1000
                                ? '${(value / 1000).toStringAsFixed(1)}k'
                                : value.toStringAsFixed(0),
                            style: theme.textTheme.labelSmall,
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index < 0 || index >= trend.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              AppDateUtils.formatShortMonth(
                                trend[index].monthKey,
                              ),
                              style: theme.textTheme.labelSmall,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: [
                    for (var i = 0; i < trend.length; i++)
                      BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: majorValues[i],
                            width: 18,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(6),
                            ),
                            color: trend[i].monthKey == summary.monthKey
                                ? theme.colorScheme.primary
                                : theme.colorScheme.primary.withValues(
                                    alpha: 0.45,
                                  ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
