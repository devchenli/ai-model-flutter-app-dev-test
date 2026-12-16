/// The kind of a transaction.
enum TransactionType { income, expense }

TransactionType transactionTypeFromName(String name) =>
    TransactionType.values.firstWhere(
      (t) => t.name == name,
      orElse: () => throw ArgumentError('Unknown transaction type: $name'),
    );

/// A single financial transaction. [amountCents] is always a positive
/// integer number of cents; the sign is implied by [type].
class Transaction {
  const Transaction({
    this.id,
    required this.amountCents,
    required this.type,
    required this.categoryId,
    required this.date,
    this.note,
  });

  final int? id;

  /// Positive amount in cents. Must be > 0.
  final int amountCents;
  final TransactionType type;
  final int categoryId;
  final DateTime date;
  final String? note;

  Transaction copyWith({
    int? id,
    int? amountCents,
    TransactionType? type,
    int? categoryId,
    DateTime? date,
    String? note,
  }) =>
      Transaction(
        id: id ?? this.id,
        amountCents: amountCents ?? this.amountCents,
        type: type ?? this.type,
        categoryId: categoryId ?? this.categoryId,
        date: date ?? this.date,
        note: note,
      );

  factory Transaction.fromMap(Map<String, Object?> map) => Transaction(
    id: map['id'] as int?,
    amountCents: map['amount_cents'] as int,
    type: transactionTypeFromName(map['type'] as String),
    categoryId: map['category_id'] as int,
    date: DateTime.parse(map['date'] as String),
    note: map['note'] as String?,
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'amount_cents': amountCents,
    'type': type.name,
    'category_id': categoryId,
    'date': date.toIso8601String(),
    'note': note,
  };
}