import 'package:currencywise/shared/data/database/app_database.dart';
import 'package:currencywise/shared/models/budget_model.dart';
import 'package:sqflite/sqflite.dart';

class BudgetLocalDataSource {
  BudgetLocalDataSource({required this.appDatabase});

  final AppDatabase appDatabase;

  // Retrieves budgets for a specific month from the local data source based on the provided month key.
  Future<List<BudgetModel>> getBudgetsForMonth(String monthKey) async {
    final db = await appDatabase.database;

    final result = await db.query(
      'budgets',
      where: 'month_key = ?',
      whereArgs: [monthKey],
      orderBy: 'created_at ASC',
    );

    return result.map((row) => BudgetModel.fromMap(row)).toList();
  }

  // Overall Budget For a specific month
  Future<BudgetModel?> getOverallBudget(String monthKey) async {
    final db = await appDatabase.database;

    final result = await db.query(
      'budgets',
      where: 'month_key = ? AND scope_key = ?',
      whereArgs: [monthKey, BudgetModel.overallScopeKey],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return BudgetModel.fromMap(result.first);
  }

  // Inserts a new budget or replaces an existing budget
  // when a conflict occurs with the ID or month and scope.
  Future<void> saveBudget(BudgetModel budget) async {
    final db = await appDatabase.database;

    await db.insert(
      'budgets',
      budget.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Deletes a budget by its ID from the local data source.
  Future<void> deleteBudget(String id) async {
    final db = await appDatabase.database;

    await db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }

  // Clears all budgets from the local data source.
  Future<void> clearAllBudgets() async {
    final db = await appDatabase.database;

    await db.delete('budgets');
  }
}
