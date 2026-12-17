import 'package:currencywise/shared/data/database/app_database.dart';
import 'package:currencywise/shared/models/transaction_filter.dart';
import 'package:currencywise/shared/models/transaction_model.dart';
import 'package:currencywise/core/utils/date_utils.dart';
import 'package:sqflite/sqflite.dart';

class TransactionLocalDataSource {
  TransactionLocalDataSource({required this.appDatabase});

  final AppDatabase appDatabase;

  Future<List<TransactionModel>> getTransactions({
    TransactionFilter? filter,
  }) async {
    final db = await appDatabase.database;

    final conditions = <String>[];
    final arguments = <Object?>[];

    if (filter != null) {
      // Search by title or note.
      final query = filter.searchQuery.trim();

      if (query.isNotEmpty) {
        conditions.add('(title LIKE ? OR note LIKE ?)');
        arguments.addAll(['%$query%', '%$query%']);
      }

      // Filter by category.
      if (filter.categoryId != null) {
        conditions.add('category_id = ?');
        arguments.add(filter.categoryId);
      }

      // Filter by currency.
      if (filter.currencyCode != null) {
        conditions.add('currency_code = ?');
        arguments.add(filter.currencyCode!.toUpperCase());
      }

      // Filter by start date.
      if (filter.startDate != null) {
        conditions.add('occurred_on >= ?');
        arguments.add(AppDateUtils.toIsoDateString(filter.startDate!));
      }

      // Filter by end date.
      if (filter.endDate != null) {
        conditions.add('occurred_on <= ?');
        arguments.add(AppDateUtils.toIsoDateString(filter.endDate!));
      }

      // Filter by conversion status.
      if (filter.conversionStatus != null) {
        conditions.add('conversion_status = ?');
        arguments.add(filter.conversionStatus!.name);
      }
    }

    // Determine sorting order.
    final orderBy = switch (filter?.sortOrder ?? TransactionSortOrder.newest) {
      TransactionSortOrder.newest => 'occurred_on DESC, created_at DESC',
      TransactionSortOrder.oldest => 'occurred_on ASC, created_at ASC',
      TransactionSortOrder.highestAmount =>
        'COALESCE(base_amount_minor, amount_minor) DESC, occurred_on DESC',
      TransactionSortOrder.lowestAmount =>
        'COALESCE(base_amount_minor, amount_minor) ASC, occurred_on DESC',
    };

    final result = await db.query(
      'transactions',
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: arguments.isEmpty ? null : arguments,
      orderBy: orderBy,
    );

    return result.map((row) => TransactionModel.fromMap(row)).toList();
  }

  // Get recent transactions
  Future<List<TransactionModel>> getRecentTransactions({int limit = 5}) async {
    final db = await appDatabase.database;

    final result = await db.query(
      'transactions',
      orderBy: 'occurred_on DESC, created_at DESC',
      limit: limit,
    );

    return result.map((row) => TransactionModel.fromMap(row)).toList();
  }

  // Get transactions for a specific month
  Future<List<TransactionModel>> getTransactionsForMonth(
    String monthKey,
  ) async {
    final db = await appDatabase.database;

    final result = await db.query(
      'transactions',
      where: 'occurred_on LIKE ?',
      whereArgs: ['$monthKey-%'],
      orderBy: 'occurred_on DESC, created_at DESC',
    );

    return result.map((row) => TransactionModel.fromMap(row)).toList();
  }

  //get pending transactions for conversion
  Future<List<TransactionModel>> getPendingTransactions() async {
    final db = await appDatabase.database;

    final result = await db.query(
      'transactions',
      where: 'conversion_status = ?',
      whereArgs: [ConversionStatus.pending.name],
      orderBy: 'occurred_on DESC, created_at DESC',
    );

    return result.map((row) => TransactionModel.fromMap(row)).toList();
  }

  // Get a transaction by ID
  Future<TransactionModel?> getTransactionById(String id) async {
    final db = await appDatabase.database;

    final result = await db.query(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return TransactionModel.fromMap(result.first);
  }

  // Get the total count of transactions
  Future<int> getTransactionCount() async {
    final db = await appDatabase.database;

    final result = await db.rawQuery('SELECT COUNT(*) FROM transactions');

    return Sqflite.firstIntValue(result) ?? 0;
  }

  // Save a transaction (insert or update)
  Future<void> saveTransaction(TransactionModel transaction) async {
    final db = await appDatabase.database;

    await db.insert(
      'transactions',
      transaction.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Delete a transaction by ID
  Future<void> deleteTransaction(String id) async {
    final db = await appDatabase.database;

    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  // Clear all transactions from the database
  Future<void> clearAllTransactions() async {
    final db = await appDatabase.database;

    await db.delete('transactions');
  }
}
