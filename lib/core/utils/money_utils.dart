import 'package:decimal/decimal.dart';
import 'package:intl/intl.dart';

import '../constants/currency_metadata.dart';

/// Shared exact-decimal money arithmetic and currency formatting utilities.
///
/// All monetary storage uses integer minor units paired with [fractionDigits],
/// and all exchange-rate multiplication uses [Decimal] (PRD Section 10.4).
abstract final class MoneyUtils {
  /// Parses a user-entered decimal string (e.g. `"120.50"`) into integer minor
  /// units for a currency with [fractionDigits].
  ///
  /// Returns `null` if the string is invalid, negative, zero, or has more
  /// fractional digits than [fractionDigits] allows.
  static int? parsePositiveAmountToMinorUnits(
    String rawInput, {
    required int fractionDigits,
  }) {
    final cleaned = rawInput.trim().replaceAll(',', '');
    if (cleaned.isEmpty) return null;

    final parsed = Decimal.tryParse(cleaned);
    if (parsed == null || parsed <= Decimal.zero) {
      return null;
    }

    if (parsed.scale > fractionDigits) {
      return null;
    }

    final minorDecimal = parsed.shift(fractionDigits);
    final minorBigInt = minorDecimal.toBigInt();
    if (!minorBigInt.isValidInt || minorBigInt <= BigInt.zero) {
      return null;
    }
    return minorBigInt.toInt();
  }

  /// Converts integer [minorUnits] into an exact [Decimal] using [fractionDigits].
  static Decimal minorUnitsToDecimal(
    int minorUnits, {
    required int fractionDigits,
  }) {
    return Decimal.fromInt(minorUnits).shift(-fractionDigits);
  }

  /// Converts a [Decimal] amount to integer minor units using `halfUp` rounding
  /// at [fractionDigits].
  static int decimalToMinorUnits(
    Decimal amount, {
    required int fractionDigits,
  }) {
    final rounded = amount.round(scale: fractionDigits);
    return rounded.shift(fractionDigits).toBigInt().toInt();
  }

  /// Converts [amountMinor] from a currency with [fromFractionDigits] to a
  /// target currency with [toFractionDigits] using decimal string [fxRate]
  /// (target units per 1 source unit).
  static int convertMinorUnits({
    required int amountMinor,
    required int fromFractionDigits,
    required String fxRate,
    required int toFractionDigits,
  }) {
    final rate = Decimal.parse(fxRate.trim());
    if (rate <= Decimal.zero) {
      throw ArgumentError.value(fxRate, 'fxRate', 'must be greater than zero');
    }
    final sourceDecimal = minorUnitsToDecimal(
      amountMinor,
      fractionDigits: fromFractionDigits,
    );
    final convertedDecimal = sourceDecimal * rate;
    return decimalToMinorUnits(
      convertedDecimal,
      fractionDigits: toFractionDigits,
    );
  }

  /// Multiplies a decimal [amount] by [fxRate] and returns the formatted result
  /// rounded to [targetFractionDigits] (`halfUp`).
  static Decimal convertDecimal({
    required Decimal amount,
    required String fxRate,
    required int targetFractionDigits,
  }) {
    final rate = Decimal.parse(fxRate.trim());
    if (rate <= Decimal.zero) {
      throw ArgumentError.value(fxRate, 'fxRate', 'must be greater than zero');
    }
    return (amount * rate).round(scale: targetFractionDigits);
  }

  /// Formats [minorUnits] consistently across all screens (PRD Section 10.4).
  static String formatMinorUnits(
    int minorUnits, {
    required String currencyCode,
    int? fractionDigits,
    bool includeCurrencyCode = true,
  }) {
    final normalizedCode = currencyCode.trim().toUpperCase();
    final digits =
        fractionDigits ?? CurrencyMetadataRegistry.fractionDigitsFor(normalizedCode);
    final decimalValue = minorUnitsToDecimal(minorUnits, fractionDigits: digits);
    final formatter = NumberFormat.decimalPatternDigits(
      locale: 'en_US',
      decimalDigits: digits,
    );
    final formattedNumber = formatter.format(decimalValue.toDouble());
    if (!includeCurrencyCode) {
      return formattedNumber;
    }
    return '$normalizedCode $formattedNumber';
  }

  /// Formats a [Decimal] value for converter/preview display.
  static String formatDecimal(
    Decimal value, {
    required String currencyCode,
    int? fractionDigits,
    bool includeCurrencyCode = true,
  }) {
    final normalizedCode = currencyCode.trim().toUpperCase();
    final digits =
        fractionDigits ?? CurrencyMetadataRegistry.fractionDigitsFor(normalizedCode);
    final formatter = NumberFormat.decimalPatternDigits(
      locale: 'en_US',
      decimalDigits: digits,
    );
    final rounded = value.round(scale: digits);
    final formattedNumber = formatter.format(rounded.toDouble());
    if (!includeCurrencyCode) {
      return formattedNumber;
    }
    return '$normalizedCode $formattedNumber';
  }

  /// Calculates percentage used (`spentMinor / budgetMinor * 100`).
  static double calculateUsagePercentage({
    required int spentMinor,
    required int budgetMinor,
  }) {
    if (budgetMinor <= 0) return 0;
    return (spentMinor / budgetMinor) * 100.0;
  }
}
