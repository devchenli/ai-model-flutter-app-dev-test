import '../core/finance_dates.dart';
import '../models/transaction.dart';
import '../models/transaction_type.dart';

/// Data-access interface for transactions. Implementations must persist
/// transactions and support filtered queries.
abstract class TransactionRepository {
  /// Returns all transactions, newest first (date desc, then id desc).
  Future<List<Transaction>> getAll();

  /// Inserts a transaction (without an id) and returns it with the
  /// assigned id.
  Future<Transaction> insert(Transaction transaction);

  /// Updates an existing transaction. Throws [StateError] when no row with
  /// the transaction id exists.
  Future<void> update(Transaction transaction);

  /// Deletes the transaction with the given id. Returns true when a row was
  /// deleted.
  Future<bool> delete(int id);

  /// Number of transactions referencing [categoryId].
  Future<int> countByCategoryId(int categoryId);
}

/// Converts a transaction row to a model. Shared by all implementations.
Transaction transactionFromRow(Map<String, Object?> row) {
  return Transaction(
    id: row['id'] as int,
    amountCents: row['amount_cents'] as int,
    type: TransactionType.fromStorage(row['type'] as String),
    categoryId: row['category_id'] as int,
    date: FinanceDates.parseStorageString(row['date'] as String),
    note: (row['note'] as String?) ?? '',
  );
}

/// Column map for insert/update.
Map<String, Object?> transactionToColumns(Transaction t) {
  return {
    'amount_cents': t.amountCents,
    'type': t.type.storageValue,
    'category_id': t.categoryId,
    'date': FinanceDates.toStorageString(t.date),
    'note': t.note,
  };
}
