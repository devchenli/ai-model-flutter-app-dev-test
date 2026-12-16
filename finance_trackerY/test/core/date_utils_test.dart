import 'package:finance_tracker/core/date_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DateUtilsLite', () {
    test('startOfMonth returns first day at midnight', () {
      final d = DateTime(2026, 12, 16, 15, 30);
      expect(DateUtilsLite.startOfMonth(d), DateTime(2026, 12, 1));
    });

    test('startOfNextMonth crosses year boundary', () {
      expect(
        DateUtilsLite.startOfNextMonth(DateTime(2026, 12, 5)),
        DateTime(2027, 1, 1),
      );
    });

    test('addMonths clamps day overflow', () {
      expect(
        DateUtilsLite.addMonths(DateTime(2026, 1, 31), 1),
        DateTime(2026, 2, 28),
      );
      expect(
        DateUtilsLite.addMonths(DateTime(2024, 1, 31), 1),
        DateTime(2024, 2, 29), // leap year
      );
      expect(
        DateUtilsLite.addMonths(DateTime(2026, 12, 15), 1),
        DateTime(2027, 1, 15),
      );
      expect(
        DateUtilsLite.addMonths(DateTime(2026, 3, 10), -2),
        DateTime(2026, 1, 10),
      );
    });

    test('isWithin is inclusive of start and exclusive of end', () {
      final start = DateTime(2026, 12, 1);
      final end = DateTime(2027, 1, 1);
      expect(DateUtilsLite.isWithin(start, start, end), isTrue);
      expect(DateUtilsLite.isWithin(DateTime(2026, 12, 31, 23, 59), start, end), isTrue);
      expect(DateUtilsLite.isWithin(end, start, end), isFalse);
      expect(DateUtilsLite.isWithin(DateTime(2026, 11, 30), start, end), isFalse);
    });
  });

  group('MonthKey', () {
    test('previous and next cross year boundaries', () {
      expect(const MonthKey(2026, 1).previous, const MonthKey(2025, 12));
      expect(const MonthKey(2026, 12).next, const MonthKey(2027, 1));
    });

    test('id is zero-padded', () {
      expect(const MonthKey(2026, 3).id, '2026-03');
      expect(const MonthKey(2026, 12).id, '2026-12');
    });

    test('comparability and equality', () {
      expect(const MonthKey(2026, 12), const MonthKey(2026, 12));
      expect(
        const MonthKey(2025, 12).compareTo(const MonthKey(2026, 1)),
        lessThan(0),
      );
    });

    test('start/end span the full month', () {
      const m = MonthKey(2026, 2);
      expect(m.start, DateTime(2026, 2, 1));
      expect(m.end, DateTime(2026, 3, 1));
    });
  });
}