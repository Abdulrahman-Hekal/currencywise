import 'package:equatable/equatable.dart';

import 'transaction_model.dart';

enum TransactionSortOrder {
  newest,
  oldest,
  highestAmount,
  lowestAmount,
}

/// Search, filter, and sort specification for transaction queries (EXP-10..EXP-13).
class TransactionFilter extends Equatable {
  const TransactionFilter({
    this.searchQuery = '',
    this.categoryId,
    this.currencyCode,
    this.startDate,
    this.endDate,
    this.conversionStatus,
    this.sortOrder = TransactionSortOrder.newest,
  });

  final String searchQuery;
  final String? categoryId;
  final String? currencyCode;
  final DateTime? startDate;
  final DateTime? endDate;
  final ConversionStatus? conversionStatus;
  final TransactionSortOrder sortOrder;

  bool get hasActiveFilters =>
      searchQuery.trim().isNotEmpty ||
      categoryId != null ||
      currencyCode != null ||
      startDate != null ||
      endDate != null ||
      conversionStatus != null;

  TransactionFilter copyWith({
    String? searchQuery,
    String? Function()? categoryId,
    String? Function()? currencyCode,
    DateTime? Function()? startDate,
    DateTime? Function()? endDate,
    ConversionStatus? Function()? conversionStatus,
    TransactionSortOrder? sortOrder,
  }) {
    return TransactionFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      categoryId: categoryId != null ? categoryId() : this.categoryId,
      currencyCode: currencyCode != null ? currencyCode() : this.currencyCode,
      startDate: startDate != null ? startDate() : this.startDate,
      endDate: endDate != null ? endDate() : this.endDate,
      conversionStatus:
          conversionStatus != null ? conversionStatus() : this.conversionStatus,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  TransactionFilter cleared() {
    return TransactionFilter(sortOrder: sortOrder);
  }

  @override
  List<Object?> get props => [
        searchQuery,
        categoryId,
        currencyCode,
        startDate,
        endDate,
        conversionStatus,
        sortOrder,
      ];
}
