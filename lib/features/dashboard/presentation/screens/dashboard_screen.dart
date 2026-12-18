import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/app_dependencies.dart';
import '../../../../app/navigation/app_navigator.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/data/repositories/dashboard_repository_impl.dart';
import '../../../../shared/models/dashboard_summary_model.dart';
import '../../../../shared/repositories/dashboard_repository.dart';
import '../../../../shared/widgets/budget_progress_card.dart';
import '../../../../shared/widgets/empty_state_view.dart';
import '../../../../shared/widgets/error_state_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../../../shared/widgets/transaction_card.dart';
import '../cubit/dashboard_cubit.dart';
import '../cubit/dashboard_state.dart';
import '../widgets/budget_cta_card.dart';
import '../widgets/category_summary_card.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/monthly_summary_card.dart';
import '../widgets/pending_conversion_notice.dart';
import '../widgets/quick_actions_row.dart';

/// Home / Dashboard tab (PRD Section 5.2 & 7.3).
///
/// Owned by Member 6 (Dashboard Developer). The screen builds the Cubit from
/// the shared [AppDependencies] container, then decides what to show from
/// [DashboardState] alone.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    this.onOpenTransactionsTab,
    this.onOpenBudgets,
    this.onOpenAnalytics,
    this.onOpenSettingsTab,
    this.dashboardRepository,
  });

  final VoidCallback? onOpenTransactionsTab;
  final VoidCallback? onOpenBudgets;
  final VoidCallback? onOpenAnalytics;
  final VoidCallback? onOpenSettingsTab;

  /// Test seam: lets a test supply its own repository instead of the one
  /// composed from [AppDependencies].
  final DashboardRepository? dashboardRepository;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DashboardCubit? _cubit;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_cubit != null) return;

    final dependencies = context.read<AppDependencies>();
    final repository = widget.dashboardRepository ??
        DashboardRepositoryImpl(
          transactionRepository: dependencies.transactionRepository,
          budgetRepository: dependencies.budgetRepository,
          categoryRepository: dependencies.categoryRepository,
          exchangeRateRepository: dependencies.exchangeRateRepository,
        );

    _cubit = DashboardCubit(
      repository: repository,
      preferencesRepository: dependencies.preferencesRepository,
      refreshBus: dependencies.refreshBus,
    );

    unawaited(_cubit!.loadDashboard());
  }

  @override
  void dispose() {
    unawaited(_cubit?.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = _cubit;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: widget.onOpenSettingsTab,
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: cubit == null
          ? const LoadingView()
          : BlocProvider<DashboardCubit>.value(
              value: cubit,
              child: BlocBuilder<DashboardCubit, DashboardState>(
                builder: (context, state) {
                  if (state.isFirstLoad) {
                    return const LoadingView(message: 'Loading your month...');
                  }

                  if (state.hasBlockingError) {
                    return ErrorStateView(
                      title: 'Could not load your dashboard',
                      message: state.errorMessage ??
                          'Something went wrong. Please try again.',
                      onRetry: () =>
                          context.read<DashboardCubit>().loadDashboard(),
                    );
                  }

                  final summary = state.summary;
                  if (summary == null) {
                    return const LoadingView(message: 'Loading your month...');
                  }

                  return RefreshIndicator(
                    onRefresh: () => context.read<DashboardCubit>().refresh(),
                    child: _DashboardContent(
                      state: state,
                      summary: summary,
                      onOpenTransactionsTab: widget.onOpenTransactionsTab,
                      onOpenBudgets: widget.onOpenBudgets,
                      onOpenAnalytics: widget.onOpenAnalytics,
                    ),
                  );
                },
              ),
            ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.state,
    required this.summary,
    this.onOpenTransactionsTab,
    this.onOpenBudgets,
    this.onOpenAnalytics,
  });

  final DashboardState state;
  final DashboardSummaryModel summary;
  final VoidCallback? onOpenTransactionsTab;
  final VoidCallback? onOpenBudgets;
  final VoidCallback? onOpenAnalytics;

  @override
  Widget build(BuildContext context) {
    final budgetProgress = summary.budgetProgress;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        if (state.hasStaleDataNotice) ...[
          _StaleDataNotice(
            message: state.errorMessage,
            onRetry: () => context.read<DashboardCubit>().refresh(),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        DashboardHeader(summary: summary, isRefreshing: state.isRefreshing),
        const SizedBox(height: AppSpacing.md),
        MonthlySummaryCard(summary: summary),
        if (summary.isIncomplete) ...[
          const SizedBox(height: AppSpacing.sm + 4),
          PendingConversionNotice(pendingCount: summary.pendingCount),
        ],
        const SizedBox(height: AppSpacing.sm + 4),
        if (budgetProgress != null)
          BudgetProgressCard(
            progress: budgetProgress,
            onTap: onOpenBudgets,
          )
        else
          BudgetCtaCard(
            onSetBudget:
                onOpenBudgets ?? () => AppNavigator.toBudgets(context),
          ),
        const SizedBox(height: AppSpacing.md),
        if (summary.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.lg),
            child: EmptyStateView(
              icon: Icons.receipt_long_outlined,
              title:
                  'No expenses in ${AppDateUtils.formatMonthLabel(summary.monthKey)}',
              message: 'Add your first expense to see this month add up here.',
              actionLabel: 'Add expense',
              onAction: () => AppNavigator.toAddExpense(context),
            ),
          )
        else ...[
          CategorySummaryCard(summary: summary),
          const SizedBox(height: AppSpacing.md),
          QuickActionsRow(
            onOpenBudgets: onOpenBudgets,
            onOpenAnalytics: onOpenAnalytics,
          ),
          const SizedBox(height: AppSpacing.md),
          _RecentSection(
            summary: summary,
            onViewAll: onOpenTransactionsTab,
          ),
        ],
      ],
    );
  }
}

/// "Recent expenses" plus the five newest rows (DASH-04).
class _RecentSection extends StatelessWidget {
  const _RecentSection({
    required this.summary,
    this.onViewAll,
  });

  final DashboardSummaryModel summary;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final transactions = summary.recentTransactions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Recent expenses',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (onViewAll != null)
              TextButton(
                onPressed: onViewAll,
                child: const Text('View all'),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        for (final transaction in transactions)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: TransactionCard(
              transaction: transaction,
              category: summary.categoryFor(transaction.categoryId),
              onTap: () => AppNavigator.toExpenseDetails(context, transaction),
            ),
          ),
      ],
    );
  }
}

/// Bar shown when a refresh failed but earlier numbers are still on screen.
class _StaleDataNotice extends StatelessWidget {
  const _StaleDataNotice({
    this.message,
    this.onRetry,
  });

  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: AppColors.softTint(AppColors.warning, isDark: isDark),
        borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 18,
            color: AppColors.warning,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message == null
                  ? "Showing saved data. Couldn't refresh just now."
                  : 'Showing saved data. $message',
              style: theme.textTheme.bodySmall?.copyWith(
                color: isDark
                    ? const Color(0xFFFBBF24)
                    : const Color(0xFF92400E),
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
