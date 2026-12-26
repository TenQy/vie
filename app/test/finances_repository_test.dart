import 'package:vie/core/database/app_database.dart';
import 'package:vie/features/finances/data/repositories/finances_repository_impl.dart';
import 'package:vie/features/finances/domain/constants/finance_ids.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/category_entity.dart';
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/domain/entities/quick_template_entity.dart';
import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/domain/repositories/finances_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late FinancesRepositoryImpl repo;
  final now = DateTime(2026, 12, 24);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = FinancesRepositoryImpl(db);
    await repo.ensureDefaults();

    await repo.saveAccount(
      AccountEntity(
        id: 'mp',
        name: 'Mercado Pago',
        type: AccountType.debit,
        balanceCents: 100000,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repo.saveAccount(
      AccountEntity(
        id: 'urbani',
        name: 'Urbani',
        type: AccountType.prepaid,
        balanceCents: 20000,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repo.saveAccount(
      AccountEntity(
        id: 'nu_c',
        name: 'Nu C',
        type: AccountType.credit,
        balanceCents: 10000,
        creditLimitCents: 500000,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repo.savePocket(
      PocketEntity(
        id: 'p_credit',
        accountId: 'mp',
        name: 'Crédito',
        balanceCents: 50000,
        isCreditBacking: true,
        createdAt: now,
        updatedAt: now,
      ),
    );
  });

  tearDown(() => db.close());

  Future<Map<String, AccountEntity>> getAccounts() async {
    final list = await repo.watchAccounts().first;
    return {for (final a in list) a.id: a};
  }

  Future<Map<String, PocketEntity>> getPockets() async {
    final list = await repo.watchPockets().first;
    return {for (final p in list) p.id: p};
  }

  test('recharging Urbani from credit card increases debt and Urbani balance', () async {
    await repo.recordTransaction(
      TransactionEntity(
        id: 'tx_recharge',
        type: TransactionType.transfer,
        amountCents: 30000,
        title: 'Recarga Urbani',
        sourceAccountId: 'nu_c',
        destinationAccountId: 'urbani',
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
      ),
    );

    final accounts = await getAccounts();
    expect(accounts['nu_c']!.balanceCents, 40000);
    expect(accounts['urbani']!.balanceCents, 50000);
    expect(accounts['nu_c']!.availableCreditCents, 460000);
  });

  test('credit payment from pocket decreases pocket and card debt', () async {
    await repo.recordTransaction(
      TransactionEntity(
        id: 'tx_pay',
        type: TransactionType.creditPayment,
        amountCents: 10000,
        title: 'Pago Nu C',
        sourceAccountId: 'mp',
        sourcePocketId: 'p_credit',
        destinationAccountId: 'nu_c',
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
      ),
    );

    final accounts = await getAccounts();
    final pockets = await getPockets();
    expect(pockets['p_credit']!.balanceCents, 40000);
    expect(accounts['mp']!.balanceCents, 100000);
    expect(accounts['nu_c']!.balanceCents, 0);
  });

  test('updating and deleting transactions reverses previous balance effects', () async {
    await repo.recordTransaction(
      TransactionEntity(
        id: 'tx_water',
        type: TransactionType.expense,
        amountCents: 2000,
        title: 'Agua',
        sourceAccountId: 'mp',
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
      ),
    );
    expect((await getAccounts())['mp']!.balanceCents, 98000);

    await repo.updateTransaction(
      TransactionEntity(
        id: 'tx_water',
        type: TransactionType.expense,
        amountCents: 5000,
        title: 'Agua y cacahuates',
        sourceAccountId: 'mp',
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
      ),
    );
    expect((await getAccounts())['mp']!.balanceCents, 95000);

    await repo.deleteTransaction('tx_water');
    expect((await getAccounts())['mp']!.balanceCents, 100000);
  });

  test('balance adjustment creates adjustment record and reaches exact target', () async {
    await repo.adjustAccountBalance(
      accountId: 'mp',
      targetBalanceCents: 99550,
    );
    expect((await getAccounts())['mp']!.balanceCents, 99550);

    await repo.adjustAccountBalance(
      accountId: 'nu_c',
      targetBalanceCents: 25000,
    );
    expect((await getAccounts())['nu_c']!.balanceCents, 25000);

    final txs = await repo.watchTransactions().first;
    expect(txs.length, 2);
    expect(txs.every((t) => t.type == TransactionType.adjustment), isTrue);
  });

  test('executing quick template records expense and updates balance', () async {
    final template = QuickTemplateEntity(
      id: 'tpl_bus',
      title: 'Camión',
      type: TransactionType.expense,
      amountCents: 1700,
      sourceAccountId: 'urbani',
      createdAt: now,
      updatedAt: now,
    );
    await repo.saveQuickTemplate(template);
    await repo.executeQuickTemplate(template);

    expect((await getAccounts())['urbani']!.balanceCents, 18300);
  });

  test('ensureDefaults seeds a single Cash account idempotently', () async {
    await repo.ensureDefaults();
    await repo.ensureDefaults();
    final cashAccounts = (await repo.watchAccounts().first)
        .where((a) => a.type == AccountType.cash)
        .toList();
    expect(cashAccounts.length, 1);
    expect(cashAccounts.first.id, 'acc_cash_default');
  });

  test('persists parentAccountId for credit cards linked to a bank', () async {
    await repo.saveAccount(
      AccountEntity(
        id: 'mp_c',
        name: 'Mercado Pago C',
        type: AccountType.credit,
        parentAccountId: 'mp',
        balanceCents: 0,
        creditLimitCents: 800000,
        createdAt: now,
        updatedAt: now,
      ),
    );
    final card = (await getAccounts())['mp_c']!;
    expect(card.parentAccountId, 'mp');
  });

  test('archiving an institution cascades to child cards and their pockets', () async {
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
        id: 'bank_nu_debit',
        name: 'Débito',
        type: AccountType.debit,
        parentAccountId: 'bank_nu',
        balanceCents: 50000,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repo.saveAccount(
      AccountEntity(
        id: 'bank_nu_credit',
        name: 'Crédito',
        type: AccountType.credit,
        parentAccountId: 'bank_nu',
        balanceCents: 15000,
        creditLimitCents: 400000,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repo.savePocket(
      PocketEntity(
        id: 'p_nu_save',
        accountId: 'bank_nu_debit',
        name: 'Ahorro',
        balanceCents: 20000,
        createdAt: now,
        updatedAt: now,
      ),
    );

    await repo.archiveAccount('bank_nu');

    final activeAccounts = await getAccounts();
    final activePockets = await getPockets();
    expect(activeAccounts.containsKey('bank_nu'), isFalse);
    expect(activeAccounts.containsKey('bank_nu_debit'), isFalse);
    expect(activeAccounts.containsKey('bank_nu_credit'), isFalse);
    expect(activePockets.containsKey('p_nu_save'), isFalse);
    // Unrelated accounts and pockets stay untouched.
    expect(activeAccounts.containsKey('mp'), isTrue);
    expect(activePockets.containsKey('p_credit'), isTrue);
  });

  test('archiving a standalone debit card cascades to its pockets', () async {
    await repo.archiveAccount('mp');
    expect((await getAccounts()).containsKey('mp'), isFalse);
    expect((await getPockets()).containsKey('p_credit'), isFalse);
  });

  test('executeQuickTemplate throws when source account or pocket is archived',
      () async {
    final tpl = QuickTemplateEntity(
      id: 'tpl_archived',
      title: 'Camión',
      type: TransactionType.expense,
      amountCents: 1700,
      sourceAccountId: 'urbani',
      createdAt: now,
      updatedAt: now,
    );
    await repo.saveQuickTemplate(tpl);
    await repo.archiveAccount('urbani');

    await expectLater(
      repo.executeQuickTemplate(tpl),
      throwsA(isA<ArchivedEndpointException>()),
    );
    expect(await repo.watchTransactions().first, isEmpty);
  });

  test('deleteCategory clears references and ignores system categories',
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
    await repo.saveCategory(
      CategoryEntity(
        id: 'cat_sys',
        name: 'Comida',
        type: CategoryType.expense,
        isSystem: true,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repo.recordTransaction(
      TransactionEntity(
        id: 'tx_pet',
        type: TransactionType.expense,
        amountCents: 3000,
        title: 'Croquetas',
        sourceAccountId: 'mp',
        categoryId: 'cat_custom',
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repo.saveRecurringRule(
      RecurringRuleEntity(
        id: 'rule_pet',
        title: 'Veterinario',
        type: TransactionType.expense,
        amountCents: 5000,
        frequency: RecurringFrequency.monthly,
        sourceAccountId: 'mp',
        categoryId: 'cat_custom',
        nextDueDate: now,
        createdAt: now,
        updatedAt: now,
      ),
    );

    await repo.deleteCategory('cat_custom');
    await repo.deleteCategory('cat_sys');

    final cats = await repo.watchCategories().first;
    expect(cats.any((c) => c.id == 'cat_custom'), isFalse);
    expect(cats.any((c) => c.id == 'cat_sys'), isTrue);

    final tx = (await repo.watchTransactions().first).single;
    expect(tx.categoryId, isNull);
    final rule = (await repo.watchRecurringRules().first).single;
    expect(rule.categoryId, isNull);
  });

  test('restoreAccount and restorePocket recover parent hierarchy cleanly',
      () async {
    await repo.saveAccount(
      AccountEntity(
        id: 'bank_x',
        name: 'Banco X',
        type: AccountType.institution,
        balanceCents: 0,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repo.saveAccount(
      AccountEntity(
        id: 'bank_x_d',
        name: 'Débito',
        type: AccountType.debit,
        parentAccountId: 'bank_x',
        balanceCents: 10000,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repo.savePocket(
      PocketEntity(
        id: 'p_x',
        accountId: 'bank_x_d',
        name: 'Meta',
        balanceCents: 5000,
        createdAt: now,
        updatedAt: now,
      ),
    );

    await repo.archiveAccount('bank_x');
    expect((await getAccounts()).containsKey('bank_x'), isFalse);
    expect((await getPockets()).containsKey('p_x'), isFalse);

    await repo.restorePocket('p_x');
    expect((await getPockets()).containsKey('p_x'), isTrue);
    expect((await getAccounts()).containsKey('bank_x_d'), isTrue);
    expect((await getAccounts()).containsKey('bank_x'), isTrue);

    await repo.archiveAccount('bank_x');
    await repo.restoreAccount('bank_x');
    expect((await getAccounts()).containsKey('bank_x'), isTrue);
    expect((await getAccounts()).containsKey('bank_x_d'), isTrue);
    expect((await getPockets()).containsKey('p_x'), isTrue);
  });

  test('ensureDefaults preserves user customizations on system categories',
      () async {
    await repo.ensureDefaults();
    final original = (await repo.watchCategories().first)
        .firstWhere((c) => c.id == FinanceIds.catFood);

    await repo.saveCategory(
      CategoryEntity(
        id: original.id,
        name: 'Comida favorita',
        type: original.type,
        iconKey: 'coffee',
        colorHex: '9BC7E8',
        isSystem: true,
        orderIndex: original.orderIndex,
        createdAt: original.createdAt,
        updatedAt: now,
      ),
    );

    await repo.ensureDefaults();

    final after = (await repo.watchCategories().first)
        .firstWhere((c) => c.id == FinanceIds.catFood);
    expect(after.name, 'Comida favorita');
    expect(after.iconKey, 'coffee');
    expect(after.colorHex, '9BC7E8');
  });

  test('updating adjustment title or note preserves account link and balance',
      () async {
    await repo.adjustAccountBalance(
      accountId: 'mp',
      targetBalanceCents: 120000,
    );
    final original = (await repo.watchTransactions().first).single;
    expect(original.destinationAccountId, 'mp');

    await repo.updateTransaction(
      original.copyWith(
        title: 'Corrección real',
        notes: 'Faltó registrar depósito',
        updatedAt: now,
      ),
    );

    final updated = (await repo.watchTransactions().first).single;
    expect(updated.title, 'Corrección real');
    expect(updated.notes, 'Faltó registrar depósito');
    expect(updated.destinationAccountId, 'mp');
    expect((await getAccounts())['mp']!.balanceCents, 120000);
  });
}
