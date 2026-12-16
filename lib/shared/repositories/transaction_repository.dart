import '../models/transaction_filter.dart';
import '../models/transaction_model.dart';

/// Persistence contract for expense records stored in SQLite (`transactions`).
abstract interface class TransactionRepository {
  Future<List<TransactionModel>> getTransactions({TransactionFilter? filter});

  Future<List<TransactionModel>> getRecentTransactions({int limit = 5});

  Future<List<TransactionModel>> getTransactionsForMonth(String monthKey);

  Future<List<TransactionModel>> getPendingTransactions();

  Future<TransactionModel?> getTransactionById(String id);

  Future<int> getTransactionCount();

  Future<void> saveTransaction(TransactionModel transaction);

  Future<void> deleteTransaction(String id);

  Future<void> clearAllTransactions();
}
