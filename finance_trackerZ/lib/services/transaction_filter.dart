import '../data/models.dart';

/// 交易列表筛选条件。所有字段可空，空表示不限制。
class TransactionFilter {
  const TransactionFilter({
    this.type,
    this.categoryId,
    this.startDate,
    this.endDate,
    this.keyword = '',
  });

  /// 收入/支出类型。
  final TransactionType? type;

  /// 分类 id。
  final int? categoryId;

  /// 日期范围（含端点，按自然日）。
  final DateTime? startDate;
  final DateTime? endDate;

  /// 备注关键词（不区分大小写的包含匹配）。
  final String keyword;

  TransactionFilter copyWith({
    TransactionType? type,
    bool clearType = false,
    int? categoryId,
    bool clearCategory = false,
    DateTime? startDate,
    bool clearStart = false,
    DateTime? endDate,
    bool clearEnd = false,
    String? keyword,
  }) {
    return TransactionFilter(
      type: clearType ? null : (type ?? this.type),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      startDate: clearStart ? null : (startDate ?? this.startDate),
      endDate: clearEnd ? null : (endDate ?? this.endDate),
      keyword: keyword ?? this.keyword,
    );
  }

  /// 是否为「未应用任何筛选」的初始状态。
  bool get isIdle =>
      type == null &&
      categoryId == null &&
      startDate == null &&
      endDate == null &&
      keyword.isEmpty;

  @override
  bool operator ==(Object other) =>
      other is TransactionFilter &&
      other.type == type &&
      other.categoryId == categoryId &&
      other.startDate == startDate &&
      other.endDate == endDate &&
      other.keyword == keyword;

  @override
  int get hashCode =>
      Object.hash(type, categoryId, startDate, endDate, keyword);
}

/// 纯函数筛选：在内存列表上应用筛选条件。
List<TransactionEntry> filterTransactions(
  List<TransactionEntry> source,
  TransactionFilter filter,
) {
  final keyword = filter.keyword.trim().toLowerCase();
  DateTime? normalizeDate(DateTime? d) =>
      d == null ? null : DateTime(d.year, d.month, d.day);
  final start = normalizeDate(filter.startDate);
  final end = normalizeDate(filter.endDate);

  return source.where((t) {
    if (filter.type != null && t.type != filter.type) return false;
    if (filter.categoryId != null && t.categoryId != filter.categoryId) {
      return false;
    }
    final day = DateTime(t.date.year, t.date.month, t.date.day);
    if (start != null && day.isBefore(start)) return false;
    if (end != null && day.isAfter(end)) return false;
    if (keyword.isNotEmpty) {
      final note = (t.note ?? '').toLowerCase();
      if (!note.contains(keyword)) return false;
    }
    return true;
  }).toList();
}
