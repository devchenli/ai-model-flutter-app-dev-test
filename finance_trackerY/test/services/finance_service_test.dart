import 'package:finance_tracker/core/date_utils.dart';
import 'package:finance_tracker/data/models/category.dart';
import 'package:finance_tracker/data/models/transaction.dart';
import 'package:finance_tracker/services/finance_service.dart';
import 'package:flutter_test/flutter_test.dart';

const finance = FinanceService();

Category category(int id, String name, TransactionType type) =>
    Category(id: id, name: name, type: type);

Transaction tx({
  required int amountCents,
  required TransactionType type,
  int categoryId = 1,
  required DateTime date,
  String? note,
}) =>
    Transaction(
      amountCents: amountCents,
      type: type,
      categoryId: categoryId,
      date: date,
      note: note,
    );

void main() {
  final food = category(1, 'Food', TransactionType.expense);
  final transport = category(2, 'Transport', TransactionType.expense);
  final salary = category(3, 'Salary', TransactionType.income);

  group('balance and sums', () {
    test('balance is income minus expense', () {
      final transactions = [
        tx(amountCents: 50000, type: TransactionType.income, date: DateTime(2026, 12, 1)),
        tx(amountCents: 20000, type: TransactionType.expense, date: DateTime(2026, 12, 2)),
        tx(amountCents: 5000, type: TransactionType.expense, date: DateTime(2026, 12, 3)),
      ];
      expect(finance.balance(transactions), 25000);
    });

    test('balance can be negative', () {
      final transactions = [
        tx(amountCents: 10000, type: TransactionType.income, date: DateTime(2026, 12, 1)),
        tx(amountCents: 30000, type: TransactionType.expense, date: DateTime(2026, 12, 2)),
      ];
      expect(finance.balance(transactions), -20000);
    });

    test('empty list balance is zero', () {
      expect(finance.balance(const []), 0);
    });

    test('no floating point drift with many small amounts', () {
      // 1000 x 0.10 must be exactly 100.00 (10000 cents).
      final transactions = [
        for (var i = 0; i < 1000; i++)
          tx(amountCents: 10, type: TransactionType.expense, date: DateTime(2026, 12, 1)),
      ];
      expect(finance.balance(transactions), -10000);
    });
  });

  group('monthlySummary', () {
    test('only counts transactions inside the month', () {
      final transactions = [
        tx(amountCents: 10000, type: TransactionType.income, date: DateTime(2026, 12, 15)),
        tx(amountCents: 3000, type: TransactionType.expense, date: DateTime(2026, 12, 20)),
        tx(amountCents: 9999, type: TransactionType.income, date: DateTime(2026, 11, 30)),
        tx(amountCents: 8888, type: TransactionType.expense, date: DateTime(2027, 1, 1)),
      ];
      final summary = finance.monthlySummary(
        transactions,
        const MonthKey(2026, 12),
      );
      expect(summary.incomeCents, 10000);
      expect(summary.expenseCents, 3000);
      expect(summary.netCents, 7000);
    });

    test('month boundaries are exact', () {
      final transactions = [
        tx(amountCents: 100, type: TransactionType.expense, date: DateTime(2026, 11, 30, 23, 59)),
        tx(amountCents: 200, type: TransactionType.expense, date: DateTime(2026, 12, 1)),
        tx(amountCents: 300, type: TransactionType.expense, date: DateTime(2026, 12, 31, 23, 59)),
        tx(amountCents: 400, type: TransactionType.expense, date: DateTime(2027, 1, 1)),
      ];
      final summary = finance.monthlySummary(
        transactions,
        const MonthKey(2026, 12),
      );
      expect(summary.expenseCents, 500);
    });
  });

  group('breakdownByCategory', () {
    test('groups expenses by category, sorted descending', () {
      final transactions = [
        tx(amountCents: 5000, type: TransactionType.expense, categoryId: 1, date: DateTime(2026, 12, 1)),
        tx(amountCents: 2000, type: TransactionType.expense, categoryId: 2, date: DateTime(2026, 12, 2)),
        tx(amountCents: 3000, type: TransactionType.expense, categoryId: 1, date: DateTime(2026, 12, 3)),
        tx(amountCents: 9000, type: TransactionType.income, categoryId: 3, date: DateTime(2026, 12, 4)),
      ];
      final breakdown = finance.breakdownByCategory(
        transactions,
        const MonthKey(2026, 12),
        TransactionType.expense,
        [food, transport, salary],
      );
      expect(breakdown.length, 2);
      expect(breakdown[0].category.id, 1);
      expect(breakdown[0].cents, 8000);
      expect(breakdown[1].category.id, 2);
      expect(breakdown[1].cents, 2000);
    });

    test('share sums to 1', () {
      final transactions = [
        tx(amountCents: 5000, type: TransactionType.expense, categoryId: 1, date: DateTime(2026, 12, 1)),
        tx(amountCents: 5000, type: TransactionType.expense, categoryId: 2, date: DateTime(2026, 12, 2)),
      ];
      final breakdown = finance.breakdownByCategory(
        transactions,
        const MonthKey(2026, 12),
        TransactionType.expense,
        [food, transport],
      );
      final total = breakdown.fold<int>(0, (s, b) => s + b.cents);
      expect(
        breakdown.fold<double>(0, (s, b) => s + b.share(total)),
        closeTo(1.0, 1e-9),
      );
    });

    test('skips orphaned category ids', () {
      final transactions = [
        tx(amountCents: 5000, type: TransactionType.expense, categoryId: 99, date: DateTime(2026, 12, 1)),
      ];
      final breakdown = finance.breakdownByCategory(
        transactions,
        const MonthKey(2026, 12),
        TransactionType.expense,
        [food],
      );
      expect(breakdown, isEmpty);
    });
  });

  group('monthlyTrend', () {
    test('returns six months oldest to newest ending at anchor', () {
      final transactions = [
        tx(amountCents: 10000, type: TransactionType.income, date: DateTime(2026, 8, 5)),
        tx(amountCents: 4000, type: TransactionType.expense, date: DateTime(2026, 12, 5)),
      ];
      final trend = finance.monthlyTrend(
        transactions,
        const MonthKey(2026, 12),
        6,
      );
      expect(trend.length, 6);
      expect(trend.first.incomeCents, 0);
      expect(trend[0].expenseCents, 0); // July 2026
      expect(trend.last.incomeCents, 0);
      expect(trend.last.expenseCents, 4000);
      // August is 4 months before December -> index 1.
      expect(trend[1].incomeCents, 10000);
    });

    test('all-empty months produce zero summaries', () {
      final trend = finance.monthlyTrend(const [], const MonthKey(2026, 6), 6);
      expect(trend.every((s) => s.incomeCents == 0 && s.expenseCents == 0), isTrue);
    });
  });

  group('TransactionFilter', () {
    final transactions = [
      tx(amountCents: 1000, type: TransactionType.expense, categoryId: 1, date: DateTime(2026, 12, 1), note: 'Coffee at cafe'),
      tx(amountCents: 2000, type: TransactionType.expense, categoryId: 2, date: DateTime(2026, 12, 15), note: 'Bus ticket'),
      tx(amountCents: 50000, type: TransactionType.income, categoryId: 3, date: DateTime(2026, 11, 20), note: 'November salary'),
      tx(amountCents: 3000, type: TransactionType.expense, categoryId: 1, date: DateTime(2027, 1, 5), note: 'Lunch'),
    ];

    test('filters by type', () {
      final result = TransactionFilter(
        type: TransactionType.income,
      ).applyTo(transactions);
      expect(result.length, 1);
      expect(result.single.categoryId, 3);
    });

    test('filters by category', () {
      final result = TransactionFilter(categoryId: 1).applyTo(transactions);
      expect(result.length, 2);
    });

    test('filters by date range (inclusive start, exclusive end)', () {
      final result = TransactionFilter(
        start: DateTime(2026, 12, 1),
        end: DateTime(2027, 1, 1),
      ).applyTo(transactions);
      expect(result.length, 2);
      expect(result.every((t) => t.date.month == 12 && t.date.year == 2026), isTrue);
    });

    test('date range includes boundary days fully', () {
      // A transaction at 23:59 on the last filtered day must be included.
      final late = [
        tx(amountCents: 100, type: TransactionType.expense, date: DateTime(2026, 12, 31, 23, 59)),
      ];
      final result = TransactionFilter(
        start: DateTime(2026, 12, 1),
        end: DateTime(2027, 1, 1),
      ).applyTo(late);
      expect(result.length, 1);
    });

    test('searches notes case-insensitively', () {
      final result = TransactionFilter(keyword: 'CAFÉ').applyTo(
        [tx(amountCents: 100, type: TransactionType.expense, date: DateTime(2026, 12, 1), note: 'Café visit')],
      );
      expect(result.length, 1);
      final none = TransactionFilter(keyword: 'zzz').applyTo(transactions);
      expect(none, isEmpty);
    });

    test('combines filters', () {
      final result = TransactionFilter(
        type: TransactionType.expense,
        categoryId: 1,
        keyword: 'coffee',
      ).applyTo(transactions);
      expect(result.length, 1);
      expect(result.single.note, 'Coffee at cafe');
    });

    test('empty filter returns everything', () {
      expect(TransactionFilter().applyTo(transactions).length, 4);
      expect(TransactionFilter().isEmpty, isTrue);
    });

    test('sumWithinPeriod uses the filter', () {
      final filter = TransactionFilter(
        start: DateTime(2026, 12, 1),
        end: DateTime(2027, 1, 1),
      );
      expect(
        finance.sumWithinPeriod(transactions, TransactionType.expense, filter),
        3000,
      );
    });
  });

  group('recent', () {
    test('returns latest transactions limited by count', () {
      final transactions = [
        tx(amountCents: 1, type: TransactionType.expense, date: DateTime(2026, 10, 1)),
        tx(amountCents: 2, type: TransactionType.expense, date: DateTime(2026, 12, 1)),
        tx(amountCents: 3, type: TransactionType.expense, date: DateTime(2026, 11, 1)),
      ];
      final recent = finance.recent(transactions, 2);
      expect(recent.length, 2);
      expect(recent.first.date, DateTime(2026, 12, 1));
      expect(recent.last.date, DateTime(2026, 11, 1));
    });
  });
}