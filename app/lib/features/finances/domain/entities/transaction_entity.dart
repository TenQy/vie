enum TransactionType {
  expense('expense', 'Gasto'),
  income('income', 'Ingreso'),
  transfer('transfer', 'Transferencia'),
  creditPayment('credit_payment', 'Pago TDC'),
  refund('refund', 'Reembolso'),
  adjustment('adjustment', 'Ajuste');

  final String value;
  final String label;

  const TransactionType(this.value, this.label);

  static TransactionType fromValue(String value) {
    return TransactionType.values.firstWhere(
      (t) => t.value == value,
      orElse: () => TransactionType.expense,
    );
  }

  bool get needsSource =>
      this == expense || this == transfer || this == creditPayment;

  bool get needsDestination =>
      this == income ||
      this == refund ||
      this == transfer ||
      this == creditPayment;
}

class TransactionEntity {
  final String id;
  final TransactionType type;
  final int amountCents;
  final String title;
  final String? notes;
  final String? sourceAccountId;
  final String? sourcePocketId;
  final String? destinationAccountId;
  final String? destinationPocketId;
  final String? categoryId;
  final DateTime occurredAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String syncStatus;

  const TransactionEntity({
    required this.id,
    required this.type,
    required this.amountCents,
    required this.title,
    this.notes,
    this.sourceAccountId,
    this.sourcePocketId,
    this.destinationAccountId,
    this.destinationPocketId,
    this.categoryId,
    required this.occurredAt,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = 'pending',
  });

  TransactionEntity copyWith({
    String? id,
    TransactionType? type,
    int? amountCents,
    String? title,
    String? notes,
    String? sourceAccountId,
    String? sourcePocketId,
    String? destinationAccountId,
    String? destinationPocketId,
    String? categoryId,
    DateTime? occurredAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? syncStatus,
  }) {
    return TransactionEntity(
      id: id ?? this.id,
      type: type ?? this.type,
      amountCents: amountCents ?? this.amountCents,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      sourceAccountId: sourceAccountId ?? this.sourceAccountId,
      sourcePocketId: sourcePocketId ?? this.sourcePocketId,
      destinationAccountId: destinationAccountId ?? this.destinationAccountId,
      destinationPocketId: destinationPocketId ?? this.destinationPocketId,
      categoryId: categoryId ?? this.categoryId,
      occurredAt: occurredAt ?? this.occurredAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
}
