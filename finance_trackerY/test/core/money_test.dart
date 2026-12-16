import 'package:finance_tracker/core/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MoneyCents.parse', () {
    test('parses whole numbers', () {
      expect(MoneyCents.parse('5'), 500);
      expect(MoneyCents.parse('100'), 10000);
    });

    test('parses decimals', () {
      expect(MoneyCents.parse('12.5'), 1250);
      expect(MoneyCents.parse('12.50'), 1250);
      expect(MoneyCents.parse('0.01'), 1);
      expect(MoneyCents.parse('1234.56'), 123456);
    });

    test('avoids floating point precision errors', () {
      // 0.1 + 0.2 in double is 0.30000000000000004; cents math is exact.
      expect(MoneyCents.parse('0.1') + MoneyCents.parse('0.2'), 30);
      expect(MoneyCents.parse('0.3'), 30);
      // Classic 19.99 * 3 style accumulation.
      var total = 0;
      for (var i = 0; i < 3; i++) {
        total += MoneyCents.parse('19.99');
      }
      expect(total, 5997);
    });

    test('strips currency symbols, spaces and thousands separators', () {
      expect(MoneyCents.parse('¥1,234.50'), 123450);
      expect(MoneyCents.parse(' 12.3 '), 1230);
    });

    test('rounds half-up beyond two decimals', () {
      expect(MoneyCents.parse('1.005'), 101);
      expect(MoneyCents.parse('1.004'), 100);
    });

    test('rejects invalid input', () {
      expect(() => MoneyCents.parse(''), throwsFormatException);
      expect(() => MoneyCents.parse('abc'), throwsFormatException);
      expect(() => MoneyCents.parse('1.2.3'), throwsFormatException);
      expect(() => MoneyCents.parse('-5'), throwsFormatException);
      expect(() => MoneyCents.parse('1e3'), throwsFormatException);
    });
  });

  group('MoneyCents.format', () {
    test('formats with two decimals and symbol', () {
      expect(MoneyCents.format(0), '¥0.00');
      expect(MoneyCents.format(1), '¥0.01');
      expect(MoneyCents.format(1250), '¥12.50');
      expect(MoneyCents.format(123456), '¥1,234.56');
    });

    test('formats negative amounts', () {
      expect(MoneyCents.format(-3050), '-¥30.50');
    });

    test('round trip with parse', () {
      for (final cents in [0, 1, 99, 100, 999999, 123456789]) {
        expect(MoneyCents.parse(MoneyCents.format(cents)), cents);
      }
    });
  });
}