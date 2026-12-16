/// Money handling based on integer cents to avoid floating point errors.
///
/// All monetary amounts in the app are stored and calculated as integer
/// cents (`int`). Conversion to/from user-facing decimal strings happens
/// only at the UI boundary via [MoneyCents.parse] and [MoneyCents.format].
class MoneyCents {
  const MoneyCents._();

  /// Parses a user-entered decimal string (e.g. "12.5" or "1,234.06")
  /// into integer cents. Amounts with more than two decimal places are
  /// rounded to the nearest cent (half-up).
  ///
  /// Throws [FormatException] if the input is not a valid amount.
  static int parse(String input) {
    final cleaned = input.replaceAll(RegExp(r'[\s,¥$€]'), '');
    if (cleaned.isEmpty) {
      throw const FormatException('Amount is empty.');
    }
    final match = RegExp(r'^(\d+)(?:\.(\d+))?$').firstMatch(cleaned);
    if (match == null) {
      throw FormatException('Invalid amount: $input');
    }
    final whole = int.parse(match.group(1)!);
    final fraction = match.group(2) ?? '';
    if (fraction.length <= 2) {
      final centsFraction = int.parse(
        fraction.padRight(2, '0'),
      );
      return whole * 100 + centsFraction;
    }
    // Round half-up to the nearest cent.
    final extra = int.parse(fraction.substring(2, 3));
    final cents = int.parse(fraction.substring(0, 2));
    return whole * 100 + cents + (extra >= 5 ? 1 : 0);
  }

  /// Formats integer cents as a decimal string with exactly two decimals.
  static String format(int cents, {String symbol = '¥'}) {
    final negative = cents < 0;
    final absolute = cents.abs();
    final whole = absolute ~/ 100;
    final fraction = absolute % 100;
    final wholePart = _groupThousands(whole);
    return '${negative ? '-' : ''}$symbol$wholePart.'
        '${fraction.toString().padLeft(2, '0')}';
  }

  static String _groupThousands(int value) {
    final digits = value.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }
}