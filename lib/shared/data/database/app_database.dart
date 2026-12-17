import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import 'database_schema.dart';
import '../../../core/constants/category_constants.dart';

class AppDatabase {
  // Private constructor for singleton pattern
  AppDatabase._internal();

  static final AppDatabase instance = AppDatabase._internal();

  Database? _database;
  // Get the database instance
  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDatabase();

    return _database!;
  }

  // Initialize the database
  Future<Database> _initDatabase() async {
    final databasesPath = await getDatabasesPath();

    final path = join(databasesPath, 'currencywise.db');

    return await openDatabase(
      path,
      version: DatabaseSchema.version,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
    );
  }

  // Enable foreign key constraints
  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  // Create tables and indexes
  Future<void> _onCreate(Database db, int version) async {
    // Create tables
    await db.execute(DatabaseSchema.createCategoriesTable);
    await db.execute(DatabaseSchema.createTransactionsTable);
    await db.execute(DatabaseSchema.createBudgetsTable);
    await db.execute(DatabaseSchema.createExchangeRatesTable);

    // Seed default categories
    await _seedCategories(db);

    // Create indexes
    await db.execute(DatabaseSchema.createTransactionsDateIndex);
    await db.execute(DatabaseSchema.createTransactionsCategoryIndex);
    await db.execute(DatabaseSchema.createTransactionsCurrencyIndex);
    await db.execute(DatabaseSchema.createBudgetsUniqueIndex);
    await db.execute(DatabaseSchema.createExchangeRatesUniqueIndex);
    await db.execute(DatabaseSchema.createExchangeRatesLookupIndex);
  }

  // Seed default categories
  Future<void> _seedCategories(Database db) async {
    for (final category in CategoryConstants.seedCategories) {
      await db.insert(DatabaseSchema.categoriesTable, {
        DatabaseSchema.categoryId: category.id,
        DatabaseSchema.categoryName: category.name,
        DatabaseSchema.categoryIconKey: category.iconKey,
        DatabaseSchema.categoryColorHex: category.colorHex,
        DatabaseSchema.categoryIsDefault: 1,
        DatabaseSchema.categoryCreatedAt: DateTime.now()
            .toUtc()
            .toIso8601String(),
      });
    }
  }
}
