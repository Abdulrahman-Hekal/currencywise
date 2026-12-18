import 'package:currencywise/app/placeholders/in_memory_repositories.dart';
import 'package:currencywise/app/sync/data_refresh_bus.dart';
import 'package:currencywise/core/constants/app_constants.dart';
import 'package:currencywise/core/errors/app_failure.dart';
import 'package:currencywise/features/currency_converter/presentation/cubit/currency_converter_cubit.dart';
import 'package:currencywise/features/currency_converter/presentation/cubit/currency_converter_state.dart';
import 'package:currencywise/shared/models/exchange_rate_model.dart';
import 'package:currencywise/shared/repositories/exchange_rate_repository.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockExchangeRateRepository extends Mock
    implements ExchangeRateRepository {}

void main() {
  late _MockExchangeRateRepository exchangeRateRepository;
  late InMemoryPreferencesRepository preferencesRepository;
  late DataRefreshBus refreshBus;

  setUp(() async {
    exchangeRateRepository = _MockExchangeRateRepository();
    preferencesRepository = InMemoryPreferencesRepository();
    await preferencesRepository.completeOnboarding(baseCurrencyCode: 'EGP');
    refreshBus = DataRefreshBus();

    when(() => exchangeRateRepository.getSupportedCurrencies()).thenAnswer(
      (_) async => const [
        CurrencyInfoModel(
          code: 'USD',
          name: 'US Dollar',
          symbol: r'$',
          fractionDigits: 2,
        ),
        CurrencyInfoModel(
          code: 'EGP',
          name: 'Egyptian Pound',
          symbol: 'EGP',
          fractionDigits: 2,
        ),
      ],
    );
  });

  tearDown(() async {
    await refreshBus.dispose();
  });

  test('converts currency online, swaps currencies, and handles offline errors',
      () async {
    when(
      () => exchangeRateRepository.getLatestRate(
        fromCurrency: 'USD',
        toCurrency: 'EGP',
      ),
    ).thenAnswer(
      (_) async => RateLookupSuccess(
        exchangeRate: ExchangeRateModel(
          fromCurrency: 'USD',
          toCurrency: 'EGP',
          rate: '50.00',
          observationDate: DateTime(2026, 12, 17),
          fetchedAt: DateTime.utc(2026, 12, 18),
          provider: AppConstants.frankfurterProviderName,
        ),
        source: RateSource.liveApi,
      ),
    );

    final cubit = CurrencyConverterCubit(
      exchangeRateRepository: exchangeRateRepository,
      preferencesRepository: preferencesRepository,
      refreshBus: refreshBus,
    );
    await pumpEventQueue();

    expect(cubit.updateAmount('25'), isTrue);
    await cubit.convert();

    expect(cubit.state, isA<CurrencyConverterSuccess>());
    final success = cubit.state as CurrencyConverterSuccess;
    expect(success.convertedAmount, Decimal.parse('1250'));
    expect(success.source, RateSource.liveApi);

    when(
      () => exchangeRateRepository.getLatestRate(
        fromCurrency: 'EGP',
        toCurrency: 'USD',
      ),
    ).thenAnswer(
      (_) async => const RateLookupUnavailable(failure: NetworkFailure()),
    );

    cubit.swapCurrencies();
    await pumpEventQueue();

    expect(cubit.fromCurrency.code, 'EGP');
    expect(cubit.toCurrency.code, 'USD');
    expect(cubit.state, isA<CurrencyConverterError>());

    await cubit.close();
  });
}
