import 'package:sqflite/sqflite.dart' hide Transaction;

import '../models/transaction.dart';
import 'finance_database.dart';
import 'transaction_repository.dart';

/// SQLite-backed [TransactionRepository].
class SqliteTransactionRepository implements TransactionRepository {
  SqliteTransactionRepository(this._db);

  final FinanceDatabase _db;

  Database get _database => _db.database;

  @override
  Future<List<Transaction>> getAll() async {
    final rows = await _database.query(
      'transactions',
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(transactionFromRow).toList();
  }

  @override
  Future<Transaction> insert(Transaction transaction) async {
    _validate(transaction);
    final id =
        await _database.insert('transactions', transactionToColumns(transaction));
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
  Future<void> update(Transaction transaction) async {
    _validate(transaction);
    final count = await _database.update(
      'transactions',
      transactionToColumns(transaction),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
    if (count == 0) {
      throw StateError('交易不存在: id=${transaction.id}');
    }
  }

  @override
  Future<bool> delete(int id) async {
    final count =
        await _database.delete('transactions', where: 'id = ?', whereArgs: [id]);
    return count > 0;
  }

  @override
  Future<int> countByCategoryId(int categoryId) async {
    final result = await _database.rawQuery(
      'SELECT COUNT(*) AS c FROM transactions WHERE category_id = ?',
      [categoryId],
    );
    return (result.first['c'] as int?) ?? 0;
  }

  void _validate(Transaction t) {
    if (t.amountCents <= 0) {
      throw ArgumentError('金额必须大于 0');
    }
  }
}
