import 'package:currencywise/app/placeholders/in_memory_repositories.dart';
import 'package:currencywise/app/sync/data_refresh_bus.dart';
import 'package:currencywise/core/constants/app_constants.dart';
import 'package:currencywise/core/constants/category_constants.dart';
import 'package:currencywise/features/transactions/presentation/cubit/expense_details_cubit.dart';
import 'package:currencywise/features/transactions/presentation/cubit/expense_details_state.dart';
import 'package:currencywise/shared/models/exchange_rate_model.dart';
import 'package:currencywise/shared/models/transaction_model.dart';
import 'package:currencywise/shared/repositories/exchange_rate_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockExchangeRateRepository extends Mock
    implements ExchangeRateRepository {}

void main() {
  late InMemoryTransactionRepository transactionRepository;
  late InMemoryCategoryRepository categoryRepository;
  late _MockExchangeRateRepository exchangeRateRepository;
  late DataRefreshBus refreshBus;

  final pendingTx = TransactionModel(
    id: 'tx-pending-1',
    title: 'Domain Renewal',
    amountMinor: 1200,
    currencyCode: 'USD',
    fractionDigits: 2,
    categoryId: CategoryConstants.billsUtilitiesId,
    note: 'Annual renewal',
    occurredOn: DateTime(2026, 12, 12),
    baseCurrencyCode: 'EGP',
    baseAmountMinor: null,
    baseFractionDigits: 2,
    fxRate: null,
    fxRateDate: null,
    fxProvider: null,
    conversionStatus: ConversionStatus.pending,
    createdAt: DateTime.utc(2026, 12, 12),
    updatedAt: DateTime.utc(2026, 12, 12),
  );

  setUp(() async {
    transactionRepository = InMemoryTransactionRepository();
    categoryRepository = InMemoryCategoryRepository();
    exchangeRateRepository = _MockExchangeRateRepository();
    refreshBus = DataRefreshBus();
    await transactionRepository.saveTransaction(pendingTx);
  });

  tearDown(() async {
    await refreshBus.dispose();
  });

  ExpenseDetailsCubit buildCubit() {
    return ExpenseDetailsCubit(
      transactionRepository: transactionRepository,
      categoryRepository: categoryRepository,
      exchangeRateRepository: exchangeRateRepository,
      refreshBus: refreshBus,
      initialTransaction: pendingTx,
    );
  }

  group('ExpenseDetailsCubit', () {
    test('retryConversion updates only conversion fields and notifies bus',
        () async {
      final events = <DataChangeType>[];
      final sub = refreshBus.stream.listen(events.add);
      addTearDown(sub.cancel);

      when(
        () => exchangeRateRepository.getRateForDate(
          fromCurrency: 'USD',
          toCurrency: 'EGP',
          date: pendingTx.occurredOn,
        ),
      ).thenAnswer(
        (_) async => RateLookupSuccess(
          exchangeRate: ExchangeRateModel(
            fromCurrency: 'USD',
            toCurrency: 'EGP',
            rate: '50.00',
            observationDate: DateTime(2026, 12, 11),
            fetchedAt: DateTime.utc(2026, 12, 18),
            provider: AppConstants.frankfurterProviderName,
          ),
          source: RateSource.liveApi,
        ),
      );

      final cubit = buildCubit();
      await cubit.load();
      final retried = await cubit.retryConversion();

      expect(retried, isTrue);
      final updated = cubit.state.transaction!;
      expect(updated.title, pendingTx.title);
      expect(updated.amountMinor, pendingTx.amountMinor);
      expect(updated.occurredOn, pendingTx.occurredOn);
      expect(updated.categoryId, pendingTx.categoryId);
      expect(updated.baseAmountMinor, 60000);
      expect(updated.fxRate, '50.00');
      expect(updated.conversionStatus, ConversionStatus.converted);
      await pumpEventQueue();
      expect(events, [DataChangeType.transactionChanged]);
      await cubit.close();
    });

    test('deleteExpense removes record and emits deleted status', () async {
      final cubit = buildCubit();
      await cubit.load();

      final deleted = await cubit.deleteExpense();
      expect(deleted, isTrue);
      expect(cubit.state.status, ExpenseDetailsStatus.deleted);
      expect(await transactionRepository.getTransactionById(pendingTx.id), isNull);
      await cubit.close();
    });
  });
}
