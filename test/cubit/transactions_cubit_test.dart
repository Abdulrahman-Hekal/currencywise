import 'package:currencywise/app/placeholders/in_memory_repositories.dart';
import 'package:currencywise/app/sync/data_refresh_bus.dart';
import 'package:currencywise/core/constants/category_constants.dart';
import 'package:currencywise/features/transactions/presentation/cubit/transactions_cubit.dart';
import 'package:currencywise/features/transactions/presentation/cubit/transactions_state.dart';
import 'package:currencywise/shared/models/transaction_filter.dart';
import 'package:currencywise/shared/models/transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late InMemoryTransactionRepository transactionRepository;
  late InMemoryCategoryRepository categoryRepository;
  late DataRefreshBus refreshBus;

  TransactionModel makeTx({
    required String id,
    required String title,
    required int amountMinor,
    String currencyCode = 'EGP',
    int? baseAmountMinor,
    String categoryId = CategoryConstants.foodDrinksId,
    required DateTime occurredOn,
    ConversionStatus status = ConversionStatus.converted,
  }) {
    return TransactionModel(
      id: id,
      title: title,
      amountMinor: amountMinor,
      currencyCode: currencyCode,
      fractionDigits: 2,
      categoryId: categoryId,
      occurredOn: occurredOn,
      baseCurrencyCode: 'EGP',
      baseAmountMinor:
          status == ConversionStatus.converted ? (baseAmountMinor ?? amountMinor) : null,
      baseFractionDigits: 2,
      fxRate: status == ConversionStatus.converted ? '1' : null,
      fxRateDate: status == ConversionStatus.converted ? occurredOn : null,
      fxProvider: status == ConversionStatus.converted ? 'Frankfurter' : null,
      conversionStatus: status,
      createdAt: DateTime.utc(2026, 12, 1),
      updatedAt: DateTime.utc(2026, 12, 1),
    );
  }

  setUp(() async {
    transactionRepository = InMemoryTransactionRepository();
    categoryRepository = InMemoryCategoryRepository();
    refreshBus = DataRefreshBus();

    await transactionRepository.saveTransaction(
      makeTx(
        id: '1',
        title: 'Groceries',
        amountMinor: 25000,
        categoryId: CategoryConstants.foodDrinksId,
        occurredOn: DateTime(2026, 12, 15),
      ),
    );
    await transactionRepository.saveTransaction(
      makeTx(
        id: '2',
        title: 'Metro Ticket',
        amountMinor: 1500,
        categoryId: CategoryConstants.transportationId,
        occurredOn: DateTime(2026, 12, 16),
      ),
    );
    await transactionRepository.saveTransaction(
      makeTx(
        id: '3',
        title: 'Cloud Storage',
        amountMinor: 1000,
        currencyCode: 'USD',
        categoryId: CategoryConstants.billsUtilitiesId,
        occurredOn: DateTime(2026, 12, 17),
        status: ConversionStatus.pending,
      ),
    );
  });

  tearDown(() async {
    await refreshBus.dispose();
  });

  TransactionsCubit buildCubit() {
    return TransactionsCubit(
      transactionRepository: transactionRepository,
      categoryRepository: categoryRepository,
      refreshBus: refreshBus,
    );
  }

  group('TransactionsCubit', () {
    test('loads transactions, pending count, and available currency codes',
        () async {
      final cubit = buildCubit();
      await cubit.loadTransactions();

      expect(cubit.state.status, TransactionsStatus.loaded);
      expect(cubit.state.transactions.length, 3);
      expect(cubit.state.pendingCount, 1);
      expect(cubit.state.availableCurrencyCodes, ['EGP', 'USD']);
      expect(cubit.state.convertedTotalsByBaseCurrency['EGP'], 26500);
      await cubit.close();
    });

    test('applies category, currency, and sort filters without mutating store',
        () async {
      final cubit = buildCubit();
      await cubit.loadTransactions();

      await cubit.applyCategoryFilter(CategoryConstants.foodDrinksId);
      expect(cubit.state.transactions.map((t) => t.id), ['1']);
      expect(cubit.state.totalTransactionCount, 3);

      await cubit.clearFilters();
      await cubit.applyCurrencyFilter('USD');
      expect(cubit.state.transactions.map((t) => t.id), ['3']);

      await cubit.clearFilters();
      await cubit.applySortOrder(TransactionSortOrder.oldest);
      expect(cubit.state.transactions.map((t) => t.id), ['1', '2', '3']);
      await cubit.close();
    });

    test('deletes expense and broadcasts DataChangeType.transactionChanged',
        () async {
      final events = <DataChangeType>[];
      final sub = refreshBus.stream.listen(events.add);
      addTearDown(sub.cancel);

      final cubit = buildCubit();
      await cubit.loadTransactions();

      final deleted = await cubit.deleteExpense('2');
      expect(deleted, isTrue);
      await pumpEventQueue();
      expect(events, [DataChangeType.transactionChanged]);
      expect(cubit.state.transactions.length, 2);
      expect(cubit.state.totalTransactionCount, 2);
      await cubit.close();
    });
  });
}
