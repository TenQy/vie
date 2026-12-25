import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/database/app_database.dart';
import '../../domain/entities/account_entity.dart';
import '../../domain/entities/category_entity.dart';
import '../../domain/entities/pocket_entity.dart';
import '../../domain/entities/quick_template_entity.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/repositories/finances_repository.dart';
import '../helpers/balance_adjustment_helper.dart';
import '../helpers/default_seed_helper.dart';
import '../helpers/transaction_balance_applier.dart';
import '../mappers/finances_mappers.dart';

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
  Future<void> saveCategory(CategoryEntity category) async {
    await _db
        .into(_db.financeCategories)
        .insertOnConflictUpdate(category.toCompanion());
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
  Future<void> executeQuickTemplate(QuickTemplateEntity template) async {
    await _db.transaction(() async {
      await _ensureActiveEndpoint(
        accountId: template.sourceAccountId,
        pocketId: template.sourcePocketId,
      );
      await _ensureActiveEndpoint(
        accountId: template.destinationAccountId,
        pocketId: template.destinationPocketId,
      );

      final now = DateTime.now();
      final tx = TransactionEntity(
        id: _uuid.v4(),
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
    });
  }

  Future<void> _ensureActiveEndpoint({
    required String? accountId,
    required String? pocketId,
  }) async {
    if (pocketId != null) {
      final pocket = await (_db.select(_db.financePockets)
            ..where((t) => t.id.equals(pocketId)))
          .getSingleOrNull();
      if (pocket == null || pocket.isArchived) {
        throw const ArchivedEndpointException(
          'El apartado de este acceso rápido fue archivado.',
        );
      }
      return;
    }
    if (accountId != null) {
      final account = await (_db.select(_db.financeAccounts)
            ..where((t) => t.id.equals(accountId)))
          .getSingleOrNull();
      if (account == null || account.isArchived) {
        throw const ArchivedEndpointException(
          'La cuenta de este acceso rápido fue archivada.',
        );
      }
    }
  }
}
