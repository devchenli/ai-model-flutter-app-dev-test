import 'package:flutter_test/flutter_test.dart';

import 'package:finance_tracker/data/models.dart';
import 'package:finance_tracker/services/transaction_filter.dart';

TransactionEntry t({
  TransactionType type = TransactionType.expense,
  int categoryId = 1,
  DateTime? date,
  String? note,
}) =>
    TransactionEntry(
      amountCents: 100,
      type: type,
      categoryId: categoryId,
      date: date ?? DateTime(2026, 12, 15),
      note: note,
    );

void main() {
  final source = [
    t(
        type: TransactionType.income,
        categoryId: 9,
        note: '12月工资',
        date: DateTime(2026, 12, 10)),
    t(categoryId: 1, note: '午餐', date: DateTime(2026, 12, 12)),
    t(categoryId: 2, note: 'Lunch 简餐', date: DateTime(2026, 11, 20)),
    t(categoryId: 1, note: null, date: DateTime(2026, 10, 1)),
  ];

  test('无筛选条件时返回全部', () {
    expect(filterTransactions(source, const TransactionFilter()).length, 4);
    expect(const TransactionFilter().isIdle, isTrue);
  });

  test('按类型筛选', () {
    final income = filterTransactions(
        source, const TransactionFilter(type: TransactionType.income));
    expect(income.length, 1);
    expect(income.single.type, TransactionType.income);

    final expense = filterTransactions(
        source, const TransactionFilter(type: TransactionType.expense));
    expect(expense.length, 3);
  });

  test('按分类筛选', () {
    final result =
        filterTransactions(source, const TransactionFilter(categoryId: 1));
    expect(result.length, 2);
    expect(result.every((e) => e.categoryId == 1), isTrue);
  });

  test('按日期范围筛选（含端点）', () {
    final result = filterTransactions(
        source,
        TransactionFilter(
          startDate: DateTime(2026, 11, 1),
          endDate: DateTime(2026, 12, 12),
        ));
    // 12-10（工资）、12-12（午餐）、11-20 在范围内；10-01 不在。
    expect(result.length, 3);
    expect(
        result.map((e) => e.date).toSet(),
        containsAll(<DateTime>[
          DateTime(2026, 12, 10),
          DateTime(2026, 12, 12),
          DateTime(2026, 11, 20),
        ]));
  });

  test('只有开始日期时视为该日期当天', () {
    final result = filterTransactions(
        source,
        TransactionFilter(
          startDate: DateTime(2026, 12, 12),
        ));
    expect(result.length, 1);
    expect(result.single.note, '午餐');
  });

  test('按备注关键词搜索（不区分大小写，null 备注不匹配）', () {
    expect(
        filterTransactions(source, const TransactionFilter(keyword: '午餐'))
            .length,
        1);
    expect(
        filterTransactions(source, const TransactionFilter(keyword: 'lunch'))
            .length,
        1);
    expect(
        filterTransactions(source, const TransactionFilter(keyword: '工资'))
            .length,
        1);
    // 关键词搜索不会匹配到无备注的交易
    expect(const TransactionFilter().keyword, '');
  });

  test('组合筛选', () {
    final result = filterTransactions(
        source,
        TransactionFilter(
          type: TransactionType.expense,
          categoryId: 1,
          keyword: '午餐',
          startDate: DateTime(2026, 12, 1),
          endDate: DateTime(2026, 12, 31),
        ));
    expect(result.length, 1);
    expect(result.single.note, '午餐');
  });

  test('copyWith 支持清除字段', () {
    const filter = TransactionFilter(
        type: TransactionType.income, categoryId: 3, keyword: 'x');
    final cleared =
        filter.copyWith(clearType: true, clearCategory: true, keyword: '');
    expect(cleared.isIdle, isTrue);
  });
}
