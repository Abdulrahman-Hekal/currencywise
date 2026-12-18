import '../../models/dashboard_summary_model.dart';
import '../../repositories/budget_repository.dart';
import '../../repositories/category_repository.dart';
import '../../repositories/dashboard_repository.dart';
import '../../repositories/exchange_rate_repository.dart';
import '../../repositories/transaction_repository.dart';

/// Production [DashboardRepository]: composes the month's picture from the
/// shared repositories and hands it to [DashboardSummaryModel.from].
///
/// It writes no SQL and knows nothing about tables or HTTP. Every read goes
/// through a repository interface, so this class works unchanged on Android
/// and iOS (SQLite) and on the web (the in-memory fallbacks wired in
/// `AppDependencies`).
class DashboardRepositoryImpl implements DashboardRepository {
  DashboardRepositoryImpl({
    required this._transactionRepository,
    required this._budgetRepository,
    required this._categoryRepository,
    required this._exchangeRateRepository,
    this.recentLimit = 5,
  });

  final TransactionRepository _transactionRepository;
  final BudgetRepository _budgetRepository;
  final CategoryRepository _categoryRepository;
  final ExchangeRateRepository _exchangeRateRepository;

  /// How many recent expenses the dashboard shows (DASH-04).
  final int recentLimit;

  @override
  Future<DashboardSummaryModel> loadDashboard({
    required String monthKey,
    required String baseCurrencyCode,
  }) async {
    final monthTransactions =
        await _transactionRepository.getTransactionsForMonth(monthKey);
    final recentTransactions =
        await _transactionRepository.getRecentTransactions(limit: recentLimit);
    final budget = await _budgetRepository.getOverallBudget(monthKey);
    final categories = await _categoryRepository.getCategories();
    final lastRateFetchTime =
        await _exchangeRateRepository.getLastSuccessfulFetchTime();

    return DashboardSummaryModel.from(
      monthKey: monthKey,
      baseCurrencyCode: baseCurrencyCode,
      monthTransactions: monthTransactions,
      recentTransactions: recentTransactions,
      categories: categories,
      budget: budget,
      lastRateFetchTime: lastRateFetchTime,
    );
  }
}
