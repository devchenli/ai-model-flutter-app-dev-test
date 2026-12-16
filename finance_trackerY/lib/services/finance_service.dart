import '../../core/date_utils.dart';
import '../data/models/category.dart';
import '../data/models/transaction.dart';

/// Filter criteria for the transaction list. Null fields are ignored.
class TransactionFilter {
  const TransactionFilter({
    this.type,
    this.categoryId,
    this.start,
    this.end,
    this.keyword,
  });

  final TransactionType? type;
  final int? categoryId;

  /// Inclusive start of the date range (date only, time ignored).
  final DateTime? start;

  /// Exclusive end of the date range (usually the day after the last day).
  final DateTime? end;

  /// Case-insensitive substring matched against the note.
  final String? keyword;

  bool get isEmpty =>
      type == null &&
      categoryId == null &&
      start == null &&
      end == null &&
      (keyword == null || keyword!.isEmpty);

  List<Transaction> applyTo(List<Transaction> transactions) {
    final keywordLower =
        keyword == null || keyword!.isEmpty ? null : keyword!.toLowerCase();
    return transactions.where((t) {
      if (type != null && t.type != type) return false;
      if (categoryId != null && t.categoryId != categoryId) return false;
      if (start != null && t.date.isBefore(_dayStart(start!))) return false;
      if (end != null && !t.date.isBefore(_dayStart(end!))) return false;
      if (keywordLower != null) {
        final note = t.note?.toLowerCase() ?? '';
        if (!note.contains(keywordLower)) return false;
      }
      return true;
    }).toList();
  }

  static DateTime _dayStart(DateTime d) => DateTime(d.year, d.month, d.day);
}

/// Aggregated income/expense figures for a period, in cents.
class PeriodSummary {
  const PeriodSummary({
    required this.incomeCents,
    required this.expenseCents,
  });

  const PeriodSummary.empty()
      : incomeCents = 0,
        expenseCents = 0;

  final int incomeCents;
  final int expenseCents;

  int get netCents => incomeCents - expenseCents;
}

/// One entry of the expense/income breakdown by category.
class CategoryBreakdown {
  const CategoryBreakdown({
    required this.category,
    required this.cents,
  });

  final Category category;
  final int cents;

  /// Share of the total, in [0, 1].
  double share(int totalCents) =>
      totalCents <= 0 ? 0 : cents / totalCents;
}

/// Pure business logic over transaction lists. All calculations use
/// integer cents; no floating point arithmetic is used for money totals.
class FinanceService {
  const FinanceService();

  /// Total balance across all transactions: income - expense.
  int balance(List<Transaction> transactions) {
    int balance = 0;
    for (final t in transactions) {
      balance += t.type == TransactionType.income
          ? t.amountCents
          : -t.amountCents;
    }
    return balance;
  }

  /// Summary for a single calendar month.
  PeriodSummary monthlySummary(
    List<Transaction> transactions,
    MonthKey month,
  ) {
    int income = 0;
    int expense = 0;
    for (final t in transactions) {
      if (MonthKey.fromDateTime(t.date) != month) continue;
      if (t.type == TransactionType.income) {
        income += t.amountCents;
      } else {
        expense += t.amountCents;
      }
    }
    return PeriodSummary(incomeCents: income, expenseCents: expense);
  }

  /// Income/expense breakdown of [month] grouped by category.
  /// Only [type] categories are considered; entries are sorted by cents
  /// descending. Categories with zero total are omitted.
  List<CategoryBreakdown> breakdownByCategory(
    List<Transaction> transactions,
    MonthKey month,
    TransactionType type,
    List<Category> categories,
  ) {
    final byCategory = <int, int>{};
    for (final t in transactions) {
      if (t.type != type) continue;
      if (MonthKey.fromDateTime(t.date) != month) continue;
      byCategory.update(
        t.categoryId,
        (value) => value + t.amountCents,
        ifAbsent: () => t.amountCents,
      );
    }
    final categoryById = {for (final c in categories) c.id: c};
    final result = <CategoryBreakdown>[];
    for (final entry in byCategory.entries) {
      final category = categoryById[entry.key];
      if (category == null) continue; // orphaned data is skipped
      result.add(CategoryBreakdown(category: category, cents: entry.value));
    }
    result.sort((a, b) => b.cents.compareTo(a.cents));
    return result;
  }

  /// Monthly summaries for the [months] months ending with [anchor]'s month
  /// (inclusive), ordered oldest to newest.
  List<PeriodSummary> monthlyTrend(
    List<Transaction> transactions,
    MonthKey anchor,
    int months,
  ) {
    // Build the ordered month list (oldest to newest).
    final monthKeys = <MonthKey>[];
    var current = anchor;
    for (var i = 0; i < months; i++) {
      monthKeys.insert(0, current);
      current = current.previous;
    }
    // Single pass over transactions for efficiency.
    final sums = <MonthKey, PeriodSummary>{
      for (final m in monthKeys) m: const PeriodSummary.empty(),
    };
    for (final t in transactions) {
      final key = MonthKey.fromDateTime(t.date);
      final summary = sums[key];
      if (summary == null) continue;
      if (t.type == TransactionType.income) {
        sums[key] = PeriodSummary(
          incomeCents: summary.incomeCents + t.amountCents,
          expenseCents: summary.expenseCents,
        );
      } else {
        sums[key] = PeriodSummary(
          incomeCents: summary.incomeCents,
          expenseCents: summary.expenseCents + t.amountCents,
        );
      }
    }
    return monthKeys.map((m) => sums[m]!).toList();
  }

  /// Sum of amounts of [type] transactions inside [filter]'s date range.
  /// Kept separate so unit tests can exercise date-range filtering.
  int sumWithinPeriod(
    List<Transaction> transactions,
    TransactionType type,
    TransactionFilter filter,
  ) {
    int total = 0;
    for (final t in filter.applyTo(transactions)) {
      if (t.type == type) total += t.amountCents;
    }
    return total;
  }

  /// Convenience: latest transactions first, limited to [limit].
  List<Transaction> recent(List<Transaction> transactions, int limit) {
    final sorted = transactions.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return sorted.take(limit).toList();
  }
}