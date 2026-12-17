import 'package:equatable/equatable.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../shared/models/category_model.dart';
import '../../../../shared/models/transaction_model.dart';

/// Lifecycle of the single-expense details screen (PRD Section 6.2).
enum ExpenseDetailsStatus {
  initial,
  loading,
  loaded,
  deleting,
  deleted,
  failure,
}

/// State for [ExpenseDetailsCubit]: the expense as stored, its category, and
/// the status of delete and retry-conversion actions.
class ExpenseDetailsState extends Equatable {
  const ExpenseDetailsState({
    this.status = ExpenseDetailsStatus.initial,
    this.transaction,
    this.category,
    this.isRetryingConversion = false,
    this.failure,
    this.message,
  });

  final ExpenseDetailsStatus status;
  final TransactionModel? transaction;
  final CategoryModel? category;
  final bool isRetryingConversion;
  final AppFailure? failure;
  final String? message;

  bool get isLoading => status == ExpenseDetailsStatus.loading;

  bool get isDeleting => status == ExpenseDetailsStatus.deleting;

  bool get isDeleted => status == ExpenseDetailsStatus.deleted;

  bool get isPendingConversion => transaction?.isPending ?? false;

  ExpenseDetailsState copyWith({
    ExpenseDetailsStatus? status,
    TransactionModel? Function()? transaction,
    CategoryModel? Function()? category,
    bool? isRetryingConversion,
    AppFailure? Function()? failure,
    String? Function()? message,
  }) {
    return ExpenseDetailsState(
      status: status ?? this.status,
      transaction: transaction != null ? transaction() : this.transaction,
      category: category != null ? category() : this.category,
      isRetryingConversion:
          isRetryingConversion ?? this.isRetryingConversion,
      failure: failure != null ? failure() : this.failure,
      message: message != null ? message() : this.message,
    );
  }

  @override
  List<Object?> get props => [
        status,
        transaction,
        category,
        isRetryingConversion,
        failure,
        message,
      ];
}
