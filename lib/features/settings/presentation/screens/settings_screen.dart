import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/app_dependencies.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/currency_metadata.dart';
import '../../../../shared/models/app_settings_model.dart';
import '../../../../shared/models/exchange_rate_model.dart';
import '../../../../shared/widgets/confirmation_dialog.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../../../shared/widgets/searchable_currency_sheet.dart';
import '../cubit/settings_cubit.dart';
import '../cubit/settings_state.dart';

/// Settings screen for theme mode (SET-01), base currency status (SET-05),
/// CSV export with privacy notice (SET-04 / PRD 12), local data reset
/// (SET-03), and provider attribution (SET-02).
///
/// Owned by Member 2 (UI/UX). Keep [SettingsCubit] integration intact.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<List<CurrencyInfoModel>> _loadCurrencies(BuildContext context) async {
    try {
      final deps = RepositoryProvider.of<AppDependencies>(
        context,
        listen: false,
      );
      final list = await deps.exchangeRateRepository.getSupportedCurrencies();
      if (list.isNotEmpty) {
        return list;
      }
    } catch (_) {
      // Fallback safely when rendered in isolated tests without AppDependencies.
    }
    return CurrencyMetadataRegistry.fallbackCurrencies
        .map(
          (c) => CurrencyInfoModel(
            code: c.code,
            name: c.name,
            symbol: c.symbol,
            fractionDigits: c.fractionDigits,
          ),
        )
        .toList(growable: false);
  }

  Future<void> _onChangeBaseCurrency(
    BuildContext context,
    SettingsState state,
  ) async {
    if (!state.canChangeBaseCurrency) {
      return;
    }
    final currencies = await _loadCurrencies(context);
    if (!context.mounted) return;
    final picked = await SearchableCurrencySheet.show(
      context,
      currencies: currencies,
      selectedCode: state.settings.baseCurrencyCode,
      title: 'Change base currency',
    );
    if (picked != null && context.mounted) {
      await context.read<SettingsCubit>().changeBaseCurrency(picked.code);
    }
  }

  Future<void> _onExportCsv(BuildContext context) async {
    final confirmed = await ConfirmationDialog.show(
      context,
      title: 'Export expenses to CSV?',
      message:
          'The exported CSV file may contain personal financial information '
          '(expense titles, amounts, notes, and dates) and will be shared '
          'through your device\'s share sheet.',
      confirmLabel: 'Export CSV',
      icon: Icons.file_download_outlined,
    );
    if (confirmed && context.mounted) {
      await context.read<SettingsCubit>().exportExpensesToCsv();
    }
  }

  Future<void> _onClearAllData(BuildContext context) async {
    final confirmed = await ConfirmationDialog.show(
      context,
      title: 'Delete all local data?',
      message:
          'This will permanently delete all saved expenses, monthly budgets, '
          'cached exchange rates, and preferences from this device. '
          'This action cannot be undone.',
      confirmLabel: 'Delete All Data',
      isDestructive: true,
      icon: Icons.delete_forever_outlined,
    );
    if (confirmed && context.mounted) {
      await context.read<SettingsCubit>().clearAllData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: BlocConsumer<SettingsCubit, SettingsState>(
        listenWhen: (previous, current) =>
            previous.failure != current.failure ||
            previous.infoMessage != current.infoMessage,
        listener: (context, state) {
          final messenger = ScaffoldMessenger.of(context);
          if (state.status == SettingsStatus.failure && state.failure != null) {
            messenger
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(state.failure!.userMessage)),
              );
          } else if (state.infoMessage != null) {
            messenger
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(state.infoMessage!)),
              );
          }
        },
        builder: (context, state) {
          if (state.status == SettingsStatus.initial ||
              state.status == SettingsStatus.loading) {
            return const LoadingView(message: 'Loading settings...');
          }

          final isBusy = state.status == SettingsStatus.actionInProgress;
          final baseCode = state.settings.baseCurrencyCode;
          final baseMeta = CurrencyMetadataRegistry.findByCode(baseCode);
          final baseDisplay = baseMeta != null
              ? '$baseCode — ${baseMeta.name}'
              : baseCode;

          return Column(
            children: [
              if (isBusy) const LinearProgressIndicator(minHeight: 3),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  children: [
                    const _SectionHeader(title: 'Reporting Currency'),
                    const SizedBox(height: AppSpacing.sm),
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          ListTile(
                            leading: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: AppColors.softTint(
                                  theme.colorScheme.primary,
                                  isDark: isDark,
                                ),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.currency_exchange_rounded,
                                size: 20,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            title: const Text('Base currency'),
                            subtitle: Text(baseDisplay),
                            trailing: state.canChangeBaseCurrency
                                ? const Icon(Icons.chevron_right_rounded)
                                : Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.softTint(
                                        AppColors.warning,
                                        isDark: isDark,
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        AppSpacing.pillRadius,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.lock_outline_rounded,
                                          size: 14,
                                          color: AppColors.warning,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Locked',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: AppColors.warning,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                            onTap: isBusy || !state.canChangeBaseCurrency
                                ? null
                                : () => _onChangeBaseCurrency(context, state),
                          ),
                          const Divider(),
                          Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  state.canChangeBaseCurrency
                                      ? Icons.info_outline_rounded
                                      : Icons.lock_clock_outlined,
                                  size: 18,
                                  color: state.canChangeBaseCurrency
                                      ? theme.colorScheme.onSurfaceVariant
                                      : AppColors.warning,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    state.canChangeBaseCurrency
                                        ? 'You can change your base currency while no expenses are saved.'
                                        : 'Base currency cannot be changed while '
                                            '${state.transactionCount} '
                                            '${state.transactionCount == 1 ? 'expense exists' : 'expenses exist'}. '
                                            'Export your expenses and clear local data first to switch.',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const _SectionHeader(title: 'Appearance'),
                    const SizedBox(height: AppSpacing.sm),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Theme mode',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Choose light, dark, or match your device setting.',
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: SegmentedButton<AppThemePreference>(
                                segments: const [
                                  ButtonSegment(
                                    value: AppThemePreference.system,
                                    icon: Icon(Icons.brightness_auto_outlined),
                                    label: Text('System'),
                                  ),
                                  ButtonSegment(
                                    value: AppThemePreference.light,
                                    icon: Icon(Icons.light_mode_outlined),
                                    label: Text('Light'),
                                  ),
                                  ButtonSegment(
                                    value: AppThemePreference.dark,
                                    icon: Icon(Icons.dark_mode_outlined),
                                    label: Text('Dark'),
                                  ),
                                ],
                                selected: {state.settings.themePreference},
                                onSelectionChanged: isBusy
                                    ? null
                                    : (selection) {
                                        context
                                            .read<SettingsCubit>()
                                            .changeTheme(selection.first);
                                      },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const _SectionHeader(title: 'Data Management'),
                    const SizedBox(height: AppSpacing.sm),
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          ListTile(
                            leading: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: AppColors.softTint(
                                  theme.colorScheme.primary,
                                  isDark: isDark,
                                ),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.file_download_outlined,
                                size: 20,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            title: const Text('Export expenses (CSV)'),
                            subtitle: const Text(
                              'Save and share local expense records',
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            enabled: !isBusy,
                            onTap: isBusy ? null : () => _onExportCsv(context),
                          ),
                          const Divider(),
                          ListTile(
                            leading: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: AppColors.softTint(
                                  AppColors.danger,
                                  isDark: isDark,
                                ),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.delete_forever_outlined,
                                size: 20,
                                color: theme.colorScheme.error,
                              ),
                            ),
                            title: Text(
                              'Delete all local data',
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                            subtitle: const Text(
                              'Clear expenses, budgets, cached rates, and settings',
                            ),
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              color: theme.colorScheme.error,
                            ),
                            enabled: !isBusy,
                            onTap:
                                isBusy ? null : () => _onClearAllData(context),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const _SectionHeader(title: 'About'),
                    const SizedBox(height: AppSpacing.sm),
                    const Card(
                      child: Column(
                        children: [
                          ListTile(
                            leading: Icon(Icons.info_outline_rounded),
                            title: Text('App version'),
                            subtitle: Text(
                              '${AppConstants.appName} v${AppConstants.appVersion}',
                            ),
                          ),
                          Divider(),
                          ListTile(
                            leading: Icon(Icons.public_rounded),
                            title: Text('Exchange-rate provider'),
                            subtitle: Text(AppConstants.exchangeRateAttribution),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Text(
        title,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}
