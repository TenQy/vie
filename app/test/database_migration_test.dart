import 'dart:io';
import 'package:app/core/database/app_database.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('vie_migration_test_');
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<void> seedRawDb(
    File file, {
    required int userVersion,
    required List<String> statements,
  }) async {
    final executor = NativeDatabase(file);
    await executor.ensureOpen(_NoOpUser(userVersion));
    for (final sql in statements) {
      await executor.runCustom(sql);
    }
    await executor.runCustom('PRAGMA user_version = $userVersion;');
    await executor.close();
  }

  test('migrates cleanly from v1 to v6 without duplicate column errors', () async {
    final file = File('${tempDir.path}/v1.sqlite');
    await seedRawDb(file, userVersion: 1, statements: []);

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);

    final accounts = await db.select(db.financeAccounts).get();
    final pockets = await db.select(db.financePockets).get();
    final rules = await db.select(db.financeRecurringRules).get();
    expect(accounts, isEmpty);
    expect(pockets, isEmpty);
    expect(rules, isEmpty);
    expect(db.schemaVersion, 6);
  });

  test('migrates cleanly from v3 to v6 adding iconKey, TDC dates, and recurring rules', () async {
    final file = File('${tempDir.path}/v3.sqlite');
    await seedRawDb(file, userVersion: 3, statements: [
      '''
      CREATE TABLE finance_accounts (
        id TEXT NOT NULL PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        balance_cents INTEGER NOT NULL DEFAULT 0,
        parent_account_id TEXT,
        credit_limit_cents INTEGER,
        color_hex TEXT NOT NULL DEFAULT '38BDF8',
        icon_key TEXT NOT NULL DEFAULT 'wallet',
        is_archived INTEGER NOT NULL DEFAULT 0,
        order_index INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      );
      ''',
      '''
      CREATE TABLE finance_pockets (
        id TEXT NOT NULL PRIMARY KEY,
        account_id TEXT NOT NULL,
        name TEXT NOT NULL,
        balance_cents INTEGER NOT NULL DEFAULT 0,
        goal_cents INTEGER,
        is_credit_backing INTEGER NOT NULL DEFAULT 0,
        color_hex TEXT NOT NULL DEFAULT '8ED4B8',
        is_archived INTEGER NOT NULL DEFAULT 0,
        order_index INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      );
      ''',
      "INSERT INTO finance_accounts (id, name, type, created_at, updated_at) VALUES ('a1', 'Efectivo', 'cash', 1000, 1000);",
      "INSERT INTO finance_pockets (id, account_id, name, created_at, updated_at) VALUES ('p1', 'a1', 'Ahorro', 1000, 1000);",
    ]);

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);

    final accounts = await db.select(db.financeAccounts).get();
    final pockets = await db.select(db.financePockets).get();
    final rules = await db.select(db.financeRecurringRules).get();
    expect(accounts.single.statementDay, isNull);
    expect(accounts.single.paymentDueDay, isNull);
    expect(pockets.single.iconKey, 'piggy_bank');
    expect(rules, isEmpty);
  });

  test('migrates cleanly from v4 to v6 adding TDC dates and recurring rules', () async {
    final file = File('${tempDir.path}/v4.sqlite');
    await seedRawDb(file, userVersion: 4, statements: [
      '''
      CREATE TABLE finance_accounts (
        id TEXT NOT NULL PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        balance_cents INTEGER NOT NULL DEFAULT 0,
        parent_account_id TEXT,
        credit_limit_cents INTEGER,
        color_hex TEXT NOT NULL DEFAULT '38BDF8',
        icon_key TEXT NOT NULL DEFAULT 'wallet',
        is_archived INTEGER NOT NULL DEFAULT 0,
        order_index INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      );
      ''',
      "INSERT INTO finance_accounts (id, name, type, created_at, updated_at) VALUES ('c1', 'Crédito', 'credit', 1000, 1000);",
    ]);

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);

    final accounts = await db.select(db.financeAccounts).get();
    final rules = await db.select(db.financeRecurringRules).get();
    expect(accounts.single.id, 'c1');
    expect(accounts.single.statementDay, isNull);
    expect(accounts.single.paymentDueDay, isNull);
    expect(rules, isEmpty);
  });

  test('migrates cleanly from v5 to v6 creating finance_recurring_rules', () async {
    final file = File('${tempDir.path}/v5.sqlite');
    await seedRawDb(file, userVersion: 5, statements: [
      '''
      CREATE TABLE finance_accounts (
        id TEXT NOT NULL PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        balance_cents INTEGER NOT NULL DEFAULT 0,
        parent_account_id TEXT,
        credit_limit_cents INTEGER,
        statement_day INTEGER,
        payment_due_day INTEGER,
        color_hex TEXT NOT NULL DEFAULT '38BDF8',
        icon_key TEXT NOT NULL DEFAULT 'wallet',
        is_archived INTEGER NOT NULL DEFAULT 0,
        order_index INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      );
      ''',
      "INSERT INTO finance_accounts (id, name, type, created_at, updated_at) VALUES ('a1', 'Mercado Pago', 'debit', 1000, 1000);",
    ]);

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);

    final accounts = await db.select(db.financeAccounts).get();
    final rules = await db.select(db.financeRecurringRules).get();
    expect(accounts.single.id, 'a1');
    expect(rules, isEmpty);
  });
}

class _NoOpUser extends QueryExecutorUser {
  @override
  final int schemaVersion;

  _NoOpUser(this.schemaVersion);

  @override
  Future<void> beforeOpen(QueryExecutor executor, OpeningDetails details) async {}
}
