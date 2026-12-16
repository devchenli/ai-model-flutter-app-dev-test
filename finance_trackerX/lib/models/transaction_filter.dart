import 'transaction.dart';
import 'transaction_type.dart';

/// Filter criteria applied to the transaction list. Null fields are ignored.
class TransactionFilter {
  const TransactionFilter({
    this.type,
    this.categoryIds,
    this.dateFrom,
    this.dateTo,
    this.query,
  });

  final TransactionType? type;

  /// When non-null and non-empty, only transactions whose categoryId is in
  /// this set are kept.
  final Set<int>? categoryIds;

  /// Inclusive lower bound (date only).
  final DateTime? dateFrom;

  /// Inclusive upper bound (date only).
  final DateTime? dateTo;

  /// Case-insensitive keyword matched against the note.
  final String? query;

  bool get isEmpty =>
      type == null &&
      (categoryIds == null || categoryIds!.isEmpty) &&
      dateFrom == null &&
      dateTo == null &&
      (query == null || query!.trim().isEmpty);

  TransactionFilter copyWith({
    TransactionType? type,
    Set<int>? categoryIds,
    DateTime? dateFrom,
    DateTime? dateTo,
    String? query,
    bool clearType = false,
    bool clearCategories = false,
    bool clearDates = false,
    bool clearQuery = false,
  }) {
    return TransactionFilter(
      type: clearType ? null : (type ?? this.type),
      categoryIds:
          clearCategories ? null : (categoryIds ?? this.categoryIds),
      dateFrom: clearDates ? null : (dateFrom ?? this.dateFrom),
      dateTo: clearDates ? null : (dateTo ?? this.dateTo),
      query: clearQuery ? null : (query ?? this.query),
    );
  }

  /// Returns true when [t] satisfies every non-null criterion.
  bool matches(Transaction t) {
    if (type != null && t.type != type) return false;
    if (categoryIds != null &&
        categoryIds!.isNotEmpty &&
        !categoryIds!.contains(t.categoryId)) {
      return false;
    }
    if (dateFrom != null && _dayOf(t.date).isBefore(_dayOf(dateFrom!))) {
      return false;
    }
    // The end of the range is inclusive (day granularity).
    if (dateTo != null && _dayOf(t.date).isAfter(_dayOf(dateTo!))) {
      return false;
    }
    final q = query?.trim().toLowerCase() ?? '';
    if (q.isNotEmpty && !t.note.toLowerCase().contains(q)) return false;
    return true;
  }

  static DateTime _dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  String toString() =>
      'TransactionFilter(type: $type, categories: $categoryIds, '
      'from: $dateFrom, to: $dateTo, query: $query)';
}
