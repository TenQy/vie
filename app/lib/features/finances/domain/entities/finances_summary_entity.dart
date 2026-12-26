import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';

class FinancesSummaryEntity {
  /// Liquid balance across cash, debit, and prepaid accounts (excludes pockets).
  final int availableLiquidCents;

  /// Sum of all active pockets.
  final int totalPocketsCents;

  /// Sum of pockets marked as backing credit card debt.
  final int creditBackingCents;

  /// Total debt owed across all credit cards.
  final int totalCreditDebtCents;

  /// Total credit limit across all credit cards.
  final int totalCreditLimitCents;

  /// Real income in the selected month (excludes refunds and transfers).
  final int monthIncomeCents;

  /// Real net expense in the selected month (expenses minus refunds).
  final int monthExpenseCents;

  const FinancesSummaryEntity({
    required this.availableLiquidCents,
    required this.totalPocketsCents,
    required this.creditBackingCents,
    required this.totalCreditDebtCents,
    required this.totalCreditLimitCents,
    required this.monthIncomeCents,
    required this.monthExpenseCents,
  });

  int get netWorthCents =>
      availableLiquidCents + totalPocketsCents - totalCreditDebtCents;

  /// Positive means backing pocket covers credit debt with surplus; negative means shortfall.
  int get creditCoverageDeltaCents =>
      creditBackingCents - totalCreditDebtCents;

  int get availableCreditCents => totalCreditLimitCents - totalCreditDebtCents;

  int get monthNetFlowCents => monthIncomeCents - monthExpenseCents;

  factory FinancesSummaryEntity.compute({
    required List<AccountEntity> accounts,
    required List<PocketEntity> pockets,
    required List<TransactionEntity> transactions,
    required DateTime month,
  }) {
    var liquid = 0;
    var creditDebt = 0;
    var creditLimit = 0;

    for (final account in accounts) {
      if (account.isArchived || account.isInstitution) continue;
      if (account.isCredit) {
        creditDebt += account.balanceCents;
        creditLimit += account.creditLimitCents ?? 0;
      } else {
        liquid += account.balanceCents;
      }
    }

    var totalPockets = 0;
    var creditBacking = 0;
    for (final pocket in pockets) {
      if (pocket.isArchived) continue;
      totalPockets += pocket.balanceCents;
      if (pocket.isCreditBacking) {
        creditBacking += pocket.balanceCents;
      }
    }

    var income = 0;
    var expense = 0;
    for (final tx in transactions) {
      if (tx.occurredAt.year != month.year ||
          tx.occurredAt.month != month.month) {
        continue;
      }
      switch (tx.type) {
        case TransactionType.income:
          income += tx.amountCents;
        case TransactionType.expense:
          expense += tx.amountCents;
        case TransactionType.refund:
          expense -= tx.amountCents;
        case TransactionType.transfer:
        case TransactionType.creditPayment:
        case TransactionType.adjustment:
          break;
      }
    }

    return FinancesSummaryEntity(
      availableLiquidCents: liquid,
      totalPocketsCents: totalPockets,
      creditBackingCents: creditBacking,
      totalCreditDebtCents: creditDebt,
      totalCreditLimitCents: creditLimit,
      monthIncomeCents: income,
      monthExpenseCents: expense < 0 ? 0 : expense,
    );
  }
}
