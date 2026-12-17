
import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/sync/data_refresh_bus.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../shared/models/transaction_filter.dart';
import '../../../../shared/repositories/category_repository.dart';
import '../../../../shared/repositories/transaction_repository.dart';
import 'transactions_state.dart';

/// Owns the expense history: loading, search, category/currency/date filters,
/// sorting, and deletion.
///
/// The list reloads whenever another screen reports a transaction change
/// through DataRefreshBus.
class TransactionsCubit extends Cubit<TransactionsState> {
   TransactionsCubit({
    required this._transactionRepository,
    required this._categoryRepository,
    required this._refreshBus,
  }) : super(const TransactionsState()) {
    _refreshSubscription = _refreshBus.stream.listen((change) {
      if (change == DataChangeType.transactionChanged ||
          change == DataChangeType.allDataCleared) {
        unawaited(_reloadSilently());
      }
    });
  }

  final TransactionRepository _transactionRepository;
  final CategoryRepository _categoryRepository;
  final DataRefreshBus _refreshBus;

  StreamSubscription<DataChangeType>? _refreshSubscription;

  Timer? _searchDebounce;
  String? _pendingSearchQuery;

  int _fetchRequestId = 0;

  /// Loads the list for the first time or after a retry.
  Future<void> loadTransactions() async {
    if (isClosed) return;

    emit(state.copyWith(
      status: TransactionsStatus.loading,
      failure: () => null,
    ));

    await _fetch();
  }

  /// Applies a search query after a short delay.
  ///
  /// This prevents a database request for every individual keystroke.
  Future<void> applySearchQuery(String query) async {
    if (isClosed) return;

    final currentQuery = _pendingSearchQuery ?? state.filter.searchQuery;

    if (query == currentQuery) return;

    _pendingSearchQuery = query;
    _searchDebounce?.cancel();

    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (isClosed) return;

      final queryToApply = _pendingSearchQuery;
      _pendingSearchQuery = null;

      if (queryToApply == null) return;

      unawaited(
        _applyFilter(
          state.filter.copyWith(searchQuery: queryToApply),
        ),
      );
    });
  }

  /// Filters by category, or clears the category filter when null.
  Future<void> applyCategoryFilter(String? categoryId) async {
    final currentFilter = _currentFilter;

    if (categoryId == currentFilter.categoryId) return;

    await _applyFilter(
      currentFilter.copyWith(categoryId: () => categoryId),
    );
  }

  /// Filters by ISO currency code, or clears the currency filter when null.
  Future<void> applyCurrencyFilter(String? currencyCode) async {
    final normalized = currencyCode?.trim().toUpperCase();
    final currentFilter = _currentFilter;

    if (normalized == currentFilter.currencyCode) return;

    await _applyFilter(
      currentFilter.copyWith(currencyCode: () => normalized),
    );
  }

  /// Filters by an inclusive date range.
  ///
  /// Pass null for either bound to clear that side of the range.
  Future<void> applyDateRange(
    DateTime? startDate,
    DateTime? endDate,
  ) async {
    final currentFilter = _currentFilter;

    await _applyFilter(
      currentFilter.copyWith(
        startDate: () => startDate,
        endDate: () => endDate,
      ),
    );
  }

  /// Changes the sort order.
  Future<void> applySortOrder(TransactionSortOrder sortOrder) async {
    final currentFilter = _currentFilter;

    if (sortOrder == currentFilter.sortOrder) return;

    await _applyFilter(
      currentFilter.copyWith(sortOrder: sortOrder),
    );
  }

  /// Clears search and all filters while preserving the current sort order.
  Future<void> clearFilters() async {
    final currentFilter = _currentFilter;

    if (!currentFilter.hasActiveFilters) return;

    await _applyFilter(currentFilter.cleared());
  }

  /// Deletes an expense after the screen has confirmed the action.
  Future<bool> deleteExpense(String id) async {
    if (isClosed || state.isDeleting) return false;

    emit(state.copyWith(
      isDeleting: true,
      failure: () => null,
      actionMessage: () => null,
    ));

    try {
      final existing =
          await _transactionRepository.getTransactionById(id);

      await _transactionRepository.deleteTransaction(id);

      if (isClosed) return false;

      emit(state.copyWith(
        isDeleting: false,
        actionMessage: () => existing == null
            ? 'Expense deleted.'
            : '"${existing.title}" deleted.',
      ));

      _refreshBus.notify(DataChangeType.transactionChanged);

      return true;
    } catch (error) {
      if (isClosed) return false;

      emit(state.copyWith(
        isDeleting: false,
        failure: () => ErrorMapper.toFailure(error),
      ));

      return false;
    }
  }

  /// Clears a one-shot SnackBar message.
  void clearActionMessage() {
    if (isClosed || state.actionMessage == null) return;

    emit(state.copyWith(actionMessage: () => null));
  }

  /// Includes a search query that is waiting for its debounce timer.
  ///
  /// This ensures that changing another filter does not accidentally lose
  /// the latest text entered by the user.
  TransactionFilter get _currentFilter {
    final pendingQuery = _pendingSearchQuery;

    if (pendingQuery == null) return state.filter;

    return state.filter.copyWith(searchQuery: pendingQuery);
  }

  Future<void> _applyFilter(TransactionFilter filter) async {
    if (isClosed) return;

    _searchDebounce?.cancel();
    _searchDebounce = null;
    _pendingSearchQuery = null;

    emit(state.copyWith(
      filter: filter,
      status: TransactionsStatus.loading,
      failure: () => null,
    ));

    await _fetch();
  }

  Future<void> _reloadSilently() async {
    if (isClosed) return;

    await _fetch();
  }

  /// Fetches the filtered transactions and independently retrieves all
  /// transactions to build the complete currency-filter options.
  ///
  /// A request ID prevents an older request from overwriting newer results.
  Future<void> _fetch() async {
    if (isClosed) return;

    final requestId = ++_fetchRequestId;
    final filter = state.filter;

    try {
      final categories = await _categoryRepository.getCategories();

      final transactions =
          await _transactionRepository.getTransactions(
        filter: filter,
      );

      // Fetch without filters so currency options do not disappear when
      // the user selects a category, currency, or search query.
      final allTransactions =
          await _transactionRepository.getTransactions();

      final total =
          await _transactionRepository.getTransactionCount();

      if (isClosed || requestId != _fetchRequestId) return;

      final currencyCodes = <String>{
        for (final transaction in allTransactions)
          transaction.currencyCode.trim().toUpperCase(),
      }.toList()
        ..sort();

      emit(state.copyWith(
        status: TransactionsStatus.loaded,
        transactions: transactions,
        categories: categories,
        availableCurrencyCodes: currencyCodes,
        totalTransactionCount: total,
        failure: () => null,
      ));
    } catch (error) {
      if (isClosed || requestId != _fetchRequestId) return;

      emit(state.copyWith(
        status: TransactionsStatus.failure,
        failure: () => ErrorMapper.toFailure(error),
      ));
    }
  }

  @override
  Future<void> close() async {
    _searchDebounce?.cancel();
    _pendingSearchQuery = null;

    await _refreshSubscription?.cancel();

    return super.close();
  }
}
