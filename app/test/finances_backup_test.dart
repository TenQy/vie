import 'package:vie/core/database/app_database.dart';
import 'package:vie/features/finances/data/repositories/finances_repository_impl.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/category_entity.dart';
import 'package:vie/features/finances/domain/entities/finances_backup_summary.dart';
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/domain/entities/quick_template_entity.dart';
import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late FinancesRepositoryImpl repo;
  final now = DateTime(2026, 12, 25, 19, 0);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = FinancesRepositoryImpl(db);
  });

  tearDown(() => db.close());

  test('round-trips full Finances data including archived and recurring rules',
      () async {
    await repo.saveCategory(
      CategoryEntity(
        id: 'cat_custom',
        name: 'Mascotas',
        type: CategoryType.expense,
        iconKey: 'paw_print',
        colorHex: 'EBB082',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repo.saveAccount(
      AccountEntity(
        id: 'bank_nu',
        name: 'Nu',
        type: AccountType.institution,
        balanceCents: 0,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repo.saveAccount(
      AccountEntity(
        id: 'nu_c',
        name: 'Crédito',
        type: AccountType.credit,
        parentAccountId: 'bank_nu',
        balanceCents: 12000,
        creditLimitCents: 500000,
        statementDay: 12,
        paymentDueDay: 22,
        isArchived: true,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repo.saveAccount(
      AccountEntity(
        id: 'nu_d',
        name: 'Débito',
        type: AccountType.debit,
        parentAccountId: 'bank_nu',
        balanceCents: 80000,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repo.savePocket(
      PocketEntity(
        id: 'p_1',
        accountId: 'nu_d',
        name: 'Respaldo',
        balanceCents: 12000,
        goalCents: 50000,
        isCreditBacking: true,
        iconKey: 'shield',
        colorHex: 'B3A4E8',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repo.recordTransaction(
      TransactionEntity(
        id: 'tx_1',
        type: TransactionType.expense,
        amountCents: 5000,
        title: 'Croquetas',
        notes: 'Bolsa 2kg',
        sourceAccountId: 'nu_d',
        categoryId: 'cat_custom',
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repo.saveQuickTemplate(
      QuickTemplateEntity(
        id: 'tpl_1',
        title: 'Camión',
        type: TransactionType.expense,
        amountCents: 1700,
        sourceAccountId: 'nu_d',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repo.saveRecurringRule(
      RecurringRuleEntity(
        id: 'rule_1',
        title: 'Sueldo',
        type: TransactionType.income,
        amountCents: 209100,
        frequency: RecurringFrequency.weekly,
        anchorDay: DateTime.friday,
        destinationAccountId: 'nu_d',
        nextDueDate: DateTime(2027, 1, 1),
        endDate: DateTime(2027, 12, 31),
        autoRegister: true,
        isActive: false,
        createdAt: now,
        updatedAt: now,
      ),
    );

    final json = await repo.exportBackupJson();

    // Restore into a completely fresh database.
    final freshDb = AppDatabase(NativeDatabase.memory());
    addTearDown(freshDb.close);
    final freshRepo = FinancesRepositoryImpl(freshDb);

    final preview = freshRepo.parseBackupSummary(json);
    expect(preview.accountsCount, 3);
    expect(preview.pocketsCount, 1);
    expect(preview.categoriesCount, 1);
    expect(preview.transactionsCount, 1);
    expect(preview.templatesCount, 1);
    expect(preview.recurringRulesCount, 1);

    await freshRepo.importBackupJson(json);

    final accounts = await freshRepo.watchAccounts(includeArchived: true).first;
    final credit = accounts.firstWhere((a) => a.id == 'nu_c');
    expect(credit.parentAccountId, 'bank_nu');
    expect(credit.statementDay, 12);
    expect(credit.paymentDueDay, 22);
    expect(credit.isArchived, isTrue);

    final pocket = (await freshRepo.watchPockets(includeArchived: true).first).single;
    expect(pocket.iconKey, 'shield');
    expect(pocket.isCreditBacking, isTrue);
    expect(pocket.goalCents, 50000);

    final tx = (await freshRepo.watchTransactions().first).single;
    expect(tx.notes, 'Bolsa 2kg');
    expect(tx.categoryId, 'cat_custom');

    final rule = (await freshRepo.watchRecurringRules().first).single;
    expect(rule.anchorDay, DateTime.friday);
    expect(rule.endDate, DateTime(2027, 12, 31));
    expect(rule.autoRegister, isTrue);
    expect(rule.isActive, isFalse);
  });

  test('rejects invalid JSON or foreign backups without modifying data',
      () async {
    await repo.saveAccount(
      AccountEntity(
        id: 'keep_me',
        name: 'Efectivo',
        type: AccountType.cash,
        balanceCents: 10000,
        createdAt: now,
        updatedAt: now,
      ),
    );

    await expectLater(
      repo.importBackupJson('not json at all'),
      throwsA(isA<InvalidBackupException>()),
    );
    await expectLater(
      repo.importBackupJson('{"app":"other","module":"finances","backupVersion":1}'),
      throwsA(isA<InvalidBackupException>()),
    );
    await expectLater(
      repo.importBackupJson('{"app":"vie","module":"finances","backupVersion":99}'),
      throwsA(isA<InvalidBackupException>()),
    );

    final accounts = await repo.watchAccounts().first;
    expect(accounts.single.id, 'keep_me');
  });

  test('rejects backup containing dangling foreign key references', () async {
    const dangling = '''
    {
      "app": "vie",
      "module": "finances",
      "backupVersion": 1,
      "categories": [],
      "accounts": [],
      "pockets": [],
      "transactions": [
        {
          "id": "tx_orphan",
          "type": "expense",
          "amountCents": 1000,
          "title": "Sin cuenta",
          "sourceAccountId": "missing_acc",
          "occurredAt": "2026-12-25T10:00:00.000",
          "createdAt": "2026-12-25T10:00:00.000",
          "updatedAt": "2026-12-25T10:00:00.000"
        }
      ],
      "quickTemplates": [],
      "recurringRules": []
    }
    ''';

    await expectLater(
      repo.importBackupJson(dangling),
      throwsA(isA<InvalidBackupException>()),
    );
  });
}
