import 'package:flutter/foundation.dart' hide Category;

import '../data/models/transaction.dart';
import '../data/repositories/repositories.dart';
import '../services/finance_service.dart';

/// Holds the transaction list and the active filter. All mutations go
/// through the repository and then refresh the in-memory list, so every
/// dependent widget (dashboard, statistics, list) updates automatically.
class TransactionStore extends ChangeNotifier {
  TransactionStore(this._repository);

  final TransactionRepository _repository;

  List<Transaction> _transactions = const [];
  TransactionFilter _filter = const TransactionFilter();
  bool _loading = true;
  Object? _error;

  List<Transaction> get transactions => _transactions;
  TransactionFilter get filter => _filter;
  bool get loading => _loading;
  Object? get error => _error;

  List<Transaction> get visibleTransactions => _filter.applyTo(_transactions);

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _transactions = await _repository.getAll();
    } catch (e) {
      _error = e;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<Transaction> add(Transaction transaction) async {
    final saved = await _repository.insert(transaction);
    await _refresh();
    return saved;
  }

  Future<void> edit(Transaction transaction) async {
    await _repository.update(transaction);
    await _refresh();
  }

  Future<void> remove(int id) async {
    await _repository.delete(id);
    await _refresh();
  }

  void setFilter(TransactionFilter filter) {
    _filter = filter;
    notifyListeners();
  }

  void clearFilter() {
    _filter = const TransactionFilter();
    notifyListeners();
  }

  /// Re-reads the transaction list from the repository.
  /// Must be called externally when something else (e.g. a category
  /// deletion with reassignment) mutates transactions behind the store's
  /// back.
  Future<void> refresh() async {
    _transactions = await _repository.getAll();
    notifyListeners();
  }

  Future<void> _refresh() => refresh();
}