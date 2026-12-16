import 'package:sqflite/sqflite.dart' hide Transaction;

import '../models/category.dart';
import '../models/transaction.dart';
import '../repositories/repositories.dart';

/// Owns the sqflite database: creation, schema and default data seeding.
class AppDatabase {
  AppDatabase._(this._db);

  final Database _db;

  static const _schemaVersion = 1;

  static const defaultIncomeCategories = <String>[
    'Salary',
    'Business',
    'Investment',
    'Gift',
    'Other Income',
  ];

  static const defaultExpenseCategories = <String>[
    'Food',
    'Transport',
    'Housing',
    'Shopping',
    'Entertainment',
    'Healthcare',
    'Education',
    'Other Expense',
  ];

  /// Opens (and creates if needed) the database at [path].
  static Future<AppDatabase> open(String path) async {
    final db = await databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _schemaVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _onCreate,
      ),
    );
    return AppDatabase._(db);
  }

  static Future<void> _onCreate(Database db, int version) async {
    final batch = db.batch();
    batch.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        is_default INTEGER NOT NULL DEFAULT 0
      )
    ''');
    batch.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        amount_cents INTEGER NOT NULL,
        type TEXT NOT NULL,
        category_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        note TEXT,
        FOREIGN KEY (category_id) REFERENCES categories (id)
      )
    ''');
    batch.execute(
      'CREATE INDEX idx_transactions_category ON transactions (category_id)',
    );
    batch.execute(
      'CREATE INDEX idx_transactions_date ON transactions (date)',
    );
    for (final name in defaultIncomeCategories) {
      batch.execute(
        "INSERT INTO categories (name, type, is_default) VALUES (?, 'income', 1)",
        [name],
      );
    }
    for (final name in defaultExpenseCategories) {
      batch.execute(
        "INSERT INTO categories (name, type, is_default) VALUES (?, 'expense', 1)",
        [name],
      );
    }
    await batch.commit(noResult: true);
  }

  Future<int> insertTransaction(Transaction t) async {
    _validateTransaction(t);
    return _db.insert('transactions', t.toMap());
  }

  Future<int> updateTransaction(Transaction t) async {
    _validateTransaction(t);
    final id = t.id;
    if (id == null) {
      throw ArgumentError('Cannot update a transaction without an id.');
    }
    return _db.update(
      'transactions',
      t.toMap(),
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteTransaction(int id) =>
      _db.delete('transactions', where: 'id = ?', whereArgs: [id]);

  Future<List<Transaction>> queryTransactions() async {
    final rows = await _db.query(
      'transactions',
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(Transaction.fromMap).toList();
  }

  Future<int> countTransactionsByCategory(int categoryId) async {
    final result = await _db.query(
      'transactions',
      columns: ['COUNT(*) AS cnt'],
      where: 'category_id = ?',
      whereArgs: [categoryId],
    );
    return (result.first['cnt'] as int?) ?? 0;
  }

  Future<int> reassignTransactions(
    int categoryId,
    int targetCategoryId,
  ) =>
      _db.update(
        'transactions',
        {'category_id': targetCategoryId},
        where: 'category_id = ?',
        whereArgs: [categoryId],
      );

  Future<int> insertCategory(Category c) =>
      _db.insert('categories', c.toMap());

  Future<int> updateCategory(Category c) {
    final id = c.id;
    if (id == null) {
      throw ArgumentError('Cannot update a category without an id.');
    }
    return _db.update(
      'categories',
      c.toMap(),
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteCategory(int id) =>
      _db.delete('categories', where: 'id = ?', whereArgs: [id]);

  Future<List<Category>> queryCategories() async {
    final rows = await _db.query('categories', orderBy: 'name ASC');
    return rows.map(Category.fromMap).toList();
  }

  Future<void> close() => _db.close();

  static void _validateTransaction(Transaction t) {
    if (t.amountCents <= 0) {
      throw ArgumentError('Transaction amount must be greater than 0.');
    }
    if (t.date.year < 1 || t.date.month < 1 || t.date.month > 12) {
      throw ArgumentError('Invalid transaction date: ${t.date}');
    }
  }
}

/// Sqflite-backed implementations of the repository contracts.
class SqliteTransactionRepository implements TransactionRepository {
  const SqliteTransactionRepository(this._db);

  final AppDatabase _db;

  @override
  Future<List<Transaction>> getAll() => _db.queryTransactions();

  @override
  Future<Transaction> insert(Transaction transaction) async {
    final id = await _db.insertTransaction(transaction);
    return Transaction(
      id: id,
      amountCents: transaction.amountCents,
      type: transaction.type,
      categoryId: transaction.categoryId,
      date: transaction.date,
      note: transaction.note,
    );
  }

  @override
  Future<Transaction> update(Transaction transaction) async {
    await _db.updateTransaction(transaction);
    return transaction;
  }

  @override
  Future<void> delete(int id) async {
    await _db.deleteTransaction(id);
  }

  @override
  Future<void> reassignCategory(int categoryId, int targetCategoryId) async {
    await _db.reassignTransactions(categoryId, targetCategoryId);
  }

  @override
  Future<int> countByCategory(int categoryId) =>
      _db.countTransactionsByCategory(categoryId);
}

class SqliteCategoryRepository implements CategoryRepository {
  const SqliteCategoryRepository(this._db);

  final AppDatabase _db;

  @override
  Future<List<Category>> getAll() => _db.queryCategories();

  @override
  Future<Category> insert(Category category) async {
    final id = await _db.insertCategory(category);
    return Category(
      id: id,
      name: category.name,
      type: category.type,
      isDefault: category.isDefault,
    );
  }

  @override
  Future<Category> update(Category category) async {
    await _db.updateCategory(category);
    return category;
  }

  @override
  Future<void> delete(int id) async {
    await _db.deleteCategory(id);
  }
}