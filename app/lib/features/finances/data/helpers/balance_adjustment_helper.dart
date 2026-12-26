import 'package:uuid/uuid.dart';
import 'package:vie/core/database/app_database.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/data/mappers/finances_mappers.dart';
import 'package:vie/features/finances/data/helpers/transaction_balance_applier.dart';

/// Creates adjustment transactions that reconcile accounts or pockets to exact targets.
class BalanceAdjustmentHelper {
  final AppDatabase _db;
  final TransactionBalanceApplier _applier;
  final Uuid _uuid;

  const BalanceAdjustmentHelper(this._db, this._applier, this._uuid);

  Future<void> adjustAccount({
    required String accountId,
    required int targetBalanceCents,
    String? notes,
  }) async {
    await _db.transaction(() async {
      final account = await (_db.select(_db.financeAccounts)
            ..where((t) => t.id.equals(accountId)))
          .getSingleOrNull();
      if (account == null) return;
      final diff = targetBalanceCents - account.balanceCents;
      if (diff == 0) return;

      final isCredit = AccountType.fromValue(account.type) == AccountType.credit;
      final now = DateTime.now();
      // For credit cards, increasing debt uses sourceAccountId; reducing debt uses destinationAccountId.
      final useSource = isCredit ? diff > 0 : diff < 0;
      final tx = TransactionEntity(
        id: _uuid.v4(),
        type: TransactionType.adjustment,
        amountCents: diff.abs(),
        title: isCredit ? 'Ajuste de deuda' : 'Ajuste de saldo',
        notes: notes,
        sourceAccountId: useSource ? accountId : null,
        destinationAccountId: useSource ? null : accountId,
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
      );
      await _db.into(_db.financeTransactions).insert(tx.toCompanion());
      await _applier.apply(tx, sign: 1);
    });
  }

  Future<void> adjustPocket({
    required String pocketId,
    required int targetBalanceCents,
    String? notes,
  }) async {
    await _db.transaction(() async {
      final pocket = await (_db.select(_db.financePockets)
            ..where((t) => t.id.equals(pocketId)))
          .getSingleOrNull();
      if (pocket == null) return;
      final diff = targetBalanceCents - pocket.balanceCents;
      if (diff == 0) return;

      final now = DateTime.now();
      final useSource = diff < 0;
      final tx = TransactionEntity(
        id: _uuid.v4(),
        type: TransactionType.adjustment,
        amountCents: diff.abs(),
        title: 'Ajuste de apartado',
        notes: notes,
        sourcePocketId: useSource ? pocketId : null,
        destinationPocketId: useSource ? null : pocketId,
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
      );
      await _db.into(_db.financeTransactions).insert(tx.toCompanion());
      await _applier.apply(tx, sign: 1);
    });
  }
}
