import 'package:currencywise/core/utils/money_utils.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MoneyUtils', () {
    test('parses valid 2-digit decimal input to minor units', () {
      expect(
        MoneyUtils.parsePositiveAmountToMinorUnits('120.50', fractionDigits: 2),
        12050,
      );
      expect(
        MoneyUtils.parsePositiveAmountToMinorUnits('1,250.5', fractionDigits: 2),
        125050,
      );
      expect(
        MoneyUtils.parsePositiveAmountToMinorUnits('42', fractionDigits: 2),
        4200,
      );
    });

    test('handles 0-digit (JPY) and 3-digit (KWD) currencies', () {
      expect(
        MoneyUtils.parsePositiveAmountToMinorUnits('500', fractionDigits: 0),
        500,
      );
      expect(
        MoneyUtils.parsePositiveAmountToMinorUnits('500.5', fractionDigits: 0),
        isNull,
      );
      expect(
        MoneyUtils.parsePositiveAmountToMinorUnits('12.345', fractionDigits: 3),
        12345,
      );
    });

    test('rejects zero, negative, empty, and over-precision amounts', () {
      expect(
        MoneyUtils.parsePositiveAmountToMinorUnits('0', fractionDigits: 2),
        isNull,
      );
      expect(
        MoneyUtils.parsePositiveAmountToMinorUnits('-10.00', fractionDigits: 2),
        isNull,
      );
      expect(
        MoneyUtils.parsePositiveAmountToMinorUnits('10.123', fractionDigits: 2),
        isNull,
      );
      expect(
        MoneyUtils.parsePositiveAmountToMinorUnits('   ', fractionDigits: 2),
        isNull,
      );
    });

    test('converts minor units accurately using Decimal halfUp rounding', () {
      // 10.00 USD * 49.555 EGP/USD = 495.55 EGP -> 49555 minor units
      final converted = MoneyUtils.convertMinorUnits(
        amountMinor: 1000,
        fromFractionDigits: 2,
        fxRate: '49.555',
        toFractionDigits: 2,
      );
      expect(converted, 49555);

      // 100 JPY (0 digits) * 0.3251 EGP/JPY = 32.51 EGP -> 3251 minor units
      final jpyToEgp = MoneyUtils.convertMinorUnits(
        amountMinor: 100,
        fromFractionDigits: 0,
        fxRate: '0.3251',
        toFractionDigits: 2,
      );
      expect(jpyToEgp, 3251);
    });

    test('formats minor units with exact precision', () {
      expect(
        MoneyUtils.formatMinorUnits(12345, currencyCode: 'EGP'),
        'EGP 123.45',
      );
      expect(
        MoneyUtils.formatMinorUnits(500, currencyCode: 'JPY'),
        'JPY 500',
      );
      expect(
        MoneyUtils.formatMinorUnits(12345, currencyCode: 'KWD'),
        'KWD 12.345',
      );
    });

    test('decimalToMinorUnits rounds halfUp', () {
      expect(
        MoneyUtils.decimalToMinorUnits(
          Decimal.parse('12.345'),
          fractionDigits: 2,
        ),
        1235,
      );
    });
  });
}
