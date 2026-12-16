import 'package:finance_tracker/core/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Money.parseToCents', () {
    test('parses whole yuan', () {
      expect(Money.parseToCents('100'), 10000);
    });

    test('parses one decimal place', () {
      expect(Money.parseToCents('12.3'), 1230);
    });

    test('parses two decimal places', () {
      expect(Money.parseToCents('12.34'), 1234);
    });

    test('parses zero-point-five exactly (no float drift)', () {
      expect(Money.parseToCents('0.05'), 5);
      // 0.1 + 0.2 in floats is 0.30000000000000004; cents stay exact.
      expect(Money.parseToCents('0.1') + Money.parseToCents('0.2'), 30);
    });

    test('trims surrounding whitespace', () {
      expect(Money.parseToCents(' 42.50 '), 4250);
    });

    test('rejects zero', () {
      expect(() => Money.parseToCents('0'), throwsFormatException);
      expect(() => Money.parseToCents('0.00'), throwsFormatException);
    });

    test('rejects negative amounts', () {
      expect(() => Money.parseToCents('-5'), throwsFormatException);
    });

    test('rejects more than two decimal places', () {
      expect(() => Money.parseToCents('1.234'), throwsFormatException);
    });

    test('rejects garbage', () {
      expect(() => Money.parseToCents('abc'), throwsFormatException);
      expect(() => Money.parseToCents(''), throwsFormatException);
      expect(() => Money.parseToCents('1.2.3'), throwsFormatException);
      expect(() => Money.parseToCents('1e3'), throwsFormatException);
    });
  });

  group('Money.format', () {
    test('formats cents with two decimals', () {
      expect(Money.format(123456), '¥1,234.56');
    });

    test('formats zero', () {
      expect(Money.format(0), '¥0.00');
    });

    test('formats small amounts', () {
      expect(Money.format(5), '¥0.05');
    });

    test('uses custom symbol', () {
      expect(Money.format(100, symbol: r'$'), r'$1.00');
    });

    test('formats negative amounts with leading sign', () {
      expect(Money.format(-123456), '-¥1,234.56');
    });
  });
}
