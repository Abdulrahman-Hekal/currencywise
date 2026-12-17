
import 'package:equatable/equatable.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../shared/models/category_model.dart';
import '../../../../shared/models/transaction_filter.dart';
import '../../../../shared/models/transaction_model.dart';

/// Load status for the expense history list.
enum TransactionsStatus {
  initial,
  loading,
  loaded,
  failure,
}

/// State for the Transactions tab.
class TransactionsState extends Equatable {
  const TransactionsState({
    this.status = TransactionsStatus.initial,
    this.transactions = const <TransactionModel>[],
    this.categories = const <CategoryModel>[],
    this.availableCurrencyCodes = const <String>[],
    this.filter = const TransactionFilter(),
    this.totalTransactionCount = 0,
    this.isDeleting = false,
    this.failure,
    this.actionMessage,
  });

  final TransactionsStatus status;

  final List<TransactionModel> transactions;

  final List<CategoryModel> categories;

  /// Currency options from all saved transactions, not just filtered ones.
  final List<String> availableCurrencyCodes;

  final TransactionFilter filter;

  /// Total number of saved expenses, ignoring active filters.
  final int totalTransactionCount;

  final bool isDeleting;

  final AppFailure? failure;

  /// One-shot message for the screen to show in a SnackBar.
  final String? actionMessage;

  bool get isLoading => status == TransactionsStatus.loading;

  bool get hasVisibleTransactions => transactions.isNotEmpty;

  bool get hasAnyTransaction => totalTransactionCount > 0;

  bool get hasActiveFilters => filter.hasActiveFilters;

  int get pendingCount =>
      transactions.where((transaction) => transaction.isPending).length;

  /// Converted totals grouped by their stored base currency.
  ///
  /// Different currencies must never be added together.
  Map<String, int> get convertedTotalsByBaseCurrency {
    final totals = <String, int>{};

    for (final transaction in transactions) {
      if (!transaction.isConverted) continue;

      final currencyCode =
          transaction.baseCurrencyCode.toUpperCase();

      totals.update(
        currencyCode,
        (current) => current + transaction.baseAmountMinor!,
        ifAbsent: () => transaction.baseAmountMinor!,
      );
    }

    return totals;
  }

  /// Gets the stored fraction digits for a particular base currency.
  int? baseFractionDigitsFor(String currencyCode) {
    for (final transaction in transactions) {
      if (transaction.isConverted &&
          transaction.baseCurrencyCode.toUpperCase() ==
              currencyCode.toUpperCase()) {
        return transaction.baseFractionDigits;
      }
    }

    return null;
  }

  CategoryModel? categoryFor(String categoryId) {
    for (final category in categories) {
      if (category.id == categoryId) {
        return category;
      }
    }

    return null;
  }

  /// Visible expenses grouped into consecutive calendar-day sections,
  /// preserving the order returned by the active sort.
  List<({DateTime day, List<TransactionModel> items})> get groupedByDay {
    final groups = <({DateTime day, List<TransactionModel> items})>[];

    for (final transaction in transactions) {
      final day = DateTime(
        transaction.occurredOn.year,
        transaction.occurredOn.month,
        transaction.occurredOn.day,
      );

      if (groups.isNotEmpty && groups.last.day == day) {
        groups.last.items.add(transaction);
      } else {
        groups.add((
          day: day,
          items: <TransactionModel>[transaction],
        ));
      }
    }

    return groups;
  }

  TransactionsState copyWith({
    TransactionsStatus? status,
    List<TransactionModel>? transactions,
    List<CategoryModel>? categories,
    List<String>? availableCurrencyCodes,
    TransactionFilter? filter,
    int? totalTransactionCount,
    bool? isDeleting,
    AppFailure? Function()? failure,
    String? Function()? actionMessage,
  }) {
    return TransactionsState(
      status: status ?? this.status,
      transactions: transactions ?? this.transactions,
      categories: categories ?? this.categories,
      availableCurrencyCodes:
          availableCurrencyCodes ?? this.availableCurrencyCodes,
      filter: filter ?? this.filter,
      totalTransactionCount:
          totalTransactionCount ?? this.totalTransactionCount,
      isDeleting: isDeleting ?? this.isDeleting,
      failure: failure != null ? failure() : this.failure,
      actionMessage:
          actionMessage != null ? actionMessage() : this.actionMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        transactions,
        categories,
        availableCurrencyCodes,
        filter,
        totalTransactionCount,
        isDeleting,
        failure,
        actionMessage,
      ];
}
