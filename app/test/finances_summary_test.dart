import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/finances_summary_entity.dart';
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('computes liquid, pockets, credit coverage and monthly net flow accurately', () {
    final now = DateTime(2026, 12, 24);
    final accounts = [
      AccountEntity(
        id: 'mp_bank',
        name: 'Mercado Pago',
        type: AccountType.institution,
        // Even if a stale non-zero value existed on container, summary ignores it.
        balanceCents: 99999,
        createdAt: now,
        updatedAt: now,
      ),
      AccountEntity(
        id: 'cash',
        name: 'Efectivo',
        type: AccountType.cash,
        balanceCents: 32000,
        createdAt: now,
        updatedAt: now,
      ),
      AccountEntity(
        id: 'urbani',
        name: 'Urbani',
        type: AccountType.prepaid,
        balanceCents: 20700,
        createdAt: now,
        updatedAt: now,
      ),
      AccountEntity(
        id: 'mp',
        name: 'Mercado Pago',
        type: AccountType.debit,
        balanceCents: 5463,
        createdAt: now,
        updatedAt: now,
      ),
      AccountEntity(
        id: 'mp_c',
        name: 'Mercado Pago C',
        type: AccountType.credit,
        balanceCents: 389439,
        creditLimitCents: 800000,
        createdAt: now,
        updatedAt: now,
      ),
    ];

    final pockets = [
      PocketEntity(
        id: 'p_credit',
        accountId: 'mp',
        name: 'Crédito',
        balanceCents: 399176,
        isCreditBacking: true,
        createdAt: now,
        updatedAt: now,
      ),
      PocketEntity(
        id: 'p_savings',
        accountId: 'mp',
        name: 'Ahorro',
        balanceCents: 462100,
        createdAt: now,
        updatedAt: now,
      ),
      PocketEntity(
        id: 'p_xmas',
        accountId: 'mp',
        name: 'Navidad',
        balanceCents: 180196,
        createdAt: now,
        updatedAt: now,
      ),
    ];

    final transactions = [
      TransactionEntity(
        id: 't1',
        type: TransactionType.income,
        amountCents: 209100,
        title: 'Sueldo',
        destinationAccountId: 'mp',
        occurredAt: DateTime(2026, 12, 4),
        createdAt: now,
        updatedAt: now,
      ),
      TransactionEntity(
        id: 't2',
        type: TransactionType.expense,
        amountCents: 250000,
        title: 'SSD 4TB',
        sourceAccountId: 'mp',
        occurredAt: DateTime(2026, 12, 22),
        createdAt: now,
        updatedAt: now,
      ),
      TransactionEntity(
        id: 't3',
        type: TransactionType.refund,
        amountCents: 250000,
        title: 'Reembolso SSD',
        destinationAccountId: 'mp',
        occurredAt: DateTime(2026, 12, 23),
        createdAt: now,
        updatedAt: now,
      ),
      TransactionEntity(
        id: 't4',
        type: TransactionType.transfer,
        amountCents: 30000,
        title: 'Recarga Urbani',
        sourceAccountId: 'mp',
        destinationAccountId: 'urbani',
        occurredAt: DateTime(2026, 12, 8),
        createdAt: now,
        updatedAt: now,
      ),
      TransactionEntity(
        id: 't5',
        type: TransactionType.creditPayment,
        amountCents: 50000,
        title: 'Pago TDC',
        sourceAccountId: 'mp',
        destinationAccountId: 'mp_c',
        occurredAt: DateTime(2026, 12, 21),
        createdAt: now,
        updatedAt: now,
      ),
      TransactionEntity(
        id: 't6',
        type: TransactionType.expense,
        amountCents: 1700,
        title: 'Camión',
        sourceAccountId: 'urbani',
        occurredAt: DateTime(2026, 12, 2),
        createdAt: now,
        updatedAt: now,
      ),
    ];

    final summary = FinancesSummaryEntity.compute(
      accounts: accounts,
      pockets: pockets,
      transactions: transactions,
      month: DateTime(2026, 12),
    );

    expect(summary.availableLiquidCents, 58163);
    expect(summary.totalPocketsCents, 1041472);
    expect(summary.totalCreditDebtCents, 389439);
    expect(summary.creditBackingCents, 399176);
    expect(summary.creditCoverageDeltaCents, 9737);
    expect(summary.availableCreditCents, 410561);
    expect(summary.netWorthCents, 58163 + 1041472 - 389439);
    // Refund cancels the SSD expense; transfers and credit payments don't inflate totals.
    expect(summary.monthIncomeCents, 209100);
    expect(summary.monthExpenseCents, 1700);
    expect(summary.monthNetFlowCents, 207400);
  });
}
