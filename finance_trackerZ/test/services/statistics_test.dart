import 'package:flutter_test/flutter_test.dart';

import 'package:finance_tracker/core/date_utils.dart';
import 'package:finance_tracker/data/models.dart';
import 'package:finance_tracker/services/statistics_service.dart';

TransactionEntry entry({
  required int amountCents,
  required TransactionType type,
  required DateTime date,
  int categoryId = 1,
}) =>
    TransactionEntry(
      id: null,
      amountCents: amountCents,
      type: type,
      categoryId: categoryId,
      date: date,
    );

void main() {
  const food = Category(id: 1, name: '餐饮', type: TransactionType.expense);
  const transport =
      Category(id: 2, name: '交通', type: TransactionType.expense);
  const categoryById = {1: food, 2: transport};

  group('月度统计', () {
    test('正确区分收入与支出并汇总', () {
      final list = [
        entry(
            amountCents: 10000,
            type: TransactionType.income,
            date: DateTime(2026, 12, 5)),
        entry(
            amountCents: 2550,
            type: TransactionType.expense,
            date: DateTime(2026, 12, 6)),
        entry(
            amountCents: 300,
            type: TransactionType.expense,
            date: DateTime(2026, 12, 20)),
        entry(
            amountCents: 9999,
            type: TransactionType.income,
            date: DateTime(2026, 11, 1)),
      ];
      final summary = StatisticsService.summarize(list, year: 2026, month: 12);
      expect(summary.incomeCents, 10000);
      expect(summary.expenseCents, 2850);
      expect(summary.netCents, 7150);
    });

    test('月份边界：12月31日与1月1日不串月', () {
      final list = [
        entry(
            amountCents: 100,
            type: TransactionType.expense,
            date: DateTime(2025, 12, 31)),
        entry(
            amountCents: 200,
            type: TransactionType.expense,
            date: DateTime(2026, 1, 1)),
      ];
      expect(
          StatisticsService.summarize(list, year: 2025, month: 12).expenseCents,
          100);
      expect(
          StatisticsService.summarize(list, year: 2026, month: 1).expenseCents,
          200);
    });

    test('12月的下一个月正确进位到下一年', () {
      final next = DateUtilsX.startOfNextMonth(2025, 12);
      expect(next, DateTime(2026, 1, 1));
    });
  });

  group('余额计算', () {
    test('总余额 = 全部收入 - 全部支出（跨月）', () {
      final list = [
        entry(
            amountCents: 50000,
            type: TransactionType.income,
            date: DateTime(2026, 1, 10)),
        entry(
            amountCents: 12345,
            type: TransactionType.expense,
            date: DateTime(2026, 2, 10)),
        entry(
            amountCents: 7000,
            type: TransactionType.expense,
            date: DateTime(2025, 12, 3)),
      ];
      expect(StatisticsService.totalBalanceCents(list), 50000 - 12345 - 7000);
    });

    test('空列表余额为 0', () {
      expect(StatisticsService.totalBalanceCents([]), 0);
    });
  });

  group('分类统计', () {
    test('按分类聚合并降序排列', () {
      final list = [
        entry(
            amountCents: 500,
            type: TransactionType.expense,
            date: DateTime(2026, 12, 1),
            categoryId: 1),
        entry(
            amountCents: 900,
            type: TransactionType.expense,
            date: DateTime(2026, 12, 2),
            categoryId: 2),
        entry(
            amountCents: 100,
            type: TransactionType.expense,
            date: DateTime(2026, 12, 3),
            categoryId: 1),
        entry(
            amountCents: 8000,
            type: TransactionType.income,
            date: DateTime(2026, 12, 4),
            categoryId: 1),
      ];
      final slices = StatisticsService.expenseByCategory(
        list,
        categoryById,
        year: 2026,
        month: 12,
      );
      expect(slices.length, 2);
      expect(slices.first.category.name, '交通');
      expect(slices.first.cents, 900);
      expect(slices.last.cents, 600);
      // 收入不计入支出分类统计
      expect(slices.fold<int>(0, (sum, s) => sum + s.cents), 1500);
    });

    test('未知分类回退为「未分类」', () {
      final list = [
        entry(
            amountCents: 100,
            type: TransactionType.expense,
            date: DateTime(2026, 12, 1),
            categoryId: 99),
      ];
      final slices = StatisticsService.expenseByCategory(list, categoryById,
          year: 2026, month: 12);
      expect(slices.single.category.name, '未分类');
    });
  });

  group('最近 N 个月趋势', () {
    test('以锚点月为终点返回 6 个月（从旧到新），支持跨年', () {
      final anchor = DateTime(2026, 3, 15);
      final list = [
        entry(
            amountCents: 111,
            type: TransactionType.expense,
            date: DateTime(2025, 10, 5)),
        entry(
            amountCents: 222,
            type: TransactionType.expense,
            date: DateTime(2026, 1, 5)),
        entry(
            amountCents: 333,
            type: TransactionType.expense,
            date: DateTime(2026, 3, 5)),
      ];
      final trend = StatisticsService.lastNMonths(list, anchor, n: 6);
      expect(trend.length, 6);
      expect(trend.first.year, 2025);
      expect(trend.first.month, 10);
      expect(trend.last.year, 2026);
      expect(trend.last.month, 3);
      expect(trend[0].expenseCents, 111);
      expect(trend[3].expenseCents, 222); // 2026-01
      expect(trend[5].expenseCents, 333);
      expect(trend[1].expenseCents, 0);
    });
  });
}
