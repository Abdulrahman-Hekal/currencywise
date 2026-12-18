import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/app_dependencies.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/constants/currency_metadata.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/money_utils.dart';
import '../../../../shared/models/budget_model.dart';
import '../../../../shared/models/category_model.dart';
import '../../../../shared/widgets/budget_progress_card.dart';
import '../../../../shared/widgets/confirmation_dialog.dart';
import '../../../../shared/widgets/empty_state_view.dart';
import '../../../../shared/widgets/error_state_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../cubit/budgets_cubit.dart';
import '../cubit/budgets_state.dart';

/// Monthly overall and category budgets screen (PRD Section 5.5 & 7.7).
///
/// When [embedded] is `true`, this widget is hosted inside [InsightsScreen]
/// and omits a redundant outer [AppBar].
class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key, this.embedded = true});

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();

    return BlocProvider<BudgetsCubit>(
      create: (_) => BudgetsCubit(
        budgetRepository: dependencies.budgetRepository,
        transactionRepository: dependencies.transactionRepository,
        categoryRepository: dependencies.categoryRepository,
        refreshBus: dependencies.refreshBus,
      )..load(),
      child: _BudgetsView(embedded: embedded),
    );
  }
}

class _BudgetsView extends StatelessWidget {
  const _BudgetsView({required this.embedded});

  final bool embedded;

  Future<void> _openForm(
    BuildContext context, {
    BudgetProgressModel? editing,
  }) async {
    final cubit = context.read<BudgetsCubit>();
    final state = cubit.state;
    final currency = editing?.budget.currencyCode ??
        context.read<SettingsCubit>().state.settings.baseCurrencyCode;

    // New budgets can only use scopes that do not have a budget this month.
    final usedScopes = state.progress.map((p) => p.budget.scopeKey).toSet();
    final options = <CategoryModel?>[
      if (!usedScopes.contains(BudgetModel.overallScopeKey)) null,
      for (final c in state.categories)
        if (!usedScopes.contains(c.id)) c,
    ];

    if (editing == null && options.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Every budget for this month already exists.'),
        ),
      );
      return;
    }

    final result = await showDialog<_BudgetFormResult>(
      context: context,
      builder: (_) => _BudgetFormDialog(
        currencyCode: currency,
        editing: editing,
        options: options,
      ),
    );
    if (result == null) return;

    await cubit.saveBudget(
      categoryId: result.categoryId,
      amountMinor: result.amountMinor,
      currencyCode: currency,
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    BudgetProgressModel progress,
  ) async {
    final cubit = context.read<BudgetsCubit>();
    final confirmed = await ConfirmationDialog.show(
      context,
      title: 'Delete budget?',
      message: 'This removes the budget limit. Your expenses are not affected.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (confirmed) {
      await cubit.deleteBudget(progress.budget.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<BudgetsCubit, BudgetsState>(
      listenWhen: (prev, curr) =>
          curr.actionMessage != null &&
          curr.actionMessage != prev.actionMessage,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(state.actionMessage!)));
        context.read<BudgetsCubit>().clearMessage();
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: embedded ? Colors.transparent : null,
          appBar: embedded ? null : AppBar(title: const Text('Budgets')),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: embedded ? 'insights_budgets_add_fab' : 'budgets_add_fab',
            onPressed: () => _openForm(context),
            icon: const Icon(Icons.add),
            label: const Text('Add budget'),
          ),
          body: Column(
            children: [
              _MonthSelector(monthKey: state.monthKey),
              Expanded(child: _content(context, state)),
            ],
          ),
        );
      },
    );
  }

  Widget _content(BuildContext context, BudgetsState state) {
    switch (state.status) {
      case BudgetsStatus.initial:
      case BudgetsStatus.loading:
        return const LoadingView(message: 'Loading budgets...');
      case BudgetsStatus.failure:
        return ErrorStateView(
          message: state.failure?.userMessage ?? 'Could not load budgets.',
          onRetry: () => context.read<BudgetsCubit>().load(),
        );
      case BudgetsStatus.loaded:
        if (state.progress.isEmpty) {
          return EmptyStateView(
            icon: Icons.account_balance_wallet_outlined,
            title:
                'No budgets for ${AppDateUtils.formatMonthLabel(state.monthKey)}',
            message: 'Set a monthly limit to track how much you have spent.',
            actionLabel: 'Add budget',
            onAction: () => _openForm(context),
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            96,
          ),
          children: [
            _WarningBanner(state: state),
            for (final p in state.progress)
              BudgetProgressCard(
                progress: p,
                onTap: () => _openForm(context, editing: p),
                onEdit: () => _openForm(context, editing: p),
                onDelete: () => _confirmDelete(context, p),
              ),
          ],
        );
    }
  }
}

class _MonthSelector extends StatelessWidget {
  const _MonthSelector({required this.monthKey});

  final String monthKey;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BudgetsCubit>();
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'Previous month',
          onPressed: cubit.goToPreviousMonth,
          icon: const Icon(Icons.chevron_left),
        ),
        Text(
          AppDateUtils.formatMonthLabel(monthKey),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        IconButton(
          tooltip: 'Next month',
          onPressed: cubit.goToNextMonth,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}

/// Written warnings for budgets that are nearly or fully used, plus a notice
/// when pending conversions are not yet part of the totals.
class _WarningBanner extends StatelessWidget {
  const _WarningBanner({required this.state});

  final BudgetsState state;

  @override
  Widget build(BuildContext context) {
    final lines = <(Color, IconData, String)>[
      if (state.exceededCount > 0)
        (
          AppColors.danger,
          Icons.error_outline_rounded,
          state.exceededCount == 1
              ? '1 budget is over its limit.'
              : '${state.exceededCount} budgets are over their limit.',
        ),
      if (state.nearLimitCount > 0)
        (
          AppColors.warning,
          Icons.warning_amber_rounded,
          state.nearLimitCount == 1
              ? '1 budget is nearly used up (80% or more).'
              : '${state.nearLimitCount} budgets are nearly used up (80% or more).',
        ),
      if (state.pendingCount > 0)
        (
          Theme.of(context).colorScheme.outline,
          Icons.sync_rounded,
          '${state.pendingCount} expense(s) are still converting and are not '
              'counted yet.',
        ),
    ];

    if (lines.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        children: [
          for (final (color, icon, text) in lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Icon(icon, color: color, size: 18),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(text)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _BudgetFormResult {
  const _BudgetFormResult({
    required this.categoryId,
    required this.amountMinor,
  });

  final String? categoryId;
  final int amountMinor;
}

class _BudgetFormDialog extends StatefulWidget {
  const _BudgetFormDialog({
    required this.currencyCode,
    required this.options,
    this.editing,
  });

  final String currencyCode;
  final List<CategoryModel?> options;
  final BudgetProgressModel? editing;

  @override
  State<_BudgetFormDialog> createState() => _BudgetFormDialogState();
}

class _BudgetFormDialogState extends State<_BudgetFormDialog> {
  late final TextEditingController _amountController;
  late String? _categoryId;
  String? _error;

  int get _fractionDigits =>
      CurrencyMetadataRegistry.fractionDigitsFor(widget.currencyCode);

  @override
  void initState() {
    super.initState();
    final editing = widget.editing;
    _categoryId = editing != null
        ? editing.budget.categoryId
        : widget.options.first?.id;
    _amountController = TextEditingController(
      text: editing == null
          ? ''
          : MoneyUtils.minorUnitsToDecimal(
              editing.budget.amountMinor,
              fractionDigits: _fractionDigits,
            ).toString(),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _submit() {
    final minor = MoneyUtils.parsePositiveAmountToMinorUnits(
      _amountController.text,
      fractionDigits: _fractionDigits,
    );
    if (minor == null) {
      setState(() => _error =
          'Enter an amount greater than zero (up to $_fractionDigits decimals).');
      return;
    }
    Navigator.of(context).pop(
      _BudgetFormResult(categoryId: _categoryId, amountMinor: minor),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.editing;

    return AlertDialog(
      title: Text(editing == null ? 'New budget' : 'Edit budget'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (editing == null)
            DropdownButtonFormField<String?>(
              initialValue: _categoryId,
              decoration: const InputDecoration(labelText: 'Budget for'),
              items: [
                for (final option in widget.options)
                  DropdownMenuItem<String?>(
                    value: option?.id,
                    child: Text(option?.name ?? 'Overall monthly budget'),
                  ),
              ],
              onChanged: (value) => setState(() => _categoryId = value),
            )
          else
            Align(
              alignment: Alignment.centerLeft,
              child: Text(editing.category?.name ?? 'Overall monthly budget'),
            ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _amountController,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Monthly limit (${widget.currencyCode})',
              errorText: _error,
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }
}
