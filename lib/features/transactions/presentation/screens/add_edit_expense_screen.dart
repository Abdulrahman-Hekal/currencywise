
import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/app_dependencies.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/money_utils.dart';
import '../../../../shared/models/category_model.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/widgets/category_icon_badge.dart';
import '../../../../shared/widgets/confirmation_dialog.dart';
import '../../../../shared/widgets/searchable_currency_sheet.dart';
import '../cubit/expense_form_cubit.dart';
import '../cubit/expense_form_state.dart';

/// Add or edit expense form screen.
///
/// Returns true through Navigator.pop(context, true) when an expense is saved.
class AddEditExpenseScreen extends StatelessWidget {
  const AddEditExpenseScreen({
    super.key,
    this.initialTransaction,
  });

  final TransactionModel? initialTransaction;

  bool get isEditing => initialTransaction != null;

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();

    return BlocProvider<ExpenseFormCubit>(
      create: (_) => ExpenseFormCubit(
        transactionRepository: dependencies.transactionRepository,
        categoryRepository: dependencies.categoryRepository,
        exchangeRateRepository: dependencies.exchangeRateRepository,
        preferencesRepository: dependencies.preferencesRepository,
        refreshBus: dependencies.refreshBus,
        initialTransaction: initialTransaction,
      )..initialize(),
      child: _ExpenseFormView(
        isEditing: isEditing,
        initialTransaction: initialTransaction,
      ),
    );
  }
}

class _ExpenseFormView extends StatefulWidget {
  const _ExpenseFormView({
    required this.isEditing,
    required this.initialTransaction,
  });

  final bool isEditing;
  final TransactionModel? initialTransaction;

  @override
  State<_ExpenseFormView> createState() => _ExpenseFormViewState();
}

class _ExpenseFormViewState extends State<_ExpenseFormView> {
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();

    final initial = widget.initialTransaction;

    _titleController = TextEditingController(
      text: initial?.title ?? '',
    );

    _amountController = TextEditingController(
      text: initial == null
          ? ''
          : MoneyUtils.formatMinorUnits(
              initial.amountMinor,
              currencyCode: initial.currencyCode,
              fractionDigits: initial.fractionDigits,
              includeCurrencyCode: false,
            ),
    );

    _noteController = TextEditingController(
      text: initial?.note ?? '',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  ExpenseFormCubit get _cubit => context.read<ExpenseFormCubit>();

  Future<void> _pickCurrency(ExpenseFormState state) async {
    if (state.isSaving || state.currencies.isEmpty) return;

    final picked = await SearchableCurrencySheet.show(
      context,
      currencies: state.currencies,
      selectedCode: state.currencyCode,
      title: 'Expense currency',
    );

    if (!mounted || picked == null) return;

    _cubit.selectCurrency(picked);
  }

  Future<void> _pickDate(ExpenseFormState state) async {
    if (state.isSaving) return;

    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: state.occurredOn,
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year + 5, 12, 31),
      helpText: 'Transaction date',
    );

    if (!mounted || picked == null) return;

    _cubit.updateDate(picked);
  }

  Future<void> _handleClose(ExpenseFormState state) async {
    if (state.isSaving) return;

    if (state.isDirty) {
      final discard = await ConfirmationDialog.show(
        context,
        title: 'Discard changes?',
        message: 'Your edits to this expense will be lost.',
        confirmLabel: 'Discard',
        cancelLabel: 'Keep editing',
        isDestructive: true,
        icon: Icons.delete_outline_rounded,
      );

      if (!discard || !mounted) return;
    }

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ExpenseFormCubit, ExpenseFormState>(
      listenWhen: (previous, current) =>
          previous.status != current.status ||
          (current.failure != null &&
              previous.failure != current.failure),
      listener: (context, state) {
        if (state.status == ExpenseFormStatus.saved) {
          Navigator.of(context).pop(true);
          return;
        }

        // Initialization errors are displayed in the body with a retry
        // button. Save errors are shown as a snackbar.
        if (state.status == ExpenseFormStatus.ready &&
            state.failure != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(state.failure!.userMessage),
              ),
            );
        }
      },
      child: BlocBuilder<ExpenseFormCubit, ExpenseFormState>(
        builder: (context, state) {
          return PopScope(
            canPop: !state.isDirty && !state.isSaving,
            onPopInvokedWithResult: (didPop, _) async {
              if (didPop || state.isSaving) return;

              final discard = await ConfirmationDialog.show(
                context,
                title: 'Discard changes?',
                message: 'Your edits to this expense will be lost.',
                confirmLabel: 'Discard',
                cancelLabel: 'Keep editing',
                isDestructive: true,
                icon: Icons.delete_outline_rounded,
              );

              if (discard && context.mounted) {
                Navigator.of(context).pop();
              }
            },
            child: Scaffold(
              appBar: AppBar(
                title: Text(
                  widget.isEditing ? 'Edit Expense' : 'Add Expense',
                ),
                leading: IconButton(
                  icon: const Icon(Icons.close_rounded),
                  tooltip: 'Close',
                  onPressed: state.isSaving
                      ? null
                      : () => unawaited(_handleClose(state)),
                ),
              ),
              body: _buildBody(context, state),
              bottomNavigationBar: state.status == ExpenseFormStatus.failure
                  ? null
                  : SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.sm,
                          AppSpacing.md,
                          AppSpacing.md,
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: FilledButton(
                            key: const Key('expense_save_button'),
                            onPressed: state.isSaving
                                ? null
                                : () => unawaited(_cubit.saveExpense()),
                            child: state.isSaving
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    widget.isEditing
                                        ? 'Save Changes'
                                        : 'Save Expense',
                                  ),
                          ),
                        ),
                      ),
                    ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, ExpenseFormState state) {
    if (state.status == ExpenseFormStatus.initial) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (state.status == ExpenseFormStatus.failure) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 42,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                state.failure?.userMessage ??
                    'Unable to load the expense form.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton.icon(
                onPressed: () => unawaited(_cubit.initialize()),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    final theme = Theme.of(context);

    return AbsorbPointer(
      absorbing: state.isSaving,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.lg,
        ),
        children: [
          _AmountField(
            controller: _amountController,
            state: state,
            onChanged: _cubit.updateAmount,
            onCurrencyTap: () => unawaited(_pickCurrency(state)),
          ),
          const SizedBox(height: AppSpacing.sm),
          _ConversionPreviewCard(state: state),
          const SizedBox(height: AppSpacing.md),
          TextField(
            key: const Key('expense_title_field'),
            controller: _titleController,
            textInputAction: TextInputAction.next,
            maxLength: AppConstants.maxExpenseTitleLength,
            onChanged: _cubit.updateTitle,
            decoration: InputDecoration(
              labelText: 'Title',
              hintText: 'e.g. Groceries from Carrefour',
              errorText: state.titleError,
              counterText: '',
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _CategorySelector(
            categories: state.categories,
            selectedCategoryId: state.categoryId,
            errorText: state.categoryError,
            onSelected: _cubit.selectCategory,
          ),
          const SizedBox(height: AppSpacing.md),
          _DateField(
            occurredOn: state.occurredOn,
            onTap: () => unawaited(_pickDate(state)),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            key: const Key('expense_note_field'),
            controller: _noteController,
            maxLines: 3,
            maxLength: AppConstants.maxExpenseNoteLength,
            onChanged: _cubit.updateNote,
            decoration: InputDecoration(
              labelText: 'Note (optional)',
              hintText: 'Anything you want to remember about this expense',
              errorText: state.noteError,
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            AppConstants.exchangeRateDisclaimer,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountField extends StatelessWidget {
  const _AmountField({
    required this.controller,
    required this.state,
    required this.onChanged,
    required this.onCurrencyTap,
  });

  final TextEditingController controller;
  final ExpenseFormState state;
  final ValueChanged<String> onChanged;
  final VoidCallback onCurrencyTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Amount',
              style: theme.textTheme.labelLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('expense_amount_field'),
                    controller: controller,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: theme.textTheme.headlineSmall,
                    onChanged: onChanged,
                    decoration: InputDecoration(
                      hintText: '0.00',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      errorText: state.amountError,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                OutlinedButton(
                  onPressed: onCurrencyTap,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(state.currencyCode),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.expand_more_rounded,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ConversionPreviewCard extends StatelessWidget {
  const _ConversionPreviewCard({
    required this.state,
  });

  final ExpenseFormState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final preview = state.preview;

    if (state.isPreviewLoading) {
      return Row(
        children: [
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            'Getting exchange rate...',
            style: theme.textTheme.bodySmall,
          ),
        ],
      );
    }

    if (preview == null) {
      final message = state.previewMessage;

      if (message == null) {
        return const SizedBox.shrink();
      }

      return Container(
        padding: const EdgeInsets.all(AppSpacing.sm + 2),
        decoration: BoxDecoration(
          color: AppColors.softTint(
            AppColors.warning,
            isDark: isDark,
          ),
          borderRadius: BorderRadius.circular(
            AppSpacing.inputRadius,
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.info_outline_rounded,
              size: 18,
              color: AppColors.warning,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                '$message This expense will be saved as pending conversion.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.warning,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final amount = MoneyUtils.formatMinorUnits(
      preview.baseAmountMinor,
      currencyCode: preview.baseCurrencyCode,
      fractionDigits: preview.baseFractionDigits,
    );

    final rateLine = state.isSameAsBaseCurrency
        ? 'Same as your base currency'
        : '1 ${state.currencyCode} = ${preview.fxRate} '
            '${preview.baseCurrencyCode}';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm + 2),
      decoration: BoxDecoration(
        color: AppColors.softTint(
          theme.colorScheme.primary,
          isDark: isDark,
        ),
        borderRadius: BorderRadius.circular(
          AppSpacing.inputRadius,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.swap_horiz_rounded,
            size: 18,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Estimated $amount',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  state.isSameAsBaseCurrency
                      ? rateLine
                      : '$rateLine · rate date '
                          '${AppDateUtils.toIsoDateString(preview.rateDate)}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategorySelector extends StatelessWidget {
  const _CategorySelector({
    required this.categories,
    required this.selectedCategoryId,
    required this.errorText,
    required this.onSelected,
  });

  final List<CategoryModel> categories;
  final String? selectedCategoryId;
  final String? errorText;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Category',
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final category in categories)
              ChoiceChip(
                selected: category.id == selectedCategoryId,
                onSelected: (_) => onSelected(category.id),
                avatar: CategoryIconBadge(
                  iconKey: category.iconKey,
                  colorHex: category.colorHex,
                  size: 22,
                  iconSize: 14,
                ),
                label: Text(category.name),
              ),
          ],
        ),
        if (errorText != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            errorText!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.occurredOn,
    required this.onTap,
  });

  final DateTime occurredOn;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isFuture = AppDateUtils.isFutureDate(occurredOn);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(
        AppSpacing.inputRadius,
      ),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Transaction date',
          prefixIcon: Icon(Icons.event_outlined),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                AppDateUtils.formatDisplayDate(occurredOn),
                style: theme.textTheme.bodyLarge,
              ),
            ),
            if (isFuture)
              Text(
                'Upcoming',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.warning,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
