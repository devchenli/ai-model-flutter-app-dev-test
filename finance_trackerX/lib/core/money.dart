import 'package:intl/intl.dart';

/// Money helpers.
///
/// All monetary amounts in the app are stored and computed as integer cents
/// to avoid floating point precision issues. This class only handles
/// conversion between user-facing decimal strings and cents, and display
/// formatting.
class Money {
  Money._();

  /// Parses a decimal string such as `"12.34"` into integer cents.
  ///
  /// Throws [FormatException] when the input is not a valid non-negative
  /// amount with at most 2 decimal places. Zero is considered invalid
  /// (amounts must be greater than 0).
  static int parseToCents(String input) {
    final trimmed = input.trim();
    final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(trimmed);
    if (match == null) {
      throw const FormatException('金额格式无效');
    }
    final whole = int.parse(match.group(1)!);
    final fraction = (match.group(2) ?? '').padRight(2, '0');
    final cents = whole * 100 + int.parse(fraction);
    if (cents <= 0) {
      throw const FormatException('金额必须大于 0');
    }
    return cents;
  }

  /// Formats integer cents as a display string, e.g. `123456 -> "¥1,234.56"`.
  /// Negative amounts render as `-¥1,234.56`.
  static String format(int cents, {String symbol = '¥'}) {
    final negative = cents < 0;
    final value = cents.abs() / 100.0;
    final formatted = NumberFormat('#,##0.00').format(value);
    return '${negative ? '-' : ''}$symbol$formatted';
  }
}
