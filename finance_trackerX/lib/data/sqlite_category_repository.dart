import 'package:sqflite/sqflite.dart';

import '../models/category.dart';
import 'category_repository.dart';
import 'finance_database.dart';

/// SQLite-backed [CategoryRepository].
class SqliteCategoryRepository implements CategoryRepository {
  SqliteCategoryRepository(this._db);

  final FinanceDatabase _db;

  Database get _database => _db.database;

  @override
  Future<List<Category>> getAll() async {
    final rows = await _database.query(
      'categories',
      orderBy: 'type ASC, id ASC',
    );
    return rows.map(categoryFromRow).toList();
  }

  @override
  Future<Category> insert(Category category) async {
    if (category.name.trim().isEmpty) {
      throw ArgumentError('分类名称不能为空');
    }
    final id = await _database.insert('categories', {
      'name': category.name.trim(),
      'type': category.type.storageValue,
      'is_default': 0,
    });
    return Category(
      id: id,
      name: category.name.trim(),
      type: category.type,
      isDefault: false,
    );
  }

  @override
  Future<void> update(Category category) async {
    if (category.name.trim().isEmpty) {
      throw ArgumentError('分类名称不能为空');
    }
    final count = await _database.update(
      'categories',
      {'name': category.name.trim()},
      where: 'id = ?',
      whereArgs: [category.id],
    );
    if (count == 0) {
      throw StateError('分类不存在: id=${category.id}');
    }
  }

  @override
  Future<CategoryDeleteResult> delete(int id) async {
    final rows =
        await _database.query('categories', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return CategoryDeleteResult.notFound;
    final category = categoryFromRow(rows.first);
    if (category.isDefault) return CategoryDeleteResult.isDefault;
    final inUse = await countTransactionsUsing(id);
    if (inUse > 0) return CategoryDeleteResult.inUse;
    await _database.delete('categories', where: 'id = ?', whereArgs: [id]);
    return CategoryDeleteResult.deleted;
  }

  @override
  Future<int> countTransactionsUsing(int categoryId) async {
    final result = await _database.rawQuery(
      'SELECT COUNT(*) AS c FROM transactions WHERE category_id = ?',
      [categoryId],
    );
    return (result.first['c'] as int?) ?? 0;
  }
}
