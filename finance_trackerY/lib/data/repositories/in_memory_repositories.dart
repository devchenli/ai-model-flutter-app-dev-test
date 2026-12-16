import 'dart:async';

import '../models/category.dart';
import '../models/transaction.dart';
import 'repositories.dart';

/// Pure in-memory implementations of the repositories.
/// Used by widget tests (and as a fallback if the database is unavailable).
class InMemoryTransactionRepository implements TransactionRepository {
  InMemoryTransactionRepository([List<Transaction>? initial])
      : _items = {
          for (final t in initial ?? <Transaction>[]) t.id!: t,
        },
        _nextId = (initial == null || initial.isEmpty)
            ? 1
            : initial.map((t) => t.id!).reduce((a, b) => a > b ? a : b) + 1;

  final Map<int, Transaction> _items;
  int _nextId;

  @override
  Future<List<Transaction>> getAll() async =>
      _items.values.toList()..sort((a, b) => b.date.compareTo(a.date));

  @override
  Future<Transaction> insert(Transaction transaction) async {
    final id = _nextId++;
    final saved = Transaction(
      id: id,
      amountCents: transaction.amountCents,
      type: transaction.type,
      categoryId: transaction.categoryId,
      date: transaction.date,
      note: transaction.note,
    );
    _items[id] = saved;
    return saved;
  }

  @override
  Future<Transaction> update(Transaction transaction) async {
    final id = transaction.id;
    if (id == null || !_items.containsKey(id)) {
      throw StateError('Transaction not found: $id');
    }
    final saved = Transaction(
      id: id,
      amountCents: transaction.amountCents,
      type: transaction.type,
      categoryId: transaction.categoryId,
      date: transaction.date,
      note: transaction.note,
    );
    _items[id] = saved;
    return saved;
  }

  @override
  Future<void> delete(int id) async {
    _items.remove(id);
  }

  @override
  Future<void> reassignCategory(int categoryId, int targetCategoryId) async {
    for (final entry in _items.entries) {
      if (entry.value.categoryId == categoryId) {
        _items[entry.key] = entry.value.copyWith(categoryId: targetCategoryId);
      }
    }
  }

  @override
  Future<int> countByCategory(int categoryId) async => _items.values
      .where((t) => t.categoryId == categoryId)
      .length;
}

class InMemoryCategoryRepository implements CategoryRepository {
  InMemoryCategoryRepository([List<Category>? initial])
      : _items = {
          for (final c in initial ?? <Category>[]) c.id!: c,
        },
        _nextId = (initial == null || initial.isEmpty)
            ? 1
            : initial.map((c) => c.id!).reduce((a, b) => a > b ? a : b) + 1;

  final Map<int, Category> _items;
  int _nextId;

  @override
  Future<List<Category>> getAll() async => _items.values.toList()
    ..sort((a, b) => a.name.compareTo(b.name));

  @override
  Future<Category> insert(Category category) async {
    final id = _nextId++;
    final saved = Category(
      id: id,
      name: category.name,
      type: category.type,
      isDefault: category.isDefault,
    );
    _items[id] = saved;
    return saved;
  }

  @override
  Future<Category> update(Category category) async {
    final id = category.id;
    if (id == null || !_items.containsKey(id)) {
      throw StateError('Category not found: $id');
    }
    final saved = Category(
      id: id,
      name: category.name,
      type: category.type,
      isDefault: category.isDefault,
    );
    _items[id] = saved;
    return saved;
  }

  @override
  Future<void> delete(int id) async {
    _items.remove(id);
  }
}