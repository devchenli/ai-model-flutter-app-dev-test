import 'package:sqflite/sqflite.dart';

import '../core/date_utils.dart';
import 'models.dart';

/// SQLite 数据库的创建、初始化与默认分类种子数据。
///
/// 通过注入 [DatabaseFactory]，生产环境使用 sqflite 原生实现，
/// 测试环境可注入 sqflite_common_ffi 的内存数据库，保证可测性。
class FinanceDatabase {
  FinanceDatabase._(this.db);

  final Database db;

  static Future<FinanceDatabase> open(DatabaseFactory factory) async {
    final db = await factory.openDatabase(
      'finance_tracker.db',
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE categories (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              type TEXT NOT NULL,
              is_default INTEGER NOT NULL DEFAULT 0,
              UNIQUE(name, type)
            )
          ''');
          await db.execute('''
            CREATE TABLE transactions (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              amount_cents INTEGER NOT NULL,
              type TEXT NOT NULL,
              category_id INTEGER NOT NULL,
              date TEXT NOT NULL,
              note TEXT,
              created_at INTEGER NOT NULL
            )
          ''');
          await db.execute(
              'CREATE INDEX idx_transactions_date ON transactions(date)');
          await db.execute(
              'CREATE INDEX idx_transactions_category ON transactions(category_id)');
        },
      ),
    );
    final instance = FinanceDatabase._(db);
    await instance._seedDefaultCategories();
    return instance;
  }

  /// 供测试直接传入已创建的 Database（如内存库）。
  static Future<FinanceDatabase> fromDatabase(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        is_default INTEGER NOT NULL DEFAULT 0,
        UNIQUE(name, type)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        amount_cents INTEGER NOT NULL,
        type TEXT NOT NULL,
        category_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        note TEXT,
        created_at INTEGER NOT NULL
      )
    ''');
    final instance = FinanceDatabase._(db);
    await instance._seedDefaultCategories();
    return instance;
  }

  /// 首次初始化时写入默认分类；已有数据时不重复写入。
  Future<void> _seedDefaultCategories() async {
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM categories'),
    );
    if (count != null && count > 0) return;

    final defaults = <List<Object>>[
      // [name, type, isDefault]
      ['餐饮', TransactionType.expense.storageValue, 1],
      ['交通', TransactionType.expense.storageValue, 1],
      ['购物', TransactionType.expense.storageValue, 1],
      ['住房', TransactionType.expense.storageValue, 1],
      ['娱乐', TransactionType.expense.storageValue, 1],
      ['医疗', TransactionType.expense.storageValue, 1],
      ['教育', TransactionType.expense.storageValue, 1],
      ['其他', TransactionType.expense.storageValue, 1],
      ['工资', TransactionType.income.storageValue, 1],
      ['奖金', TransactionType.income.storageValue, 1],
      ['投资', TransactionType.income.storageValue, 1],
      ['兼职', TransactionType.income.storageValue, 1],
      ['其他收入', TransactionType.income.storageValue, 1],
    ];
    final batch = db.batch();
    for (final row in defaults) {
      batch.insert('categories', {
        'name': row[0],
        'type': row[1],
        'is_default': row[2],
      });
    }
    await batch.commit(noResult: true);
  }

  Future<void> close() => db.close();
}

/// 分类数据访问。
class CategoryRepository {
  CategoryRepository(this._db);

  final Database _db;

  Future<List<Category>> findAll() async {
    final rows =
        await _db.query('categories', orderBy: 'is_default DESC, id ASC');
    return rows.map(_fromRow).toList();
  }

  Future<Category?> findById(int id) async {
    final rows =
        await _db.query('categories', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return _fromRow(rows.first);
  }

  Future<int> insert(String name, TransactionType type) async {
    return _db.insert('categories', {
      'name': name.trim(),
      'type': type.storageValue,
      'is_default': 0,
    });
  }

  Future<void> rename(int id, String name) async {
    final count = await _db.update(
      'categories',
      {'name': name.trim()},
      where: 'id = ?',
      whereArgs: [id],
    );
    if (count == 0) throw ArgumentError('分类不存在: $id');
  }

  /// 删除自定义分类。
  ///
  /// - 默认分类不允许删除（返回 [CategoryDeleteResult.isDefault]）。
  /// - 若分类下存在交易，则在一个事务中把交易改挂到同类型的
  ///   「其他 / 其他收入」兜底分类，保证不产生悬空引用（返回
  ///   [CategoryDeleteResult.reassigned]，并给出迁移条数）。
  Future<({CategoryDeleteResult result, int movedCount})> delete(int id) async {
    final category = await findById(id);
    if (category == null) {
      return (result: CategoryDeleteResult.notFound, movedCount: 0);
    }
    if (category.isDefault) {
      return (result: CategoryDeleteResult.isDefault, movedCount: 0);
    }

    final usage = Sqflite.firstIntValue(
          await _db.rawQuery(
            'SELECT COUNT(*) FROM transactions WHERE category_id = ?',
            [id],
          ),
        ) ??
        0;

    if (usage == 0) {
      await _db.delete('categories', where: 'id = ?', whereArgs: [id]);
      return (result: CategoryDeleteResult.success, movedCount: 0);
    }

    // 找到或创建同类型的兜底分类。
    final fallback = await _findOrCreateFallback(category.type);

    await _db.transaction((txn) async {
      await txn.update(
        'transactions',
        {'category_id': fallback.id},
        where: 'category_id = ?',
        whereArgs: [id],
      );
      await txn.delete('categories', where: 'id = ?', whereArgs: [id]);
    });
    return (result: CategoryDeleteResult.reassigned, movedCount: usage);
  }

  Future<Category> _findOrCreateFallback(TransactionType type) async {
    final preferredName = type == TransactionType.expense ? '其他' : '其他收入';
    final rows = await _db.query(
      'categories',
      where: 'type = ? AND is_default = 1',
      whereArgs: [type.storageValue],
    );
    // 优先选择名称为「其他/其他收入」的兜底分类，其次任意默认分类。
    final candidates = rows.map(_fromRow).toList()
      ..sort((a, b) {
        int score(Category c) => c.name == preferredName ? 0 : 1;
        return score(a).compareTo(score(b));
      });
    if (candidates.isNotEmpty) return candidates.first;

    final newId = await insert(preferredName, type);
    await _db.update('categories', {'is_default': 1},
        where: 'id = ?', whereArgs: [newId]);
    return Category(
        id: newId, name: preferredName, type: type, isDefault: true);
  }

  Category _fromRow(Map<String, Object?> row) => Category(
        id: row['id'] as int,
        name: row['name'] as String,
        type: TransactionType.fromStorage(row['type'] as String),
        isDefault: (row['is_default'] as int) == 1,
      );
}

/// 交易数据访问。
class TransactionRepository {
  TransactionRepository(this._db);

  final Database _db;

  /// 全部交易，按日期倒序、同日按创建时间倒序。
  Future<List<TransactionEntry>> findAll() async {
    final rows = await _db.query(
      'transactions',
      orderBy: 'date DESC, created_at DESC, id DESC',
    );
    return rows.map(_fromRow).toList();
  }

  Future<int> insert(TransactionEntry entry) async {
    _validate(entry);
    return _db.insert('transactions', _toRow(entry));
  }

  Future<void> update(TransactionEntry entry) async {
    _validate(entry);
    if (entry.id == null) throw ArgumentError('更新需要已存在的交易 id');
    final count = await _db.update(
      'transactions',
      _toRow(entry),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
    if (count == 0) throw ArgumentError('交易不存在: ${entry.id}');
  }

  Future<void> delete(int id) async {
    final count =
        await _db.delete('transactions', where: 'id = ?', whereArgs: [id]);
    if (count == 0) throw ArgumentError('交易不存在: $id');
  }

  void _validate(TransactionEntry entry) {
    if (entry.amountCents <= 0) {
      throw ArgumentError('金额必须大于 0');
    }
    if (entry.date.year < 1900 || entry.date.year > 2900) {
      throw ArgumentError('日期无效: ${entry.date}');
    }
  }

  Map<String, Object?> _toRow(TransactionEntry entry) => {
        'amount_cents': entry.amountCents,
        'type': entry.type.storageValue,
        'category_id': entry.categoryId,
        'date': DateUtilsX.formatDate(entry.date),
        'note': entry.note,
        'created_at': entry.createdAt ?? DateTime.now().millisecondsSinceEpoch,
      };

  TransactionEntry _fromRow(Map<String, Object?> row) {
    final parts = (row['date'] as String).split('-');
    return TransactionEntry(
      id: row['id'] as int,
      amountCents: row['amount_cents'] as int,
      type: TransactionType.fromStorage(row['type'] as String),
      categoryId: row['category_id'] as int,
      date: DateTime(
          int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2])),
      note: row['note'] as String?,
      createdAt: row['created_at'] as int?,
    );
  }
}
