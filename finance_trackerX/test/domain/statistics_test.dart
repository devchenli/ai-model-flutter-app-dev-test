import 'package:finance_tracker/domain/statistics.dart';
import 'package:finance_tracker/models/category.dart';
import 'package:finance_tracker/models/transaction.dart';
import 'package:finance_tracker/models/transaction_type.dart';
import 'package:flutter_test/flutter_test.dart';

Transaction _txn({
  required int id,
  required int cents,
  required TransactionType type,
  int categoryId = 1,
  required DateTime date,
  String note = '',
}) {
  return Transaction(
    id: id,
    amountCents: cents,
    type: type,
    categoryId: categoryId,
    date: date,
    note: note,
  );
}

void main() {
  const categories = [
    Category(id: 1, name: '餐饮', type: TransactionType.expense),
    Category(id: 2, name: '交通', type: TransactionType.expense),
    Category(id: 3, name: '工资', type: TransactionType.income),
  ];

  group('totals / balance', () {
    test('sums income and expense separately', () {
      final txns = [
        _txn(id: 1, cents: 10000, type: TransactionType.income, date: DateTime(2026, 12, 1)),
        _txn(id: 2, cents: 3550, type: TransactionType.expense, date: DateTime(2026, 12, 2)),
        _txn(id: 3, cents: 450, type: TransactionType.expense, date: DateTime(2026, 12, 3)),
      ];
      final result = Statistics.totals(txns);
      expect(result.incomeCents, 10000);
      expect(result.expenseCents, 4000);
      expect(result.netCents, 6000);
    });

    test('empty set yields zeros', () {
      final result = Statistics.totals(const []);
      expect(result.incomeCents, 0);
      expect(result.expenseCents, 0);
      expect(result.netCents, 0);
    });

    test('balance can be negative', () {
      final txns = [
        _txn(id: 1, cents: 100, type: TransactionType.income, date: DateTime(2026, 12, 1)),
        _txn(id: 2, cents: 250, type: TransactionType.expense, date: DateTime(2026, 12, 2)),
      ];
      expect(Statistics.balance(txns), -150);
    });

    test('fractional amounts add exactly (no float drift)', () {
      final txns = [
        _txn(id: 1, cents: 10, type: TransactionType.income, date: DateTime(2026, 12, 1)),
        _txn(id: 2, cents: 20, type: TransactionType.income, date: DateTime(2026, 12, 1)),
      ];
      // 0.1 + 0.2 as doubles is 0.30000000000000004; cents give exactly 30.
      expect(Statistics.totals(txns).incomeCents, 30);
    });
  });

  group('monthlyTotals', () {
    final december = DateTime(2026, 12, 1);
    final txns = [
      _txn(id: 1, cents: 5000, type: TransactionType.income, date: DateTime(2026, 12, 1)),
      _txn(id: 2, cents: 2000, type: TransactionType.expense, date: DateTime(2026, 12, 31)),
      _txn(id: 3, cents: 9000, type: TransactionType.expense, date: DateTime(2026, 11, 30)),
      _txn(id: 4, cents: 7000, type: TransactionType.income, date: DateTime(2027, 1, 1)),
    ];

    test('includes only transactions inside the month', () {
      final result = Statistics.monthlyTotals(txns, december);
      expect(result.incomeCents, 5000);
      expect(result.expenseCents, 2000);
    });

    test('month with no transactions is all zeros', () {
      final result = Statistics.monthlyTotals(txns, DateTime(2026, 6, 1));
      expect(result.incomeCents, 0);
      expect(result.expenseCents, 0);
    });
  });

  group('categoryBreakdown', () {
    test('groups expenses by category, sorted desc', () {
      final txns = [
        _txn(id: 1, cents: 3000, type: TransactionType.expense, categoryId: 1, date: DateTime(2026, 12, 5)),
        _txn(id: 2, cents: 5000, type: TransactionType.expense, categoryId: 2, date: DateTime(2026, 12, 6)),
        _txn(id: 3, cents: 1000, type: TransactionType.expense, categoryId: 1, date: DateTime(2026, 12, 7)),
        _txn(id: 4, cents: 9999, type: TransactionType.income, categoryId: 3, date: DateTime(2026, 12, 8)),
        _txn(id: 5, cents: 8888, type: TransactionType.expense, categoryId: 1, date: DateTime(2026, 11, 8)),
      ];
      final breakdown =
          Statistics.categoryBreakdown(txns, categories, DateTime(2026, 12, 1));
      expect(breakdown.length, 2);
      expect(breakdown.first.categoryName, '交通');
      expect(breakdown.first.cents, 5000);
      expect(breakdown.last.categoryName, '餐饮');
      expect(breakdown.last.cents, 4000);
    });

    test('unknown category falls back to placeholder name', () {
      final txns = [
        _txn(id: 1, cents: 100, type: TransactionType.expense, categoryId: 99, date: DateTime(2026, 12, 1)),
      ];
      final breakdown =
          Statistics.categoryBreakdown(txns, categories, DateTime(2026, 12, 1));
      expect(breakdown.single.categoryName, '未知分类');
    });

    test('fractionOf computes share of total', () {
      final entry =
          const CategoryBreakdownEntry(categoryId: 1, categoryName: '餐饮', cents: 250);
      expect(entry.fractionOf(1000), 0.25);
      expect(entry.fractionOf(0), 0);
    });
  });

  group('monthlyTrend', () {
    test('returns N months ending at endMonth, oldest first', () {
      final txns = [
        _txn(id: 1, cents: 1000, type: TransactionType.income, date: DateTime(2026, 7, 15)),
        _txn(id: 2, cents: 2000, type: TransactionType.expense, date: DateTime(2026, 12, 15)),
      ];
      final trend =
          Statistics.monthlyTrend(txns, DateTime(2026, 12, 1), 6);
      expect(trend.length, 6);
      expect(trend.first.month, DateTime(2026, 7, 1));
      expect(trend.last.month, DateTime(2026, 12, 1));
      expect(trend.first.totals.incomeCents, 1000);
      expect(trend.last.totals.expenseCents, 2000);
      expect(trend[1].totals.incomeCents, 0);
    });

    test('crosses year boundary', () {
      final txns = [
        _txn(id: 1, cents: 700, type: TransactionType.income, date: DateTime(2025, 11, 1)),
      ];
      final trend = Statistics.monthlyTrend(txns, DateTime(2026, 1, 1), 3);
      expect(trend.map((p) => p.month).toList(), [
        DateTime(2025, 11, 1),
        DateTime(2025, 12, 1),
        DateTime(2026, 1, 1),
      ]);
      expect(trend.first.totals.incomeCents, 700);
    });
  });
}
