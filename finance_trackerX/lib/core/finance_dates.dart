/// Date helpers for month boundaries and month arithmetic.
///
/// A "month" is identified by a [DateTime] normalized to the first day of
/// that month, with time set to midnight in local time.
class FinanceDates {
  FinanceDates._();

  /// Returns [date] normalized to the first day of its month at 00:00.
  static DateTime firstDayOfMonth(DateTime date) {
    return DateTime(date.year, date.month, 1);
  }

  /// Returns the last day of the month containing [date].
  static DateTime lastDayOfMonth(DateTime date) {
    return DateTime(date.year, date.month + 1, 0);
  }

  /// Adds [months] to the month containing [date] (may be negative).
  static DateTime addMonths(DateTime date, int months) {
    return DateTime(date.year, date.month + months, 1);
  }

  /// Returns true when [date] falls inside the month containing [month].
  static bool isInMonth(DateTime date, DateTime month) {
    final m = firstDayOfMonth(month);
    return !date.isBefore(m) && date.isBefore(DateTime(m.year, m.month + 1, 1));
  }

  static const List<String> _monthNames = [
    '1月',
    '2月',
    '3月',
    '4月',
    '5月',
    '6月',
    '7月',
    '8月',
    '9月',
    '10月',
    '11月',
    '12月',
  ];

  /// Localized month label such as `2026年12月`.
  static String monthLabel(DateTime month) {
    return '${month.year}年${_monthNames[month.month - 1]}';
  }

  /// Short month label such as `12月`.
  static String shortMonthLabel(DateTime month) {
    return _monthNames[month.month - 1];
  }

  /// Formats a date as `yyyy-MM-dd` (used for storage).
  static String toStorageString(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Parses a `yyyy-MM-dd` storage string. Throws [FormatException] if invalid.
  static DateTime parseStorageString(String value) {
    final match =
        RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value.trim());
    if (match == null) {
      throw FormatException('日期格式无效: $value');
    }
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    if (month < 1 || month > 12 || day < 1 || day > 31) {
      throw FormatException('日期无效: $value');
    }
    final date = DateTime(year, month, day);
    // Guards against invalid calendar dates like 2026-02-31.
    if (date.year != year || date.month != month || date.day != day) {
      throw FormatException('日期无效: $value');
    }
    return date;
  }
}
