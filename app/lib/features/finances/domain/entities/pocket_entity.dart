class PocketEntity {
  final String id;
  final String accountId;
  final String name;
  final int balanceCents;
  final int? goalCents;
  final bool isCreditBacking;
  final String colorHex;
  final bool isArchived;
  final int orderIndex;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String syncStatus;

  const PocketEntity({
    required this.id,
    required this.accountId,
    required this.name,
    required this.balanceCents,
    this.goalCents,
    this.isCreditBacking = false,
    this.colorHex = '10B981',
    this.isArchived = false,
    this.orderIndex = 0,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = 'pending',
  });

  double? get goalProgress {
    if (goalCents == null || goalCents! <= 0) return null;
    return (balanceCents / goalCents!).clamp(0.0, 1.0);
  }

  PocketEntity copyWith({
    String? id,
    String? accountId,
    String? name,
    int? balanceCents,
    int? goalCents,
    bool? isCreditBacking,
    String? colorHex,
    bool? isArchived,
    int? orderIndex,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? syncStatus,
  }) {
    return PocketEntity(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      name: name ?? this.name,
      balanceCents: balanceCents ?? this.balanceCents,
      goalCents: goalCents ?? this.goalCents,
      isCreditBacking: isCreditBacking ?? this.isCreditBacking,
      colorHex: colorHex ?? this.colorHex,
      isArchived: isArchived ?? this.isArchived,
      orderIndex: orderIndex ?? this.orderIndex,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
}
