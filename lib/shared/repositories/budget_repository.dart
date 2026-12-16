import '../models/budget_model.dart';

/// Persistence contract for monthly budgets stored in SQLite (`budgets`).
abstract interface class BudgetRepository {
  Future<List<BudgetModel>> getBudgetsForMonth(String monthKey);

  Future<BudgetModel?> getOverallBudget(String monthKey);

  Future<void> saveBudget(BudgetModel budget);

  Future<void> deleteBudget(String id);

  Future<void> clearAllBudgets();
}
