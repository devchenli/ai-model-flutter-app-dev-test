import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:finance_tracker/data/finance_database.dart';
import 'package:finance_tracker/data/models.dart';
import 'package:finance_tracker/state/finance_store.dart';

int _dbSeq = 0;

/// 打开一个完全独立的测试数据库（建表 + 默认分类种子）。
///
/// 注意：sqflite 的 DatabaseFactory 会按路径缓存实例，`inMemoryDatabasePath`
/// 在所有调用间是同一个路径，会导致测试间共享数据库、状态互相污染。
/// 因此这里为每次调用创建唯一的临时文件库，保证测试隔离。
Future<FinanceDatabase> openTestDatabase() async {
  sqfliteFfiInit();
  final dir =
      await Directory.systemTemp.createTemp('finance_tracker_test');
  final path = p.join(dir.path, 'test_${_dbSeq++}.db');
  final db = await databaseFactoryFfi.openDatabase(path);
  return FinanceDatabase.fromDatabase(db);
}

/// 构建一个已完成初始加载的 FinanceStore（可附带种子交易）。
Future<FinanceStore> buildLoadedStore() async {
  final db = await openTestDatabase();
  final store = FinanceStore(
    transactions: TransactionRepository(db.db),
    categories: CategoryRepository(db.db),
  );
  await store.load();
  return store;
}

/// 按分类名查找分类 id（找不到时抛错，避免测试静默失败）。
int categoryIdByName(FinanceStore store, String name,
    {TransactionType type = TransactionType.expense}) {
  final match =
      store.categories.where((c) => c.name == name && c.type == type).toList();
  if (match.isEmpty || match.first.id == null) {
    throw StateError('种子分类不存在: $name');
  }
  return match.first.id!;
}

/// 通过 Store 写入一笔种子交易。
Future<void> seedTransaction(
  FinanceStore store, {
  required int amountCents,
  required TransactionType type,
  required String categoryName,
  required DateTime date,
  String? note,
}) async {
  await store.addTransaction(
    amountCents: amountCents,
    type: type,
    categoryId: categoryIdByName(store, categoryName, type: type),
    date: date,
    note: note,
  );
}
