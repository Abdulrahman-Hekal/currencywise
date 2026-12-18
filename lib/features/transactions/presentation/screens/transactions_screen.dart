import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/app_dependencies.dart';
import '../../../../app/navigation/app_navigator.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/money_utils.dart';
import '../../../../shared/models/category_model.dart';
import '../../../../shared/models/transaction_filter.dart';
import '../../../../shared/models/transaction_model.dart';
import '../../../../shared/widgets/empty_state_view.dart';
import '../../../../shared/widgets/error_state_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../../../shared/widgets/transaction_card.dart';
import '../cubit/transactions_cubit.dart';
import '../cubit/transactions_state.dart';

/// Expense history tab with search, category/currency/date filters,
/// sorting, and date-grouped expense cards.
class TransactionsScreen extends StatelessWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();

    return BlocProvider<TransactionsCubit>(
      create: (_) => TransactionsCubit(
        transactionRepository: dependencies.transactionRepository,
        categoryRepository: dependencies.categoryRepository,
        refreshBus: dependencies.refreshBus,
      )..loadTransactions(),
      child: const _TransactionsView(),
    );
  }
}

class _TransactionsView extends StatefulWidget {
  const _TransactionsView();

  @override
  State<_TransactionsView> createState() => _TransactionsViewState();
}

class _TransactionsViewState extends State<_TransactionsView> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  TransactionsCubit get _cubit => context.read<TransactionsCubit>();

  Future<void> _openAddExpense() async {
    await AppNavigator.toAddExpense(context);
  }

  Future<void> _openDetails(TransactionModel transaction) async {
    await AppNavigator.toExpenseDetails(context, transaction);
  }

  Future<void> _pickCategory(TransactionsState state) async {
    final selected = await showModalBottomSheet<String?>(
      context: context,
      useSafeArea: true,
      builder: (sheetContext) => _CategoryFilterSheet(
        categories: state.categories,
        selectedCategoryId: state.filter.categoryId,
      ),
    );

    if (!mounted || selected == null) return;

    await _cubit.applyCategoryFilter(
      selected == _allFilterValue ? null : selected,
    );
  }

  Future<void> _pickCurrency(TransactionsState state) async {
    final codes = state.availableCurrencyCodes;

    if (codes.isEmpty) return;

    final selected = await showModalBottomSheet<String?>(
      context: context,
      useSafeArea: true,
      builder: (sheetContext) => _CurrencyFilterSheet(
        currencyCodes: codes,
        selectedCurrencyCode: state.filter.currencyCode,
      ),
    );

    if (!mounted || selected == null) return;

    await _cubit.applyCurrencyFilter(
      selected == _allFilterValue ? null : selected,
    );
  }

  Future<void> _pickDateRange(TransactionsState state) async {
    final now = DateTime.now();

    final startDate = state.filter.startDate;
    final endDate = state.filter.endDate;

    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year + 5),
      initialDateRange: startDate != null && endDate != null
          ? DateTimeRange(start: startDate, end: endDate)
          : null,
      helpText: 'Filter by date range',
    );

    if (!mounted || range == null) return;

    await _cubit.applyDateRange(range.start, range.end);
  }

  String _dateFilterLabel(TransactionsState state) {
    final start = state.filter.startDate;
    final end = state.filter.endDate;

    if (start == null && end == null) {
      return 'Date';
    }

    if (start != null && end != null) {
      return '${AppDateUtils.formatDisplayDate(start)}'
          ' - ${AppDateUtils.formatDisplayDate(end)}';
    }

    if (start != null) {
      return 'From ${AppDateUtils.formatDisplayDate(start)}';
    }

    return 'Until ${AppDateUtils.formatDisplayDate(end!)}';
  }

  String _dayLabel(DateTime day) {
    final now = DateTime.now();

    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    if (day == today) return 'Today';
    if (day == yesterday) return 'Yesterday';

    return AppDateUtils.formatDisplayDate(day);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<TransactionsCubit, TransactionsState>(
      listenWhen: (previous, current) =>
          current.actionMessage != null ||
          (current.failure != null && previous.failure != current.failure) ||
          previous.filter.searchQuery != current.filter.searchQuery,
      listener: (context, state) {
        // Keep the visible search field synchronized with the Cubit's
        // search filter, especially after clearing all filters.
        if (_searchController.text != state.filter.searchQuery) {
          _searchController.value = TextEditingValue(
            text: state.filter.searchQuery,
            selection: TextSelection.collapsed(
              offset: state.filter.searchQuery.length,
            ),
          );
        }

        final message = state.actionMessage ?? state.failure?.userMessage;

        if (message == null) return;

        final messenger = ScaffoldMessenger.of(context);

        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));

        if (state.actionMessage != null) {
          _cubit.clearActionMessage();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Transactions'),
          actions: [
            BlocBuilder<TransactionsCubit, TransactionsState>(
              buildWhen: (previous, current) =>
                  previous.filter.sortOrder != current.filter.sortOrder,
              builder: (context, state) {
                return PopupMenuButton<TransactionSortOrder>(
                  icon: const Icon(Icons.sort_rounded),
                  tooltip: 'Sort expenses',
                  initialValue: state.filter.sortOrder,
                  onSelected: (order) {
                    unawaited(_cubit.applySortOrder(order));
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: TransactionSortOrder.newest,
                      child: Text('Newest first'),
                    ),
                    PopupMenuItem(
                      value: TransactionSortOrder.oldest,
                      child: Text('Oldest first'),
                    ),
                    PopupMenuItem(
                      value: TransactionSortOrder.highestAmount,
                      child: Text('Highest amount'),
                    ),
                    PopupMenuItem(
                      value: TransactionSortOrder.lowestAmount,
                      child: Text('Lowest amount'),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
        floatingActionButton: BlocBuilder<TransactionsCubit, TransactionsState>(
          buildWhen: (previous, current) =>
              previous.hasAnyTransaction != current.hasAnyTransaction,
          builder: (context, state) {
            if (!state.hasAnyTransaction) return const SizedBox.shrink();

            return FloatingActionButton(
              key: const Key('transactions_add_button'),
              heroTag: 'transactions_add_expense_fab',
              tooltip: 'Add expense',
              onPressed: () => unawaited(_openAddExpense()),
              child: const Icon(Icons.add_rounded),
            );
          },
        ),
        body: BlocBuilder<TransactionsCubit, TransactionsState>(
          builder: (context, state) {
            if (state.isLoading && !state.hasVisibleTransactions) {
              return const LoadingView(message: 'Loading your expenses...');
            }

            if (state.status == TransactionsStatus.failure) {
              return ErrorStateView(
                title: 'Could not load expenses',
                message:
                    state.failure?.userMessage ??
                    'Something went wrong. Please try again.',
                onRetry: () => _cubit.loadTransactions(),
              );
            }

            return Column(
              children: [
                _SearchField(
                  controller: _searchController,
                  onChanged: (value) {
                    unawaited(_cubit.applySearchQuery(value));
                  },
                  onClear: () {
                    _searchController.clear();
                    unawaited(_cubit.applySearchQuery(''));
                  },
                ),
                _FilterBar(
                  state: state,
                  dateLabel: _dateFilterLabel(state),
                  onCategoryTap: () => _pickCategory(state),
                  onCurrencyTap: () => _pickCurrency(state),
                  onDateTap: () => _pickDateRange(state),
                  onClearFilters: () => _cubit.clearFilters(),
                ),
                const SizedBox(height: AppSpacing.xs),
                Expanded(child: _buildContent(state)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildContent(TransactionsState state) {
    if (!state.hasAnyTransaction) {
      return EmptyStateView(
        icon: Icons.receipt_long_rounded,
        title: 'No expenses yet',
        message: 'Add your first expense to start tracking your spending.',
        actionLabel: 'Add Expense',
        onAction: _openAddExpense,
      );
    }

    if (!state.hasVisibleTransactions) {
      return EmptyStateView(
        icon: Icons.search_off_rounded,
        title: 'No matching expenses',
        message: state.hasActiveFilters
            ? 'No expense matches this search and filter combination. '
                  'Try a different search or clear the filters.'
            : 'No expense matches this search.',
        actionLabel: state.hasActiveFilters ? 'Clear filters' : null,
        onAction: state.hasActiveFilters ? () => _cubit.clearFilters() : null,
      );
    }

    final showDayHeaders =
        state.filter.sortOrder == TransactionSortOrder.newest ||
        state.filter.sortOrder == TransactionSortOrder.oldest;

    return RefreshIndicator(
      onRefresh: () => _cubit.loadTransactions(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          96,
        ),
        children: [
          _ListSummary(state: state),
          const SizedBox(height: AppSpacing.sm),
          if (!showDayHeaders)
            for (final transaction in state.transactions)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _buildCard(state, transaction),
              )
          else
            for (final group in state.groupedByDay) ...[
              Padding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.sm,
                  bottom: AppSpacing.xs,
                ),
                child: Text(
                  _dayLabel(group.day),
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              for (final transaction in group.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _buildCard(state, transaction),
                ),
            ],
        ],
      ),
    );
  }

  Widget _buildCard(TransactionsState state, TransactionModel transaction) {
    return TransactionCard(
      transaction: transaction,
      category: state.categoryFor(transaction.categoryId),
      onTap: () => _openDetails(transaction),
    );
  }
}

const String _allFilterValue = '__all__';

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: TextField(
        key: const Key('transactions_search_field'),
        controller: controller,
        textInputAction: TextInputAction.search,
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: 'Search by title or note',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              if (value.text.isEmpty) {
                return const SizedBox.shrink();
              }

              return IconButton(
                icon: const Icon(Icons.clear_rounded),
                tooltip: 'Clear search',
                onPressed: onClear,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.state,
    required this.dateLabel,
    required this.onCategoryTap,
    required this.onCurrencyTap,
    required this.onDateTap,
    required this.onClearFilters,
  });

  final TransactionsState state;
  final String dateLabel;
  final VoidCallback onCategoryTap;
  final VoidCallback onCurrencyTap;
  final VoidCallback onDateTap;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final category = state.filter.categoryId == null
        ? null
        : state.categoryFor(state.filter.categoryId!);

    final hasCategoryFilter = state.filter.categoryId != null;
    final hasCurrencyFilter = state.filter.currencyCode != null;
    final hasDateFilter =
        state.filter.startDate != null || state.filter.endDate != null;

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        children: [
          FilterChip(
            avatar: const Icon(Icons.category_outlined, size: 18),
            label: Text(category?.name ?? 'Category'),
            selected: hasCategoryFilter,
            showCheckmark: false,
            onSelected: (_) => onCategoryTap(),
          ),
          const SizedBox(width: AppSpacing.sm),
          FilterChip(
            avatar: const Icon(Icons.payments_outlined, size: 18),
            label: Text(state.filter.currencyCode ?? 'Currency'),
            selected: hasCurrencyFilter,
            showCheckmark: false,
            onSelected: (_) => onCurrencyTap(),
          ),
          const SizedBox(width: AppSpacing.sm),
          FilterChip(
            avatar: const Icon(Icons.event_outlined, size: 18),
            label: Text(hasDateFilter ? dateLabel : 'Date'),
            selected: hasDateFilter,
            showCheckmark: false,
            onSelected: (_) => onDateTap(),
          ),
          if (state.hasActiveFilters) ...[
            const SizedBox(width: AppSpacing.sm),
            ActionChip(
              avatar: const Icon(Icons.filter_alt_off_outlined, size: 18),
              label: const Text('Clear'),
              onPressed: onClearFilters,
            ),
          ],
        ],
      ),
    );
  }
}

class _ListSummary extends StatelessWidget {
  const _ListSummary({required this.state});

  final TransactionsState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final count = state.transactions.length;

    final totals = state.convertedTotalsByBaseCurrency;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                count == 1 ? '1 expense' : '$count expenses',
                style: theme.textTheme.titleSmall,
              ),
            ),
            if (state.pendingCount > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.softTint(AppColors.warning, isDark: isDark),
                  borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
                ),
                child: Text(
                  '${state.pendingCount} pending',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        if (totals.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            alignment: WrapAlignment.end,
            children: [
              for (final entry in totals.entries)
                Text(
                  MoneyUtils.formatMinorUnits(
                    entry.value,
                    currencyCode: entry.key,
                    fractionDigits: state.baseFractionDigitsFor(entry.key),
                  ),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _CategoryFilterSheet extends StatelessWidget {
  const _CategoryFilterSheet({
    required this.categories,
    required this.selectedCategoryId,
  });

  final List<CategoryModel> categories;
  final String? selectedCategoryId;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            title: const Text('All categories'),
            trailing: selectedCategoryId == null
                ? const Icon(Icons.check_rounded)
                : null,
            onTap: () {
              Navigator.of(context).pop(_allFilterValue);
            },
          ),
          const Divider(height: 1),
          for (final category in categories)
            ListTile(
              title: Text(category.name),
              trailing: category.id == selectedCategoryId
                  ? const Icon(Icons.check_rounded)
                  : null,
              onTap: () {
                Navigator.of(context).pop(category.id);
              },
            ),
        ],
      ),
    );
  }
}

class _CurrencyFilterSheet extends StatelessWidget {
  const _CurrencyFilterSheet({
    required this.currencyCodes,
    required this.selectedCurrencyCode,
  });

  final List<String> currencyCodes;
  final String? selectedCurrencyCode;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            title: const Text('All currencies'),
            trailing: selectedCurrencyCode == null
                ? const Icon(Icons.check_rounded)
                : null,
            onTap: () {
              Navigator.of(context).pop(_allFilterValue);
            },
          ),
          const Divider(height: 1),
          for (final code in currencyCodes)
            ListTile(
              title: Text(code),
              trailing: code == selectedCurrencyCode
                  ? const Icon(Icons.check_rounded)
                  : null,
              onTap: () {
                Navigator.of(context).pop(code);
              },
            ),
        ],
      ),
    );
  }
}
