import 'package:bloc_test/bloc_test.dart';
import 'package:currencywise/app/placeholders/in_memory_repositories.dart';
import 'package:currencywise/app/sync/data_refresh_bus.dart';
import 'package:currencywise/core/errors/app_failure.dart';
import 'package:currencywise/features/dashboard/presentation/cubit/dashboard_cubit.dart';
import 'package:currencywise/features/dashboard/presentation/cubit/dashboard_state.dart';
import 'package:currencywise/shared/models/dashboard_summary_model.dart';
import 'package:currencywise/shared/repositories/dashboard_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockDashboardRepository extends Mock implements DashboardRepository {}

void main() {
  late MockDashboardRepository repository;
  late InMemoryPreferencesRepository preferences;
  late DataRefreshBus refreshBus;

  final fixedNow = DateTime(2026, 12, 18, 10);
  const monthKey = '2026-12';

  const summary = DashboardSummaryModel(
    monthKey: monthKey,
    baseCurrencyCode: 'EGP',
    baseFractionDigits: 2,
    totalSpentMinor: 310000,
    expenseCount: 6,
    pendingCount: 1,
    categorySpends: <CategorySpendModel>[],
    recentTransactions: [],
    categoriesById: {},
  );

  setUp(() {
    repository = MockDashboardRepository();
    preferences = InMemoryPreferencesRepository();
    refreshBus = DataRefreshBus();
    registerFallbackValue('');

    when(
      () => repository.loadDashboard(
        monthKey: any(named: 'monthKey'),
        baseCurrencyCode: any(named: 'baseCurrencyCode'),
      ),
    ).thenAnswer((_) async => summary);
  });

  tearDown(() async {
    await refreshBus.dispose();
  });

  DashboardCubit buildCubit() => DashboardCubit(
        repository: repository,
        preferencesRepository: preferences,
        refreshBus: refreshBus,
        clock: () => fixedNow,
      );

  blocTest<DashboardCubit, DashboardState>(
    'loads the month and ends in ready with the summary',
    build: buildCubit,
    act: (cubit) => cubit.loadDashboard(),
    expect: () => [
      isA<DashboardState>()
          .having((state) => state.status, 'status', DashboardStatus.loading)
          .having((state) => state.summary, 'summary', isNull)
          .having((state) => state.monthKey, 'monthKey', monthKey),
      isA<DashboardState>()
          .having((state) => state.status, 'status', DashboardStatus.ready)
          .having((state) => state.summary, 'summary', summary)
          .having((state) => state.isRefreshing, 'isRefreshing', isFalse)
          .having((state) => state.baseCurrencyCode, 'baseCurrencyCode', 'EGP'),
    ],
    verify: (_) {
      verify(
        () => repository.loadDashboard(
          monthKey: monthKey,
          baseCurrencyCode: 'EGP',
        ),
      ).called(1);
    },
  );

  blocTest<DashboardCubit, DashboardState>(
    'a failure with no data is a blocking error',
    build: buildCubit,
    setUp: () {
      when(
        () => repository.loadDashboard(
          monthKey: any(named: 'monthKey'),
          baseCurrencyCode: any(named: 'baseCurrencyCode'),
        ),
      ).thenThrow(const AppException(DatabaseFailure()));
    },
    act: (cubit) => cubit.loadDashboard(),
    expect: () => [
      isA<DashboardState>()
          .having((state) => state.status, 'status', DashboardStatus.loading),
      isA<DashboardState>()
          .having((state) => state.status, 'status', DashboardStatus.failure)
          .having((state) => state.hasBlockingError, 'blocking', isTrue)
          .having((state) => state.hasStaleDataNotice, 'stale', isFalse)
          .having((state) => state.errorMessage, 'errorMessage', isNotNull),
    ],
  );

  blocTest<DashboardCubit, DashboardState>(
    'a failure after a success keeps the old numbers and flags them as stale',
    build: buildCubit,
    act: (cubit) async {
      await cubit.loadDashboard();
      when(
        () => repository.loadDashboard(
          monthKey: any(named: 'monthKey'),
          baseCurrencyCode: any(named: 'baseCurrencyCode'),
        ),
      ).thenThrow(const AppException(DatabaseFailure()));
      await cubit.loadDashboard(showLoading: false);
    },
    skip: 2,
    expect: () => [
      isA<DashboardState>()
          .having((state) => state.isRefreshing, 'isRefreshing', isTrue)
          .having((state) => state.summary, 'summary', summary),
      isA<DashboardState>()
          .having((state) => state.status, 'status', DashboardStatus.failure)
          .having((state) => state.summary, 'summary', summary)
          .having((state) => state.hasStaleDataNotice, 'stale', isTrue)
          .having((state) => state.hasBlockingError, 'blocking', isFalse),
    ],
  );

  blocTest<DashboardCubit, DashboardState>(
    'reloads when another screen reports a transaction change',
    build: buildCubit,
    act: (cubit) async {
      await cubit.loadDashboard();
      refreshBus.notify(DataChangeType.transactionChanged);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
    },
    verify: (_) {
      verify(
        () => repository.loadDashboard(
          monthKey: any(named: 'monthKey'),
          baseCurrencyCode: any(named: 'baseCurrencyCode'),
        ),
      ).called(2);
    },
  );

  test('falls back to the default base currency when none is stored', () async {
    when(
      () => repository.loadDashboard(
        monthKey: any(named: 'monthKey'),
        baseCurrencyCode: any(named: 'baseCurrencyCode'),
      ),
    ).thenAnswer((invocation) async {
      final code = invocation.namedArguments[#baseCurrencyCode] as String;
      expect(code, 'EGP');
      return summary;
    });

    final cubit = DashboardCubit(
      repository: repository,
      preferencesRepository: _EmptyCurrencyPreferences(),
      refreshBus: refreshBus,
      clock: () => fixedNow,
    );
    addTearDown(cubit.close);

    await cubit.loadDashboard();
    expect(cubit.state.baseCurrencyCode, 'EGP');
  });
}

class _EmptyCurrencyPreferences extends InMemoryPreferencesRepository {
  @override
  Future<String> getBaseCurrencyCode() async => '   ';
}
