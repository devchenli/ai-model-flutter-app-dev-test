/// 交易类型。收入与支出在数据库与 UI 中始终区分。
enum TransactionType {
  income('income', '收入'),
  expense('expense', '支出');

  const TransactionType(this.storageValue, this.label);

  /// 数据库中存储的字符串值。
  final String storageValue;

  /// UI 显示名称。
  final String label;

  static TransactionType fromStorage(String value) {
    return TransactionType.values.firstWhere(
      (t) => t.storageValue == value,
      orElse: () => throw ArgumentError('未知的交易类型: $value'),
    );
  }
}

/// 删除分类的结果。
enum CategoryDeleteResult {
  /// 分类无交易，直接删除。
  success,

  /// 默认分类，不允许删除。
  isDefault,

  /// 分类不存在。
  notFound,

  /// 分类下存在交易，已在事务中迁移到兜底分类后删除。
  reassigned,
}

/// 交易分类。默认分类不可删除，自定义分类可编辑与删除。
class Category {
  const Category({
    this.id,
    required this.name,
    required this.type,
    this.isDefault = false,
  });

  final int? id;
  final String name;
  final TransactionType type;
  final bool isDefault;

  Category copyWith(
      {int? id, String? name, TransactionType? type, bool? isDefault}) {
    return Category(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Category &&
      other.id == id &&
      other.name == name &&
      other.type == type &&
      other.isDefault == isDefault;

  @override
  int get hashCode => Object.hash(id, name, type, isDefault);
}

/// 一笔交易。金额一律以「分」（int）存储，日期只保留自然日。
class TransactionEntry {
  const TransactionEntry({
    this.id,
    required this.amountCents,
    required this.type,
    required this.categoryId,
    required this.date,
    this.note,
    this.createdAt,
  });

  final int? id;

  /// 金额（分），必须 > 0。方向由 [type] 决定。
  final int amountCents;
  final TransactionType type;
  final int categoryId;

  /// 交易日（自然日，时间部分固定为 00:00）。
  final DateTime date;
  final String? note;

  /// 创建时间戳（毫秒），用于同日交易的稳定排序。
  final int? createdAt;

  TransactionEntry copyWith({
    int? id,
    int? amountCents,
    TransactionType? type,
    int? categoryId,
    DateTime? date,
    String? note,
    int? createdAt,
  }) {
    return TransactionEntry(
      id: id ?? this.id,
      amountCents: amountCents ?? this.amountCents,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      date: date ?? this.date,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TransactionEntry &&
      other.id == id &&
      other.amountCents == amountCents &&
      other.type == type &&
      other.categoryId == categoryId &&
      other.date == date &&
      other.note == note &&
      other.createdAt == createdAt;

  @override
  int get hashCode =>
      Object.hash(id, amountCents, type, categoryId, date, note, createdAt);
}
