import 'package:finance_tracker/core/finance_dates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FinanceDates month boundaries', () {
    test('firstDayOfMonth normalizes to midnight on day 1', () {
      final d = FinanceDates.firstDayOfMonth(DateTime(2026, 12, 16, 15, 30));
      expect(d, DateTime(2026, 12, 1));
    });

    test('lastDayOfMonth handles 30/31/28/29-day months', () {
      expect(FinanceDates.lastDayOfMonth(DateTime(2026, 12, 1)).day, 31);
      expect(FinanceDates.lastDayOfMonth(DateTime(2026, 4, 10)).day, 30);
      expect(FinanceDates.lastDayOfMonth(DateTime(2026, 2, 10)).day, 28);
      expect(FinanceDates.lastDayOfMonth(DateTime(2024, 2, 10)).day, 29);
    });

    test('addMonths crosses year boundaries', () {
      expect(FinanceDates.addMonths(DateTime(2026, 12, 1), 1),
          DateTime(2027, 1, 1));
      expect(FinanceDates.addMonths(DateTime(2026, 1, 1), -1),
          DateTime(2025, 12, 1));
      expect(FinanceDates.addMonths(DateTime(2026, 5, 1), -6),
          DateTime(2025, 11, 1));
    });

    test('isInMonth includes both boundaries', () {
      final month = DateTime(2026, 12, 1);
      expect(FinanceDates.isInMonth(DateTime(2026, 12, 1), month), isTrue);
      expect(FinanceDates.isInMonth(DateTime(2026, 12, 31), month), isTrue);
      expect(FinanceDates.isInMonth(DateTime(2026, 11, 30), month), isFalse);
      expect(FinanceDates.isInMonth(DateTime(2027, 1, 1), month), isFalse);
    });
  });

  group('FinanceDates storage format', () {
    test('toStorageString pads components', () {
      expect(FinanceDates.toStorageString(DateTime(2026, 3, 5)), '2026-03-05');
    });

    test('parseStorageString round-trips', () {
      final d = DateTime(2026, 12, 16);
      expect(FinanceDates.parseStorageString('2026-12-16'), d);
    });

    test('parseStorageString rejects invalid formats', () {
      expect(() => FinanceDates.parseStorageString('2026/12/16'),
          throwsFormatException);
      expect(() => FinanceDates.parseStorageString('16-12-2026'),
          throwsFormatException);
      expect(() => FinanceDates.parseStorageString('2026-13-01'),
          throwsFormatException);
      expect(() => FinanceDates.parseStorageString('2026-02-31'),
          throwsFormatException);
    });
  });

  group('labels', () {
    test('monthLabel and shortMonthLabel', () {
      expect(FinanceDates.monthLabel(DateTime(2026, 12, 1)), '2026年12月');
      expect(FinanceDates.shortMonthLabel(DateTime(2026, 7, 1)), '7月');
    });
  });
}
