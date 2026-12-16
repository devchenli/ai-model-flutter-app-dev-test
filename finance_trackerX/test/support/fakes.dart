import 'package:finance_tracker/data/category_repository.dart';
import 'package:finance_tracker/data/finance_database.dart';
import 'package:finance_tracker/data/transaction_repository.dart';
import 'package:finance_tracker/models/category.dart';
import 'package:finance_tracker/models/transaction.dart';
import 'package:finance_tracker/state/finance_store.dart';

/// In-memory [TransactionRepository] for unit and widget tests.
class InMemoryTransactionRepository implements TransactionRepository {
  InMemoryTransactionRepository();

  final List<Transaction> _items = [];
  int _nextId = 1;

  /// Current rows (test helper).
  List<Transaction> get items => List.unmodifiable(_items);

  @override
  Future<List<Transaction>> getAll() async {
    final sorted = [..._items]
      ..sort((a, b) {
        final byDate = b.date.compareTo(a.date);
        return byDate != 0 ? byDate : b.id.compareTo(a.id);
      });
    return sorted;
  }

  @override
  Future<Transaction> insert(Transaction transaction) async {
    if (transaction.amountCents <= 0) {
      throw ArgumentError('金额必须大于 0');
    }
    final created = Transaction(
      id: _nextId++,
      amountCents: transaction.amountCents,
      type: transaction.type,
      categoryId: transaction.categoryId,
      date: transaction.date,
      note: transaction.note,
    );
    _items.add(created);
    return created;
  }

  @override
  Future<void> update(Transaction transaction) async {
    final index = _items.indexWhere((t) => t.id == transaction.id);
    if (index == -1) {
      throw StateError('交易不存在: id=${transaction.id}');
    }
    _items[index] = transaction;
  }

  @override
  Future<bool> delete(int id) async {
    final before = _items.length;
    _items.removeWhere((t) => t.id == id);
    return _items.length != before;
  }

  @override
  Future<int> countByCategoryId(int categoryId) async {
    return _items.where((t) => t.categoryId == categoryId).length;
  }
}

/// In-memory [CategoryRepository] seeded with the default categories.
class InMemoryCategoryRepository implements CategoryRepository {
  InMemoryCategoryRepository({this.transactions}) {
    _items.addAll(FinanceDatabase.buildDefaultCategories());
    _nextId = _items.isEmpty ? 1 : _items.last.id + 1;
  }

  final TransactionRepository? transactions;
  final List<Category> _items = [];
  int _nextId = 1;

  List<Category> get items => List.unmodifiable(_items);

  @override
  Future<List<Category>> getAll() async => List.unmodifiable(_items);

  @override
  Future<Category> insert(Category category) async {
    if (category.name.trim().isEmpty) {
      throw ArgumentError('分类名称不能为空');
    }
    final created = Category(
      id: _nextId++,
      name: category.name.trim(),
      type: category.type,
      isDefault: false,
    );
    _items.add(created);
    return created;
  }

  @override
  Future<void> update(Category category) async {
    final index = _items.indexWhere((c) => c.id == category.id);
    if (index == -1) {
      throw StateError('分类不存在: id=${category.id}');
    }
    _items[index] = category;
  }

  @override
  Future<CategoryDeleteResult> delete(int id) async {
    final index = _items.indexWhere((c) => c.id == id);
    if (index == -1) return CategoryDeleteResult.notFound;
    final category = _items[index];
    if (category.isDefault) return CategoryDeleteResult.isDefault;
    final usage = await countTransactionsUsing(id);
    if (usage > 0) return CategoryDeleteResult.inUse;
    _items.removeAt(index);
    return CategoryDeleteResult.deleted;
  }

  @override
  Future<int> countTransactionsUsing(int categoryId) async {
    final repo = transactions;
    if (repo == null) return 0;
    return repo.countByCategoryId(categoryId);
  }
}

/// Convenience: a store wired to in-memory repositories, already loaded.
Future<FinanceStore> buildTestStore({
  InMemoryTransactionRepository? transactions,
  InMemoryCategoryRepository? categories,
}) async {
  final transactionRepo = transactions ?? InMemoryTransactionRepository();
  final categoryRepo = categories ??
      InMemoryCategoryRepository(transactions: transactionRepo);
  final store = FinanceStore(
    transactionRepository: transactionRepo,
    categoryRepository: categoryRepo,
  );
  await store.load();
  return store;
}
