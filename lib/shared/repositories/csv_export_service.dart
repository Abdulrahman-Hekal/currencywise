import '../models/category_model.dart';
import '../models/transaction_model.dart';

/// CSV export & OS share-sheet service contract implemented by Member 9 and
/// invoked from Settings (SET-04).
abstract interface class CsvExportService {
  Future<String> exportTransactionsToCsvFile({
    required List<TransactionModel> transactions,
    required Map<String, CategoryModel> categoriesById,
  });

  Future<void> shareCsvFile(String filePath);
}
