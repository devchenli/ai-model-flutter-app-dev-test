import '../core/finance_dates.dart';
import 'transaction_type.dart';

/// A single income or expense transaction.
///
/// [amountCents] is always a positive integer number of cents; the direction
/// is described by [type].
class Transaction {
  const Transaction({
    required this.id,
    required this.amountCents,
    required this.type,
    required this.categoryId,
    required this.date,
    this.note = '',
  });

  final int id;

  /// Positive integer amount in cents. Must be > 0.
  final int amountCents;

  final TransactionType type;
  final int categoryId;

  /// Transaction date (time component is ignored; normalized to midnight).
  final DateTime date;

  final String note;

  Transaction copyWith({
    int? amountCents,
    TransactionType? type,
    int? categoryId,
    DateTime? date,
    String? note,
  }) {
    return Transaction(
      id: id,
      amountCents: amountCents ?? this.amountCents,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      date: date ?? this.date,
      note: note ?? this.note,
    );
  }

  /// Signed amount in cents: positive for income, negative for expense.
  int get signedCents => type == TransactionType.income ? amountCents : -amountCents;

  @override
  bool operator ==(Object other) =>
      other is Transaction &&
      other.id == id &&
      other.amountCents == amountCents &&
      other.type == type &&
      other.categoryId == categoryId &&
      other.date.year == date.year &&
      other.date.month == date.month &&
      other.date.day == date.day &&
      other.note == note;

  @override
  int get hashCode =>
      Object.hash(id, amountCents, type, categoryId, note, date.year, date.month, date.day);

  @override
  String toString() =>
      'Transaction($id, ${type.storageValue}, $amountCents, cat=$categoryId, '
      '${FinanceDates.toStorageString(date)})';
}
