import '../models/category.dart';
import '../models/transaction.dart';

/// Persistence contract for transactions. Implementations must guarantee
/// that amounts stay in cents and that [categoryId] always references an
/// existing category.
abstract interface class TransactionRepository {
  Future<List<Transaction>> getAll();

  Future<Transaction> insert(Transaction transaction);

  Future<Transaction> update(Transaction transaction);

  Future<void> delete(int id);

  /// Reassigns all transactions of [categoryId] to [targetCategoryId].
  /// Used when a category is deleted.
  Future<void> reassignCategory(int categoryId, int targetCategoryId);

  /// Number of transactions referencing [categoryId].
  Future<int> countByCategory(int categoryId);
}

/// Persistence contract for categories.
abstract interface class CategoryRepository {
  Future<List<Category>> getAll();

  Future<Category> insert(Category category);

  Future<Category> update(Category category);

  Future<void> delete(int id);
}