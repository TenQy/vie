import 'dart:convert';
import 'package:vie/core/database/app_database.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/category_entity.dart';
import 'package:vie/features/finances/domain/entities/finances_backup_summary.dart';
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/domain/entities/quick_template_entity.dart';
import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/data/mappers/finances_mappers.dart';

/// Parsed and validated Finances backup ready to restore atomically.
class DecodedFinancesBackup {
  final FinancesBackupSummary summary;
  final List<CategoryEntity> categories;
  final List<AccountEntity> accounts;
  final List<PocketEntity> pockets;
  final List<TransactionEntity> transactions;
  final List<QuickTemplateEntity> templates;
  final List<RecurringRuleEntity> recurringRules;

  const DecodedFinancesBackup({
    required this.summary,
    required this.categories,
    required this.accounts,
    required this.pockets,
    required this.transactions,
    required this.templates,
    required this.recurringRules,
  });
}

/// Versioned, human-readable JSON serializer and atomic restorer for Finances.
abstract final class FinancesBackupCodec {
  static const int currentBackupVersion = 1;
  static const String _appTag = 'vie';
  static const String _moduleTag = 'finances';

  static Future<String> exportFrom(AppDatabase db) async {
    final categories = await db.select(db.financeCategories).get();
    final accounts = await db.select(db.financeAccounts).get();
    final pockets = await db.select(db.financePockets).get();
    final transactions = await db.select(db.financeTransactions).get();
    final templates = await db.select(db.financeQuickTemplates).get();
    final recurringRules = await db.select(db.financeRecurringRules).get();

    final payload = <String, dynamic>{
      'app': _appTag,
      'module': _moduleTag,
      'backupVersion': currentBackupVersion,
      'schemaVersion': db.schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'categories': categories.map((r) => _categoryToJson(r.toEntity())).toList(),
      'accounts': accounts.map((r) => _accountToJson(r.toEntity())).toList(),
      'pockets': pockets.map((r) => _pocketToJson(r.toEntity())).toList(),
      'transactions':
          transactions.map((r) => _transactionToJson(r.toEntity())).toList(),
      'quickTemplates':
          templates.map((r) => _templateToJson(r.toEntity())).toList(),
      'recurringRules':
          recurringRules.map((r) => _recurringToJson(r.toEntity())).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  static DecodedFinancesBackup decode(String rawJson) {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on FormatException {
      throw const InvalidBackupException(
        'El archivo no es un JSON válido.',
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw const InvalidBackupException('Estructura de respaldo inválida.');
    }
    if (decoded['app'] != _appTag || decoded['module'] != _moduleTag) {
      throw const InvalidBackupException(
        'Este archivo no es un respaldo de Finanzas de Vie.',
      );
    }
    final version = decoded['backupVersion'];
    if (version is! int || version < 1 || version > currentBackupVersion) {
      throw const InvalidBackupException(
        'Versión de respaldo no compatible.',
      );
    }

    try {
      final exportedAt = _readDate(decoded['exportedAt']) ?? DateTime.now();
      final categories =
          _readList(decoded['categories']).map(_categoryFromJson).toList();
      final accounts =
          _readList(decoded['accounts']).map(_accountFromJson).toList();
      final pockets =
          _readList(decoded['pockets']).map(_pocketFromJson).toList();
      final transactions =
          _readList(decoded['transactions']).map(_transactionFromJson).toList();
      final templates =
          _readList(decoded['quickTemplates']).map(_templateFromJson).toList();
      final recurringRules = _readList(decoded['recurringRules'])
          .map(_recurringFromJson)
          .toList();

      _validateReferences(
        categories: categories,
        accounts: accounts,
        pockets: pockets,
        transactions: transactions,
        templates: templates,
        recurringRules: recurringRules,
      );

      return DecodedFinancesBackup(
        summary: FinancesBackupSummary(
          backupVersion: version,
          exportedAt: exportedAt,
          accountsCount: accounts.length,
          pocketsCount: pockets.length,
          categoriesCount: categories.length,
          transactionsCount: transactions.length,
          templatesCount: templates.length,
          recurringRulesCount: recurringRules.length,
        ),
        categories: categories,
        accounts: accounts,
        pockets: pockets,
        transactions: transactions,
        templates: templates,
        recurringRules: recurringRules,
      );
    } on InvalidBackupException {
      rethrow;
    } catch (_) {
      throw const InvalidBackupException(
        'El respaldo contiene datos incompletos o dañados.',
      );
    }
  }

  static Future<void> restoreInto(
    AppDatabase db,
    DecodedFinancesBackup backup,
  ) async {
    await db.transaction(() async {
      // Delete in reverse foreign-key dependency order.
      await db.delete(db.financeTransactions).go();
      await db.delete(db.financeQuickTemplates).go();
      await db.delete(db.financeRecurringRules).go();
      await db.delete(db.financePockets).go();
      await db.delete(db.financeAccounts).go();
      await db.delete(db.financeCategories).go();

      // Insert in safe foreign-key order (parent accounts before children).
      for (final c in backup.categories) {
        await db.into(db.financeCategories).insert(c.toCompanion());
      }
      final parentAccounts =
          backup.accounts.where((a) => a.parentAccountId == null);
      final childAccounts =
          backup.accounts.where((a) => a.parentAccountId != null);
      for (final a in [...parentAccounts, ...childAccounts]) {
        await db.into(db.financeAccounts).insert(a.toCompanion());
      }
      for (final p in backup.pockets) {
        await db.into(db.financePockets).insert(p.toCompanion());
      }
      for (final t in backup.transactions) {
        await db.into(db.financeTransactions).insert(t.toCompanion());
      }
      for (final tpl in backup.templates) {
        await db.into(db.financeQuickTemplates).insert(tpl.toCompanion());
      }
      for (final r in backup.recurringRules) {
        await db.into(db.financeRecurringRules).insert(r.toCompanion());
      }
    });
  }

  static void _validateReferences({
    required List<CategoryEntity> categories,
    required List<AccountEntity> accounts,
    required List<PocketEntity> pockets,
    required List<TransactionEntity> transactions,
    required List<QuickTemplateEntity> templates,
    required List<RecurringRuleEntity> recurringRules,
  }) {
    final categoryIds = categories.map((c) => c.id).toSet();
    final accountIds = accounts.map((a) => a.id).toSet();
    final pocketIds = pockets.map((p) => p.id).toSet();

    void ensure(String? id, Set<String> valid, String kind) {
      if (id != null && !valid.contains(id)) {
        throw InvalidBackupException(
          'El respaldo tiene una referencia inválida ($kind).',
        );
      }
    }

    for (final a in accounts) {
      ensure(a.parentAccountId, accountIds, 'cuenta padre');
    }
    for (final p in pockets) {
      ensure(p.accountId, accountIds, 'cuenta de apartado');
    }
    for (final t in transactions) {
      ensure(t.sourceAccountId, accountIds, 'origen');
      ensure(t.destinationAccountId, accountIds, 'destino');
      ensure(t.sourcePocketId, pocketIds, 'apartado origen');
      ensure(t.destinationPocketId, pocketIds, 'apartado destino');
      ensure(t.categoryId, categoryIds, 'categoría');
    }
    for (final tpl in templates) {
      ensure(tpl.sourceAccountId, accountIds, 'acceso rápido');
      ensure(tpl.destinationAccountId, accountIds, 'acceso rápido');
      ensure(tpl.sourcePocketId, pocketIds, 'acceso rápido');
      ensure(tpl.destinationPocketId, pocketIds, 'acceso rápido');
      ensure(tpl.categoryId, categoryIds, 'categoría');
    }
    for (final r in recurringRules) {
      ensure(r.sourceAccountId, accountIds, 'regla recurrente');
      ensure(r.destinationAccountId, accountIds, 'regla recurrente');
      ensure(r.sourcePocketId, pocketIds, 'regla recurrente');
      ensure(r.destinationPocketId, pocketIds, 'regla recurrente');
      ensure(r.categoryId, categoryIds, 'categoría');
    }
  }

  static List<Map<String, dynamic>> _readList(Object? raw) {
    if (raw == null) return const [];
    if (raw is! List) {
      throw const InvalidBackupException('Lista inválida en el respaldo.');
    }
    return raw.map((e) {
      if (e is! Map<String, dynamic>) {
        throw const InvalidBackupException('Registro inválido en el respaldo.');
      }
      return e;
    }).toList();
  }

  static DateTime? _readDate(Object? raw) =>
      raw is String ? DateTime.tryParse(raw) : null;

  static DateTime _reqDate(Map<String, dynamic> m, String key) {
    final value = _readDate(m[key]);
    if (value == null) throw InvalidBackupException('Falta fecha "$key".');
    return value;
  }

  static Map<String, dynamic> _categoryToJson(CategoryEntity c) => {
        'id': c.id,
        'name': c.name,
        'type': c.type.value,
        'iconKey': c.iconKey,
        'colorHex': c.colorHex,
        'isSystem': c.isSystem,
        'orderIndex': c.orderIndex,
        'createdAt': c.createdAt.toIso8601String(),
        'updatedAt': c.updatedAt.toIso8601String(),
        'syncStatus': c.syncStatus,
      };

  static CategoryEntity _categoryFromJson(Map<String, dynamic> m) =>
      CategoryEntity(
        id: m['id'] as String,
        name: m['name'] as String,
        type: CategoryType.fromValue(m['type'] as String),
        iconKey: (m['iconKey'] as String?) ?? 'tag',
        colorHex: (m['colorHex'] as String?) ?? '38BDF8',
        isSystem: (m['isSystem'] as bool?) ?? false,
        orderIndex: (m['orderIndex'] as int?) ?? 0,
        createdAt: _reqDate(m, 'createdAt'),
        updatedAt: _reqDate(m, 'updatedAt'),
        syncStatus: (m['syncStatus'] as String?) ?? 'pending',
      );

  static Map<String, dynamic> _accountToJson(AccountEntity a) => {
        'id': a.id,
        'name': a.name,
        'type': a.type.value,
        'balanceCents': a.balanceCents,
        'parentAccountId': a.parentAccountId,
        'creditLimitCents': a.creditLimitCents,
        'statementDay': a.statementDay,
        'paymentDueDay': a.paymentDueDay,
        'colorHex': a.colorHex,
        'iconKey': a.iconKey,
        'isArchived': a.isArchived,
        'orderIndex': a.orderIndex,
        'createdAt': a.createdAt.toIso8601String(),
        'updatedAt': a.updatedAt.toIso8601String(),
        'syncStatus': a.syncStatus,
      };

  static AccountEntity _accountFromJson(Map<String, dynamic> m) =>
      AccountEntity(
        id: m['id'] as String,
        name: m['name'] as String,
        type: AccountType.fromValue(m['type'] as String),
        balanceCents: (m['balanceCents'] as int?) ?? 0,
        parentAccountId: m['parentAccountId'] as String?,
        creditLimitCents: m['creditLimitCents'] as int?,
        statementDay: m['statementDay'] as int?,
        paymentDueDay: m['paymentDueDay'] as int?,
        colorHex: (m['colorHex'] as String?) ?? '38BDF8',
        iconKey: (m['iconKey'] as String?) ?? 'wallet',
        isArchived: (m['isArchived'] as bool?) ?? false,
        orderIndex: (m['orderIndex'] as int?) ?? 0,
        createdAt: _reqDate(m, 'createdAt'),
        updatedAt: _reqDate(m, 'updatedAt'),
        syncStatus: (m['syncStatus'] as String?) ?? 'pending',
      );

  static Map<String, dynamic> _pocketToJson(PocketEntity p) => {
        'id': p.id,
        'accountId': p.accountId,
        'name': p.name,
        'balanceCents': p.balanceCents,
        'goalCents': p.goalCents,
        'isCreditBacking': p.isCreditBacking,
        'colorHex': p.colorHex,
        'iconKey': p.iconKey,
        'isArchived': p.isArchived,
        'orderIndex': p.orderIndex,
        'createdAt': p.createdAt.toIso8601String(),
        'updatedAt': p.updatedAt.toIso8601String(),
        'syncStatus': p.syncStatus,
      };

  static PocketEntity _pocketFromJson(Map<String, dynamic> m) => PocketEntity(
        id: m['id'] as String,
        accountId: m['accountId'] as String,
        name: m['name'] as String,
        balanceCents: (m['balanceCents'] as int?) ?? 0,
        goalCents: m['goalCents'] as int?,
        isCreditBacking: (m['isCreditBacking'] as bool?) ?? false,
        colorHex: (m['colorHex'] as String?) ?? '8ED4B8',
        iconKey: (m['iconKey'] as String?) ?? 'piggy_bank',
        isArchived: (m['isArchived'] as bool?) ?? false,
        orderIndex: (m['orderIndex'] as int?) ?? 0,
        createdAt: _reqDate(m, 'createdAt'),
        updatedAt: _reqDate(m, 'updatedAt'),
        syncStatus: (m['syncStatus'] as String?) ?? 'pending',
      );

  static Map<String, dynamic> _transactionToJson(TransactionEntity t) => {
        'id': t.id,
        'type': t.type.value,
        'amountCents': t.amountCents,
        'title': t.title,
        'notes': t.notes,
        'sourceAccountId': t.sourceAccountId,
        'sourcePocketId': t.sourcePocketId,
        'destinationAccountId': t.destinationAccountId,
        'destinationPocketId': t.destinationPocketId,
        'categoryId': t.categoryId,
        'occurredAt': t.occurredAt.toIso8601String(),
        'createdAt': t.createdAt.toIso8601String(),
        'updatedAt': t.updatedAt.toIso8601String(),
        'syncStatus': t.syncStatus,
      };

  static TransactionEntity _transactionFromJson(Map<String, dynamic> m) =>
      TransactionEntity(
        id: m['id'] as String,
        type: TransactionType.fromValue(m['type'] as String),
        amountCents: m['amountCents'] as int,
        title: m['title'] as String,
        notes: m['notes'] as String?,
        sourceAccountId: m['sourceAccountId'] as String?,
        sourcePocketId: m['sourcePocketId'] as String?,
        destinationAccountId: m['destinationAccountId'] as String?,
        destinationPocketId: m['destinationPocketId'] as String?,
        categoryId: m['categoryId'] as String?,
        occurredAt: _reqDate(m, 'occurredAt'),
        createdAt: _reqDate(m, 'createdAt'),
        updatedAt: _reqDate(m, 'updatedAt'),
        syncStatus: (m['syncStatus'] as String?) ?? 'pending',
      );

  static Map<String, dynamic> _templateToJson(QuickTemplateEntity t) => {
        'id': t.id,
        'title': t.title,
        'type': t.type.value,
        'amountCents': t.amountCents,
        'sourceAccountId': t.sourceAccountId,
        'sourcePocketId': t.sourcePocketId,
        'destinationAccountId': t.destinationAccountId,
        'destinationPocketId': t.destinationPocketId,
        'categoryId': t.categoryId,
        'iconKey': t.iconKey,
        'orderIndex': t.orderIndex,
        'createdAt': t.createdAt.toIso8601String(),
        'updatedAt': t.updatedAt.toIso8601String(),
        'syncStatus': t.syncStatus,
      };

  static QuickTemplateEntity _templateFromJson(Map<String, dynamic> m) =>
      QuickTemplateEntity(
        id: m['id'] as String,
        title: m['title'] as String,
        type: TransactionType.fromValue(m['type'] as String),
        amountCents: m['amountCents'] as int,
        sourceAccountId: m['sourceAccountId'] as String?,
        sourcePocketId: m['sourcePocketId'] as String?,
        destinationAccountId: m['destinationAccountId'] as String?,
        destinationPocketId: m['destinationPocketId'] as String?,
        categoryId: m['categoryId'] as String?,
        iconKey: (m['iconKey'] as String?) ?? 'zap',
        orderIndex: (m['orderIndex'] as int?) ?? 0,
        createdAt: _reqDate(m, 'createdAt'),
        updatedAt: _reqDate(m, 'updatedAt'),
        syncStatus: (m['syncStatus'] as String?) ?? 'pending',
      );

  static Map<String, dynamic> _recurringToJson(RecurringRuleEntity r) => {
        'id': r.id,
        'title': r.title,
        'type': r.type.value,
        'amountCents': r.amountCents,
        'frequency': r.frequency.value,
        'anchorDay': r.anchorDay,
        'sourceAccountId': r.sourceAccountId,
        'sourcePocketId': r.sourcePocketId,
        'destinationAccountId': r.destinationAccountId,
        'destinationPocketId': r.destinationPocketId,
        'categoryId': r.categoryId,
        'nextDueDate': r.nextDueDate.toIso8601String(),
        'endDate': r.endDate?.toIso8601String(),
        'autoRegister': r.autoRegister,
        'isActive': r.isActive,
        'lastExecutedAt': r.lastExecutedAt?.toIso8601String(),
        'createdAt': r.createdAt.toIso8601String(),
        'updatedAt': r.updatedAt.toIso8601String(),
        'syncStatus': r.syncStatus,
      };

  static RecurringRuleEntity _recurringFromJson(Map<String, dynamic> m) =>
      RecurringRuleEntity(
        id: m['id'] as String,
        title: m['title'] as String,
        type: TransactionType.fromValue(m['type'] as String),
        amountCents: m['amountCents'] as int,
        frequency: RecurringFrequency.fromValue(m['frequency'] as String),
        anchorDay: m['anchorDay'] as int?,
        sourceAccountId: m['sourceAccountId'] as String?,
        sourcePocketId: m['sourcePocketId'] as String?,
        destinationAccountId: m['destinationAccountId'] as String?,
        destinationPocketId: m['destinationPocketId'] as String?,
        categoryId: m['categoryId'] as String?,
        nextDueDate: _reqDate(m, 'nextDueDate'),
        endDate: _readDate(m['endDate']),
        autoRegister: (m['autoRegister'] as bool?) ?? false,
        isActive: (m['isActive'] as bool?) ?? true,
        lastExecutedAt: _readDate(m['lastExecutedAt']),
        createdAt: _reqDate(m, 'createdAt'),
        updatedAt: _reqDate(m, 'updatedAt'),
        syncStatus: (m['syncStatus'] as String?) ?? 'pending',
      );
}
