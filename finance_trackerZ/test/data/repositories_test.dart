import 'package:flutter_test/flutter_test.dart';

import 'package:finance_tracker/data/finance_database.dart';
import 'package:finance_tracker/data/models.dart';
import '../helpers/test_helpers.dart';

void main() {
  late FinanceDatabase db;
  late TransactionRepository transactionRepo;
  late CategoryRepository categoryRepo;

  setUp(() async {
    db = await openTestDatabase();
    transactionRepo = TransactionRepository(db.db);
    categoryRepo = CategoryRepository(db.db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> categoryId(String name) async {
    final categories = await categoryRepo.findAll();
    return categories.firstWhere((c) => c.name == name).id!;
  }

  group('默认分类种子', () {
    test('初始化后写入默认收入与支出分类', () async {
      final categories = await categoryRepo.findAll();
      final expense =
          categories.where((c) => c.type == TransactionType.expense).toList();
      final income =
          categories.where((c) => c.type == TransactionType.income).toList();
      expect(expense.length, greaterThanOrEqualTo(8));
      expect(income.length, greaterThanOrEqualTo(5));
      expect(categories.every((c) => c.isDefault), isTrue);
    });

    test('重复初始化不会重复写入种子分类', () async {
      final before = (await categoryRepo.findAll()).length;
      // 对同一数据库再次执行初始化逻辑（建表 + 种子幂等）。
      await FinanceDatabase.fromDatabase(db.db);
      final after = (await categoryRepo.findAll()).length;
      expect(after, before);
      expect(after, 13);
    });
  });

  group('交易新增 / 编辑 / 删除', () {
    test('新增后可查询到，字段一致', () async {
      final catId = await categoryId('餐饮');
      final id = await transactionRepo.insert(TransactionEntry(
        amountCents: 1234,
        type: TransactionType.expense,
        categoryId: catId,
        date: DateTime(2026, 12, 1),
        note: '测试',
      ));
      final all = await transactionRepo.findAll();
      expect(all.length, 1);
      final saved = all.single;
      expect(saved.id, id);
      expect(saved.amountCents, 1234);
      expect(saved.categoryId, catId);
      expect(saved.date, DateTime(2026, 12, 1));
      expect(saved.note, '测试');
    });

    test('编辑金额与备注后数据更新', () async {
      final catId = await categoryId('餐饮');
      final id = await transactionRepo.insert(TransactionEntry(
        amountCents: 100,
        type: TransactionType.expense,
        categoryId: catId,
        date: DateTime(2026, 12, 1),
      ));
      await transactionRepo.update(TransactionEntry(
        id: id,
        amountCents: 5678,
        type: TransactionType.expense,
        categoryId: catId,
        date: DateTime(2026, 12, 2),
        note: '改过了',
      ));
      final all = await transactionRepo.findAll();
      expect(all.single.amountCents, 5678);
      expect(all.single.date, DateTime(2026, 12, 2));
      expect(all.single.note, '改过了');
    });

    test('删除后数据移除', () async {
      final catId = await categoryId('餐饮');
      final id = await transactionRepo.insert(TransactionEntry(
        amountCents: 100,
        type: TransactionType.expense,
        categoryId: catId,
        date: DateTime(2026, 12, 1),
      ));
      await transactionRepo.delete(id);
      expect(await transactionRepo.findAll(), isEmpty);
    });

    test('金额必须大于 0', () async {
      final catId = await categoryId('餐饮');
      expect(
        () => transactionRepo.insert(TransactionEntry(
          amountCents: 0,
          type: TransactionType.expense,
          categoryId: catId,
          date: DateTime(2026, 12, 1),
        )),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => transactionRepo.insert(TransactionEntry(
          amountCents: -100,
          type: TransactionType.expense,
          categoryId: catId,
          date: DateTime(2026, 12, 1),
        )),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('删除不存在的交易抛错', () async {
      expect(
        () => transactionRepo.delete(99999),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('分类删除及关联数据处理', () {
    test('默认分类不允许删除', () async {
      final catId = await categoryId('餐饮');
      final result = await categoryRepo.delete(catId);
      expect(result.result, CategoryDeleteResult.isDefault);
      expect(result.movedCount, 0);
      // 分类仍然存在
      final categories = await categoryRepo.findAll();
      expect(categories.any((c) => c.id == catId), isTrue);
    });

    test('删除无交易的自定义分类', () async {
      final id = await categoryRepo.insert('宠物', TransactionType.expense);
      final result = await categoryRepo.delete(id);
      expect(result.result, CategoryDeleteResult.success);
      final categories = await categoryRepo.findAll();
      expect(categories.any((c) => c.id == id), isFalse);
    });

    test('删除被交易使用的分类：交易迁移到兜底分类，无悬空引用', () async {
      final petId = await categoryRepo.insert('宠物', TransactionType.expense);
      await transactionRepo.insert(TransactionEntry(
        amountCents: 500,
        type: TransactionType.expense,
        categoryId: petId,
        date: DateTime(2026, 12, 1),
      ));
      await transactionRepo.insert(TransactionEntry(
        amountCents: 600,
        type: TransactionType.expense,
        categoryId: petId,
        date: DateTime(2026, 12, 2),
      ));

      final result = await categoryRepo.delete(petId);
      expect(result.result, CategoryDeleteResult.reassigned);
      expect(result.movedCount, 2);

      final transactions = await transactionRepo.findAll();
      expect(transactions.length, 2);
      final categories = await categoryRepo.findAll();
      final categoryIds = categories.map((c) => c.id).toSet();
      // 所有交易的分类引用仍然有效
      for (final t in transactions) {
        expect(categoryIds.contains(t.categoryId), isTrue);
      }
      // 迁移目标是默认「其他」分类
      final fallback = categories.firstWhere(
          (c) => c.name == '其他' && c.type == TransactionType.expense);
      expect(transactions.every((t) => t.categoryId == fallback.id), isTrue);
    });

    test('删除不存在的分类返回 notFound', () async {
      final result = await categoryRepo.delete(99999);
      expect(result.result, CategoryDeleteResult.notFound);
    });
  });
}
