import 'dart:io';

import 'package:csv/csv.dart';
import 'package:currencywise/core/constants/category_constants.dart';
import 'package:currencywise/data/services/csv_export_service_impl.dart';
import 'package:currencywise/shared/models/category_model.dart';
import 'package:currencywise/shared/models/transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('currencywise_csv_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('exports converted and pending transactions to RFC-4180 CSV file',
      () async {
    String? sharedPath;
    final service = CsvExportServiceImpl(
      directoryProvider: () async => tempDir,
      shareHandler: (path) async {
        sharedPath = path;
      },
      clock: () => DateTime.utc(2026, 12, 18, 12, 0),
    );

    final categoriesById = {
      CategoryConstants.foodDrinksId: CategoryModel(
        id: CategoryConstants.foodDrinksId,
        name: 'Food & Drinks',
        iconKey: 'restaurant',
        colorHex: '#EA580C',
        isDefault: true,
        createdAt: DateTime.utc(2026, 1, 1),
      ),
    };

    final transactions = [
      TransactionModel(
        id: 'tx-1',
        title: 'Coffee, "Latte"',
        amountMinor: 1050,
        currencyCode: 'USD',
        fractionDigits: 2,
        categoryId: CategoryConstants.foodDrinksId,
        note: 'Morning stop',
        occurredOn: DateTime(2026, 12, 15),
        baseCurrencyCode: 'EGP',
        baseAmountMinor: 52500,
        baseFractionDigits: 2,
        fxRate: '50',
        fxRateDate: DateTime(2026, 12, 15),
        fxProvider: 'Frankfurter',
        conversionStatus: ConversionStatus.converted,
        createdAt: DateTime.utc(2026, 12, 15),
        updatedAt: DateTime.utc(2026, 12, 15),
      ),
      TransactionModel(
        id: 'tx-2',
        title: 'Pending Flight',
        amountMinor: 20000,
        currencyCode: 'EUR',
        fractionDigits: 2,
        categoryId: CategoryConstants.travelId,
        occurredOn: DateTime(2026, 12, 16),
        baseCurrencyCode: 'EGP',
        baseAmountMinor: null,
        baseFractionDigits: 2,
        fxRate: null,
        fxRateDate: null,
        fxProvider: null,
        conversionStatus: ConversionStatus.pending,
        createdAt: DateTime.utc(2026, 12, 16),
        updatedAt: DateTime.utc(2026, 12, 16),
      ),
    ];

    final path = await service.exportTransactionsToCsvFile(
      transactions: transactions,
      categoriesById: categoriesById,
    );
    await service.shareCsvFile(path);

    expect(sharedPath, path);
    final rawContent = await File(path).readAsString();
    final rows = csv.decode(rawContent);

    expect(rows.length, 3);
    expect(rows[0].first, 'id');
    expect(rows[1][1], 'Coffee, "Latte"');
    expect(rows[1][3], 'Food & Drinks');
    expect(rows[1][4], '10.5');
    expect(rows[1][6], '525');
    expect(rows[1][11], 'converted');
    expect(rows[2][6], '');
    expect(rows[2][11], 'pending');
  });
}
