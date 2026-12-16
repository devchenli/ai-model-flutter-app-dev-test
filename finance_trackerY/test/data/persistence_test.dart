import 'dart:io';

import 'package:finance_tracker/data/db/app_database.dart';
import 'package:finance_tracker/data/models/category.dart';
import 'package:finance_tracker/data/models/transaction.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

Transaction tx({
  int? id,
  required int amountCents,
  required TransactionType type,
  required int categoryId,
  required DateTime date,
  String? note,
}) =>
    Transaction(
      id: id,
      amountCents: amountCents,
      type: type,
      categoryId: categoryId,
      date: date,
      note: note,
    );

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('AppDatabase schema and seeding', () {
    test('creates default categories on first open', () async {
      final db = await AppDatabase.open(inMemoryDatabasePath);
      addTearDown(db.close);
      final repo = SqliteCategoryRepository(db);
      final categories = await repo.getAll();
      expect(categories.length, AppDatabase.defaultIncomeCategories.length +
          AppDatabase.defaultExpenseCategories.length);
      expect(categories.every((c) => c.isDefault), isTrue);
      expect(
        categories.where((c) => c.type == TransactionType.income).length,
        AppDatabase.defaultIncomeCategories.length,
      );
    });

    test('rejects non-positive transaction amounts', () async {
      final db = await AppDatabase.open(inMemoryDatabasePath);
      addTearDown(db.close);
      final repo = SqliteTransactionRepository(db);
      expect(
        () => repo.insert(
          tx(amountCents: 0, type: TransactionType.expense, categoryId: 1, date: DateTime(2026, 12, 1)),
        ),
        throwsArgumentError,
      );
      expect(
        () => repo.insert(
          tx(amountCents: -100, type: TransactionType.expense, categoryId: 1, date: DateTime(2026, 12, 1)),
        ),
        throwsArgumentError,
      );
    });
  });

  group('persistence across restarts', () {
    test('data survives close and reopen', () async {
      final dir = await Directory.systemTemp.createTemp('finance_db_test');
      addTearDown(() => dir.delete(recursive: true));
      final path = '${dir.path}/finance.db';

      // First "session".
      var db = await AppDatabase.open(path);
      var txRepo = SqliteTransactionRepository(db);
      final catRepo = SqliteCategoryRepository(db);
      final categories = await catRepo.getAll();
      final foodId = categories
          .firstWhere((c) => c.name == 'Food')
          .id!;
      final salaryId = categories
          .firstWhere((c) => c.name == 'Salary')
          .id!;

      final t1 = await txRepo.insert(
        tx(amountCents: 500000, type: TransactionType.income, categoryId: salaryId, date: DateTime(2026, 12, 1), note: 'December salary'),
      );
      final t2 = await txRepo.insert(
        tx(amountCents: 12345, type: TransactionType.expense, categoryId: foodId, date: DateTime(2026, 12, 2), note: 'Groceries'),
      );
      await db.close();

      // Second "session": reopen the same file.
      db = await AppDatabase.open(path);
      addTearDown(db.close);
      txRepo = SqliteTransactionRepository(db);
      final all = await txRepo.getAll();
      expect(all.length, 2);

      final reloaded1 = all.firstWhere((t) => t.id == t1.id);
      expect(reloaded1.amountCents, 500000);
      expect(reloaded1.type, TransactionType.income);
      expect(reloaded1.categoryId, salaryId);
      expect(reloaded1.note, 'December salary');
      expect(reloaded1.date, DateTime(2026, 12, 1));

      final reloaded2 = all.firstWhere((t) => t.id == t2.id);
      expect(reloaded2.amountCents, 12345);
      expect(reloaded2.note, 'Groceries');

      // Update and verify.
      await txRepo.update(reloaded1.copyWith(amountCents: 600000));
      final afterUpdate = await txRepo.getAll();
      expect(
        afterUpdate.firstWhere((t) => t.id == t1.id).amountCents,
        600000,
      );
      await db.close();

      // Third "session": update persisted too.
      db = await AppDatabase.open(path);
      addTearDown(db.close);
      txRepo = SqliteTransactionRepository(db);
      final finalAll = await txRepo.getAll();
      expect(
        finalAll.firstWhere((t) => t.id == t1.id).amountCents,
        600000,
      );

      // Delete and verify removal.
      await txRepo.delete(t2.id!);
      final afterDelete = await txRepo.getAll();
      expect(afterDelete.length, 1);
      expect(afterDelete.single.id, t1.id);
      await db.close();

      // Fourth "session": deletion persisted.
      db = await AppDatabase.open(path);
      addTearDown(db.close);
      txRepo = SqliteTransactionRepository(db);
      expect((await txRepo.getAll()).length, 1);
    });

    test('category delete with reassignment persists correctly', () async {
      final dir = await Directory.systemTemp.createTemp('finance_db_test');
      addTearDown(() => dir.delete(recursive: true));
      final path = '${dir.path}/finance.db';

      final db = await AppDatabase.open(path);
      final catRepo = SqliteCategoryRepository(db);
      final txRepo = SqliteTransactionRepository(db);

      final custom = await catRepo.insert(
        Category(name: 'Games', type: TransactionType.expense),
      );
      await txRepo.insert(
        tx(amountCents: 1000, type: TransactionType.expense, categoryId: custom.id!, date: DateTime(2026, 12, 1)),
      );
      expect(await txRepo.countByCategory(custom.id!), 1);

      final fallback = await catRepo.insert(
        Category(name: 'Uncategorized', type: TransactionType.expense),
      );
      await txRepo.reassignCategory(custom.id!, fallback.id!);
      await catRepo.delete(custom.id!);
      await db.close();

      // Reopen: no transaction references a missing category.
      final db2 = await AppDatabase.open(path);
      addTearDown(db2.close);
      final txRepo2 = SqliteTransactionRepository(db2);
      final catRepo2 = SqliteCategoryRepository(db2);
      final all = await txRepo2.getAll();
      expect(all.length, 1);
      expect(all.single.categoryId, fallback.id);
      final categoryIds = (await catRepo2.getAll()).map((c) => c.id).toSet();
      expect(categoryIds.contains(all.single.categoryId), isTrue);
      expect(categoryIds.contains(custom.id), isFalse);
    });

    test('foreign key prevents deleting a category in use', () async {
      final db = await AppDatabase.open(inMemoryDatabasePath);
      addTearDown(db.close);
      final catRepo = SqliteCategoryRepository(db);
      final txRepo = SqliteTransactionRepository(db);
      final categories = await catRepo.getAll();
      final foodId = categories.firstWhere((c) => c.name == 'Food').id!;
      await txRepo.insert(
        tx(amountCents: 100, type: TransactionType.expense, categoryId: foodId, date: DateTime(2026, 12, 1)),
      );
      // Direct delete must fail because of the FK constraint.
      expect(() => catRepo.delete(foodId), throwsA(isA<Exception>()));
    });
  });
}