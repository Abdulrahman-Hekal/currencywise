import 'package:intl/intl.dart';

/// Shared date formatting and calendar-key helpers.
abstract final class AppDateUtils {
  static final DateFormat _isoDateFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat _monthKeyFormat = DateFormat('yyyy-MM');
  static final DateFormat _monthLabelFormat = DateFormat('MMMM yyyy');
  static final DateFormat _displayDateFormat = DateFormat('d MMM yyyy');
  static final DateFormat _shortMonthFormat = DateFormat('MMM');

  /// Formats a local calendar [DateTime] as `YYYY-MM-DD`.
  static String toIsoDateString(DateTime date) {
    return _isoDateFormat.format(DateTime(date.year, date.month, date.day));
  }

  /// Parses a `YYYY-MM-DD` string into a local midnight [DateTime].
  static DateTime parseIsoDate(String isoDate) {
    final parts = isoDate.trim().split('-');
    if (parts.length != 3) {
      throw FormatException('Invalid ISO date string: $isoDate');
    }
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  /// Formats [date] as a budget/analytics month key (`YYYY-MM`).
  static String toMonthKey(DateTime date) {
    return _monthKeyFormat.format(DateTime(date.year, date.month));
  }

  /// Parses a `YYYY-MM` month key into the first day of that month.
  static DateTime parseMonthKey(String monthKey) {
    final parts = monthKey.trim().split('-');
    if (parts.length != 2) {
      throw FormatException('Invalid month key: $monthKey');
    }
    return DateTime(int.parse(parts[0]), int.parse(parts[1]));
  }

  /// Returns a human-readable month label such as `December 2026`.
  static String formatMonthLabel(String monthKey) {
    return _monthLabelFormat.format(parseMonthKey(monthKey));
  }

  /// Returns a compact month name such as `Dec`.
  static String formatShortMonth(String monthKey) {
    return _shortMonthFormat.format(parseMonthKey(monthKey));
  }

  /// Formats [date] for cards and detail views (e.g. `16 Dec 2026`).
  static String formatDisplayDate(DateTime date) {
    return _displayDateFormat.format(date);
  }

  /// Returns the previous month key (`YYYY-MM`) relative to [monthKey].
  static String previousMonthKey(String monthKey) {
    final dt = parseMonthKey(monthKey);
    return toMonthKey(DateTime(dt.year, dt.month - 1));
  }

  /// Returns the next month key (`YYYY-MM`) relative to [monthKey].
  static String nextMonthKey(String monthKey) {
    final dt = parseMonthKey(monthKey);
    return toMonthKey(DateTime(dt.year, dt.month + 1));
  }

  /// Returns [count] consecutive month keys ending at [anchor]'s month,
  /// ordered oldest to newest.
  static List<String> lastNMonthKeys(DateTime anchor, int count) {
    if (count <= 0) return const [];
    final keys = <String>[];
    for (var i = count - 1; i >= 0; i--) {
      keys.add(toMonthKey(DateTime(anchor.year, anchor.month - i)));
    }
    return keys;
  }

  /// Returns `true` when [date]'s calendar day is strictly after [reference]'s day.
  static bool isFutureDate(DateTime date, {DateTime? reference}) {
    final ref = reference ?? DateTime.now();
    final targetDay = DateTime(date.year, date.month, date.day);
    final refDay = DateTime(ref.year, ref.month, ref.day);
    return targetDay.isAfter(refDay);
  }
}
