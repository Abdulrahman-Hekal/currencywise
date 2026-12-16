import 'package:bloc_test/bloc_test.dart';
import 'package:currencywise/app/startup/app_startup_cubit.dart';
import 'package:currencywise/app/startup/app_startup_state.dart';
import 'package:currencywise/app/sync/data_refresh_bus.dart';
import 'package:currencywise/core/errors/app_failure.dart';
import 'package:currencywise/shared/repositories/preferences_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockPreferencesRepository extends Mock
    implements PreferencesRepository {}

void main() {
  late _MockPreferencesRepository preferencesRepository;
  late DataRefreshBus refreshBus;

  setUp(() {
    preferencesRepository = _MockPreferencesRepository();
    refreshBus = DataRefreshBus();
  });

  tearDown(() async {
    await refreshBus.dispose();
  });

  group('AppStartupCubit', () {
    blocTest<AppStartupCubit, AppStartupState>(
      'emits loading then onboardingRequired when onboarding is incomplete',
      build: () {
        when(() => preferencesRepository.isOnboardingCompleted())
            .thenAnswer((_) async => false);
        return AppStartupCubit(
          preferencesRepository: preferencesRepository,
          refreshBus: refreshBus,
        );
      },
      act: (cubit) => cubit.initialize(),
      expect: () => const [
        AppStartupLoading(),
        AppStartupOnboardingRequired(),
      ],
    );

    blocTest<AppStartupCubit, AppStartupState>(
      'emits loading then ready with saved base currency',
      build: () {
        when(() => preferencesRepository.isOnboardingCompleted())
            .thenAnswer((_) async => true);
        when(() => preferencesRepository.getBaseCurrencyCode())
            .thenAnswer((_) async => 'EGP');
        return AppStartupCubit(
          preferencesRepository: preferencesRepository,
          refreshBus: refreshBus,
        );
      },
      act: (cubit) => cubit.initialize(),
      expect: () => const [
        AppStartupLoading(),
        AppStartupReady(baseCurrencyCode: 'EGP'),
      ],
    );

    blocTest<AppStartupCubit, AppStartupState>(
      'saves onboarding completion and emits ready state',
      build: () {
        when(
          () => preferencesRepository.completeOnboarding(
            baseCurrencyCode: any(named: 'baseCurrencyCode'),
          ),
        ).thenAnswer((_) async {});
        return AppStartupCubit(
          preferencesRepository: preferencesRepository,
          refreshBus: refreshBus,
        );
      },
      act: (cubit) => cubit.completeOnboarding(baseCurrencyCode: 'egp'),
      expect: () => const [
        AppStartupLoading(),
        AppStartupReady(baseCurrencyCode: 'EGP'),
      ],
      verify: (_) {
        verify(
          () => preferencesRepository.completeOnboarding(
            baseCurrencyCode: 'EGP',
          ),
        ).called(1);
      },
    );

    blocTest<AppStartupCubit, AppStartupState>(
      'emits failure when reading preferences throws',
      build: () {
        when(() => preferencesRepository.isOnboardingCompleted()).thenThrow(
          const AppException(DatabaseFailure()),
        );
        return AppStartupCubit(
          preferencesRepository: preferencesRepository,
          refreshBus: refreshBus,
        );
      },
      act: (cubit) => cubit.initialize(),
      expect: () => const [
        AppStartupLoading(),
        AppStartupFailure(failure: DatabaseFailure()),
      ],
    );
  });
}
