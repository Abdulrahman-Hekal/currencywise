import 'package:material_ui/material_ui.dart';

import '../../core/utils/money_utils.dart';

/// Consistently formats an expense or summary amount in its original currency
/// along with an optional converted base-currency equivalent using [MoneyUtils].
class CurrencyAmountText extends StatelessWidget {
  const CurrencyAmountText({
    super.key,
    required this.amountMinor,
    required this.currencyCode,
    this.fractionDigits,
    this.baseAmountMinor,
    this.baseCurrencyCode,
    this.baseFractionDigits,
    this.isPending = false,
    this.primaryStyle,
    this.secondaryStyle,
    this.crossAxisAlignment = CrossAxisAlignment.end,
    this.showApproximatePrefix = true,
  });

  final int amountMinor;
  final String currencyCode;
  final int? fractionDigits;
  final int? baseAmountMinor;
  final String? baseCurrencyCode;
  final int? baseFractionDigits;
  final bool isPending;
  final TextStyle? primaryStyle;
  final TextStyle? secondaryStyle;
  final CrossAxisAlignment crossAxisAlignment;
  final bool showApproximatePrefix;

  bool get _hasDistinctBaseAmount {
    if (isPending || baseAmountMinor == null || baseCurrencyCode == null) {
      return false;
    }
    return currencyCode.trim().toUpperCase() !=
        baseCurrencyCode!.trim().toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final originalText = MoneyUtils.formatMinorUnits(
      amountMinor,
      currencyCode: currencyCode,
      fractionDigits: fractionDigits,
    );

    final resolvedPrimaryStyle = primaryStyle ??
        theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
        );

    final resolvedSecondaryStyle = secondaryStyle ??
        theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        );

    if (!_hasDistinctBaseAmount) {
      return Text(
        originalText,
        style: resolvedPrimaryStyle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    final formattedBase = MoneyUtils.formatMinorUnits(
      baseAmountMinor!,
      currencyCode: baseCurrencyCode!,
      fractionDigits: baseFractionDigits,
    );
    final baseDisplay =
        showApproximatePrefix ? '≈ $formattedBase' : formattedBase;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: crossAxisAlignment,
      children: [
        Text(
          originalText,
          style: resolvedPrimaryStyle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          baseDisplay,
          style: resolvedSecondaryStyle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
