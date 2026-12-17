import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/app_dependencies.dart';
import '../../../../app/startup/app_startup_cubit.dart';
import '../../../../app/startup/app_startup_state.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/currency_metadata.dart';
import '../../../../shared/models/exchange_rate_model.dart';
import '../../../../shared/widgets/searchable_currency_sheet.dart';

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

  static final List<CurrencyInfoModel> _fallbackList =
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

  @override
  void initState() {
    super.initState();
    _currenciesFuture = context
        .read<AppDependencies>()
        .exchangeRateRepository
        .getSupportedCurrencies();
  }

  CurrencyInfoModel _resolveSelectedCurrency(List<CurrencyInfoModel> items) {
    for (final item in items) {
      if (item.code.toUpperCase() == _selectedCurrency.toUpperCase()) {
        return item;
      }
    }
    for (final item in _fallbackList) {
      if (item.code.toUpperCase() == _selectedCurrency.toUpperCase()) {
        return item;
      }
    }
    return items.isNotEmpty ? items.first : _fallbackList.first;
  }

  Future<void> _pickCurrency(List<CurrencyInfoModel> items) async {
    final picked = await SearchableCurrencySheet.show(
      context,
      currencies: items,
      selectedCode: _selectedCurrency,
      title: 'Choose base currency',
    );
    if (picked != null && mounted) {
      setState(() => _selectedCurrency = picked.code.toUpperCase());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<List<CurrencyInfoModel>>(
          future: _currenciesFuture,
          builder: (context, snapshot) {
            final currencies =
                (snapshot.data != null && snapshot.data!.isNotEmpty)
                    ? snapshot.data!
                    : _fallbackList;
            final selected = _resolveSelectedCurrency(currencies);
            final isSuggestedDefault =
                selected.code == AppConstants.defaultBaseCurrencyCode;

            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: AppSpacing.sm),
                        Center(
                          child: Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: AppColors.softTint(
                                theme.colorScheme.primary,
                                isDark: isDark,
                              ),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.account_balance_wallet_rounded,
                              size: 34,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Welcome to ${AppConstants.appName}',
                          style: theme.textTheme.headlineMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Track daily expenses across currencies, monitor monthly '
                          'budgets, and convert rates offline or online.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        const _OnboardingFeatureTile(
                          icon: Icons.public_rounded,
                          title: 'Multi-currency expense tracking',
                          subtitle:
                              'Save expenses in any currency with locked historical conversion snapshots.',
                        ),
                        const SizedBox(height: 10),
                        const _OnboardingFeatureTile(
                          icon: Icons.pie_chart_outline_rounded,
                          title: 'Monthly budgets & clear insights',
                          subtitle:
                              'Monitor overall and category limits in one consistent reporting currency.',
                        ),
                        const SizedBox(height: 10),
                        const _OnboardingFeatureTile(
                          icon: Icons.offline_pin_outlined,
                          title: 'Offline-first & private',
                          subtitle:
                              'Expenses stay on your device; only currency codes are sent for rates.',
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Choose your base reporting currency',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Card(
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            key: const Key('onboarding_currency_selector'),
                            onTap: () => _pickCurrency(currencies),
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              child: Row(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: AppColors.softTint(
                                        theme.colorScheme.primary,
                                        isDark: isDark,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      selected.code,
                                      style: theme.textTheme.titleSmall?.copyWith(
                                        color: theme.colorScheme.primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                selected.name,
                                                style:
                                                    theme.textTheme.titleSmall,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            if (isSuggestedDefault) ...[
                                              const SizedBox(width: 8),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.softTint(
                                                    AppColors.success,
                                                    isDark: isDark,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                    AppSpacing.pillRadius,
                                                  ),
                                                ),
                                                child: Text(
                                                  'Suggested',
                                                  style: theme
                                                      .textTheme.labelSmall
                                                      ?.copyWith(
                                                    color: AppColors.success,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${selected.code} (${selected.symbol}) • Tap to change',
                                          style: theme.textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'EGP is suggested as the default. Base currency is locked once expenses are saved to keep totals consistent.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  child: BlocBuilder<AppStartupCubit, AppStartupState>(
                    builder: (context, state) {
                      final isBusy = state is AppStartupLoading;
                      return SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: isBusy
                              ? null
                              : () => context
                                  .read<AppStartupCubit>()
                                  .completeOnboarding(
                                    baseCurrencyCode: selected.code,
                                  ),
                          child: isBusy
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Get Started'),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _OnboardingFeatureTile extends StatelessWidget {
  const _OnboardingFeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.softTint(
              theme.colorScheme.primary,
              isDark: isDark,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 19, color: theme.colorScheme.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleSmall),
              const SizedBox(height: 2),
              Text(subtitle, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}
