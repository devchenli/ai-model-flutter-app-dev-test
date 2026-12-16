import 'transaction_type.dart';

/// A transaction category. Categories are typed (income or expense) and
/// default categories cannot be deleted.
class Category {
  const Category({
    required this.id,
    required this.name,
    required this.type,
    this.isDefault = false,
  });

  final int id;
  final String name;
  final TransactionType type;

  /// Whether this is a built-in category (defaults cannot be deleted).
  final bool isDefault;

  Category copyWith({String? name}) {
    return Category(
      id: id,
      name: name ?? this.name,
      type: type,
      isDefault: isDefault,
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

  @override
  String toString() => 'Category($id, $name, ${type.storageValue})';
}
