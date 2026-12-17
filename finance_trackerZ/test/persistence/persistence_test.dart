import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:finance_tracker/data/finance_database.dart';
import 'package:finance_tracker/data/models.dart';

/// 持久化测试：使用真实文件数据库，模拟 App 关闭后重新打开。
void main() {
  late Directory tempDir;
  late String dbPath;

  setUp(() async {
    sqfliteFfiInit();
    tempDir = await Directory.systemTemp.createTemp('finance_persist_test');
    dbPath = p.join(tempDir.path, 'finance_tracker.db');
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  /// 打开文件库并返回配套的 Repository（每次打开都必须新建实例）。
  Future<
      ({
        FinanceDatabase db,
        TransactionRepository transactions,
        CategoryRepository categories
      })> openFileDb() async {
    final raw = await databaseFactoryFfi.openDatabase(dbPath);
    final db = await FinanceDatabase.fromDatabase(raw);
    return (
      db: db,
      transactions: TransactionRepository(db.db),
      categories: CategoryRepository(db.db),
    );
  }

  test('保存后重新打开数据不丢失', () async {
    // 第一次打开：写入数据后关闭（模拟 App 退出）。
    var session = await openFileDb();
    final catId = (await session.categories.findAll())
        .firstWhere((c) => c.name == '餐饮')
        .id!;
    await session.transactions.insert(TransactionEntry(
      amountCents: 8888,
      type: TransactionType.expense,
      categoryId: catId,
      date: DateTime(2026, 12, 1),
      note: '持久化验证',
    ));
    await session.db.close();

    // 第二次打开：数据应当完整。
    session = await openFileDb();
    final again = await session.transactions.findAll();
    expect(again.length, 1);
    expect(again.single.amountCents, 8888);
    expect(again.single.note, '持久化验证');
    await session.db.close();
  });

  test('修改后重新打开数据正确更新', () async {
    var session = await openFileDb();
    final catId = (await session.categories.findAll())
        .firstWhere((c) => c.name == '工资')
        .id!;
    final id = await session.transactions.insert(TransactionEntry(
      amountCents: 100000,
      type: TransactionType.income,
      categoryId: catId,
      date: DateTime(2026, 12, 5),
    ));
    await session.transactions.update(TransactionEntry(
      id: id,
      amountCents: 200000,
      type: TransactionType.income,
      categoryId: catId,
      date: DateTime(2026, 12, 5),
      note: '加薪了',
    ));
    await session.db.close();

    session = await openFileDb();
    final all = await session.transactions.findAll();
    expect(all.single.amountCents, 200000);
    expect(all.single.note, '加薪了');
    await session.db.close();
  });

  test('删除后重新打开数据正确移除', () async {
    var session = await openFileDb();
    final catId = (await session.categories.findAll())
        .firstWhere((c) => c.name == '交通')
        .id!;
    final id = await session.transactions.insert(TransactionEntry(
      amountCents: 300,
      type: TransactionType.expense,
      categoryId: catId,
      date: DateTime(2026, 12, 6),
    ));
    await session.transactions.delete(id);
    await session.db.close();

    session = await openFileDb();
    expect(await session.transactions.findAll(), isEmpty);
    await session.db.close();
  });

  test('重复初始化不会重复写入默认分类（数据一致性）', () async {
    var session = await openFileDb();
    final firstCount = (await session.categories.findAll()).length;
    expect(firstCount, 13);
    await session.db.close();

    // 再次以相同方式初始化同一文件。
    session = await openFileDb();
    final again = await session.categories.findAll();
    expect(again.length, firstCount);
    // 自定义分类在重新初始化后保留
    final customId =
        await session.categories.insert('宠物', TransactionType.expense);
    await session.db.close();

    session = await openFileDb();
    final afterReopen = await session.categories.findAll();
    expect(afterReopen.length, firstCount + 1);
    expect(afterReopen.any((c) => c.id == customId), isTrue);
    await session.db.close();
  });
}
