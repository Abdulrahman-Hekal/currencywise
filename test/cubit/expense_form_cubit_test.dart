import 'package:currencywise/app/placeholders/in_memory_repositories.dart';
import 'package:currencywise/app/sync/data_refresh_bus.dart';
import 'package:currencywise/core/constants/app_constants.dart';
import 'package:currencywise/core/constants/category_constants.dart';
import 'package:currencywise/core/errors/app_failure.dart';
import 'package:currencywise/features/transactions/presentation/cubit/expense_form_cubit.dart';
import 'package:currencywise/features/transactions/presentation/cubit/expense_form_state.dart';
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
  late InMemoryPreferencesRepository preferencesRepository;
  late _MockExchangeRateRepository exchangeRateRepository;
  late DataRefreshBus refreshBus;

  final today = DateTime(2026, 12, 18);

  setUpAll(() {
    registerFallbackValue(DateTime(2026, 12, 18));
  });

  setUp(() async {
    transactionRepository = InMemoryTransactionRepository();
    categoryRepository = InMemoryCategoryRepository();
    preferencesRepository = InMemoryPreferencesRepository();
    await preferencesRepository.completeOnboarding(baseCurrencyCode: 'EGP');
    exchangeRateRepository = _MockExchangeRateRepository();
    when(() => exchangeRateRepository.getSupportedCurrencies()).thenAnswer(
      (_) async => const [
        CurrencyInfoModel(
          code: 'EGP',
          name: 'Egyptian Pound',
          symbol: 'EGP',
          fractionDigits: 2,
        ),
        CurrencyInfoModel(
          code: 'USD',
          name: 'US Dollar',
          symbol: r'$',
          fractionDigits: 2,
        ),
      ],
    );
    refreshBus = DataRefreshBus();
  });

  tearDown(() async {
    await refreshBus.dispose();
  });

  ExpenseFormCubit buildCubit({TransactionModel? initialTransaction}) {
    return ExpenseFormCubit(
      transactionRepository: transactionRepository,
      categoryRepository: categoryRepository,
      exchangeRateRepository: exchangeRateRepository,
      preferencesRepository: preferencesRepository,
      refreshBus: refreshBus,
      initialTransaction: initialTransaction,
      today: today,
    );
  }

  group('ExpenseFormCubit', () {
    test('validates title length, positive amount, category, and note length',
        () async {
      final cubit = buildCubit();
      await cubit.initialize();

      cubit.updateTitle('A');
      cubit.updateAmount('0');
      cubit.updateNote('x' * (AppConstants.maxExpenseNoteLength + 1));

      final isValid = cubit.validate();
      expect(isValid, isFalse);
      expect(cubit.state.fieldErrors['title'], isNotNull);
      expect(cubit.state.fieldErrors['amount'], isNotNull);
      expect(cubit.state.fieldErrors['note'], isNotNull);

      final saved = await cubit.saveExpense();
      expect(saved, isFalse);
      expect(await transactionRepository.getTransactionCount(), 0);
      await cubit.close();
    });

    test('saves same-currency expense as converted with rate 1', () async {
      final events = <DataChangeType>[];
      final sub = refreshBus.stream.listen(events.add);
      addTearDown(sub.cancel);

      final cubit = buildCubit();
      await cubit.initialize();
      cubit.updateTitle('Coffee');
      cubit.updateAmount('85.50');
      cubit.selectCategory(CategoryConstants.foodDrinksId);

      final ok = await cubit.saveExpense();
      expect(ok, isTrue);
      expect(cubit.state.status, ExpenseFormStatus.saved);

      final saved = cubit.state.savedTransaction!;
      expect(saved.amountMinor, 8550);
      expect(saved.currencyCode, 'EGP');
      expect(saved.baseAmountMinor, 8550);
      expect(saved.fxRate, '1');
      expect(saved.conversionStatus, ConversionStatus.converted);
      await pumpEventQueue();
      expect(events, [DataChangeType.transactionChanged]);
      await cubit.close();
    });

    test('saves foreign-currency expense with conversion snapshot', () async {
      when(
        () => exchangeRateRepository.getRateForDate(
          fromCurrency: 'USD',
          toCurrency: 'EGP',
          date: any(named: 'date'),
        ),
      ).thenAnswer(
        (_) async => RateLookupSuccess(
          exchangeRate: ExchangeRateModel(
            fromCurrency: 'USD',
            toCurrency: 'EGP',
            rate: '50.25',
            observationDate: today,
            fetchedAt: DateTime.utc(2026, 12, 18),
            provider: AppConstants.frankfurterProviderName,
          ),
          source: RateSource.liveApi,
        ),
      );

      final cubit = buildCubit();
      await cubit.initialize();
      cubit.selectCurrency(
        const CurrencyInfoModel(
          code: 'USD',
          name: 'US Dollar',
          symbol: r'$',
          fractionDigits: 2,
        ),
      );
      cubit.updateTitle('Cloud Hosting');
      cubit.updateAmount('10.00');
      cubit.selectCategory(CategoryConstants.billsUtilitiesId);

      final ok = await cubit.saveExpense();
      expect(ok, isTrue);

      final saved = cubit.state.savedTransaction!;
      expect(saved.amountMinor, 1000);
      expect(saved.currencyCode, 'USD');
      expect(saved.baseAmountMinor, 50250);
      expect(saved.fxRate, '50.25');
      expect(saved.fxProvider, AppConstants.frankfurterProviderName);
      expect(saved.conversionStatus, ConversionStatus.converted);
      await cubit.close();
    });

    test('saves expense as pending when rate lookup is unavailable', () async {
      when(
        () => exchangeRateRepository.getRateForDate(
          fromCurrency: 'USD',
          toCurrency: 'EGP',
          date: any(named: 'date'),
        ),
      ).thenAnswer(
        (_) async => const RateLookupUnavailable(
          failure: NetworkFailure(),
        ),
      );

      final cubit = buildCubit();
      await cubit.initialize();
      cubit.selectCurrency(
        const CurrencyInfoModel(
          code: 'USD',
          name: 'US Dollar',
          symbol: r'$',
          fractionDigits: 2,
        ),
      );
      cubit.updateTitle('Airport Taxi');
      cubit.updateAmount('15');
      cubit.selectCategory(CategoryConstants.transportationId);

      final ok = await cubit.saveExpense();
      expect(ok, isTrue);

      final saved = cubit.state.savedTransaction!;
      expect(saved.amountMinor, 1500);
      expect(saved.baseAmountMinor, isNull);
      expect(saved.fxRate, isNull);
      expect(saved.conversionStatus, ConversionStatus.pending);
      await cubit.close();
    });

    test('preserves conversion snapshot when editing only title or note',
        () async {
      final original = TransactionModel(
        id: 'tx-edit-1',
        title: 'Original Title',
        amountMinor: 1000,
        currencyCode: 'USD',
        fractionDigits: 2,
        categoryId: CategoryConstants.shoppingId,
        occurredOn: DateTime(2026, 12, 10),
        baseCurrencyCode: 'EGP',
        baseAmountMinor: 49500,
        baseFractionDigits: 2,
        fxRate: '49.50',
        fxRateDate: DateTime(2026, 12, 10),
        fxProvider: AppConstants.frankfurterProviderName,
        conversionStatus: ConversionStatus.converted,
        createdAt: DateTime.utc(2026, 12, 10),
        updatedAt: DateTime.utc(2026, 12, 10),
      );
      await transactionRepository.saveTransaction(original);

      // Even if preview fails or isn't called, editing title must not alter snapshot.
      when(
        () => exchangeRateRepository.getRateForDate(
          fromCurrency: any(named: 'fromCurrency'),
          toCurrency: any(named: 'toCurrency'),
          date: any(named: 'date'),
        ),
      ).thenAnswer(
        (_) async => const RateLookupUnavailable(failure: NetworkFailure()),
      );

      final cubit = buildCubit(initialTransaction: original);
      await cubit.initialize();
      cubit.updateTitle('Updated Title');
      cubit.updateNote('Added receipt note');

      final ok = await cubit.saveExpense();
      expect(ok, isTrue);

      final saved = cubit.state.savedTransaction!;
      expect(saved.title, 'Updated Title');
      expect(saved.note, 'Added receipt note');
      expect(saved.baseAmountMinor, 49500);
      expect(saved.fxRate, '49.50');
      expect(saved.conversionStatus, ConversionStatus.converted);
      await cubit.close();
    });
  });
}
