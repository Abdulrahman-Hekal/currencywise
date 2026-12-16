import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/app_dependencies.dart';
import '../../../../app/startup/app_startup_cubit.dart';
import '../../../../app/startup/app_startup_state.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/currency_metadata.dart';
import '../../../../shared/models/exchange_rate_model.dart';

/// First-launch onboarding screen where the user picks a base reporting
/// currency (defaulting to EGP per PRD ONB-01..ONB-05).
///
/// Owned by Member 2 (UI/UX). Keep the [AppStartupCubit.completeOnboarding]
/// integration intact when redesigning this screen.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  String _selectedCurrency = AppConstants.defaultBaseCurrencyCode;
  late final Future<List<CurrencyInfoModel>> _currenciesFuture;

  @override
  void initState() {
    super.initState();
    _currenciesFuture = context
        .read<AppDependencies>()
        .exchangeRateRepository
        .getSupportedCurrencies();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Icon(
                Icons.account_balance_wallet_rounded,
                size: 56,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 20),
              Text(
                'Welcome to ${AppConstants.appName}',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Track daily expenses across currencies, monitor monthly budgets, '
                'and convert rates offline or online.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              Text(
                'Choose your base reporting currency',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              FutureBuilder<List<CurrencyInfoModel>>(
                future: _currenciesFuture,
                builder: (context, snapshot) {
                  final items = snapshot.data ??
                      CurrencyMetadataRegistry.fallbackCurrencies
                          .map(
                            (c) => CurrencyInfoModel(
                              code: c.code,
                              name: c.name,
                              symbol: c.symbol,
                              fractionDigits: c.fractionDigits,
                            ),
                          )
                          .toList(growable: false);

                  return DropdownButtonFormField<String>(
                    initialValue: items.any((c) => c.code == _selectedCurrency)
                        ? _selectedCurrency
                        : items.first.code,
                    decoration: const InputDecoration(
                      labelText: 'Base currency',
                    ),
                    items: [
                      for (final currency in items)
                        DropdownMenuItem(
                          value: currency.code,
                          child: Text('${currency.code} — ${currency.name}'),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedCurrency = value);
                      }
                    },
                  );
                },
              ),
              const SizedBox(height: 8),
              Text(
                'EGP is suggested as the default. You can export your data anytime in Settings.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              BlocBuilder<AppStartupCubit, AppStartupState>(
                builder: (context, state) {
                  final isBusy = state is AppStartupLoading;
                  return FilledButton(
                    onPressed: isBusy
                        ? null
                        : () => context
                            .read<AppStartupCubit>()
                            .completeOnboarding(
                              baseCurrencyCode: _selectedCurrency,
                            ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: isBusy
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Get Started'),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
