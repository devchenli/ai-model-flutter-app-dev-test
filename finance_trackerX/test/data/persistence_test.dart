import 'dart:io';

import 'package:finance_tracker/data/category_repository.dart';
import 'package:finance_tracker/data/finance_database.dart';
import 'package:finance_tracker/data/sqlite_category_repository.dart';
import 'package:finance_tracker/data/sqlite_transaction_repository.dart';
import 'package:finance_tracker/models/category.dart';
import 'package:finance_tracker/models/transaction.dart';
import 'package:finance_tracker/models/transaction_type.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

/// Persistence tests running against a real SQLite database (via
/// sqflite_common_ffi) stored in a temporary file. This verifies that data
/// survives close/reopen cycles exactly as it would on a device.
void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late String dbPath;

  setUpAll(() {
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    tempDir =
        await Directory.systemTemp.createTemp('finance_persist_test');
    dbPath = '${tempDir.path}/test.db';
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  Future<FinanceDatabase> openDb() => FinanceDatabase.open(path: dbPath);

  Transaction makeTxn({
    int id = -1,
    int cents = 1000,
    TransactionType type = TransactionType.expense,
    int categoryId = 1,
    DateTime? date,
    String note = '',
  }) {
    return Transaction(
      id: id,
      amountCents: cents,
      type: type,
      categoryId: categoryId,
      date: date ?? DateTime(2026, 12, 1),
      note: note,
    );
  }

  test('initialization seeds all default categories', () async {
    final db = await openDb();
    addTearDown(db.close);
    final categories = await SqliteCategoryRepository(db).getAll();
    expect(categories.length, 12);
    expect(categories.where((c) => c.isDefault).length, 12);
    expect(
      categories.where((c) => c.type == TransactionType.expense).length,
      7,
    );
  });

  test('saved transactions can be read back', () async {
    final db = await openDb();
    addTearDown(db.close);
    final repo = SqliteTransactionRepository(db);
    final inserted = await repo.insert(makeTxn(
      cents: 12345,
      note: '午餐 · 测试',
      date: DateTime(2026, 12, 3),
    ));
    expect(inserted.id, greaterThan(0));

    final all = await repo.getAll();
    expect(all.length, 1);
    final read = all.single;
    expect(read.id, inserted.id);
    expect(read.amountCents, 12345);
    expect(read.type, TransactionType.expense);
    expect(read.categoryId, 1);
    expect(read.note, '午餐 · 测试');
    expect(read.date, DateTime(2026, 12, 3));
  });

  test('data survives close and reopen (app restart simulation)', () async {
    var db = await openDb();
    var repo = SqliteTransactionRepository(db);
    await repo.insert(makeTxn(cents: 50000, type: TransactionType.income));
    await repo.insert(makeTxn(cents: 2500, note: '保留我'));
    await db.close();

    // Reopen: a fresh instance, same file.
    db = await openDb();
    addTearDown(db.close);
    repo = SqliteTransactionRepository(db);
    final all = await repo.getAll();
    expect(all.length, 2);
    expect(all.map((t) => t.amountCents).toSet(), {50000, 2500});
    expect(all.firstWhere((t) => t.note == '保留我').amountCents, 2500);
  });

  test('updates are persisted correctly', () async {
    final db = await openDb();
    addTearDown(db.close);
    final repo = SqliteTransactionRepository(db);
    final inserted = await repo.insert(makeTxn(cents: 1000));
    await repo.update(inserted.copyWith(
      amountCents: 9999,
      note: '已修改',
      categoryId: 2,
    ));
    await db.close();

    final reopened = await openDb();
    addTearDown(reopened.close);
    final all = await SqliteTransactionRepository(reopened).getAll();
    expect(all.single.amountCents, 9999);
    expect(all.single.note, '已修改');
    expect(all.single.categoryId, 2);
  });

  test('deletes are persisted correctly', () async {
    final db = await openDb();
    addTearDown(db.close);
    final repo = SqliteTransactionRepository(db);
    final a = await repo.insert(makeTxn(cents: 100));
    final b = await repo.insert(makeTxn(cents: 200));
    expect(await repo.delete(a.id), isTrue);
    expect(await repo.delete(a.id), isFalse);

    await db.close();
    final reopened = await openDb();
    addTearDown(reopened.close);
    final all = await SqliteTransactionRepository(reopened).getAll();
    expect(all.length, 1);
    expect(all.single.id, b.id);
  });

  test('re-initializing the database keeps data consistent', () async {
    // First lifecycle: write data.
    var db = await openDb();
    final txnRepo = SqliteTransactionRepository(db);
    final catRepo = SqliteCategoryRepository(db);
    await txnRepo.insert(makeTxn(cents: 777, note: '一致性'));
    final custom = await catRepo
        .insert(const Category(id: -1, name: '自定义', type: TransactionType.expense));
    await db.close();

    // Second lifecycle: re-open (as if the app started again) and verify.
    db = await openDb();
    addTearDown(db.close);
    final txns = await SqliteTransactionRepository(db).getAll();
    final cats = await SqliteCategoryRepository(db).getAll();
    expect(txns.single.note, '一致性');
    expect(cats.any((c) => c.id == custom.id && c.name == '自定义'), isTrue);

    // Re-seeding must not duplicate default categories.
    await db.seedDefaultCategories();
    final cats2 = await SqliteCategoryRepository(db).getAll();
    expect(cats2.length, cats.length);
    expect(cats2.where((c) => c.isDefault).length, 12);
  });

  group('SQLite category delete rules', () {
    test('default categories cannot be deleted', () async {
      final db = await openDb();
      addTearDown(db.close);
      final repo = SqliteCategoryRepository(db);
      // id 1 = 餐饮 (default expense category).
      expect(await repo.delete(1), CategoryDeleteResult.isDefault);
      expect((await repo.getAll()).length, 12);
    });

    test('in-use custom categories cannot be deleted', () async {
      final db = await openDb();
      addTearDown(db.close);
      final catRepo = SqliteCategoryRepository(db);
      final txnRepo = SqliteTransactionRepository(db);
      final custom = await catRepo.insert(
        const Category(id: -1, name: '健身', type: TransactionType.expense),
      );
      await txnRepo.insert(makeTxn(categoryId: custom.id));
      expect(await catRepo.delete(custom.id), CategoryDeleteResult.inUse);
      expect(await catRepo.countTransactionsUsing(custom.id), 1);
      // The transaction still points at an existing category.
      final all = await txnRepo.getAll();
      expect(all.single.categoryId, custom.id);
    });

    test('unused custom categories can be deleted', () async {
      final db = await openDb();
      addTearDown(db.close);
      final catRepo = SqliteCategoryRepository(db);
      final custom = await catRepo.insert(
        const Category(id: -1, name: '闲置', type: TransactionType.income),
      );
      expect(await catRepo.delete(custom.id), CategoryDeleteResult.deleted);
      expect(await catRepo.delete(custom.id), CategoryDeleteResult.notFound);
    });
  });

  group('SQLite transaction validation', () {
    test('insert rejects non-positive amounts', () async {
      final db = await openDb();
      addTearDown(db.close);
      final repo = SqliteTransactionRepository(db);
      expect(
        () => repo.insert(makeTxn(cents: 0)),
        throwsArgumentError,
      );
      expect(
        () => repo.insert(makeTxn(cents: -5)),
        throwsArgumentError,
      );
    });

    test('update of a missing row throws StateError', () async {
      final db = await openDb();
      addTearDown(db.close);
      final repo = SqliteTransactionRepository(db);
      expect(
        () => repo.update(makeTxn(id: 424242)),
        throwsStateError,
      );
    });
  });
}
