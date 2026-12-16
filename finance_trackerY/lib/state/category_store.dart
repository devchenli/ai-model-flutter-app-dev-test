import 'package:flutter/foundation.dart' hide Category;

import '../data/models/category.dart';
import '../data/models/transaction.dart';
import '../data/repositories/repositories.dart';

/// Holds categories and handles category lifecycle rules:
/// - default categories cannot be renamed or deleted;
/// - deleting a category in use reassigns its transactions to an
///   "Uncategorized" category of the same type (created if necessary),
///   so no transaction ever references a missing category.
class CategoryStore extends ChangeNotifier {
  CategoryStore(
    this._categoryRepository,
    this._transactionRepository, {
    this.onTransactionsChanged,
  });

  static const uncategorizedName = 'Uncategorized';

  final CategoryRepository _categoryRepository;
  final TransactionRepository _transactionRepository;

  /// Invoked after a deletion moved transactions to another category, so
  /// the app composition root can refresh any cached transaction lists.
  final Future<void> Function()? onTransactionsChanged;

  List<Category> _categories = const [];
  bool _loading = true;
  Object? _error;

  List<Category> get categories => _categories;
  bool get loading => _loading;
  Object? get error => _error;

  List<Category> categoriesOfType(TransactionType type) =>
      _categories.where((c) => c.type == type).toList();

  Category? categoryById(int id) {
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _categories = await _categoryRepository.getAll();
    } catch (e) {
      _error = e;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<Category> add(String name, TransactionType type) async {
    final saved = await _categoryRepository.insert(
      Category(name: _requireName(name), type: type),
    );
    await _refresh();
    return saved;
  }

  Future<void> rename(Category category, String newName) async {
    if (category.isDefault) {
      throw StateError('Default categories cannot be renamed.');
    }
    await _categoryRepository.update(
      category.copyWith(name: _requireName(newName)),
    );
    await _refresh();
  }

  /// Deletes [category]. If transactions still reference it, they are
  /// moved to an "Uncategorized" category of the same type first.
  Future<void> delete(Category category) async {
    if (category.isDefault) {
      throw StateError('Default categories cannot be deleted.');
    }
    final id = category.id;
    if (id == null) return;
    final usage = await _transactionRepository.countByCategory(id);
    if (usage > 0) {
      final fallback = await _ensureUncategorized(category.type);
      await _transactionRepository.reassignCategory(id, fallback.id!);
    }
    await _categoryRepository.delete(id);
    await _refresh();
    if (usage > 0) {
      await onTransactionsChanged?.call();
    }
  }

  Future<int> usageCount(int categoryId) =>
      _transactionRepository.countByCategory(categoryId);

  Future<Category> _ensureUncategorized(TransactionType type) async {
    for (final c in _categories) {
      if (c.name == uncategorizedName && c.type == type) return c;
    }
    return _categoryRepository.insert(
      Category(name: uncategorizedName, type: type),
    );
  }

  String _requireName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Category name must not be empty.');
    }
    return trimmed;
  }

  Future<void> _refresh() async {
    _categories = await _categoryRepository.getAll();
    notifyListeners();
  }
}