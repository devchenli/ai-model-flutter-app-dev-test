import 'package:flutter_test/flutter_test.dart';

import 'package:finance_tracker/core/money.dart';

void main() {
  group('Money.tryParseCents', () {
    test('解析整数与小数金额为分', () {
      expect(Money.tryParseCents('12'), 1200);
      expect(Money.tryParseCents('12.3'), 1230);
      expect(Money.tryParseCents('12.34'), 1234);
      expect(Money.tryParseCents('0.05'), 5);
      expect(Money.tryParseCents('.5'), 50);
      expect(Money.tryParseCents('.05'), 5);
      expect(Money.tryParseCents(' 100 '), 10000);
    });

    test('拒绝非法输入', () {
      expect(Money.tryParseCents(''), isNull);
      expect(Money.tryParseCents('abc'), isNull);
      expect(Money.tryParseCents('-5'), isNull);
      expect(Money.tryParseCents('1.234'), isNull);
      expect(Money.tryParseCents('12.'), isNull);
      expect(Money.tryParseCents('1..2'), isNull);
      expect(Money.tryParseCents('1e3'), isNull);
      expect(Money.tryParseCents('999999999999'), isNull);
    });

    test('避免浮点精度：0.1 + 0.2 场景以分计算精确', () {
      final a = Money.tryParseCents('0.1')!;
      final b = Money.tryParseCents('0.2')!;
      expect(a + b, 30);
      // 若用 double：0.1 + 0.2 != 0.3
      expect(0.1 + 0.2 == 0.3, isFalse);
    });
  });

  group('Money.isValidPositiveAmount', () {
    test('只有大于 0 的金额有效', () {
      expect(Money.isValidPositiveAmount('0.01'), isTrue);
      expect(Money.isValidPositiveAmount('0'), isFalse);
      expect(Money.isValidPositiveAmount('0.00'), isFalse);
      expect(Money.isValidPositiveAmount('-1'), isFalse);
      expect(Money.isValidPositiveAmount('x'), isFalse);
    });
  });

  group('Money.format', () {
    test('带千分位与两位小数', () {
      expect(Money.format(0), '0.00');
      expect(Money.format(5), '0.05');
      expect(Money.format(1234), '12.34');
      expect(Money.format(123456789), '1,234,567.89');
      expect(Money.format(-1234), '-12.34');
    });

    test('带符号格式化', () {
      expect(Money.formatSigned(1234, positive: true), '+12.34');
      expect(Money.formatSigned(-1234, positive: false), '-12.34');
    });
  });
}
