/// 日期与月份边界工具。所有区间均为「左闭右开」，避免跨月边界误差。
class DateUtilsX {
  DateUtilsX._();

  /// 某年某月（month 为 1-12）的第一天 00:00。
  static DateTime startOfMonth(int year, int month) => DateTime(year, month, 1);

  /// 某年某月的下一个月的第一天（即本月的右开区间上界）。
  static DateTime startOfNextMonth(int year, int month) {
    if (month == 12) return DateTime(year + 1, 1, 1);
    return DateTime(year, month + 1, 1);
  }

  /// 判断日期是否落在 [start, endExclusive) 区间内（按自然日比较）。
  static bool isInMonth(DateTime date, int year, int month) {
    return date.year == year && date.month == month;
  }

  static bool isBetweenInclusive(
      DateTime date, DateTime startInclusive, DateTime endInclusive) {
    final d = DateTime(date.year, date.month, date.day);
    return !d.isBefore(startInclusive) && !d.isAfter(endInclusive);
  }

  /// 把月份索引规整为 [0, 12)，用于「最近 N 个月」的推算。
  static DateTime addMonths(DateTime date, int delta) {
    final total = date.year * 12 + (date.month - 1) + delta;
    final year = total ~/ 12;
    final month = total % 12 + 1;
    return DateTime(year, month, 1);
  }

  /// 稳定的月份 key，便于分组比较（year * 12 + month）。
  static int monthKey(int year, int month) => year * 12 + month;

  static String formatMonthLabel(int year, int month) => '$year年$month月';

  static String formatDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
