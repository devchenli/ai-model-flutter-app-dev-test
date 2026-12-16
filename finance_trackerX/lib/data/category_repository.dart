import '../models/category.dart';
import '../models/transaction_type.dart';

/// Result of attempting to delete a category.
enum CategoryDeleteResult {
  /// Deleted successfully.
  deleted,

  /// Category is a built-in default and cannot be deleted.
  isDefault,

  /// Category does not exist.
  notFound,

  /// Category is still referenced by transactions.
  inUse,
}

/// Data-access interface for categories.
abstract class CategoryRepository {
  /// Returns all categories ordered by type then id.
  Future<List<Category>> getAll();

  /// Inserts a category and returns it with the assigned id.
  Future<Category> insert(Category category);

  /// Updates a category's name. Throws [StateError] when not found.
  Future<void> update(Category category);

  /// Deletes a category. The implementation must never leave transactions
  /// pointing at a missing category: deletion of in-use categories is
  /// rejected with [CategoryDeleteResult.inUse] and default categories with
  /// [CategoryDeleteResult.isDefault].
  Future<CategoryDeleteResult> delete(int id);

  /// Number of transactions referencing [categoryId].
  Future<int> countTransactionsUsing(int categoryId);
}

Category categoryFromRow(Map<String, Object?> row) {
  return Category(
    id: row['id'] as int,
    name: row['name'] as String,
    type: TransactionType.fromStorage(row['type'] as String),
    isDefault: (row['is_default'] as int) == 1,
  );
}
