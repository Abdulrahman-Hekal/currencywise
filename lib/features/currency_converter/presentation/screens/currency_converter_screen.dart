import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/app_dependencies.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/money_utils.dart';
import '../../../../shared/models/exchange_rate_model.dart';
import '../../../../shared/widgets/searchable_currency_sheet.dart';
import '../cubit/currency_converter_cubit.dart';
import '../cubit/currency_converter_state.dart';

class CurrencyConverterScreen extends StatelessWidget {
  const CurrencyConverterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = context.read<AppDependencies>();
    return BlocProvider<CurrencyConverterCubit>(
      create: (_) => CurrencyConverterCubit(
        exchangeRateRepository: deps.exchangeRateRepository,
        preferencesRepository: deps.preferencesRepository,
        refreshBus: deps.refreshBus,
      ),
      child: const _CurrencyConverterView(),
    );
  }
}

class _CurrencyConverterView extends StatefulWidget {
  const _CurrencyConverterView();

  @override
  State<_CurrencyConverterView> createState() => _CurrencyConverterViewState();
}

class _CurrencyConverterViewState extends State<_CurrencyConverterView> {
  final TextEditingController _amountController = TextEditingController(
    text: '1',
  );

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _convert(CurrencyConverterCubit cubit) {
    FocusScope.of(context).unfocus();
    if (cubit.updateAmount(_amountController.text.trim())) {
      unawaited(cubit.convert());
    }
  }

  Future<void> _pickCurrency(
    CurrencyConverterCubit cubit, {
    required bool isFrom,
  }) async {
    cubit.setAmountText(_amountController.text.trim());
    final selected = await SearchableCurrencySheet.show(
      context,
      currencies: cubit.currencies,
      selectedCode: isFrom ? cubit.fromCurrency.code : cubit.toCurrency.code,
      title: isFrom ? 'From currency' : 'To currency',
    );

    if (selected == null || !mounted) return;

    if (isFrom) {
      cubit.selectFromCurrency(selected);
    } else {
      cubit.selectToCurrency(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CurrencyConverterCubit>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Currency Converter'),
        actions: [
          BlocBuilder<CurrencyConverterCubit, CurrencyConverterState>(
            builder: (context, state) {
              final isLoading = state is CurrencyConverterLoading;
              return IconButton(
                tooltip: 'Refresh rate',
                onPressed: isLoading ? null : () => _convert(cubit),
                icon: const Icon(Icons.refresh_rounded),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: BlocBuilder<CurrencyConverterCubit, CurrencyConverterState>(
          builder: (context, state) {
            final isLoading = state is CurrencyConverterLoading;

            return ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                TextField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Amount',
                    hintText: 'Enter amount',
                  ),
                  onChanged: cubit.setAmountText,
                  onSubmitted: (_) => _convert(cubit),
                ),
                const SizedBox(height: AppSpacing.md),
                _CurrencyTile(
                  label: 'From',
                  currency: cubit.fromCurrency,
                  onTap: () => _pickCurrency(cubit, isFrom: true),
                ),
                Center(
                  child: IconButton(
                    tooltip: 'Swap currencies',
                    icon: const Icon(Icons.swap_vert_rounded),
                    onPressed: isLoading
                        ? null
                        : () {
                            cubit.setAmountText(_amountController.text.trim());
                            cubit.swapCurrencies();
                          },
                  ),
                ),
                _CurrencyTile(
                  label: 'To',
                  currency: cubit.toCurrency,
                  onTap: () => _pickCurrency(cubit, isFrom: false),
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton(
                  onPressed: isLoading ? null : () => _convert(cubit),
                  child: const Text('Convert'),
                ),
                const SizedBox(height: AppSpacing.md),
                _ResultCard(state: state),
                const SizedBox(height: AppSpacing.md),
                Text(
                  AppConstants.exchangeRateDisclaimer,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CurrencyTile extends StatelessWidget {
  const _CurrencyTile({
    required this.label,
    required this.currency,
    required this.onTap,
  });

  final String label;
  final CurrencyInfoModel currency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text('$label: ${currency.code}'),
        subtitle: Text(currency.name),
        trailing: const Icon(Icons.arrow_drop_down_rounded),
        onTap: onTap,
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.state});

  final CurrencyConverterState state;

  (String label, Color color, IconData icon) _badgeForSource(
    RateSource source,
    ThemeData theme,
  ) {
    return switch (source) {
      RateSource.identity => (
          'Same currency (1:1)',
          AppColors.success,
          Icons.check_circle_outline_rounded,
        ),
      RateSource.liveApi => (
          'Live reference rate (${AppConstants.frankfurterProviderName})',
          AppColors.success,
          Icons.cloud_done_outlined,
        ),
      RateSource.cacheFresh => (
          'Cached rate (offline copy)',
          theme.colorScheme.primary,
          Icons.offline_pin_outlined,
        ),
      RateSource.cacheStale => (
          'Cached rate (offline • may be outdated)',
          AppColors.warning,
          Icons.cloud_off_rounded,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: switch (state) {
          CurrencyConverterInitial() => Text(
              'Enter an amount and tap Convert.',
              style: theme.textTheme.bodyMedium,
            ),
          CurrencyConverterLoading() => const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: CircularProgressIndicator(),
              ),
            ),
          CurrencyConverterError(:final message) => Row(
              children: [
                Icon(Icons.error_outline_rounded,
                    color: theme.colorScheme.error),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              ],
            ),
          CurrencyConverterSuccess s => () {
              final (badgeLabel, badgeColor, badgeIcon) =
                  _badgeForSource(s.source, theme);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${MoneyUtils.formatDecimal(s.amount, currencyCode: s.fromCurrency.code, includeCurrencyCode: false)} ${s.fromCurrency.code} =',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    MoneyUtils.formatDecimal(
                      s.convertedAmount,
                      currencyCode: s.toCurrency.code,
                    ),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    '1 ${s.fromCurrency.code} = '
                    '${MoneyUtils.formatDecimal(s.exchangeRate, currencyCode: s.toCurrency.code, includeCurrencyCode: false, fractionDigits: 4)} ${s.toCurrency.code}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.softTint(badgeColor, isDark: isDark),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(badgeIcon, size: 16, color: badgeColor),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            badgeLabel,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: badgeColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (s.observationDate != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Rate date: ${AppDateUtils.toIsoDateString(s.observationDate!)}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              );
            }(),
        },
      ),
    );
  }
}
