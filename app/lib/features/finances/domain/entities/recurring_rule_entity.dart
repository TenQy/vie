import 'package:vie/features/finances/domain/entities/transaction_entity.dart';

enum RecurringRuleMode {
  expense,
  income,
  transfer,
}

enum RecurringFrequency {
  weekly('weekly', 'Semanal'),
  biweekly('biweekly', 'Cada 14 días'),
  semimonthly('semimonthly', 'Quincenal (15 y fin)'),
  monthly('monthly', 'Mensual'),
  yearly('yearly', 'Anual');

  final String value;
  final String label;

  const RecurringFrequency(this.value, this.label);

  static RecurringFrequency fromValue(String value) {
    return RecurringFrequency.values.firstWhere(
      (f) => f.value == value,
      orElse: () => RecurringFrequency.monthly,
    );
  }
}

/// Template rule for future recurring expenses (subscriptions) or income (salary).
///
/// Editing a rule's amount, frequency, or end date NEVER mutates past
/// [TransactionEntity] records — each executed occurrence is stored as an
/// independent snapshot.
class RecurringRuleEntity {
  final String id;
  final String title;
  final TransactionType type;
  final int amountCents;
  final RecurringFrequency frequency;
  /// Weekday (1..7) for weekly, or day-of-month (1..31) for monthly/yearly.
  final int? anchorDay;
  final String? sourceAccountId;
  final String? sourcePocketId;
  final String? destinationAccountId;
  final String? destinationPocketId;
  final String? categoryId;
  final DateTime nextDueDate;
  /// Optional final date; once passed, the rule automatically deactivates.
  final DateTime? endDate;
  final bool autoRegister;
  final bool isActive;
  final DateTime? lastExecutedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String syncStatus;

  const RecurringRuleEntity({
    required this.id,
    required this.title,
    required this.type,
    required this.amountCents,
    required this.frequency,
    this.anchorDay,
    this.sourceAccountId,
    this.sourcePocketId,
    this.destinationAccountId,
    this.destinationPocketId,
    this.categoryId,
    required this.nextDueDate,
    this.endDate,
    this.autoRegister = false,
    this.isActive = true,
    this.lastExecutedAt,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = 'pending',
  });

  bool get isIncome => type == TransactionType.income;
  bool get isExpense => type == TransactionType.expense;
  bool get isTransfer => type == TransactionType.transfer;

  /// True when the rule is active and its next due date is today or earlier.
  bool isDueOn(DateTime now) {
    if (!isActive) return false;
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(nextDueDate.year, nextDueDate.month, nextDueDate.day);
    return !due.isAfter(today);
  }

  /// Monthly equivalent in cents (for subscription/fixed-bill summaries).
  int get monthlyEquivalentCents {
    return switch (frequency) {
      RecurringFrequency.weekly => (amountCents * 52) ~/ 12,
      RecurringFrequency.biweekly => (amountCents * 26) ~/ 12,
      RecurringFrequency.semimonthly => amountCents * 2,
      RecurringFrequency.monthly => amountCents,
      RecurringFrequency.yearly => amountCents ~/ 12,
    };
  }

  RecurringRuleEntity copyWith({
    String? id,
    String? title,
    TransactionType? type,
    int? amountCents,
    RecurringFrequency? frequency,
    int? anchorDay,
    bool clearAnchorDay = false,
    String? sourceAccountId,
    String? sourcePocketId,
    String? destinationAccountId,
    String? destinationPocketId,
    String? categoryId,
    DateTime? nextDueDate,
    DateTime? endDate,
    bool clearEndDate = false,
    bool? autoRegister,
    bool? isActive,
    DateTime? lastExecutedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? syncStatus,
  }) {
    return RecurringRuleEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      amountCents: amountCents ?? this.amountCents,
      frequency: frequency ?? this.frequency,
      anchorDay: clearAnchorDay ? null : (anchorDay ?? this.anchorDay),
      sourceAccountId: sourceAccountId ?? this.sourceAccountId,
      sourcePocketId: sourcePocketId ?? this.sourcePocketId,
      destinationAccountId: destinationAccountId ?? this.destinationAccountId,
      destinationPocketId: destinationPocketId ?? this.destinationPocketId,
      categoryId: categoryId ?? this.categoryId,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      autoRegister: autoRegister ?? this.autoRegister,
      isActive: isActive ?? this.isActive,
      lastExecutedAt: lastExecutedAt ?? this.lastExecutedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
}
