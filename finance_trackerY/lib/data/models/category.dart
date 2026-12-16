import 'transaction.dart';

/// A transaction category. Categories are typed: income categories and
/// expense categories are strictly separated.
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

  /// Default categories cannot be renamed or deleted by the user.
  final bool isDefault;

  Category copyWith({
    int? id,
    String? name,
    TransactionType? type,
    bool? isDefault,
  }) =>
      Category(
        id: id ?? this.id,
        name: name ?? this.name,
        type: type ?? this.type,
        isDefault: isDefault ?? this.isDefault,
      );

  factory Category.fromMap(Map<String, Object?> map) => Category(
    id: map['id'] as int?,
    name: map['name'] as String,
    type: transactionTypeFromName(map['type'] as String),
    isDefault: (map['is_default'] as int) == 1,
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'name': name,
    'type': type.name,
    'is_default': isDefault ? 1 : 0,
  };
}