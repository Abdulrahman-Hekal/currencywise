import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/remote/frankfurter_api_service.dart';
import '../data/repositories/exchange_rate_repository_impl.dart';
import '../data/services/csv_export_service_impl.dart';
import '../shared/data/database/app_database.dart';
import '../shared/data/datasources/budget_local_data_source.dart';
import '../shared/data/datasources/category_local_data_source.dart';
import '../shared/data/datasources/exchange_rate_cache_local_data_source.dart';
import '../shared/data/datasources/transaction_local_data_source.dart';
import '../shared/data/repositories/budget_repository_impl.dart';
import '../shared/data/repositories/category_repository_impl.dart';
import '../shared/data/repositories/preferences_repository_impl.dart';
import '../shared/data/repositories/transaction_repository_impl.dart';
import '../shared/repositories/budget_repository.dart';
import '../shared/repositories/category_repository.dart';
import '../shared/repositories/csv_export_service.dart';
import '../shared/repositories/exchange_rate_repository.dart';
import '../shared/repositories/preferences_repository.dart';
import '../shared/repositories/transaction_repository.dart';
import 'demo/demo_data_seeder.dart';
import 'placeholders/in_memory_repositories.dart';
import 'sync/data_refresh_bus.dart';

/// Root dependency container exposed via `RepositoryProvider<AppDependencies>`.
///
/// Member 1 maintains wiring here. Concrete SQLite repositories (Member 3)
/// and Frankfurter API repository (Member 4) are wired in [AppDependencies.create].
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

  static bool get _isFlutterTest =>
      !kIsWeb && Platform.environment['FLUTTER_TEST'] == 'true';

  /// `sqflite` natively supports Android, iOS, and macOS only.
  static bool get _supportsNativeSqflite =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS || Platform.isMacOS);

  /// Creates an in-memory dependency graph suitable for unit/widget tests.
  static AppDependencies inMemory({
    http.Client? httpClient,
    DataRefreshBus? refreshBus,
    PreferencesRepository? preferencesRepository,
    CategoryRepository? categoryRepository,
    TransactionRepository? transactionRepository,
    BudgetRepository? budgetRepository,
    ExchangeRateRepository? exchangeRateRepository,
    CsvExportService? csvExportService,
  }) {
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

  static const bool _demoSeedEnabled =
      bool.fromEnvironment('DEMO_SEED', defaultValue: false);
  static const bool _demoShowOnboarding =
      bool.fromEnvironment('DEMO_SHOW_ONBOARDING', defaultValue: false);

  /// Creates the production application dependency graph backed by SQLite,
  /// `SharedPreferences`, and the Frankfurter v2 API.
  ///
  /// When running under `flutter test`, falls back to [inMemory] unless
  /// explicit overrides are provided.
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
    if (_isFlutterTest) {
      return inMemory(
        httpClient: httpClient,
        refreshBus: refreshBus,
        preferencesRepository: preferencesRepository,
        categoryRepository: categoryRepository,
        transactionRepository: transactionRepository,
        budgetRepository: budgetRepository,
        exchangeRateRepository: exchangeRateRepository,
        csvExportService: csvExportService,
      );
    }

    final client = httpClient ?? http.Client();
    final bus = refreshBus ?? DataRefreshBus();
    final sharedPrefs = await SharedPreferences.getInstance();
    final apiService = FrankfurterApiService(client: client);

    if (!_supportsNativeSqflite) {
      final prefsRepo = preferencesRepository ??
          PreferencesRepositoryImpl(preferences: sharedPrefs);
      final txRepo = transactionRepository ?? InMemoryTransactionRepository();
      final budgetRepo = budgetRepository ?? InMemoryBudgetRepository();
      final rateCache = InMemoryExchangeRateCacheDataSource();

      if (_demoSeedEnabled) {
        await DemoDataSeeder.seedIfEmpty(
          transactionRepository: txRepo,
          budgetRepository: budgetRepo,
          preferencesRepository: prefsRepo,
          rateCacheDataSource: rateCache,
          showOnboarding: _demoShowOnboarding,
        );
      }

      return AppDependencies(
        httpClient: client,
        refreshBus: bus,
        preferencesRepository: prefsRepo,
        categoryRepository: categoryRepository ?? InMemoryCategoryRepository(),
        transactionRepository: txRepo,
        budgetRepository: budgetRepo,
        exchangeRateRepository: exchangeRateRepository ??
            ExchangeRateRepositoryImpl(
              remoteDataSource: apiService,
              cacheDataSource: rateCache,
            ),
        csvExportService: csvExportService ?? StubCsvExportService(),
      );
    }

    final appDatabase = AppDatabase.instance;

    // Ensure SQLite database & seeded categories are initialized on startup.
    await appDatabase.database;

    final rateCacheDataSource = ExchangeRateCacheLocalDataSource(
      appDatabase: appDatabase,
    );

    final prefsRepo = preferencesRepository ??
        PreferencesRepositoryImpl(preferences: sharedPrefs);
    final txRepo = transactionRepository ??
        TransactionRepositoryImpl(
          dataSource: TransactionLocalDataSource(appDatabase: appDatabase),
        );
    final budgetRepo = budgetRepository ??
        BudgetRepositoryImpl(
          dataSource: BudgetLocalDataSource(appDatabase: appDatabase),
        );

    if (_demoSeedEnabled) {
      await DemoDataSeeder.seedIfEmpty(
        transactionRepository: txRepo,
        budgetRepository: budgetRepo,
        preferencesRepository: prefsRepo,
        rateCacheDataSource: rateCacheDataSource,
        showOnboarding: _demoShowOnboarding,
      );
    }

    return AppDependencies(
      httpClient: client,
      refreshBus: bus,
      preferencesRepository: prefsRepo,
      categoryRepository: categoryRepository ??
          CategoryRepositoryImpl(
            dataSource: CategoryLocalDataSource(appDatabase: appDatabase),
          ),
      transactionRepository: txRepo,
      budgetRepository: budgetRepo,
      exchangeRateRepository: exchangeRateRepository ??
          ExchangeRateRepositoryImpl(
            remoteDataSource: apiService,
            cacheDataSource: rateCacheDataSource,
          ),
      csvExportService: csvExportService ?? CsvExportServiceImpl(),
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
