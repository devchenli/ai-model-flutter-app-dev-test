import 'package:finance_tracker/data/category_repository.dart';
import 'package:finance_tracker/data/transaction_repository.dart';
import 'package:finance_tracker/models/transaction.dart';
import 'package:finance_tracker/models/transaction_filter.dart';
import 'package:finance_tracker/models/transaction_type.dart';
import 'package:finance_tracker/state/finance_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

/// Default seeded ids: 1-7 expense (餐饮=1), 8-12 income (工资=8).
const kFoodId = 1;
const kSalaryId = 8;

void main() {
  late InMemoryTransactionRepository txns;
  late InMemoryCategoryRepository cats;
  late FinanceStore store;

  setUp(() async {
    txns = InMemoryTransactionRepository();
    cats = InMemoryCategoryRepository(transactions: txns);
    store = FinanceStore(
      transactionRepository: txns,
      categoryRepository: cats,
    );
    await store.load();
  });

  group('load', () {
    test('loads seeded default categories', () {
      expect(store.status, FinanceStoreStatus.ready);
      expect(store.categories.length, 12);
      expect(store.categoriesOf(TransactionType.expense).length, 7);
      expect(store.categoriesOf(TransactionType.income).length, 5);
      expect(store.categories.every((c) => c.isDefault), isTrue);
    });

    test('surfaces load errors and allows retry', () async {
      final failing = _FailingTransactionRepository();
      final failingStore = FinanceStore(
        transactionRepository: failing,
        categoryRepository: cats,
      );
      await failingStore.load();
      expect(failingStore.status, FinanceStoreStatus.error);
      expect(failingStore.errorMessage, contains('数据库损坏'));
      failing.succeed = true;
      await failingStore.load();
      expect(failingStore.status, FinanceStoreStatus.ready);
    });
  });

  group('transaction CRUD', () {
    test('add inserts and updates derived stats', () async {
      await store.addTransaction(
        amountCents: 50000,
        type: TransactionType.income,
        categoryId: kSalaryId,
        date: DateTime.now(),
      );
      await store.addTransaction(
        amountCents: 12345,
        type: TransactionType.expense,
        categoryId: kFoodId,
        date: DateTime.now(),
        note: '午餐',
      );
      expect(store.filteredTransactions.length, 2);
      expect(store.balanceCents, 50000 - 12345);
    });

    test('add rejects zero/negative amounts', () {
      expect(
        () => store.addTransaction(
          amountCents: 0,
          type: TransactionType.expense,
          categoryId: kFoodId,
          date: DateTime.now(),
        ),
        throwsArgumentError,
      );
    });

    test('add rejects category/type mismatch and unknown category', () {
      expect(
        () => store.addTransaction(
          amountCents: 100,
          type: TransactionType.income,
          categoryId: kFoodId, // expense category
          date: DateTime.now(),
        ),
        throwsArgumentError,
      );
      expect(
        () => store.addTransaction(
          amountCents: 100,
          type: TransactionType.expense,
          categoryId: 999,
          date: DateTime.now(),
        ),
        throwsArgumentError,
      );
    });

    test('edit updates the transaction and stats', () async {
      final created = await store.addTransaction(
        amountCents: 1000,
        type: TransactionType.expense,
        categoryId: kFoodId,
        date: DateTime(2026, 12, 1),
      );
      await store.editTransaction(created.copyWith(
        amountCents: 2500,
        note: '晚餐',
        categoryId: kFoodId,
      ));
      final updated = store.filteredTransactions.single;
      expect(updated.amountCents, 2500);
      expect(updated.note, '晚餐');
      expect(store.balanceCents, -2500);
    });

    test('delete removes the transaction and updates stats', () async {
      final created = await store.addTransaction(
        amountCents: 700,
        type: TransactionType.expense,
        categoryId: kFoodId,
        date: DateTime(2026, 12, 1),
      );
      expect(store.balanceCents, -700);
      final deleted = await store.deleteTransaction(created.id);
      expect(deleted, isTrue);
      expect(store.filteredTransactions, isEmpty);
      expect(store.balanceCents, 0);
      // Deleting again reports false.
      expect(await store.deleteTransaction(created.id), isFalse);
    });
  });

  group('category management', () {
    test('add custom category, rename it', () async {
      final created =
          await store.addCategory(name: '宠物', type: TransactionType.expense);
      expect(created.isDefault, isFalse);
      expect(store.categoriesOf(TransactionType.expense).length, 8);

      await store.renameCategory(created, '宠物用品');
      expect(store.categoryById(created.id)!.name, '宠物用品');
    });

    test('rejects duplicate names within the same type', () {
      expect(
        () => store.addCategory(name: '餐饮', type: TransactionType.expense),
        throwsArgumentError,
      );
      // Same name in the other type is allowed.
      expect(
        () => store.addCategory(name: '餐饮', type: TransactionType.income),
        returnsNormally,
      );
    });

    test('rejects empty names', () {
      expect(
        () => store.addCategory(name: '   ', type: TransactionType.expense),
        throwsArgumentError,
      );
    });

    test('cannot delete a default category', () async {
      final result = await store.deleteCategory(kFoodId);
      expect(result, CategoryDeleteResult.isDefault);
      expect(store.categoryById(kFoodId), isNotNull);
    });

    test('cannot delete a category in use by transactions', () async {
      final custom =
          await store.addCategory(name: '旅行', type: TransactionType.expense);
      await store.addTransaction(
        amountCents: 100,
        type: TransactionType.expense,
        categoryId: custom.id,
        date: DateTime(2026, 12, 1),
      );
      final result = await store.deleteCategory(custom.id);
      expect(result, CategoryDeleteResult.inUse);
      // Transaction still references an existing category.
      expect(store.categoryById(custom.id), isNotNull);
      expect(store.filteredTransactions.single.categoryId, custom.id);
    });

    test('deletes an unused custom category', () async {
      final custom =
          await store.addCategory(name: '临时', type: TransactionType.income);
      final result = await store.deleteCategory(custom.id);
      expect(result, CategoryDeleteResult.deleted);
      expect(store.categoryById(custom.id), isNull);
    });
  });

  group('filtering', () {
    setUp(() async {
      await store.addTransaction(
        amountCents: 3000,
        type: TransactionType.expense,
        categoryId: kFoodId,
        date: DateTime(2026, 12, 10),
        note: '咖啡店',
      );
      await store.addTransaction(
        amountCents: 8000,
        type: TransactionType.income,
        categoryId: kSalaryId,
        date: DateTime(2026, 11, 10),
        note: '11月工资',
      );
    });

    test('filter by type', () {
      store.setFilter(const TransactionFilter(type: TransactionType.expense));
      expect(store.filteredTransactions.length, 1);
      expect(store.filteredTransactions.single.type, TransactionType.expense);
    });

    test('filter by note keyword', () {
      store.setFilter(const TransactionFilter(query: '咖啡'));
      expect(store.filteredTransactions.length, 1);
      expect(store.filteredTransactions.single.note, '咖啡店');
    });

    test('filter by date range', () {
      store.setFilter(TransactionFilter(
        dateFrom: DateTime(2026, 12, 1),
        dateTo: DateTime(2026, 12, 31),
      ));
      expect(store.filteredTransactions.length, 1);
    });

    test('clearFilter restores the full list', () {
      store.setFilter(const TransactionFilter(type: TransactionType.income));
      expect(store.filteredTransactions.length, 1);
      store.clearFilter();
      expect(store.filteredTransactions.length, 2);
      expect(store.filter.isEmpty, isTrue);
    });
  });

  group('monthly statistics', () {
    test('selectedMonthStats and breakdown follow the selected month',
        () async {
      await store.addTransaction(
        amountCents: 100000,
        type: TransactionType.income,
        categoryId: kSalaryId,
        date: DateTime(2026, 10, 5),
      );
      await store.addTransaction(
        amountCents: 20000,
        type: TransactionType.expense,
        categoryId: kFoodId,
        date: DateTime(2026, 10, 6),
      );
      store.setSelectedMonth(DateTime(2026, 10, 1));
      final stats = store.selectedMonthStats;
      expect(stats.incomeCents, 100000);
      expect(stats.expenseCents, 20000);
      final breakdown = store.selectedMonthExpenseBreakdown;
      expect(breakdown.single.cents, 20000);
      expect(breakdown.single.categoryName, '餐饮');

      // A month without data is all zeros.
      store.setSelectedMonth(DateTime(2026, 5, 1));
      expect(store.selectedMonthStats.incomeCents, 0);
      expect(store.selectedMonthExpenseBreakdown, isEmpty);
    });

    test('sixMonthTrend covers the expected window', () {
      store.setSelectedMonth(DateTime(2026, 12, 1));
      final trend = store.sixMonthTrend;
      expect(trend.length, 6);
      expect(trend.first.month, DateTime(2026, 7, 1));
      expect(trend.last.month, DateTime(2026, 12, 1));
    });
  });
}

class _FailingTransactionRepository implements TransactionRepository {
  bool succeed = false;

  @override
  Future<List<Transaction>> getAll() async {
    if (!succeed) throw Exception('数据库损坏');
    return const [];
  }

  @override
  Future<Transaction> insert(Transaction transaction) async => transaction;

  @override
  Future<void> update(Transaction transaction) async {}

  @override
  Future<bool> delete(int id) async => false;

  @override
  Future<int> countByCategoryId(int categoryId) async => 0;
}
