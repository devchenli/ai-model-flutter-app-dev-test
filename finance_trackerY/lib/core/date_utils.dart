/// Helpers for month boundaries and month keys used by statistics.
class DateUtilsLite {
  const DateUtilsLite._();

  /// First moment of the month containing [date] (local time).
  static DateTime startOfMonth(DateTime date) =>
      DateTime(date.year, date.month, 1);

  /// First moment of the month after the month containing [date].
  static DateTime startOfNextMonth(DateTime date) =>
      DateTime(date.year, date.month + 1, 1);

  /// Adds [months] months to [date], clamping the day of month to the
  /// last valid day (e.g. Jan 31 + 1 month -> Feb 28/29).
  static DateTime addMonths(DateTime date, int months) {
    final targetMonth = date.month - 1 + months;
    final year = date.year + (targetMonth ~/ 12);
    final month = targetMonth % 12 + 1;
    final maxDay = _daysInMonth(year, month);
    final day = date.day > maxDay ? maxDay : date.day;
    return DateTime(year, month, day);
  }

  /// Returns `true` if [date] falls inside [start, end).
  static bool isWithin(DateTime date, DateTime start, DateTime end) =>
      !date.isBefore(start) && date.isBefore(end);

  static int _daysInMonth(int year, int month) {
    // Day 0 of the next month is the last day of this month.
    return DateTime(year, month + 1, 0).day;
  }
}

/// A calendar month identified by year and month (1-12).
class MonthKey implements Comparable<MonthKey> {
  const MonthKey(this.year, this.month);

  final int year;
  final int month;

  factory MonthKey.fromDateTime(DateTime date) =>
      MonthKey(date.year, date.month);

  DateTime get start => DateTime(year, month, 1);

  DateTime get end => DateTime(year, month + 1, 1);

  MonthKey get previous => MonthKey.fromDateTime(
    DateTime(year, month - 1, 1),
  );

  MonthKey get next => MonthKey.fromDateTime(
    DateTime(year, month + 1, 1),
  );

  /// Stable key like "2026-12".
  String get id => '$year-${month.toString().padLeft(2, '0')}';

  @override
  int compareTo(MonthKey other) {
    final byYear = year.compareTo(other.year);
    return byYear != 0 ? byYear : month.compareTo(other.month);
  }

  @override
  bool operator ==(Object other) =>
      other is MonthKey && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);

  @override
  String toString() => id;
}