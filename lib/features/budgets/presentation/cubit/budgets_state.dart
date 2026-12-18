import 'package:equatable/equatable.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../shared/models/budget_model.dart';
import '../../../../shared/models/category_model.dart';

enum BudgetsStatus { initial, loading, loaded, failure }

class BudgetsState extends Equatable {
  const BudgetsState({
    required this.monthKey,
    this.status = BudgetsStatus.initial,
    this.progress = const <BudgetProgressModel>[],
    this.categories = const <CategoryModel>[],
    this.failure,
    this.actionMessage,
  });

  final String monthKey;
  final BudgetsStatus status;
  final List<BudgetProgressModel> progress;
  final List<CategoryModel> categories;
  final AppFailure? failure;

  /// One-shot message for the screen to show in a SnackBar.
  final String? actionMessage;

  int get exceededCount =>
      progress.where((p) => p.alertLevel == BudgetAlertLevel.exceeded).length;

  int get nearLimitCount =>
      progress.where((p) => p.alertLevel == BudgetAlertLevel.nearLimit).length;

  int get pendingCount =>
      progress.fold(0, (sum, p) => sum + p.pendingExpenseCount);

  BudgetsState copyWith({
    String? monthKey,
    BudgetsStatus? status,
    List<BudgetProgressModel>? progress,
    List<CategoryModel>? categories,
    AppFailure? Function()? failure,
    String? Function()? actionMessage,
  }) {
    return BudgetsState(
      monthKey: monthKey ?? this.monthKey,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      categories: categories ?? this.categories,
      failure: failure != null ? failure() : this.failure,
      actionMessage:
          actionMessage != null ? actionMessage() : this.actionMessage,
    );
  }

  @override
  List<Object?> get props =>
      [monthKey, status, progress, categories, failure, actionMessage];
}
