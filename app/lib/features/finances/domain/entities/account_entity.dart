enum AccountType {
  cash('cash', 'Efectivo'),
  institution('institution', 'Banco / App'),
  debit('debit', 'Débito'),
  prepaid('prepaid', 'Prepago'),
  credit('credit', 'Crédito');

  final String value;
  final String label;

  const AccountType(this.value, this.label);

  static AccountType fromValue(String value) {
    if (value == 'bank') return AccountType.institution;
    return AccountType.values.firstWhere(
      (t) => t.value == value,
      orElse: () => AccountType.debit,
    );
  }
}

class AccountEntity {
  final String id;
  final String name;
  final AccountType type;
  /// Optional parent institution id (groups debit/credit cards under a bank/app).
  final String? parentAccountId;
  /// For non-credit (cash, debit, prepaid): free liquid balance (excluding pockets).
  /// For credit: current used amount / debt owed.
  /// For institution containers: always 0 (money lives on child cards).
  final int balanceCents;
  final int? creditLimitCents;
  /// Optional billing statement cut-off day (1..31) for credit cards.
  final int? statementDay;
  /// Optional payment due day (1..31) for credit cards.
  final int? paymentDueDay;
  final String colorHex;
  final String iconKey;
  final bool isArchived;
  final int orderIndex;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String syncStatus;

  const AccountEntity({
    required this.id,
    required this.name,
    required this.type,
    this.parentAccountId,
    required this.balanceCents,
    this.creditLimitCents,
    this.statementDay,
    this.paymentDueDay,
    this.colorHex = '7BBCE8',
    this.iconKey = 'wallet',
    this.isArchived = false,
    this.orderIndex = 0,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = 'pending',
  });

  bool get isCredit => type == AccountType.credit;
  bool get isInstitution => type == AccountType.institution;
  bool get isDebit => type == AccountType.debit;
  bool get isCash => type == AccountType.cash;
  bool get isPrepaid => type == AccountType.prepaid;

  /// Available credit for credit cards; 0 for non-credit accounts.
  int get availableCreditCents {
    if (!isCredit || creditLimitCents == null) return 0;
    return creditLimitCents! - balanceCents;
  }

  /// Ratio (0.0..1.0+) of credit line currently used.
  double get creditUtilization {
    if (!isCredit || creditLimitCents == null || creditLimitCents! <= 0) {
      return 0;
    }
    return balanceCents / creditLimitCents!;
  }

  AccountEntity copyWith({
    String? id,
    String? name,
    AccountType? type,
    String? parentAccountId,
    int? balanceCents,
    int? creditLimitCents,
    int? statementDay,
    int? paymentDueDay,
    String? colorHex,
    String? iconKey,
    bool? isArchived,
    int? orderIndex,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? syncStatus,
  }) {
    return AccountEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      parentAccountId: parentAccountId ?? this.parentAccountId,
      balanceCents: balanceCents ?? this.balanceCents,
      creditLimitCents: creditLimitCents ?? this.creditLimitCents,
      statementDay: statementDay ?? this.statementDay,
      paymentDueDay: paymentDueDay ?? this.paymentDueDay,
      colorHex: colorHex ?? this.colorHex,
      iconKey: iconKey ?? this.iconKey,
      isArchived: isArchived ?? this.isArchived,
      orderIndex: orderIndex ?? this.orderIndex,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
}
