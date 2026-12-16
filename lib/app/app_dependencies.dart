import 'package:http/http.dart' as http;

import '../shared/repositories/budget_repository.dart';
import '../shared/repositories/category_repository.dart';
import '../shared/repositories/csv_export_service.dart';
import '../shared/repositories/exchange_rate_repository.dart';
import '../shared/repositories/preferences_repository.dart';
import '../shared/repositories/transaction_repository.dart';
import 'placeholders/in_memory_repositories.dart';
import 'sync/data_refresh_bus.dart';

/// Root dependency container exposed via `RepositoryProvider<AppDependencies>`.
///
/// Member 1 maintains wiring here. During integration, concrete SQLite
/// repositories (Member 3), Frankfurter API repository (Member 4), and CSV
/// export service (Member 9) are plugged into [AppDependencies.create].
class AppDependencies {
  AppDependencies({
    required this.httpClient,
    required this.refreshBus,
    required this.preferencesRepository,
    required this.categoryRepository,
    required this.transactionRepository,
    required this.budgetRepository,
    required this.exchangeRateRepository,
    required this.csvExportService,
  });

  final http.Client httpClient;
  final DataRefreshBus refreshBus;
  final PreferencesRepository preferencesRepository;
  final CategoryRepository categoryRepository;
  final TransactionRepository transactionRepository;
  final BudgetRepository budgetRepository;
  final ExchangeRateRepository exchangeRateRepository;
  final CsvExportService csvExportService;

  /// Creates the application dependency graph.
  ///
  /// Optional overrides simplify widget/integration testing and staged
  /// integration as Phases 3, 4, and 9 land.
  static Future<AppDependencies> create({
    http.Client? httpClient,
    DataRefreshBus? refreshBus,
    PreferencesRepository? preferencesRepository,
    CategoryRepository? categoryRepository,
    TransactionRepository? transactionRepository,
    BudgetRepository? budgetRepository,
    ExchangeRateRepository? exchangeRateRepository,
    CsvExportService? csvExportService,
  }) async {
    return AppDependencies(
      httpClient: httpClient ?? http.Client(),
      refreshBus: refreshBus ?? DataRefreshBus(),
      preferencesRepository:
          preferencesRepository ?? InMemoryPreferencesRepository(),
      categoryRepository: categoryRepository ?? InMemoryCategoryRepository(),
      transactionRepository:
          transactionRepository ?? InMemoryTransactionRepository(),
      budgetRepository: budgetRepository ?? InMemoryBudgetRepository(),
      exchangeRateRepository:
          exchangeRateRepository ?? StubExchangeRateRepository(),
      csvExportService: csvExportService ?? StubCsvExportService(),
    );
  }

  /// Clears all user transactions, budgets, cached rates, and preferences,
  /// then notifies all subscribed Cubits (SET-03).
  Future<void> clearAllLocalData() async {
    await transactionRepository.clearAllTransactions();
    await budgetRepository.clearAllBudgets();
    await exchangeRateRepository.clearCache();
    await preferencesRepository.clearAllPreferences();
    refreshBus.notify(DataChangeType.allDataCleared);
  }

  Future<void> dispose() async {
    httpClient.close();
    await refreshBus.dispose();
  }
}
