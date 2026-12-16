import 'package:equatable/equatable.dart';

import 'category_model.dart';

/// Monthly budget persisted in the SQLite `budgets` table.
class BudgetModel extends Equatable {
  const BudgetModel({
    required this.id,
    required this.monthKey,
    required this.scopeKey,
    this.categoryId,
    required this.amountMinor,
    required this.currencyCode,
    required this.createdAt,
    required this.updatedAt,
  });

  static const String overallScopeKey = 'overall';

  final String id;
  final String monthKey;
  final String scopeKey;
  final String? categoryId;
  final int amountMinor;
  final String currencyCode;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isOverall => categoryId == null || scopeKey == overallScopeKey;

  factory BudgetModel.fromMap(Map<String, Object?> map) {
    return BudgetModel(
      id: map['id']! as String,
      monthKey: map['month_key']! as String,
      scopeKey: map['scope_key']! as String,
      categoryId: map['category_id'] as String?,
      amountMinor: map['amount_minor']! as int,
      currencyCode: map['currency_code']! as String,
      createdAt: DateTime.parse(map['created_at']! as String).toUtc(),
      updatedAt: DateTime.parse(map['updated_at']! as String).toUtc(),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'month_key': monthKey,
      'scope_key': categoryId ?? overallScopeKey,
      'category_id': categoryId,
      'amount_minor': amountMinor,
      'currency_code': currencyCode.toUpperCase(),
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  BudgetModel copyWith({
    String? id,
    String? monthKey,
    String? scopeKey,
    String? Function()? categoryId,
    int? amountMinor,
    String? currencyCode,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    final nextCategoryId =
        categoryId != null ? categoryId() : this.categoryId;
    return BudgetModel(
      id: id ?? this.id,
      monthKey: monthKey ?? this.monthKey,
      scopeKey: scopeKey ?? nextCategoryId ?? overallScopeKey,
      categoryId: nextCategoryId,
      amountMinor: amountMinor ?? this.amountMinor,
      currencyCode: currencyCode ?? this.currencyCode,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        monthKey,
        scopeKey,
        categoryId,
        amountMinor,
        currencyCode,
        createdAt,
        updatedAt,
      ];
}

enum BudgetAlertLevel {
  normal,
  nearLimit,
  exceeded,
}

/// Computed progress for a [BudgetModel] in a given month.
class BudgetProgressModel extends Equatable {
  const BudgetProgressModel({
    required this.budget,
    this.category,
    required this.spentMinor,
    required this.remainingMinor,
    required this.overBudgetMinor,
    required this.percentageUsed,
    required this.pendingExpenseCount,
  });

  final BudgetModel budget;
  final CategoryModel? category;
  final int spentMinor;
  final int remainingMinor;
  final int overBudgetMinor;
  final double percentageUsed;
  final int pendingExpenseCount;

  bool get isExceeded => spentMinor > budget.amountMinor;
  bool get hasPendingExpenses => pendingExpenseCount > 0;

  BudgetAlertLevel get alertLevel {
    if (isExceeded || percentageUsed >= 100.0) {
      return BudgetAlertLevel.exceeded;
    }
    if (percentageUsed >= 80.0) {
      return BudgetAlertLevel.nearLimit;
    }
    return BudgetAlertLevel.normal;
  }

  @override
  List<Object?> get props => [
        budget,
        category,
        spentMinor,
        remainingMinor,
        overBudgetMinor,
        percentageUsed,
        pendingExpenseCount,
      ];
}
