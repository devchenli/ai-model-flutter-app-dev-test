import '../core/finance_dates.dart';
import '../models/category.dart';
import '../models/transaction.dart';
import '../models/transaction_type.dart';

/// Result of aggregating a set of transactions.
class StatsResult {
  const StatsResult({required this.incomeCents, required this.expenseCents});

  /// Sum of income amounts (cents).
  final int incomeCents;

  /// Sum of expense amounts (cents).
  final int expenseCents;

  /// incomeCents - expenseCents.
  int get netCents => incomeCents - expenseCents;
}

/// Per-category expense totals for a set of transactions.
class CategoryBreakdownEntry {
  const CategoryBreakdownEntry({
    required this.categoryId,
    required this.categoryName,
    required this.cents,
  });

  final int categoryId;
  final String categoryName;
  final int cents;

  /// Share of total expense in [0.0, 1.0].
  double fractionOf(int totalCents) {
    if (totalCents <= 0) return 0;
    return cents / totalCents;
  }
}

/// Pure statistics functions. All computations use integer cents.
class Statistics {
  Statistics._();

  /// Sums income and expense over [transactions].
  static StatsResult totals(Iterable<Transaction> transactions) {
    var income = 0;
    var expense = 0;
    for (final t in transactions) {
      if (t.type == TransactionType.income) {
        income += t.amountCents;
      } else {
        expense += t.amountCents;
      }
    }
    return StatsResult(incomeCents: income, expenseCents: expense);
  }

  /// Running balance across all transactions: total income - total expense.
  static int balance(Iterable<Transaction> transactions) {
    return totals(transactions).netCents;
  }

  /// Income/expense totals for the month containing [month].
  static StatsResult monthlyTotals(
    Iterable<Transaction> transactions,
    DateTime month,
  ) {
    return totals(transactions.where((t) => FinanceDates.isInMonth(t.date, month)));
  }

  /// Expense breakdown per category for the month containing [month].
  /// Entries are sorted by amount descending. Categories with zero expense
  /// are not included.
  static List<CategoryBreakdownEntry> categoryBreakdown(
    Iterable<Transaction> transactions,
    List<Category> categories,
    DateTime month,
  ) {
    final byCategory = <int, int>{};
    for (final t in transactions) {
      if (t.type != TransactionType.expense) continue;
      if (!FinanceDates.isInMonth(t.date, month)) continue;
      byCategory.update(t.categoryId, (v) => v + t.amountCents,
          ifAbsent: () => t.amountCents);
    }
    final nameById = {for (final c in categories) c.id: c.name};
    final entries = byCategory.entries.map((e) {
      return CategoryBreakdownEntry(
        categoryId: e.key,
        categoryName: nameById[e.key] ?? '未知分类',
        cents: e.value,
      );
    }).toList();
    entries.sort((a, b) => b.cents.compareTo(a.cents));
    return entries;
  }

  /// Income/expense totals for each of the [months] months ending at
  /// [endMonth] (inclusive), oldest first.
  static List<({DateTime month, StatsResult totals})> monthlyTrend(
    Iterable<Transaction> transactions,
    DateTime endMonth,
    int months,
  ) {
    final start = FinanceDates.addMonths(endMonth, -(months - 1));
    final result = <({DateTime month, StatsResult totals})>[];
    for (var i = 0; i < months; i++) {
      final m = FinanceDates.addMonths(start, i);
      result.add((month: m, totals: monthlyTotals(transactions, m)));
    }
    return result;
  }
}
