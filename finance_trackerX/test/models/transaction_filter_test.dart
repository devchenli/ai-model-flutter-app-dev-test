import 'package:finance_tracker/models/transaction.dart';
import 'package:finance_tracker/models/transaction_filter.dart';
import 'package:finance_tracker/models/transaction_type.dart';
import 'package:flutter_test/flutter_test.dart';

Transaction _txn({
  int id = 1,
  int cents = 100,
  TransactionType type = TransactionType.expense,
  int categoryId = 1,
  DateTime? date,
  String note = '',
}) {
  return Transaction(
    id: id,
    amountCents: cents,
    type: type,
    categoryId: categoryId,
    date: date ?? DateTime(2026, 12, 15),
    note: note,
  );
}

void main() {
  group('TransactionFilter.matches', () {
    test('empty filter matches everything', () {
      const filter = TransactionFilter();
      expect(filter.isEmpty, isTrue);
      expect(filter.matches(_txn()), isTrue);
      expect(filter.matches(_txn(type: TransactionType.income)), isTrue);
    });

    test('filters by type', () {
      const filter = TransactionFilter(type: TransactionType.income);
      expect(filter.matches(_txn(type: TransactionType.income)), isTrue);
      expect(filter.matches(_txn(type: TransactionType.expense)), isFalse);
    });

    test('filters by category ids', () {
      const filter = TransactionFilter(categoryIds: {2, 3});
      expect(filter.matches(_txn(categoryId: 2)), isTrue);
      expect(filter.matches(_txn(categoryId: 1)), isFalse);
    });

    test('empty category id set is ignored', () {
      const filter = TransactionFilter(categoryIds: {});
      expect(filter.matches(_txn(categoryId: 7)), isTrue);
    });

    test('filters by inclusive date range at day granularity', () {
      final filter = TransactionFilter(
        dateFrom: DateTime(2026, 12, 1),
        dateTo: DateTime(2026, 12, 31),
      );
      expect(filter.matches(_txn(date: DateTime(2026, 12, 1))), isTrue);
      expect(filter.matches(_txn(date: DateTime(2026, 12, 31))), isTrue);
      expect(filter.matches(_txn(date: DateTime(2026, 11, 30))), isFalse);
      expect(filter.matches(_txn(date: DateTime(2027, 1, 1))), isFalse);
    });

    test('date range works with time components', () {
      final filter = TransactionFilter(
        dateFrom: DateTime(2026, 12, 1),
        dateTo: DateTime(2026, 12, 15),
      );
      expect(
        filter.matches(_txn(date: DateTime(2026, 12, 15, 23, 59))),
        isTrue,
      );
      expect(
        filter.matches(_txn(date: DateTime(2026, 12, 16, 0, 1))),
        isFalse,
      );
    });

    test('search is case-insensitive keyword on note', () {
      const filter = TransactionFilter(query: 'Coffee');
      expect(filter.matches(_txn(note: 'Morning coffee run')), isTrue);
      expect(filter.matches(_txn(note: 'COFFEE supplies')), isTrue);
      expect(filter.matches(_txn(note: 'tea time')), isFalse);
      expect(filter.matches(_txn(note: '')), isFalse);
    });

    test('blank query is ignored', () {
      const filter = TransactionFilter(query: '   ');
      expect(filter.matches(_txn(note: '')), isTrue);
      expect(filter.isEmpty, isTrue);
    });

    test('combines all criteria with AND', () {
      final filter = TransactionFilter(
        type: TransactionType.expense,
        categoryIds: {1},
        dateFrom: DateTime(2026, 12, 1),
        dateTo: DateTime(2026, 12, 31),
        query: 'lunch',
      );
      expect(
        filter.matches(_txn(
          type: TransactionType.expense,
          categoryId: 1,
          date: DateTime(2026, 12, 20),
          note: 'team lunch',
        )),
        isTrue,
      );
      expect(
        filter.matches(_txn(
          type: TransactionType.income,
          categoryId: 1,
          date: DateTime(2026, 12, 20),
          note: 'team lunch',
        )),
        isFalse,
      );
      expect(
        filter.matches(_txn(
          type: TransactionType.expense,
          categoryId: 2,
          date: DateTime(2026, 12, 20),
          note: 'team lunch',
        )),
        isFalse,
      );
    });
  });

  group('TransactionFilter.copyWith', () {
    test('replaces fields and supports clearing', () {
      const filter = TransactionFilter(
        type: TransactionType.income,
        query: 'x',
      );
      final updated = filter.copyWith(query: 'y', clearType: true);
      expect(updated.type, isNull);
      expect(updated.query, 'y');
      final cleared = filter.copyWith(clearQuery: true);
      expect(cleared.query, isNull);
      expect(cleared.type, TransactionType.income);
    });
  });
}
