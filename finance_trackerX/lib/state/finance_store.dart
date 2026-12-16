import 'package:flutter/foundation.dart' hide Category;

import '../core/finance_dates.dart';
import '../data/category_repository.dart';
import '../data/transaction_repository.dart';
import '../domain/statistics.dart';
import '../models/category.dart';
import '../models/transaction.dart';
import '../models/transaction_filter.dart';
import '../models/transaction_type.dart';

/// Loading lifecycle of the store.
enum FinanceStoreStatus { loading, ready, error }

/// Central state holder for the app.
///
/// Owns transactions and categories, applies the active filter, and exposes
/// derived statistics. All mutations go through the repositories and then
/// refresh local state, so every screen updates from a single source of
/// truth.
class FinanceStore extends ChangeNotifier {
  FinanceStore({
    required TransactionRepository transactionRepository,
    required CategoryRepository categoryRepository,
  })  : _transactions = transactionRepository,
        _categories = categoryRepository;

  final TransactionRepository _transactions;
  final CategoryRepository _categories;

  FinanceStoreStatus _status = FinanceStoreStatus.loading;
  String? _errorMessage;
  List<Transaction> _allTransactions = const [];
  List<Category> _allCategories = const [];
  TransactionFilter _filter = const TransactionFilter();
  DateTime _selectedMonth = FinanceDates.firstDayOfMonth(DateTime.now());

  FinanceStoreStatus get status => _status;
  String? get errorMessage => _errorMessage;
  TransactionFilter get filter => _filter;
  DateTime get selectedMonth => _selectedMonth;

  /// All categories (unfiltered).
  List<Category> get categories => List.unmodifiable(_allCategories);

  /// Categories visible for the given type.
  List<Category> categoriesOf(TransactionType type) =>
      _allCategories.where((c) => c.type == type).toList();

  /// Transactions after applying the active filter, newest first.
  List<Transaction> get filteredTransactions =>
      _allTransactions.where(_filter.matches).toList();

  /// Category lookup by id.
  Category? categoryById(int id) {
    for (final c in _allCategories) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Loads all data. On failure, sets [status] to error with a message and
  /// callers may retry via [load].
  Future<void> load() async {
    _status = FinanceStoreStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      _allTransactions = await _transactions.getAll();
      _allCategories = await _categories.getAll();
      _status = FinanceStoreStatus.ready;
    } catch (e) {
      _errorMessage = '数据加载失败：$e';
      _status = FinanceStoreStatus.error;
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // Transactions
  // ---------------------------------------------------------------------

  Future<Transaction> addTransaction({
    required int amountCents,
    required TransactionType type,
    required int categoryId,
    required DateTime date,
    String note = '',
  }) async {
    _validateAmount(amountCents);
    _validateCategory(categoryId, type);
    final created = await _transactions.insert(Transaction(
      id: -1, // placeholder; repository assigns the real id
      amountCents: amountCents,
      type: type,
      categoryId: categoryId,
      date: date,
      note: note.trim(),
    ));
    _allTransactions = [created, ..._allTransactions];
    notifyListeners();
    return created;
  }

  Future<void> editTransaction(Transaction updated) async {
    _validateAmount(updated.amountCents);
    _validateCategory(updated.categoryId, updated.type);
    await _transactions.update(updated);
    _allTransactions = _allTransactions
        .map((t) => t.id == updated.id ? updated : t)
        .toList();
    notifyListeners();
  }

  /// Deletes a transaction. Returns false when it no longer exists.
  Future<bool> deleteTransaction(int id) async {
    final deleted = await _transactions.delete(id);
    if (deleted) {
      _allTransactions = _allTransactions.where((t) => t.id != id).toList();
      notifyListeners();
    }
    return deleted;
  }

  // ---------------------------------------------------------------------
  // Categories
  // ---------------------------------------------------------------------

  Future<Category> addCategory({
    required String name,
    required TransactionType type,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('分类名称不能为空');
    }
    if (_allCategories.any((c) =>
        c.type == type && c.name.toLowerCase() == trimmed.toLowerCase())) {
      throw ArgumentError('该类型下已存在同名分类');
    }
    final created =
        await _categories.insert(Category(id: -1, name: trimmed, type: type));
    _allCategories = [..._allCategories, created];
    notifyListeners();
    return created;
  }

  Future<void> renameCategory(Category category, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('分类名称不能为空');
    }
    if (_allCategories.any((c) =>
        c.id != category.id &&
        c.type == category.type &&
        c.name.toLowerCase() == trimmed.toLowerCase())) {
      throw ArgumentError('该类型下已存在同名分类');
    }
    final updated = category.copyWith(name: trimmed);
    await _categories.update(updated);
    _allCategories =
        _allCategories.map((c) => c.id == updated.id ? updated : c).toList();
    notifyListeners();
  }

  /// Deletes a custom, unused category. Returns the result so the UI can
  /// explain why the deletion was refused.
  Future<CategoryDeleteResult> deleteCategory(int id) async {
    final result = await _categories.delete(id);
    if (result == CategoryDeleteResult.deleted) {
      _allCategories = _allCategories.where((c) => c.id != id).toList();
      notifyListeners();
    }
    return result;
  }

  // ---------------------------------------------------------------------
  // Filtering & navigation state
  // ---------------------------------------------------------------------

  void setFilter(TransactionFilter filter) {
    _filter = filter;
    notifyListeners();
  }

  void updateFilter(TransactionFilter Function(TransactionFilter) update) {
    _filter = update(_filter);
    notifyListeners();
  }

  void clearFilter() {
    _filter = const TransactionFilter();
    notifyListeners();
  }

  void setSelectedMonth(DateTime month) {
    _selectedMonth = FinanceDates.firstDayOfMonth(month);
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // Derived statistics (recomputed from live data on every access)
  // ---------------------------------------------------------------------

  int get balanceCents => Statistics.balance(_allTransactions);

  StatsResult get currentMonthStats =>
      Statistics.monthlyTotals(_allTransactions, DateTime.now());

  StatsResult get selectedMonthStats =>
      Statistics.monthlyTotals(_allTransactions, _selectedMonth);

  List<CategoryBreakdownEntry> get selectedMonthExpenseBreakdown =>
      Statistics.categoryBreakdown(_allTransactions, _allCategories, _selectedMonth);

  List<({DateTime month, StatsResult totals})> get sixMonthTrend =>
      Statistics.monthlyTrend(_allTransactions, _selectedMonth, 6);

  /// Recent transactions (newest first), optionally limited.
  List<Transaction> recentTransactions({int limit = 5}) {
    final list = filteredTransactions;
    return list.length <= limit ? list : list.sublist(0, limit);
  }

  void _validateAmount(int cents) {
    if (cents <= 0) {
      throw ArgumentError('金额必须大于 0');
    }
  }

  void _validateCategory(int categoryId, TransactionType type) {
    final category = categoryById(categoryId);
    if (category == null) {
      throw ArgumentError('分类不存在');
    }
    if (category.type != type) {
      throw ArgumentError('分类与交易类型不匹配');
    }
  }
}
