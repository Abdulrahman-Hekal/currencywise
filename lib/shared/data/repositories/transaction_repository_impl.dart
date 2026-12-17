import 'package:currencywise/shared/data/datasources/transaction_local_data_source.dart';
import 'package:currencywise/shared/models/transaction_filter.dart';
import 'package:currencywise/shared/models/transaction_model.dart';
import 'package:currencywise/shared/repositories/transaction_repository.dart';

class TransactionRepositoryImpl implements TransactionRepository {
  TransactionRepositoryImpl({
    required this.dataSource,
  });

  final TransactionLocalDataSource dataSource;

// Retrieves transactions from the local data source based on the provided filter.
  @override
Future<List<TransactionModel>> getTransactions({
  TransactionFilter? filter,
}) {
  return dataSource.getTransactions(filter: filter);
}
// Retrieves recent transactions from the local data source, limited to the specified number.
@override
Future<List<TransactionModel>> getRecentTransactions({int limit = 5}) {
  return dataSource.getRecentTransactions(limit: limit);
}
// Retrieves transactions for a specific month from the local data source based on the provided month key.
@override
Future<List<TransactionModel>> getTransactionsForMonth(String monthKey) {
  return dataSource.getTransactionsForMonth(monthKey);
}
// Retrieves pending transactions from the local data source that are awaiting conversion.
@override
Future<List<TransactionModel>> getPendingTransactions() {
  return dataSource.getPendingTransactions();
}
// Retrieves a transaction by its ID from the local data source.
@override
Future<TransactionModel?> getTransactionById(String id) {
  return dataSource.getTransactionById(id);
}
// Retrieves the count of transactions from the local data source.
@override
Future<int> getTransactionCount() {
  return dataSource.getTransactionCount();
}
// Saves a transaction to the local data source.
@override
Future<void> saveTransaction(TransactionModel transaction) {
  return dataSource.saveTransaction(transaction);
}
// Deletes a transaction by its ID from the local data source.
@override
Future<void> deleteTransaction(String id) {
  return dataSource.deleteTransaction(id);
}
// Clears all transactions from the local data source.
@override
Future<void> clearAllTransactions() {
  return dataSource.clearAllTransactions();
}
}