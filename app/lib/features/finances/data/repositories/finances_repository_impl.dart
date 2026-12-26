import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import 'package:vie/core/database/app_database.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/category_entity.dart';
import 'package:vie/features/finances/domain/entities/finances_backup_summary.dart';
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/domain/entities/quick_template_entity.dart';
import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';
import 'package:vie/features/finances/domain/entities/recurring_schedule.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/domain/repositories/finances_repository.dart';
import 'package:vie/features/finances/data/helpers/balance_adjustment_helper.dart';
import 'package:vie/features/finances/data/helpers/default_seed_helper.dart';
import 'package:vie/features/finances/data/helpers/finances_backup_codec.dart';
import 'package:vie/features/finances/data/helpers/transaction_balance_applier.dart';
import 'package:vie/features/finances/data/mappers/finances_mappers.dart';

class FinancesRepositoryImpl implements FinancesRepository {
  final AppDatabase _db;
  final TransactionBalanceApplier _applier;
  final BalanceAdjustmentHelper _adjustments;
  final DefaultSeedHelper _seeder;
  final Uuid _uuid;

  FinancesRepositoryImpl(this._db, {Uuid? uuid})
      : _applier = TransactionBalanceApplier(_db),
        _seeder = DefaultSeedHelper(_db),
        _uuid = uuid ?? const Uuid(),
        _adjustments = BalanceAdjustmentHelper(
          _db,
          TransactionBalanceApplier(_db),
          uuid ?? const Uuid(),
        );

  @override
  Future<void> ensureDefaults() => _seeder.ensureDefaults();

  @override
  Stream<List<AccountEntity>> watchAccounts({bool includeArchived = false}) {
    final query = _db.select(_db.financeAccounts)
      ..orderBy([
        (t) => OrderingTerm.asc(t.orderIndex),
        (t) => OrderingTerm.asc(t.createdAt),
      ]);
    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(false));
    }
    return query.watch().map((rows) => rows.map((r) => r.toEntity()).toList());
  }

  @override
  Stream<List<PocketEntity>> watchPockets({bool includeArchived = false}) {
    final query = _db.select(_db.financePockets)
      ..orderBy([
        (t) => OrderingTerm.desc(t.balanceCents),
        (t) => OrderingTerm.asc(t.orderIndex),
        (t) => OrderingTerm.asc(t.createdAt),
      ]);
    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(false));
    }
    return query.watch().map((rows) => rows.map((r) => r.toEntity()).toList());
  }

  @override
  Stream<List<CategoryEntity>> watchCategories() {
    final query = _db.select(_db.financeCategories)
      ..orderBy([
        (t) => OrderingTerm.asc(t.type),
        (t) => OrderingTerm.asc(t.orderIndex),
      ]);
    return query.watch().map((rows) => rows.map((r) => r.toEntity()).toList());
  }

  @override
  Stream<List<TransactionEntity>> watchTransactions() {
    final query = _db.select(_db.financeTransactions)
      ..orderBy([
        (t) => OrderingTerm.desc(t.occurredAt),
        (t) => OrderingTerm.desc(t.createdAt),
      ]);
    return query.watch().map((rows) => rows.map((r) => r.toEntity()).toList());
  }

  @override
  Stream<List<QuickTemplateEntity>> watchQuickTemplates() {
    final query = _db.select(_db.financeQuickTemplates)
      ..orderBy([
        (t) => OrderingTerm.asc(t.orderIndex),
        (t) => OrderingTerm.asc(t.createdAt),
      ]);
    return query.watch().map((rows) => rows.map((r) => r.toEntity()).toList());
  }

  @override
  Stream<List<RecurringRuleEntity>> watchRecurringRules() {
    final query = _db.select(_db.financeRecurringRules)
      ..orderBy([
        (t) => OrderingTerm.desc(t.isActive),
        (t) => OrderingTerm.asc(t.nextDueDate),
      ]);
    return query.watch().map((rows) => rows.map((r) => r.toEntity()).toList());
  }

  @override
  Future<void> saveAccount(AccountEntity account) async {
    await _db
        .into(_db.financeAccounts)
        .insertOnConflictUpdate(account.toCompanion());
  }

  @override
  Future<void> archiveAccount(String accountId) async {
    await _db.transaction(() async {
      final now = DateTime.now();
      final childRows = await (_db.select(_db.financeAccounts)
            ..where((t) => t.parentAccountId.equals(accountId)))
          .get();
      final accountIdsToArchive = [
        accountId,
        ...childRows.map((c) => c.id),
      ];

      await (_db.update(_db.financeAccounts)
            ..where((t) => t.id.isIn(accountIdsToArchive)))
          .write(
        FinanceAccountsCompanion(
          isArchived: const Value(true),
          updatedAt: Value(now),
          syncStatus: const Value('pending'),
        ),
      );

      // Archive pockets belonging to the account or any of its archived cards.
      await (_db.update(_db.financePockets)
            ..where((t) => t.accountId.isIn(accountIdsToArchive)))
          .write(
        FinancePocketsCompanion(
          isArchived: const Value(true),
          updatedAt: Value(now),
          syncStatus: const Value('pending'),
        ),
      );
    });
  }

  @override
  Future<void> restoreAccount(String accountId) async {
    await _db.transaction(() async {
      final now = DateTime.now();
      final target = await (_db.select(_db.financeAccounts)
            ..where((t) => t.id.equals(accountId)))
          .getSingleOrNull();
      if (target == null) return;

      final idsToRestore = <String>{accountId};
      if (target.parentAccountId != null) {
        idsToRestore.add(target.parentAccountId!);
      }
      final children = await (_db.select(_db.financeAccounts)
            ..where((t) => t.parentAccountId.equals(accountId)))
          .get();
      idsToRestore.addAll(children.map((c) => c.id));

      await (_db.update(_db.financeAccounts)
            ..where((t) => t.id.isIn(idsToRestore)))
          .write(
        FinanceAccountsCompanion(
          isArchived: const Value(false),
          updatedAt: Value(now),
          syncStatus: const Value('pending'),
        ),
      );
      if (children.isNotEmpty) {
        await (_db.update(_db.financePockets)
              ..where((t) => t.accountId.isIn(idsToRestore)))
            .write(
          FinancePocketsCompanion(
            isArchived: const Value(false),
            updatedAt: Value(now),
            syncStatus: const Value('pending'),
          ),
        );
      }
    });
  }

  @override
  Future<void> savePocket(PocketEntity pocket) async {
    await _db
        .into(_db.financePockets)
        .insertOnConflictUpdate(pocket.toCompanion());
  }

  @override
  Future<void> archivePocket(String pocketId) async {
    await (_db.update(_db.financePockets)..where((t) => t.id.equals(pocketId)))
        .write(
      FinancePocketsCompanion(
        isArchived: const Value(true),
        updatedAt: Value(DateTime.now()),
        syncStatus: const Value('pending'),
      ),
    );
  }

  @override
  Future<void> restorePocket(String pocketId) async {
    await _db.transaction(() async {
      final now = DateTime.now();
      final pocket = await (_db.select(_db.financePockets)
            ..where((t) => t.id.equals(pocketId)))
          .getSingleOrNull();
      if (pocket == null) return;

      await (_db.update(_db.financePockets)..where((t) => t.id.equals(pocketId)))
          .write(
        FinancePocketsCompanion(
          isArchived: const Value(false),
          updatedAt: Value(now),
          syncStatus: const Value('pending'),
        ),
      );

      final owner = await (_db.select(_db.financeAccounts)
            ..where((t) => t.id.equals(pocket.accountId)))
          .getSingleOrNull();
      if (owner != null && owner.isArchived) {
        final accountIds = <String>{
          owner.id,
          ?owner.parentAccountId,
        };
        await (_db.update(_db.financeAccounts)
              ..where((t) => t.id.isIn(accountIds)))
            .write(
          FinanceAccountsCompanion(
            isArchived: const Value(false),
            updatedAt: Value(now),
            syncStatus: const Value('pending'),
          ),
        );
      }
    });
  }

  @override
  Future<void> saveCategory(CategoryEntity category) async {
    await _db
        .into(_db.financeCategories)
        .insertOnConflictUpdate(category.toCompanion());
  }

  @override
  Future<void> deleteCategory(String categoryId) async {
    await _db.transaction(() async {
      final category = await (_db.select(_db.financeCategories)
            ..where((t) => t.id.equals(categoryId)))
          .getSingleOrNull();
      if (category == null || category.isSystem) return;

      await (_db.update(_db.financeTransactions)
            ..where((t) => t.categoryId.equals(categoryId)))
          .write(const FinanceTransactionsCompanion(categoryId: Value(null)));
      await (_db.update(_db.financeQuickTemplates)
            ..where((t) => t.categoryId.equals(categoryId)))
          .write(
        const FinanceQuickTemplatesCompanion(categoryId: Value(null)),
      );
      await (_db.update(_db.financeRecurringRules)
            ..where((t) => t.categoryId.equals(categoryId)))
          .write(
        const FinanceRecurringRulesCompanion(categoryId: Value(null)),
      );
      await (_db.delete(_db.financeCategories)
            ..where((t) => t.id.equals(categoryId)))
          .go();
    });
  }

  @override
  Future<void> recordTransaction(TransactionEntity transaction) async {
    await _db.transaction(() async {
      await _db.into(_db.financeTransactions).insert(transaction.toCompanion());
      await _applier.apply(transaction, sign: 1);
    });
  }

  @override
  Future<void> updateTransaction(TransactionEntity transaction) async {
    await _db.transaction(() async {
      final previous = await (_db.select(_db.financeTransactions)
            ..where((t) => t.id.equals(transaction.id)))
          .getSingleOrNull();
      if (previous != null) {
        await _applier.apply(previous.toEntity(), sign: -1);
      }
      await _db
          .into(_db.financeTransactions)
          .insertOnConflictUpdate(transaction.toCompanion());
      await _applier.apply(transaction, sign: 1);
    });
  }

  @override
  Future<void> deleteTransaction(String transactionId) async {
    await _db.transaction(() async {
      final existing = await (_db.select(_db.financeTransactions)
            ..where((t) => t.id.equals(transactionId)))
          .getSingleOrNull();
      if (existing == null) return;
      await _applier.apply(existing.toEntity(), sign: -1);
      await (_db.delete(_db.financeTransactions)
            ..where((t) => t.id.equals(transactionId)))
          .go();
    });
  }

  @override
  Future<void> adjustAccountBalance({
    required String accountId,
    required int targetBalanceCents,
    String? notes,
  }) =>
      _adjustments.adjustAccount(
        accountId: accountId,
        targetBalanceCents: targetBalanceCents,
        notes: notes,
      );

  @override
  Future<void> adjustPocketBalance({
    required String pocketId,
    required int targetBalanceCents,
    String? notes,
  }) =>
      _adjustments.adjustPocket(
        pocketId: pocketId,
        targetBalanceCents: targetBalanceCents,
        notes: notes,
      );

  @override
  Future<void> saveQuickTemplate(QuickTemplateEntity template) async {
    await _db
        .into(_db.financeQuickTemplates)
        .insertOnConflictUpdate(template.toCompanion());
  }

  @override
  Future<void> deleteQuickTemplate(String templateId) async {
    await (_db.delete(_db.financeQuickTemplates)
          ..where((t) => t.id.equals(templateId)))
        .go();
  }

  @override
  Future<String> executeQuickTemplate(QuickTemplateEntity template) async {
    return _db.transaction(() async {
      await _ensureActiveEndpoint(
        accountId: template.sourceAccountId,
        pocketId: template.sourcePocketId,
      );
      await _ensureActiveEndpoint(
        accountId: template.destinationAccountId,
        pocketId: template.destinationPocketId,
      );

      final now = DateTime.now();
      final txId = _uuid.v4();
      final tx = TransactionEntity(
        id: txId,
        type: template.type,
        amountCents: template.amountCents,
        title: template.title,
        sourceAccountId: template.sourceAccountId,
        sourcePocketId: template.sourcePocketId,
        destinationAccountId: template.destinationAccountId,
        destinationPocketId: template.destinationPocketId,
        categoryId: template.categoryId,
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
      );
      await _db.into(_db.financeTransactions).insert(tx.toCompanion());
      await _applier.apply(tx, sign: 1);
      return txId;
    });
  }

  Future<void> _ensureActiveEndpoint({
    required String? accountId,
    required String? pocketId,
    String ownerLabel = 'este acceso rápido',
  }) async {
    if (pocketId != null) {
      final pocket = await (_db.select(_db.financePockets)
            ..where((t) => t.id.equals(pocketId)))
          .getSingleOrNull();
      if (pocket == null || pocket.isArchived) {
        throw ArchivedEndpointException(
          'El apartado de $ownerLabel fue archivado.',
        );
      }
      return;
    }
    if (accountId != null) {
      final account = await (_db.select(_db.financeAccounts)
            ..where((t) => t.id.equals(accountId)))
          .getSingleOrNull();
      if (account == null || account.isArchived) {
        throw ArchivedEndpointException(
          'La cuenta de $ownerLabel fue archivada.',
        );
      }
    }
  }

  @override
  Future<void> saveRecurringRule(RecurringRuleEntity rule) async {
    await _db
        .into(_db.financeRecurringRules)
        .insertOnConflictUpdate(rule.toCompanion());
  }

  @override
  Future<void> deleteRecurringRule(String ruleId) async {
    await (_db.delete(_db.financeRecurringRules)
          ..where((t) => t.id.equals(ruleId)))
        .go();
  }

  @override
  Future<void> executeRecurringRule(
    RecurringRuleEntity rule, {
    DateTime? occurredAt,
  }) async {
    await _db.transaction(() async {
      await _ensureActiveEndpoint(
        accountId: rule.sourceAccountId,
        pocketId: rule.sourcePocketId,
        ownerLabel: 'esta regla',
      );
      await _ensureActiveEndpoint(
        accountId: rule.destinationAccountId,
        pocketId: rule.destinationPocketId,
        ownerLabel: 'esta regla',
      );

      final now = DateTime.now();
      var execDate = occurredAt ?? now;
      // Preserve time-of-day when executing today's midnight schedule so it
      // surfaces at the top of today's history and Inicio -> Recientes.
      if (occurredAt != null &&
          occurredAt.hour == 0 &&
          occurredAt.minute == 0 &&
          occurredAt.year == now.year &&
          occurredAt.month == now.month &&
          occurredAt.day == now.day) {
        execDate = now;
      }
      final tx = TransactionEntity(
        id: _uuid.v4(),
        type: rule.type,
        amountCents: rule.amountCents,
        title: rule.title,
        sourceAccountId: rule.sourceAccountId,
        sourcePocketId: rule.sourcePocketId,
        destinationAccountId: rule.destinationAccountId,
        destinationPocketId: rule.destinationPocketId,
        categoryId: rule.categoryId,
        occurredAt: execDate,
        createdAt: now,
        updatedAt: now,
      );
      await _db.into(_db.financeTransactions).insert(tx.toCompanion());
      await _applier.apply(tx, sign: 1);

      final nextDue = RecurringSchedule.nextDueAfter(
        rule.nextDueDate,
        frequency: rule.frequency,
        anchorDay: rule.anchorDay,
      );
      final stillActive =
          rule.isActive && !RecurringSchedule.isPastEndDate(nextDue, rule.endDate);
      await (_db.update(_db.financeRecurringRules)
            ..where((t) => t.id.equals(rule.id)))
          .write(
        FinanceRecurringRulesCompanion(
          nextDueDate: Value(nextDue),
          isActive: Value(stillActive),
          lastExecutedAt: Value(execDate),
          updatedAt: Value(DateTime.now()),
          syncStatus: const Value('pending'),
        ),
      );
    });
  }

  @override
  Future<void> skipRecurringRule(RecurringRuleEntity rule) async {
    final nextDue = RecurringSchedule.nextDueAfter(
      rule.nextDueDate,
      frequency: rule.frequency,
      anchorDay: rule.anchorDay,
    );
    final stillActive =
        rule.isActive && !RecurringSchedule.isPastEndDate(nextDue, rule.endDate);
    await (_db.update(_db.financeRecurringRules)
          ..where((t) => t.id.equals(rule.id)))
        .write(
      FinanceRecurringRulesCompanion(
        nextDueDate: Value(nextDue),
        isActive: Value(stillActive),
        updatedAt: Value(DateTime.now()),
        syncStatus: const Value('pending'),
      ),
    );
  }

  @override
  Future<int> processDueAutoRecurring({DateTime? now}) async {
    final reference = now ?? DateTime.now();
    final rows = await (_db.select(_db.financeRecurringRules)
          ..where((t) => t.isActive.equals(true) & t.autoRegister.equals(true)))
        .get();
    var processed = 0;

    for (final row in rows) {
      var rule = row.toEntity();
      var guard = 0;
      while (rule.isDueOn(reference) && guard < 24) {
        try {
          await executeRecurringRule(rule, occurredAt: rule.nextDueDate);
        } on ArchivedEndpointException {
          break;
        }
        processed++;
        guard++;
        final refreshed = await (_db.select(_db.financeRecurringRules)
              ..where((t) => t.id.equals(rule.id)))
            .getSingleOrNull();
        if (refreshed == null) break;
        rule = refreshed.toEntity();
      }
    }
    return processed;
  }

  @override
  Future<String> exportBackupJson() => FinancesBackupCodec.exportFrom(_db);

  @override
  FinancesBackupSummary parseBackupSummary(String jsonContent) =>
      FinancesBackupCodec.decode(jsonContent).summary;

  @override
  Future<FinancesBackupSummary> importBackupJson(String jsonContent) async {
    final decoded = FinancesBackupCodec.decode(jsonContent);
    await FinancesBackupCodec.restoreInto(_db, decoded);
    return decoded.summary;
  }
}
