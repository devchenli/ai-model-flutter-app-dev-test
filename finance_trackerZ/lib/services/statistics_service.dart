import '../core/date_utils.dart';
import '../data/models.dart';

/// 某个月的收支汇总（金额均为分）。
class MonthlySummary {
  const MonthlySummary({
    required this.year,
    required this.month,
    required this.incomeCents,
    required this.expenseCents,
  });

  final int year;
  final int month;

  /// 汇总在整数分上完成，杜绝浮点误差。
  final int incomeCents;
  final int expenseCents;

  /// 收支差额（收入 - 支出），可为负。
  int get netCents => incomeCents - expenseCents;
}

/// 分类维度的支出占比数据。
class CategorySlice {
  const CategorySlice({required this.category, required this.cents});

  final Category category;
  final int cents;
}

/// 统计服务：全部为纯函数，便于单元测试。
class StatisticsService {
  StatisticsService._();

  /// 计算指定月份的收支汇总。
  static MonthlySummary summarize(
    Iterable<TransactionEntry> transactions, {
    required int year,
    required int month,
  }) {
    var income = 0;
    var expense = 0;
    for (final t in transactions) {
      if (!DateUtilsX.isInMonth(t.date, year, month)) continue;
      if (t.type == TransactionType.income) {
        income += t.amountCents;
      } else {
        expense += t.amountCents;
      }
    }
    return MonthlySummary(
      year: year,
      month: month,
      incomeCents: income,
      expenseCents: expense,
    );
  }

  /// 全部时间维度的总余额（所有收入 - 所有支出）。
  static int totalBalanceCents(Iterable<TransactionEntry> transactions) {
    var balance = 0;
    for (final t in transactions) {
      balance +=
          t.type == TransactionType.income ? t.amountCents : -t.amountCents;
    }
    return balance;
  }

  /// 以 [anchor] 所在月为终点，返回最近 [n] 个月的汇总列表（从旧到新）。
  static List<MonthlySummary> lastNMonths(
    Iterable<TransactionEntry> transactions,
    DateTime anchor, {
    int n = 6,
  }) {
    final list = transactions.toList();
    return List.generate(n, (i) {
      final monthStart = DateUtilsX.addMonths(anchor, i - (n - 1));
      return summarize(
        list,
        year: monthStart.year,
        month: monthStart.month,
      );
    });
  }

  /// 指定月份按分类聚合的支出占比，金额降序。
  static List<CategorySlice> expenseByCategory(
    List<TransactionEntry> transactions,
    Map<int, Category> categoryById, {
    required int year,
    required int month,
  }) {
    final sums = <int, int>{};
    for (final t in transactions) {
      if (t.type != TransactionType.expense) continue;
      if (!DateUtilsX.isInMonth(t.date, year, month)) continue;
      sums[t.categoryId] = (sums[t.categoryId] ?? 0) + t.amountCents;
    }
    const fallback =
        Category(id: -1, name: '未分类', type: TransactionType.expense);
    final slices = sums.entries.map((e) {
      return CategorySlice(
        category: categoryById[e.key] ?? fallback,
        cents: e.value,
      );
    }).toList()
      ..sort((a, b) => b.cents.compareTo(a.cents));
    return slices;
  }
}
