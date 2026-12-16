import 'package:currencywise/core/utils/date_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppDateUtils', () {
    test('formats and parses ISO date strings', () {
      final date = DateTime(2026, 12, 6, 15, 30);
      expect(AppDateUtils.toIsoDateString(date), '2026-12-06');
      expect(AppDateUtils.parseIsoDate('2026-12-06'), DateTime(2026, 12, 6));
    });

    test('formats month keys and labels', () {
      final date = DateTime(2026, 12, 16);
      expect(AppDateUtils.toMonthKey(date), '2026-12');
      expect(AppDateUtils.formatMonthLabel('2026-12'), 'December 2026');
      expect(AppDateUtils.previousMonthKey('2026-01'), '2025-12');
      expect(AppDateUtils.nextMonthKey('2026-12'), '2027-01');
    });

    test('builds last N month keys oldest to newest', () {
      final anchor = DateTime(2026, 3, 15);
      expect(
        AppDateUtils.lastNMonthKeys(anchor, 6),
        ['2025-10', '2025-11', '2025-12', '2026-01', '2026-02', '2026-03'],
      );
    });

    test('detects future calendar dates ignoring time-of-day', () {
      final ref = DateTime(2026, 12, 16, 22, 0);
      expect(
        AppDateUtils.isFutureDate(DateTime(2026, 12, 16, 23, 59), reference: ref),
        isFalse,
      );
      expect(
        AppDateUtils.isFutureDate(DateTime(2026, 12, 17, 0, 1), reference: ref),
        isTrue,
      );
    });
  });
}
