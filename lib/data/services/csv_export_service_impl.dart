import 'dart:io';

import 'package:csv/csv.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/errors/app_failure.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/money_utils.dart';
import '../../shared/models/category_model.dart';
import '../../shared/models/transaction_model.dart';
import '../../shared/repositories/csv_export_service.dart';

/// Generates RFC-4180 CSV exports of local expenses and shares them through
/// the operating system share sheet (PRD SET-04 & Section 12).
class CsvExportServiceImpl implements CsvExportService {
  CsvExportServiceImpl({
    Future<Directory> Function()? directoryProvider,
    Future<void> Function(String filePath)? shareHandler,
    DateTime Function()? clock,
  }) : _directoryProvider = directoryProvider ?? getTemporaryDirectory,
       _shareHandler = shareHandler ?? _defaultShare,
       _clock = clock ?? DateTime.now;

  final Future<Directory> Function() _directoryProvider;
  final Future<void> Function(String filePath) _shareHandler;
  final DateTime Function() _clock;

  static Future<void> _defaultShare(String filePath) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(filePath, mimeType: 'text/csv')],
        subject: 'CurrencyWise Expenses Export',
        text: 'CurrencyWise expenses CSV export',
      ),
    );
  }

  /// Builds the tabular CSV payload (header row + one row per transaction).
  String buildCsvContent({
    required List<TransactionModel> transactions,
    required Map<String, CategoryModel> categoriesById,
  }) {
    final rows = <List<dynamic>>[
      const [
        'id',
        'title',
        'occurred_on',
        'category',
        'amount',
        'currency_code',
        'base_amount',
        'base_currency_code',
        'fx_rate',
        'fx_rate_date',
        'fx_provider',
        'conversion_status',
        'note',
      ],
      for (final tx in transactions)
        [
          tx.id,
          tx.title,
          AppDateUtils.toIsoDateString(tx.occurredOn),
          categoriesById[tx.categoryId]?.name ?? tx.categoryId,
          MoneyUtils.minorUnitsToDecimal(
            tx.amountMinor,
            fractionDigits: tx.fractionDigits,
          ).toString(),
          tx.currencyCode,
          tx.baseAmountMinor == null
              ? ''
              : MoneyUtils.minorUnitsToDecimal(
                  tx.baseAmountMinor!,
                  fractionDigits: tx.baseFractionDigits,
                ).toString(),
          tx.baseCurrencyCode,
          tx.fxRate ?? '',
          tx.fxRateDate == null
              ? ''
              : AppDateUtils.toIsoDateString(tx.fxRateDate!),
          tx.fxProvider ?? '',
          tx.conversionStatus.name,
          tx.note ?? '',
        ],
    ];

    return csv.encode(rows);
  }

  @override
  Future<String> exportTransactionsToCsvFile({
    required List<TransactionModel> transactions,
    required Map<String, CategoryModel> categoriesById,
  }) async {
    try {
      final directory = await _directoryProvider();
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }
      final timestamp = _clock().toUtc().millisecondsSinceEpoch;
      final filePath = p.join(
        directory.path,
        'currencywise_expenses_$timestamp.csv',
      );
      final content = buildCsvContent(
        transactions: transactions,
        categoriesById: categoriesById,
      );
      final file = File(filePath);
      await file.writeAsString(content, flush: true);
      return file.path;
    } catch (error) {
      throw AppException(
        UnexpectedFailure(
          userMessage: 'Could not export expenses to CSV. Please try again.',
          technicalDetail: error.toString(),
        ),
      );
    }
  }

  @override
  Future<void> shareCsvFile(String filePath) async {
    try {
      await _shareHandler(filePath);
    } catch (error) {
      throw AppException(
        UnexpectedFailure(
          userMessage: 'CSV file created, but sharing failed.',
          technicalDetail: error.toString(),
        ),
      );
    }
  }
}
