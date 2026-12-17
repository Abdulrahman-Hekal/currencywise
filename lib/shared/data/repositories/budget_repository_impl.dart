import 'package:currencywise/shared/data/datasources/budget_local_data_source.dart';
import 'package:currencywise/shared/models/budget_model.dart';
import 'package:currencywise/shared/repositories/budget_repository.dart';

class BudgetRepositoryImpl implements BudgetRepository {
  BudgetRepositoryImpl({required this.dataSource});

  final BudgetLocalDataSource dataSource;

  @override
  Future<List<BudgetModel>> getBudgetsForMonth(String monthKey) {
    return dataSource.getBudgetsForMonth(monthKey);
  }

  //Overall Budget For a specific month
  @override
  Future<BudgetModel?> getOverallBudget(String monthKey) {
    return dataSource.getOverallBudget(monthKey);
  }

  //Saves a budget to the local data source.
  @override
  Future<void> saveBudget(BudgetModel budget) {
    return dataSource.saveBudget(budget);
  }

  //Deletes a budget by its ID from the local data source.
  @override
  Future<void> deleteBudget(String id) {
    return dataSource.deleteBudget(id);
  }

  //Clears all budgets from the local data source.
  @override
  Future<void> clearAllBudgets() {
    return dataSource.clearAllBudgets();
  }
}
