import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../features/onboarding/presentation/screens/splash_screen.dart';
import '../features/settings/presentation/cubit/settings_cubit.dart';
import '../features/settings/presentation/cubit/settings_state.dart';
import 'app_dependencies.dart';
import 'shell/main_shell_screen.dart';
import 'startup/app_startup_cubit.dart';
import 'startup/app_startup_state.dart';
import 'theme/app_theme.dart';

/// Root CurrencyWise widget providing shared dependencies, startup gating,
/// and theme state.
class CurrencyWiseApp extends StatelessWidget {
  const CurrencyWiseApp({
    super.key,
    required this.dependencies,
  });

  final AppDependencies dependencies;

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<AppDependencies>.value(
      value: dependencies,
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AppStartupCubit>(
            create: (_) {
              final cubit = AppStartupCubit(
                preferencesRepository: dependencies.preferencesRepository,
                refreshBus: dependencies.refreshBus,
              );
              unawaited(cubit.initialize());
              return cubit;
            },
          ),
          BlocProvider<SettingsCubit>(
            create: (_) {
              final cubit = SettingsCubit(
                preferencesRepository: dependencies.preferencesRepository,
                transactionRepository: dependencies.transactionRepository,
                categoryRepository: dependencies.categoryRepository,
                budgetRepository: dependencies.budgetRepository,
                exchangeRateRepository: dependencies.exchangeRateRepository,
                csvExportService: dependencies.csvExportService,
                refreshBus: dependencies.refreshBus,
              );
              unawaited(cubit.loadSettings());
              return cubit;
            },
          ),
        ],
        child: BlocBuilder<SettingsCubit, SettingsState>(
          buildWhen: (prev, curr) =>
              prev.settings.themePreference != curr.settings.themePreference,
          builder: (context, settingsState) {
            return MaterialApp(
              title: AppConstants.appName,
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: settingsState.settings.themePreference.toThemeMode(),
              home: const _AppStartupGate(),
            );
          },
        ),
      ),
    );
  }
}

class _AppStartupGate extends StatelessWidget {
  const _AppStartupGate();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AppStartupCubit, AppStartupState>(
      listener: (context, state) {
        if (state is AppStartupReady) {
          unawaited(context.read<SettingsCubit>().loadSettings());
        }
      },
      builder: (context, state) {
        return switch (state) {
          AppStartupInitial() || AppStartupLoading() => const SplashScreen(),
          AppStartupOnboardingRequired() => const OnboardingScreen(),
          AppStartupReady() => const MainShellScreen(),
          AppStartupFailure(:final failure) => Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        failure.userMessage,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () =>
                            context.read<AppStartupCubit>().initialize(),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        };
      },
    );
  }
}
