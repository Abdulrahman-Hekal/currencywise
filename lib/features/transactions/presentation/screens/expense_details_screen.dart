import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/app_dependencies.dart';
import '../../../../app/navigation/app_navigator.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/money_utils.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/widgets/category_icon_badge.dart';
import '../../../../shared/widgets/confirmation_dialog.dart';
import '../../../../shared/widgets/error_state_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../cubit/expense_details_cubit.dart';
import '../cubit/expense_details_state.dart';

/// Single expense detail screen showing original amount, base equivalent,
/// exchange-rate snapshot, and edit/delete actions (PRD Section 6.2 & 11.3).
///
/// Owned by Member 5 (Expense Management Developer).
class ExpenseDetailsScreen extends StatelessWidget {
  const ExpenseDetailsScreen({super.key, required this.transaction});

  final TransactionModel transaction;

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();
    return BlocProvider<ExpenseDetailsCubit>(
      create: (_) => ExpenseDetailsCubit(
        transactionRepository: dependencies.transactionRepository,
        categoryRepository: dependencies.categoryRepository,
        exchangeRateRepository: dependencies.exchangeRateRepository,
        refreshBus: dependencies.refreshBus,
        initialTransaction: transaction,
      )..load(),
      child: const _ExpenseDetailsView(),
    );
  }
}

class _ExpenseDetailsView extends StatefulWidget {
  const _ExpenseDetailsView();

  @override
  State<_ExpenseDetailsView> createState() => _ExpenseDetailsViewState();
}

class _ExpenseDetailsViewState extends State<_ExpenseDetailsView> {
  ExpenseDetailsCubit get _cubit => context.read<ExpenseDetailsCubit>();

  Future<void> _edit(TransactionModel transaction) async {
    await AppNavigator.toEditExpense(context, transaction);
    if (!mounted) return;
    await _cubit.load();
  }

  Future<void> _delete(TransactionModel transaction) async {
    final confirmed = await ConfirmationDialog.show(
      context,
      title: 'Delete this expense?',
      message: '"${transaction.title}" will be removed from your history and '
          'from every total. This cannot be undone.',
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
      isDestructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed || !mounted) return;
    await _cubit.deleteExpense();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ExpenseDetailsCubit, ExpenseDetailsState>(
      listenWhen: (previous, current) =>
          previous.status != current.status ||
          current.message != null ||
          (current.failure != null && previous.failure != current.failure),
      listener: (context, state) {
        if (state.isDeleted) {
          final messenger = ScaffoldMessenger.of(context);
          final title = state.transaction?.title;
          Navigator.of(context).pop();
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  title == null ? 'Expense deleted.' : '"$title" deleted.',
                ),
              ),
            );
          return;
        }
        final message = state.message ?? state.failure?.userMessage;
        if (message != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(message)));
        }
      },
      builder: (context, state) {
        final transaction = state.transaction;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Expense Details'),
            actions: [
              if (transaction != null)
                IconButton(
                  tooltip: 'Edit expense',
                  onPressed: () => unawaited(_edit(transaction)),
                  icon: const Icon(Icons.edit_outlined),
                ),
              if (transaction != null)
                IconButton(
                  tooltip: 'Delete expense',
                  onPressed: state.isDeleting
                      ? null
                      : () => unawaited(_delete(transaction)),
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
            ],
          ),
          body: _buildBody(context, state),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, ExpenseDetailsState state) {
    final transaction = state.transaction;
    if (transaction == null) {
      if (state.isLoading) {
        return const LoadingView(message: 'Loading this expense...');
      }
      return ErrorStateView(
        title: 'Expense unavailable',
        message:
            state.failure?.userMessage ?? 'This expense could not be loaded.',
        onRetry: () => _cubit.load(),
      );
    }

    final theme = Theme.of(context);
    final category = state.category;
    final baseEquivalent = transaction.isSameCurrency ||
            transaction.baseAmountMinor == null
        ? null
        : MoneyUtils.formatMinorUnits(
            transaction.baseAmountMinor!,
            currencyCode: transaction.baseCurrencyCode,
            fractionDigits: transaction.baseFractionDigits,
          );

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xl,
      ),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CategoryIconBadge(
                      iconKey: category?.iconKey ?? 'category',
                      colorHex: category?.colorHex ?? '#64748B',
                      semanticLabel: category?.name ?? 'Other',
                    ),
                    const SizedBox(width: AppSpacing.sm + 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            transaction.title,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            category?.name ?? 'Other',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  MoneyUtils.formatMinorUnits(
                    transaction.amountMinor,
                    currencyCode: transaction.currencyCode,
                    fractionDigits: transaction.fractionDigits,
                  ),
                  style: theme.textTheme.headlineMedium,
                ),
                if (baseEquivalent != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '≈ $baseEquivalent',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                _ConversionStatusBadge(transaction: transaction),
              ],
            ),
          ),
        ),
        if (transaction.isPending) ...[
          const SizedBox(height: AppSpacing.md),
          _PendingConversionNotice(
            isRetrying: state.isRetryingConversion,
            onRetry: () => unawaited(_cubit.retryConversion()),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        Card(
          child: Column(
            children: [
              _DetailRow(
                icon: Icons.event_outlined,
                label: 'Transaction date',
                value: AppDateUtils.formatDisplayDate(transaction.occurredOn),
              ),
              _DetailRow(
                icon: Icons.payments_outlined,
                label: 'Original currency',
                value: transaction.currencyCode,
              ),
              _DetailRow(
                icon: Icons.account_balance_wallet_outlined,
                label: 'Base currency',
                value: transaction.baseCurrencyCode,
              ),
              _DetailRow(
                icon: Icons.swap_horiz_rounded,
                label: 'Exchange rate',
                value: transaction.isSameCurrency
                    ? '1 (same as base currency)'
                    : transaction.fxRate == null
                        ? 'Not available yet'
                        : '1 ${transaction.currencyCode} = '
                            '${transaction.fxRate} '
                            '${transaction.baseCurrencyCode}',
              ),
              if (!transaction.isSameCurrency)
                _DetailRow(
                  icon: Icons.currency_exchange_rounded,
                  label: 'Rate date',
                  value: transaction.fxRateDate == null
                      ? '-'
                      : AppDateUtils.toIsoDateString(transaction.fxRateDate!),
                ),
              if (!transaction.isSameCurrency)
                _DetailRow(
                  icon: Icons.cloud_outlined,
                  label: 'Rate provider',
                  value: transaction.fxProvider ?? '-',
                ),
              _DetailRow(
                icon: Icons.notes_rounded,
                label: 'Note',
                value: transaction.note ?? '-',
                isLast: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => unawaited(_edit(transaction)),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.error,
                  foregroundColor: theme.colorScheme.onError,
                ),
                onPressed: state.isDeleting
                    ? null
                    : () => unawaited(_delete(transaction)),
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Delete'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'The original amount and currency never change when exchange rates '
          'are refreshed later.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _ConversionStatusBadge extends StatelessWidget {
  const _ConversionStatusBadge({required this.transaction});

  final TransactionModel transaction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final converted = transaction.isConverted;
    final color = converted ? AppColors.success : AppColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.softTint(color, isDark: isDark),
        borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            converted ? Icons.check_circle_rounded : Icons.schedule_rounded,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 5),
          Text(
            converted ? 'Converted to base currency' : 'Conversion pending',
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

class _PendingConversionNotice extends StatelessWidget {
  const _PendingConversionNotice({
    required this.isRetrying,
    required this.onRetry,
  });

  final bool isRetrying;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.softTint(AppColors.warning, isDark: isDark),
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 18,
                color: AppColors.warning,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'This expense is not counted in your base-currency totals '
                  'until a rate is available.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.warning,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonal(
              onPressed: isRetrying ? null : onRetry,
              child: isRetrying
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Retry conversion'),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm + 4,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.sm + 4),
              Expanded(
                child: Text(label, style: theme.textTheme.bodyMedium),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.right,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!isLast) const Divider(height: 1, indent: 50),
      ],
    );
  }
}
