enum CategoryType {
  expense('expense', 'Gasto'),
  income('income', 'Ingreso');

  final String value;
  final String label;

  const CategoryType(this.value, this.label);

  static CategoryType fromValue(String value) {
    return CategoryType.values.firstWhere(
      (t) => t.value == value,
      orElse: () => CategoryType.expense,
    );
  }
}

class CategoryEntity {
  final String id;
  final String name;
  final CategoryType type;
  final String iconKey;
  final String colorHex;
  final bool isSystem;
  final int orderIndex;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String syncStatus;

  const CategoryEntity({
    required this.id,
    required this.name,
    required this.type,
    this.iconKey = 'tag',
    this.colorHex = '38BDF8',
    this.isSystem = false,
    this.orderIndex = 0,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = 'pending',
  });
}
