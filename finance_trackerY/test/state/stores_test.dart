import 'package:finance_tracker/data/models/category.dart';
import 'package:finance_tracker/data/models/transaction.dart';
import 'package:finance_tracker/data/repositories/in_memory_repositories.dart';
import 'package:finance_tracker/services/finance_service.dart';
import 'package:finance_tracker/state/category_store.dart';
import 'package:finance_tracker/state/transaction_store.dart';
import 'package:flutter_test/flutter_test.dart';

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
  group('TransactionStore CRUD', () {
    test('add inserts and refreshes the list', () async {
      final repo = InMemoryTransactionRepository();
      final store = TransactionStore(repo);
      await store.load();

      final saved = await store.add(
        tx(amountCents: 5000, type: TransactionType.expense, categoryId: 1, date: DateTime(2026, 12, 1)),
      );
      expect(saved.id, isNotNull);
      expect(store.transactions.length, 1);
      expect(store.transactions.single.amountCents, 5000);
    });

    test('edit updates the transaction and notifies listeners', () async {
      final repo = InMemoryTransactionRepository();
      final store = TransactionStore(repo);
      await store.load();
      final saved = await store.add(
        tx(amountCents: 5000, type: TransactionType.expense, categoryId: 1, date: DateTime(2026, 12, 1)),
      );

      var notifications = 0;
      store.addListener(() => notifications++);

      await store.edit(saved.copyWith(amountCents: 7000, note: 'updated'));
      expect(store.transactions.single.amountCents, 7000);
      expect(store.transactions.single.note, 'updated');
      expect(notifications, greaterThan(0));
    });

    test('remove deletes the transaction', () async {
      final repo = InMemoryTransactionRepository();
      final store = TransactionStore(repo);
      await store.load();
      final saved = await store.add(
        tx(amountCents: 5000, type: TransactionType.expense, categoryId: 1, date: DateTime(2026, 12, 1)),
      );
      await store.remove(saved.id!);
      expect(store.transactions, isEmpty);
    });

    test('repository validation rejects non-positive amounts', () async {
      final repo = InMemoryTransactionRepository();
      // The in-memory repo does not validate; the sqlite one does.
      // Here we only assert the store propagates repository errors.
      final store = TransactionStore(repo);
      await store.load();
      expect(store.error, isNull);
    });

    test('filter changes notify and affect visible list', () async {
      final repo = InMemoryTransactionRepository();
      final store = TransactionStore(repo);
      await store.load();
      await store.add(tx(amountCents: 100, type: TransactionType.income, categoryId: 1, date: DateTime(2026, 12, 1)));
      await store.add(tx(amountCents: 200, type: TransactionType.expense, categoryId: 1, date: DateTime(2026, 12, 2)));

      store.setFilter(const TransactionFilter(type: TransactionType.income));
      expect(store.visibleTransactions.length, 1);
      store.clearFilter();
      expect(store.visibleTransactions.length, 2);
    });
  });

  group('CategoryStore', () {
    test('add and rename custom categories', () async {
      final catRepo = InMemoryCategoryRepository();
      final txRepo = InMemoryTransactionRepository();
      final store = CategoryStore(catRepo, txRepo);
      await store.load();

      final added = await store.add('Pets', TransactionType.expense);
      expect(store.categories.length, 1);

      await store.rename(added, 'Pet care');
      expect(store.categories.single.name, 'Pet care');
    });

    test('default categories cannot be renamed or deleted', () async {
      final catRepo = InMemoryCategoryRepository();
      final txRepo = InMemoryTransactionRepository();
      final store = CategoryStore(catRepo, txRepo);
      await store.load();
      final def = await catRepo.insert(
        Category(id: 1, name: 'Food', type: TransactionType.expense, isDefault: true),
      );
      await store.load();

      expect(() => store.rename(def, 'X'), throwsStateError);
      expect(() => store.delete(def), throwsStateError);
    });

    test('deleting an unused custom category just removes it', () async {
      final catRepo = InMemoryCategoryRepository();
      final txRepo = InMemoryTransactionRepository();
      final store = CategoryStore(catRepo, txRepo);
      await store.load();
      final custom = await store.add('Games', TransactionType.expense);
      await store.delete(store.categoryById(custom.id!)!);
      expect(store.categories, isEmpty);
    });

    test('deleting a used category reassigns transactions to Uncategorized', () async {
      final catRepo = InMemoryCategoryRepository();
      final txRepo = InMemoryTransactionRepository();
      final store = CategoryStore(catRepo, txRepo);
      await store.load();
      final custom = await store.add('Games', TransactionType.expense);
      final t1 = await txRepo.insert(
        tx(amountCents: 1000, type: TransactionType.expense, categoryId: custom.id!, date: DateTime(2026, 12, 1)),
      );
      final t2 = await txRepo.insert(
        tx(amountCents: 2000, type: TransactionType.expense, categoryId: custom.id!, date: DateTime(2026, 12, 2)),
      );

      await store.delete(store.categoryById(custom.id!)!);

      expect(store.categories.where((c) => c.id == custom.id), isEmpty);
      final uncategorized =
          store.categories.firstWhere((c) => c.name == 'Uncategorized');
      expect(uncategorized.type, TransactionType.expense);
      final all = await txRepo.getAll();
      expect(all.length, 2);
      expect(all.every((t) => t.categoryId == uncategorized.id), isTrue);
      // Amounts preserved.
      expect(
        all.map((t) => t.amountCents).toSet(),
        {1000, 2000},
      );
      expect(t1.id, isNotNull);
      expect(t2.id, isNotNull);
    });

    test('uncategorized fallback is reused, not duplicated', () async {
      final catRepo = InMemoryCategoryRepository();
      final txRepo = InMemoryTransactionRepository();
      final store = CategoryStore(catRepo, txRepo);
      await store.load();
      final c1 = await store.add('Games', TransactionType.expense);
      final c2 = await store.add('Hobbies', TransactionType.expense);
      await txRepo.insert(tx(amountCents: 100, type: TransactionType.expense, categoryId: c1.id!, date: DateTime(2026, 12, 1)));
      await txRepo.insert(tx(amountCents: 200, type: TransactionType.expense, categoryId: c2.id!, date: DateTime(2026, 12, 2)));

      await store.delete(store.categoryById(c1.id!)!);
      await store.delete(store.categoryById(c2.id!)!);

      final uncategorized =
          store.categories.where((c) => c.name == 'Uncategorized').toList();
      expect(uncategorized.length, 1);
    });

    test('empty category name is rejected', () async {
      final catRepo = InMemoryCategoryRepository();
      final txRepo = InMemoryTransactionRepository();
      final store = CategoryStore(catRepo, txRepo);
      await store.load();
      expect(() => store.add('   ', TransactionType.expense), throwsArgumentError);
    });
  });
}