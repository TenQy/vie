import 'package:drift/drift.dart';
import 'package:vie/core/database/app_database.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';

/// Applies (sign = +1) or reverts (sign = -1) the balance side effects of a transaction.
///
/// Must be called inside a Drift `db.transaction(...)` block.
class TransactionBalanceApplier {
  final AppDatabase _db;

  const TransactionBalanceApplier(this._db);

  Future<void> apply(TransactionEntity tx, {required int sign}) async {
    final amount = tx.amountCents;
    if (amount <= 0) return;

    final hasSource =
        tx.sourceAccountId != null || tx.sourcePocketId != null;
    final hasDest =
        tx.destinationAccountId != null || tx.destinationPocketId != null;

    switch (tx.type) {
      case TransactionType.expense:
        await _applyOutgoing(tx.sourceAccountId, tx.sourcePocketId, sign * amount);
      case TransactionType.income:
      case TransactionType.refund:
        await _applyIncoming(
          tx.destinationAccountId,
          tx.destinationPocketId,
          sign * amount,
        );
      case TransactionType.transfer:
      case TransactionType.creditPayment:
        await _applyOutgoing(tx.sourceAccountId, tx.sourcePocketId, sign * amount);
        await _applyIncoming(
          tx.destinationAccountId,
          tx.destinationPocketId,
          sign * amount,
        );
      case TransactionType.adjustment:
        if (hasSource) {
          await _applyOutgoing(
            tx.sourceAccountId,
            tx.sourcePocketId,
            sign * amount,
          );
        }
        if (hasDest) {
          await _applyIncoming(
            tx.destinationAccountId,
            tx.destinationPocketId,
            sign * amount,
          );
        }
    }
  }

  Future<void> _applyOutgoing(
    String? accountId,
    String? pocketId,
    int deltaCents,
  ) async {
    if (pocketId != null) {
      await _updatePocketBalance(pocketId, -deltaCents);
      return;
    }
    if (accountId == null) return;
    final account = await _getAccount(accountId);
    if (account == null) return;
    final isCredit = AccountType.fromValue(account.type) == AccountType.credit;
    // Credit cards increase debt when spent from; other accounts decrease balance.
    final nextBalance =
        isCredit ? account.balanceCents + deltaCents : account.balanceCents - deltaCents;
    await _setAccountBalance(accountId, nextBalance);
  }

  Future<void> _applyIncoming(
    String? accountId,
    String? pocketId,
    int deltaCents,
  ) async {
    if (pocketId != null) {
      await _updatePocketBalance(pocketId, deltaCents);
      return;
    }
    if (accountId == null) return;
    final account = await _getAccount(accountId);
    if (account == null) return;
    final isCredit = AccountType.fromValue(account.type) == AccountType.credit;
    // Credit cards decrease debt when paid or refunded; other accounts increase balance.
    final nextBalance =
        isCredit ? account.balanceCents - deltaCents : account.balanceCents + deltaCents;
    await _setAccountBalance(accountId, nextBalance);
  }

  Future<FinanceAccount?> _getAccount(String id) {
    return (_db.select(_db.financeAccounts)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<void> _setAccountBalance(String id, int nextBalance) {
    return (_db.update(_db.financeAccounts)..where((t) => t.id.equals(id))).write(
      FinanceAccountsCompanion(
        balanceCents: Value(nextBalance),
        updatedAt: Value(DateTime.now()),
        syncStatus: const Value('pending'),
      ),
    );
  }

  Future<void> _updatePocketBalance(String id, int signedDelta) async {
    final pocket = await (_db.select(_db.financePockets)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (pocket == null) return;
    await (_db.update(_db.financePockets)..where((t) => t.id.equals(id))).write(
      FinancePocketsCompanion(
        balanceCents: Value(pocket.balanceCents + signedDelta),
        updatedAt: Value(DateTime.now()),
        syncStatus: const Value('pending'),
      ),
    );
  }
}
