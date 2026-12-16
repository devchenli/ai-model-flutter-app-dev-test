import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/category.dart';
import '../models/transaction_type.dart';

/// Owns the SQLite database: creation, schema migration and default seeding.
class FinanceDatabase {
  FinanceDatabase._(this._db);

  final Database _db;

  static const _dbName = 'finance_tracker.db';
  static const _dbVersion = 1;

  static const defaultExpenseCategories = <String>[
    '餐饮',
    '交通',
    '购物',
    '居住',
    '医疗',
    '娱乐',
    '其他支出',
  ];

  static const defaultIncomeCategories = <String>[
    '工资',
    '奖金',
    '投资',
    '兼职',
    '其他收入',
  ];

  /// Opens (creating if necessary) the application database and seeds the
  /// default categories on first creation.
  static Future<FinanceDatabase> open({String? path}) async {
    final dbPath = path ?? p.join(await getDatabasesPath(), _dbName);
    final db = await openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: (db, version) async {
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
            note TEXT NOT NULL DEFAULT '',
            FOREIGN KEY (category_id) REFERENCES categories (id)
          )
        ''');
        batch.execute(
          'CREATE INDEX idx_transactions_date ON transactions (date)',
        );
        batch.execute(
          'CREATE INDEX idx_transactions_category ON transactions (category_id)',
        );
        for (final name in defaultExpenseCategories) {
          batch.insert('categories', {
            'name': name,
            'type': TransactionType.expense.storageValue,
            'is_default': 1,
          });
        }
        for (final name in defaultIncomeCategories) {
          batch.insert('categories', {
            'name': name,
            'type': TransactionType.income.storageValue,
            'is_default': 1,
          });
        }
        await batch.commit(noResult: true);
      },
    );
    return FinanceDatabase._(db);
  }

  /// Wraps an already-opened database (used by tests and DI).
  factory FinanceDatabase.fromDatabase(Database db) => FinanceDatabase._(db);

  Database get database => _db;

  /// Inserts default categories into an existing database. Used to heal a
  /// database that lost its seeds (e.g. a manual reset).
  Future<void> seedDefaultCategories() async {
    final existing = await _db.query('categories', columns: ['name', 'type']);
    final existingKeys = existing
        .map((row) => '${row['name']}|${row['type']}')
        .toSet();
    final batch = _db.batch();
    for (final name in defaultExpenseCategories) {
      final key = '$name|${TransactionType.expense.storageValue}';
      if (!existingKeys.contains(key)) {
        batch.insert('categories', {
          'name': name,
          'type': TransactionType.expense.storageValue,
          'is_default': 1,
        });
      }
    }
    for (final name in defaultIncomeCategories) {
      final key = '$name|${TransactionType.income.storageValue}';
      if (!existingKeys.contains(key)) {
        batch.insert('categories', {
          'name': name,
          'type': TransactionType.income.storageValue,
          'is_default': 1,
        });
      }
    }
    await batch.commit(noResult: true);
  }

  Future<void> close() => _db.close();

  /// Default categories as plain data (used by in-memory tests/fakes).
  static List<Category> buildDefaultCategories() {
    var id = 1;
    final result = <Category>[];
    for (final name in defaultExpenseCategories) {
      result.add(Category(
        id: id++,
        name: name,
        type: TransactionType.expense,
        isDefault: true,
      ));
    }
    for (final name in defaultIncomeCategories) {
      result.add(Category(
        id: id++,
        name: name,
        type: TransactionType.income,
        isDefault: true,
      ));
    }
    return result;
  }
}
