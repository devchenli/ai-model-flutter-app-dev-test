/// The kind of a transaction: money in or money out.
enum TransactionType {
  income('income', '收入'),
  expense('expense', '支出');

  const TransactionType(this.storageValue, this.label);

  /// Value persisted in the database.
  final String storageValue;

  /// Localized display label.
  final String label;

  static TransactionType fromStorage(String value) {
    return TransactionType.values.firstWhere(
      (t) => t.storageValue == value,
      orElse: () =>
          throw FormatException('无效的交易类型: $value'),
    );
  }
}
