import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:currencywise/shared/data/datasources/category_local_data_source.dart';

import 'package:currencywise/shared/data/database/app_database.dart';
import 'package:currencywise/shared/data/datasources/transaction_local_data_source.dart';
import 'package:currencywise/shared/models/transaction_model.dart';
import 'package:currencywise/shared/models/transaction_filter.dart';
import 'package:currencywise/shared/data/datasources/budget_local_data_source.dart';
import 'package:currencywise/shared/models/budget_model.dart';
import 'package:currencywise/shared/data/datasources/exchange_rate_cache_local_data_source.dart';
import 'package:currencywise/shared/models/exchange_rate_model.dart';

TransactionModel createTestTransaction({
  String id = 'test_transaction_001',
  String title = 'Test Transaction',
  int amountMinor = 15000,
  String categoryId = 'food_drinks',
  ConversionStatus status = ConversionStatus.converted,
}) {
  final now = DateTime.utc(2026, 12, 17);

  return TransactionModel(
    id: id,
    title: title,
    amountMinor: amountMinor,
    currencyCode: 'EGP',
    fractionDigits: 2,
    categoryId: categoryId,
    note: 'Test note',
    occurredOn: DateTime(2026, 12, 17),
    baseCurrencyCode: 'EGP',
    baseAmountMinor: status == ConversionStatus.converted ? amountMinor : null,
    baseFractionDigits: 2,
    conversionStatus: status,
    createdAt: now,
    updatedAt: now,
  );
}

BudgetModel createTestBudget({
  String id = 'test_budget_001',
  String monthKey = '2026-12',
  String scopeKey = 'food_drinks',
  String? categoryId = 'food_drinks',
  int amountMinor = 50000,
}) {
  final now = DateTime.utc(2026, 12, 17);

  return BudgetModel(
    id: id,
    monthKey: monthKey,
    scopeKey: scopeKey,
    categoryId: categoryId,
    amountMinor: amountMinor,
    currencyCode: 'EGP',
    createdAt: now,
    updatedAt: now,
  );
}

ExchangeRateModel createTestExchangeRate({
  required String fromCurrency,
  required String toCurrency,
  required DateTime observationDate,
  required String rate,
  required DateTime fetchedAt,
}) {
  return ExchangeRateModel(
    fromCurrency: fromCurrency,
    toCurrency: toCurrency,
    rate: rate,
    observationDate: observationDate,
    fetchedAt: fetchedAt,
    provider: 'Frankfurter',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  test('Database opens successfully', () async {
    final db = await AppDatabase.instance.database;

    expect(db.isOpen, isTrue);
  });
  // Additional tests can be added here to verify the database schema, tables, and initial data
  test('All required tables are created', () async {
    final db = await AppDatabase.instance.database;

    final result = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );

    final tableNames = result.map((row) => row['name']).toList();

    expect(tableNames, contains('categories'));
    expect(tableNames, contains('transactions'));
    expect(tableNames, contains('budgets'));
    expect(tableNames, contains('exchange_rates'));
  });
  // Additional tests can be added here to verify the database schema, tables, and initial data
  test('Default categories are seeded correctly', () async {
    final db = await AppDatabase.instance.database;

    final result = await db.query('categories');

    expect(result.length, 9);

    expect(
      result.map((row) => row['id']).toList(),
      containsAll([
        'food_drinks',
        'transportation',
        'shopping',
        'bills_utilities',
        'health',
        'education',
        'entertainment',
        'travel',
        'other',
      ]),
    );
  });
  //forign key constraint test
  test('Transactions must reference an existing category', () async {
    final db = await AppDatabase.instance.database;

    expect(
      () => db.insert('transactions', {
        'id': 'test_transaction',
        'title': 'Test',
        'amount_minor': 1000,
        'currency_code': 'USD',
        'fraction_digits': 2,
        'category_id': 'non_existing_category',
        'occurred_on': '2026-12-17',
        'base_currency_code': 'EGP',
        'base_fraction_digits': 2,
        'conversion_status': 'pending',
        'created_at': '2026-12-17T10:00:00.000Z',
        'updated_at': '2026-12-17T10:00:00.000Z',
      }),
      throwsA(isA<DatabaseException>()),
    );
  });
  //forign key constraint test
  test('Budgets must reference an existing category', () async {
    final db = await AppDatabase.instance.database;

    expect(
      () => db.insert('budgets', {
        'id': 'test_budget',
        'month_key': '2026-12',
        'scope_key': 'non_existing_category',
        'category_id': 'non_existing_category',
        'amount_minor': 10000,
        'currency_code': 'EGP',
        'created_at': '2026-12-17T10:00:00.000Z',
        'updated_at': '2026-12-17T10:00:00.000Z',
      }),
      throwsA(isA<DatabaseException>()),
    );
  });
  // Category Local Data Source Tests

  test('Get all categories successfully', () async {
    final dataSource = CategoryLocalDataSource();

    final categories = await dataSource.getCategories();

    expect(categories.length, 9);
  });

  test('Get category by existing ID', () async {
    final dataSource = CategoryLocalDataSource();

    final category = await dataSource.getCategoryById('food_drinks');

    expect(category, isNotNull);
    expect(category!.id, 'food_drinks');
    expect(category.name, 'Food & Drinks');
  });

  test('Return null when category ID does not exist', () async {
    final dataSource = CategoryLocalDataSource();

    final category = await dataSource.getCategoryById('unknown_category');

    expect(category, isNull);
  });
  // Transaction Local Data Source Tests
  test('Save and retrieve a transaction successfully', () async {
    final dataSource = TransactionLocalDataSource(
      appDatabase: AppDatabase.instance,
    );

    final transaction = createTestTransaction();

    await dataSource.saveTransaction(transaction);

    final retrieved = await dataSource.getTransactionById(transaction.id);

    expect(retrieved, isNotNull);
    expect(retrieved, equals(transaction));

    await dataSource.deleteTransaction(transaction.id);
  });
  // Test for Updating an existing transaction
  test('Update an existing transaction successfully', () async {
    final dataSource = TransactionLocalDataSource(
      appDatabase: AppDatabase.instance,
    );

    final original = createTestTransaction();

    await dataSource.saveTransaction(original);

    final updated = original.copyWith(
      title: 'Updated Transaction',
      amountMinor: 25000,
      updatedAt: DateTime.utc(2026, 12, 18),
    );

    await dataSource.saveTransaction(updated);

    final retrieved = await dataSource.getTransactionById(original.id);

    expect(retrieved, isNotNull);
    expect(retrieved!.title, 'Updated Transaction');
    expect(retrieved.amountMinor, 25000);

    expect(retrieved.id, original.id);

    await dataSource.deleteTransaction(original.id);
  });
  //Delete a transaction test
  test('Delete a transaction successfully', () async {
    final dataSource = TransactionLocalDataSource(
      appDatabase: AppDatabase.instance,
    );

    final transaction = createTestTransaction();

    await dataSource.saveTransaction(transaction);

    await dataSource.deleteTransaction(transaction.id);

    final deleted = await dataSource.getTransactionById(transaction.id);

    expect(deleted, isNull);
  });
  //Test for the count
  test('Get transaction count correctly', () async {
    final dataSource = TransactionLocalDataSource(
      appDatabase: AppDatabase.instance,
    );

    final initialCount = await dataSource.getTransactionCount();

    final first = createTestTransaction(id: 'count_test_001');

    final second = createTestTransaction(
      id: 'count_test_002',
      title: 'Second Transaction',
    );

    await dataSource.saveTransaction(first);
    await dataSource.saveTransaction(second);

    final count = await dataSource.getTransactionCount();

    expect(count, initialCount + 2);

    await dataSource.deleteTransaction(first.id);
    await dataSource.deleteTransaction(second.id);

    final finalCount = await dataSource.getTransactionCount();

    expect(finalCount, initialCount);
  });
  // Test for retrieving pending transactions
  test('Get pending transactions successfully', () async {
    final dataSource = TransactionLocalDataSource(
      appDatabase: AppDatabase.instance,
    );

    final pending = createTestTransaction(
      id: 'pending_test_001',
      status: ConversionStatus.pending,
    );

    final converted = createTestTransaction(
      id: 'converted_test_001',
      status: ConversionStatus.converted,
    );

    await dataSource.saveTransaction(pending);
    await dataSource.saveTransaction(converted);

    final result = await dataSource.getPendingTransactions();

    expect(result.any((transaction) => transaction.id == pending.id), isTrue);

    expect(
      result.any((transaction) => transaction.id == converted.id),
      isFalse,
    );

    await dataSource.deleteTransaction(pending.id);
    await dataSource.deleteTransaction(converted.id);
  });
  // Test for searching transactions by title and filtering by category
  test('Filter transactions by search query and category', () async {
    final dataSource = TransactionLocalDataSource(
      appDatabase: AppDatabase.instance,
    );

    final food = createTestTransaction(
      id: 'filter_test_001',
      title: 'Pizza Dinner',
      categoryId: 'food_drinks',
    );

    final shopping = createTestTransaction(
      id: 'filter_test_002',
      title: 'New Shoes',
      categoryId: 'shopping',
    );

    await dataSource.saveTransaction(food);
    await dataSource.saveTransaction(shopping);

    final searchResult = await dataSource.getTransactions(
      filter: const TransactionFilter(searchQuery: 'Pizza'),
    );

    expect(
      searchResult.any((transaction) => transaction.id == food.id),
      isTrue,
    );

    final categoryResult = await dataSource.getTransactions(
      filter: const TransactionFilter(categoryId: 'shopping'),
    );

    expect(
      categoryResult.any((transaction) => transaction.id == shopping.id),
      isTrue,
    );

    expect(
      categoryResult.any((transaction) => transaction.id == food.id),
      isFalse,
    );

    await dataSource.deleteTransaction(food.id);
    await dataSource.deleteTransaction(shopping.id);
  });
  // Test for filtering transactions by currency and date range
  test('Filter transactions by currency and date range', () async {
    final dataSource = TransactionLocalDataSource(
      appDatabase: AppDatabase.instance,
    );

    final egpTransaction = createTestTransaction(id: 'date_filter_001');

    final usdTransaction = createTestTransaction(id: 'date_filter_002')
        .copyWith(currencyCode: 'USD', occurredOn: DateTime(2026, 12, 10));

    await dataSource.saveTransaction(egpTransaction);
    await dataSource.saveTransaction(usdTransaction);

    final currencyResult = await dataSource.getTransactions(
      filter: const TransactionFilter(currencyCode: 'USD'),
    );

    expect(
      currencyResult.any((transaction) => transaction.id == usdTransaction.id),
      isTrue,
    );

    expect(
      currencyResult.any((transaction) => transaction.id == egpTransaction.id),
      isFalse,
    );

    final dateResult = await dataSource.getTransactions(
      filter: TransactionFilter(
        startDate: DateTime(2026, 12, 15),
        endDate: DateTime(2026, 12, 20),
      ),
    );

    expect(
      dateResult.any((transaction) => transaction.id == egpTransaction.id),
      isTrue,
    );

    expect(
      dateResult.any((transaction) => transaction.id == usdTransaction.id),
      isFalse,
    );

    await dataSource.deleteTransaction(egpTransaction.id);
    await dataSource.deleteTransaction(usdTransaction.id);
  });
  // Test for sorting transactions by amount and date
  test('Sort transactions by amount and date', () async {
    final dataSource = TransactionLocalDataSource(
      appDatabase: AppDatabase.instance,
    );

    final first = createTestTransaction(
      id: 'sort_test_001',
      amountMinor: 10000,
    );

    final second = createTestTransaction(
      id: 'sort_test_002',
      amountMinor: 30000,
    ).copyWith(occurredOn: DateTime(2026, 12, 10));

    await dataSource.saveTransaction(first);
    await dataSource.saveTransaction(second);

    final highestFirst = await dataSource.getTransactions(
      filter: const TransactionFilter(
        sortOrder: TransactionSortOrder.highestAmount,
      ),
    );

    expect(highestFirst.first.id, second.id);

    final oldestFirst = await dataSource.getTransactions(
      filter: const TransactionFilter(sortOrder: TransactionSortOrder.oldest),
    );

    expect(oldestFirst.first.id, second.id);

    await dataSource.deleteTransaction(first.id);
    await dataSource.deleteTransaction(second.id);
  });

  test('Get recent transactions with limit', () async {
    final dataSource = TransactionLocalDataSource(
      appDatabase: AppDatabase.instance,
    );

    final first = createTestTransaction(id: 'recent_test_001');

    final second = createTestTransaction(id: 'recent_test_002')
        .copyWith(occurredOn: DateTime(2026, 12, 18));

    final third = createTestTransaction(id: 'recent_test_003')
        .copyWith(occurredOn: DateTime(2026, 12, 19));

    await dataSource.saveTransaction(first);
    await dataSource.saveTransaction(second);
    await dataSource.saveTransaction(third);

    final result = await dataSource.getRecentTransactions(limit: 2);

    expect(result.length, 2);
    expect(result.first.id, third.id);

    await dataSource.deleteTransaction(first.id);
    await dataSource.deleteTransaction(second.id);
    await dataSource.deleteTransaction(third.id);
  });
  // Test for retrieving transactions for a specific month
  test('Get transactions for a specific month', () async {
    final dataSource = TransactionLocalDataSource(
      appDatabase: AppDatabase.instance,
    );

    final december = createTestTransaction(id: 'month_test_001');

    final november = createTestTransaction(id: 'month_test_002')
        .copyWith(occurredOn: DateTime(2026, 11, 15));

    await dataSource.saveTransaction(december);
    await dataSource.saveTransaction(november);

    final result = await dataSource.getTransactionsForMonth('2026-12');

    expect(result.any((transaction) => transaction.id == december.id), isTrue);

    expect(result.any((transaction) => transaction.id == november.id), isFalse);

    await dataSource.deleteTransaction(december.id);
    await dataSource.deleteTransaction(november.id);
  });
  // Budget Local Data Source Tests

  // Test for saving a budget and retrieving it successfully
  test('Save and retrieve a budget successfully', () async {
    final dataSource = BudgetLocalDataSource(appDatabase: AppDatabase.instance);

    final budget = createTestBudget();

    await dataSource.saveBudget(budget);

    final result = await dataSource.getBudgetsForMonth('2026-12');

    final retrieved = result.firstWhere((item) => item.id == budget.id);

    expect(retrieved, equals(budget));

    await dataSource.deleteBudget(budget.id);
  });

  // Test for updating an existing budget
  test('Update an existing budget successfully', () async {
    final dataSource = BudgetLocalDataSource(appDatabase: AppDatabase.instance);

    final original = createTestBudget();

    await dataSource.saveBudget(original);

    final updated = createTestBudget(amountMinor: 80000);

    await dataSource.saveBudget(updated);

    final result = await dataSource.getBudgetsForMonth('2026-12');

    final retrieved = result.firstWhere((item) => item.id == original.id);

    expect(retrieved.amountMinor, 80000);
    expect(retrieved.id, original.id);

    await dataSource.deleteBudget(original.id);
  });

  // Test for deleting a budget successfully
  test('Delete a budget successfully', () async {
    final dataSource = BudgetLocalDataSource(appDatabase: AppDatabase.instance);

    final budget = createTestBudget();

    await dataSource.saveBudget(budget);
    await dataSource.deleteBudget(budget.id);

    final result = await dataSource.getBudgetsForMonth('2026-12');

    expect(result.any((item) => item.id == budget.id), isFalse);
  });

  // Test for retrieving the overall budget for a specific month
  test('Get overall budget successfully', () async {
    final dataSource = BudgetLocalDataSource(appDatabase: AppDatabase.instance);

    final budget = createTestBudget(
      id: 'overall_budget_test',
      scopeKey: BudgetModel.overallScopeKey,
      categoryId: null,
    );

    await dataSource.saveBudget(budget);

    final result = await dataSource.getOverallBudget('2026-12');

    expect(result, isNotNull);
    expect(result!.id, budget.id);
    expect(result.isOverall, isTrue);

    await dataSource.deleteBudget(budget.id);
  });

  // Test for retrieving budgets belonging to a specific month only
  test('Get budgets for a specific month only', () async {
    final dataSource = BudgetLocalDataSource(appDatabase: AppDatabase.instance);

    final decemberBudget = createTestBudget(
      id: 'december_budget_test',
      monthKey: '2026-12',
    );

    final novemberBudget = createTestBudget(
      id: 'november_budget_test',
      monthKey: '2026-11',
    );

    await dataSource.saveBudget(decemberBudget);
    await dataSource.saveBudget(novemberBudget);

    final result = await dataSource.getBudgetsForMonth('2026-12');

    expect(result.any((item) => item.id == decemberBudget.id), isTrue);

    expect(result.any((item) => item.id == novemberBudget.id), isFalse);

    await dataSource.deleteBudget(decemberBudget.id);
    await dataSource.deleteBudget(novemberBudget.id);
  });
  // Exchange Rate Cache Local Data Source Tests

  // Test for saving and retrieving an exchange rate.
  test('Save and retrieve an exchange rate successfully', () async {
    final dataSource = ExchangeRateCacheLocalDataSource(
      appDatabase: AppDatabase.instance,
    );

    final db = await AppDatabase.instance.database;

    final rate = createTestExchangeRate(
      fromCurrency: 'ZZT',
      toCurrency: 'ZZQ',
      observationDate: DateTime(2026, 12, 17),
      rate: '50.25',
      fetchedAt: DateTime.utc(2026, 12, 17, 10),
    );

    try {
      await dataSource.upsertRate(rate);

      final retrieved = await dataSource.getLatestCachedRate(
        baseCode: 'ZZT',
        quoteCode: 'ZZQ',
      );

      expect(retrieved, isNotNull);
      expect(retrieved!.rate, '50.25');
      expect(retrieved.fromCurrency, 'ZZT');
      expect(retrieved.toCurrency, 'ZZQ');
      expect(retrieved.provider, 'Frankfurter');
    } finally {
      await db.delete(
        'exchange_rates',
        where: 'base_code = ? AND quote_code = ?',
        whereArgs: ['ZZT', 'ZZQ'],
      );
    }
  });

  // Test for retrieving the latest cached observation.
  test('Get latest cached rate successfully', () async {
    final dataSource = ExchangeRateCacheLocalDataSource(
      appDatabase: AppDatabase.instance,
    );

    final db = await AppDatabase.instance.database;

    try {
      await dataSource.upsertRate(
        createTestExchangeRate(
          fromCurrency: 'ZZA',
          toCurrency: 'ZZB',
          observationDate: DateTime(2026, 12, 15),
          rate: '48.00',
          fetchedAt: DateTime.utc(2026, 12, 15),
        ),
      );

      await dataSource.upsertRate(
        createTestExchangeRate(
          fromCurrency: 'ZZA',
          toCurrency: 'ZZB',
          observationDate: DateTime(2026, 12, 17),
          rate: '50.00',
          fetchedAt: DateTime.utc(2026, 12, 17),
        ),
      );

      final result = await dataSource.getLatestCachedRate(
        baseCode: 'ZZA',
        quoteCode: 'ZZB',
      );

      expect(result, isNotNull);
      expect(result!.rate, '50.00');
      expect(result.observationDate, DateTime(2026, 12, 17));
    } finally {
      await db.delete(
        'exchange_rates',
        where: 'base_code = ? AND quote_code = ?',
        whereArgs: ['ZZA', 'ZZB'],
      );
    }
  });

  // Test for returning null when no cached rate exists for a currency pair.
  test('Return null when currency pair does not exist', () async {
    final dataSource = ExchangeRateCacheLocalDataSource(
      appDatabase: AppDatabase.instance,
    );

    final result = await dataSource.getLatestCachedRate(
      baseCode: 'ZZC',
      quoteCode: 'ZZD',
    );

    expect(result, isNull);
  });

  // Test for retrieving the exact observation date.
  test('Get cached rate for the exact target date', () async {
    final dataSource = ExchangeRateCacheLocalDataSource(
      appDatabase: AppDatabase.instance,
    );

    final db = await AppDatabase.instance.database;

    try {
      await dataSource.upsertRate(
        createTestExchangeRate(
          fromCurrency: 'ZZE',
          toCurrency: 'ZZF',
          observationDate: DateTime(2026, 12, 17),
          rate: '51.00',
          fetchedAt: DateTime.utc(2026, 12, 17),
        ),
      );

      final result = await dataSource.getCachedRateOnOrBefore(
        baseCode: 'ZZE',
        quoteCode: 'ZZF',
        targetDate: DateTime(2026, 12, 17),
      );

      expect(result, isNotNull);
      expect(result!.rate, '51.00');
      expect(result.observationDate, DateTime(2026, 12, 17));
    } finally {
      await db.delete(
        'exchange_rates',
        where: 'base_code = ? AND quote_code = ?',
        whereArgs: ['ZZE', 'ZZF'],
      );
    }
  });

  // Test for retrieving the most recent rate before the target date.
  test('Get most recent cached rate before target date', () async {
    final dataSource = ExchangeRateCacheLocalDataSource(
      appDatabase: AppDatabase.instance,
    );

    final db = await AppDatabase.instance.database;

    try {
      await dataSource.upsertRate(
        createTestExchangeRate(
          fromCurrency: 'ZZG',
          toCurrency: 'ZZH',
          observationDate: DateTime(2026, 12, 12),
          rate: '49.00',
          fetchedAt: DateTime.utc(2026, 12, 12),
        ),
      );

      await dataSource.upsertRate(
        createTestExchangeRate(
          fromCurrency: 'ZZG',
          toCurrency: 'ZZH',
          observationDate: DateTime(2026, 12, 16),
          rate: '52.00',
          fetchedAt: DateTime.utc(2026, 12, 16),
        ),
      );

      final result = await dataSource.getCachedRateOnOrBefore(
        baseCode: 'ZZG',
        quoteCode: 'ZZH',
        targetDate: DateTime(2026, 12, 17),
      );

      expect(result, isNotNull);
      expect(result!.rate, '52.00');
      expect(result.observationDate, DateTime(2026, 12, 16));
    } finally {
      await db.delete(
        'exchange_rates',
        where: 'base_code = ? AND quote_code = ?',
        whereArgs: ['ZZG', 'ZZH'],
      );
    }
  });

  // Test for excluding rates outside the maximum lookback period.
  test('Do not return cached rate outside lookback period', () async {
    final dataSource = ExchangeRateCacheLocalDataSource(
      appDatabase: AppDatabase.instance,
    );

    final db = await AppDatabase.instance.database;

    try {
      await dataSource.upsertRate(
        createTestExchangeRate(
          fromCurrency: 'ZZI',
          toCurrency: 'ZZJ',
          observationDate: DateTime(2026, 12, 9),
          rate: '45.00',
          fetchedAt: DateTime.utc(2026, 12, 9),
        ),
      );

      final result = await dataSource.getCachedRateOnOrBefore(
        baseCode: 'ZZI',
        quoteCode: 'ZZJ',
        targetDate: DateTime(2026, 12, 17),
        maxLookbackDays: 7,
      );

      expect(result, isNull);
    } finally {
      await db.delete(
        'exchange_rates',
        where: 'base_code = ? AND quote_code = ?',
        whereArgs: ['ZZI', 'ZZJ'],
      );
    }
  });

  // Test for updating an existing rate instead of inserting a duplicate.
  test('Update existing rate using upsert successfully', () async {
    final dataSource = ExchangeRateCacheLocalDataSource(
      appDatabase: AppDatabase.instance,
    );

    final db = await AppDatabase.instance.database;

    try {
      final original = createTestExchangeRate(
        fromCurrency: 'ZZK',
        toCurrency: 'ZZL',
        observationDate: DateTime(2026, 12, 17),
        rate: '50.00',
        fetchedAt: DateTime.utc(2026, 12, 17, 10),
      );

      final updated = createTestExchangeRate(
        fromCurrency: 'ZZK',
        toCurrency: 'ZZL',
        observationDate: DateTime(2026, 12, 17),
        rate: '55.00',
        fetchedAt: DateTime.utc(2026, 12, 17, 12),
      );

      await dataSource.upsertRate(original);
      await dataSource.upsertRate(updated);

      final result = await dataSource.getLatestCachedRate(
        baseCode: 'ZZK',
        quoteCode: 'ZZL',
      );

      final count = await db.query(
        'exchange_rates',
        where: 'base_code = ? AND quote_code = ?',
        whereArgs: ['ZZK', 'ZZL'],
      );

      expect(result, isNotNull);
      expect(result!.rate, '55.00');
      expect(count.length, 1);
    } finally {
      await db.delete(
        'exchange_rates',
        where: 'base_code = ? AND quote_code = ?',
        whereArgs: ['ZZK', 'ZZL'],
      );
    }
  });

  // Test for retrieving the last successful fetch time.
  test('Get last successful fetch time', () async {
    final dataSource = ExchangeRateCacheLocalDataSource(
      appDatabase: AppDatabase.instance,
    );

    final db = await AppDatabase.instance.database;

    final fetchedAt = DateTime.utc(2099, 12, 17, 15);

    try {
      await dataSource.upsertRate(
        createTestExchangeRate(
          fromCurrency: 'ZZM',
          toCurrency: 'ZZN',
          observationDate: DateTime(2026, 12, 17),
          rate: '60.00',
          fetchedAt: fetchedAt,
        ),
      );

      final result = await dataSource.getLastSuccessfulFetchTime();

      expect(result, fetchedAt);
    } finally {
      await db.delete(
        'exchange_rates',
        where: 'base_code = ? AND quote_code = ?',
        whereArgs: ['ZZM', 'ZZN'],
      );
    }
  });

  // Test for rejecting a negative lookback period.
  test('Reject negative max lookback days', () async {
    final dataSource = ExchangeRateCacheLocalDataSource(
      appDatabase: AppDatabase.instance,
    );

    expect(
      () => dataSource.getCachedRateOnOrBefore(
        baseCode: 'ZZO',
        quoteCode: 'ZZP',
        targetDate: DateTime(2026, 12, 17),
        maxLookbackDays: -1,
      ),
      throwsArgumentError,
    );
  });
}
