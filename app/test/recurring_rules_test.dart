import 'package:vie/core/database/app_database.dart';
import 'package:vie/features/finances/data/repositories/finances_repository_impl.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/domain/entities/pocket_goal_projection.dart';
import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';
import 'package:vie/features/finances/domain/entities/recurring_schedule.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RecurringSchedule', () {
    test('weekly adds 7 days', () {
      final next = RecurringSchedule.nextDueAfter(
        DateTime(2026, 3, 6),
        frequency: RecurringFrequency.weekly,
      );
      expect(next, DateTime(2026, 3, 13));
    });

    test('weekly snaps back to anchorDay after one-time early or late move', () {
      // Moved early from Fri Mar 6 to Wed Mar 4 -> next is Fri Mar 13 (+9).
      expect(
        RecurringSchedule.nextDueAfter(
          DateTime(2026, 3, 4),
          frequency: RecurringFrequency.weekly,
          anchorDay: DateTime.friday,
        ),
        DateTime(2026, 3, 13),
      );
      // Moved late from Fri Mar 6 to Sat Mar 7 -> next is Fri Mar 13 (+6).
      expect(
        RecurringSchedule.nextDueAfter(
          DateTime(2026, 3, 7),
          frequency: RecurringFrequency.weekly,
          anchorDay: DateTime.friday,
        ),
        DateTime(2026, 3, 13),
      );
    });

    test('biweekly adds 14 days', () {
      final next = RecurringSchedule.nextDueAfter(
        DateTime(2026, 3, 6),
        frequency: RecurringFrequency.biweekly,
      );
      expect(next, DateTime(2026, 3, 20));
    });

    test('semimonthly follows 15th and last day of month', () {
      expect(
        RecurringSchedule.nextDueAfter(
          DateTime(2026, 2, 10),
          frequency: RecurringFrequency.semimonthly,
        ),
        DateTime(2026, 2, 15),
      );
      expect(
        RecurringSchedule.nextDueAfter(
          DateTime(2026, 2, 15),
          frequency: RecurringFrequency.semimonthly,
        ),
        DateTime(2026, 2, 28),
      );
      expect(
        RecurringSchedule.nextDueAfter(
          DateTime(2026, 2, 28),
          frequency: RecurringFrequency.semimonthly,
        ),
        DateTime(2026, 3, 15),
      );
    });

    test('monthly clamps month-end and preserves anchorDay without drift', () {
      final feb = RecurringSchedule.nextDueAfter(
        DateTime(2026, 1, 31),
        frequency: RecurringFrequency.monthly,
        anchorDay: 31,
      );
      expect(feb, DateTime(2026, 2, 28));

      final mar = RecurringSchedule.nextDueAfter(
        feb,
        frequency: RecurringFrequency.monthly,
        anchorDay: 31,
      );
      expect(mar, DateTime(2026, 3, 31));
    });

    test('yearly clamps leap day cleanly', () {
      expect(
        RecurringSchedule.nextDueAfter(
          DateTime(2024, 2, 29),
          frequency: RecurringFrequency.yearly,
          anchorDay: 29,
        ),
        DateTime(2025, 2, 28),
      );
      expect(
        RecurringSchedule.nextDueAfter(
          DateTime(2025, 2, 28),
          frequency: RecurringFrequency.yearly,
          anchorDay: 29,
        ),
        DateTime(2026, 2, 28),
      );
    });
  });

  group('Recurring rules repository', () {
    late AppDatabase db;
    late FinancesRepositoryImpl repo;
    final now = DateTime(2026, 5, 1, 10, 0);

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      repo = FinancesRepositoryImpl(db);
      await repo.saveAccount(
        AccountEntity(
          id: 'acc-1',
          name: 'Mercado Pago',
          type: AccountType.debit,
          balanceCents: 100000,
          createdAt: now,
          updatedAt: now,
        ),
      );
    });

    tearDown(() => db.close());

    test('early execution uses occurredAt while advancing normal schedule', () async {
      final rule = RecurringRuleEntity(
        id: 'r-salary',
        title: 'Sueldo',
        type: TransactionType.income,
        amountCents: 209100,
        frequency: RecurringFrequency.weekly,
        anchorDay: DateTime.friday,
        destinationAccountId: 'acc-1',
        nextDueDate: DateTime(2026, 5, 8),
        createdAt: now,
        updatedAt: now,
      );
      await repo.saveRecurringRule(rule);

      await repo.executeRecurringRule(rule, occurredAt: DateTime(2026, 5, 6));

      final txs = await db.select(db.financeTransactions).get();
      expect(txs, hasLength(1));
      expect(txs.single.amountCents, 209100);
      expect(txs.single.occurredAt, DateTime(2026, 5, 6));

      final updatedRule = await (db.select(db.financeRecurringRules)
            ..where((t) => t.id.equals('r-salary')))
          .getSingle();
      expect(updatedRule.nextDueDate, DateTime(2026, 5, 15));
      expect(updatedRule.isActive, isTrue);

      final account = await (db.select(db.financeAccounts)
            ..where((t) => t.id.equals('acc-1')))
          .getSingle();
      expect(account.balanceCents, 309100);
    });

    test('editing a rule never mutates previously recorded transactions', () async {
      final rule = RecurringRuleEntity(
        id: 'r-sub',
        title: 'Spotify',
        type: TransactionType.expense,
        amountCents: 7400,
        frequency: RecurringFrequency.monthly,
        anchorDay: 1,
        sourceAccountId: 'acc-1',
        nextDueDate: DateTime(2026, 5, 1),
        createdAt: now,
        updatedAt: now,
      );
      await repo.saveRecurringRule(rule);
      await repo.executeRecurringRule(rule, occurredAt: DateTime(2026, 5, 1));

      await repo.saveRecurringRule(
        rule.copyWith(amountCents: 12900, updatedAt: now),
      );

      final txs = await db.select(db.financeTransactions).get();
      expect(txs.single.amountCents, 7400);
    });

    test('auto-deactivates once next due date passes endDate', () async {
      final rule = RecurringRuleEntity(
        id: 'r-annual',
        title: 'Crunchyroll',
        type: TransactionType.expense,
        amountCents: 99000,
        frequency: RecurringFrequency.yearly,
        anchorDay: 1,
        sourceAccountId: 'acc-1',
        nextDueDate: DateTime(2026, 5, 1),
        endDate: DateTime(2026, 5, 1),
        createdAt: now,
        updatedAt: now,
      );
      await repo.saveRecurringRule(rule);

      await repo.executeRecurringRule(rule, occurredAt: DateTime(2026, 5, 1));

      final updatedRule = await (db.select(db.financeRecurringRules)
            ..where((t) => t.id.equals('r-annual')))
          .getSingle();
      expect(updatedRule.isActive, isFalse);
    });

    test('processDueAutoRecurring runs overdue auto rules and skips archived accounts', () async {
      await repo.saveRecurringRule(
        RecurringRuleEntity(
          id: 'r-auto',
          title: 'Google One',
          type: TransactionType.expense,
          amountCents: 3400,
          frequency: RecurringFrequency.monthly,
          anchorDay: 1,
          sourceAccountId: 'acc-1',
          nextDueDate: DateTime(2026, 4, 1),
          autoRegister: true,
          createdAt: now,
          updatedAt: now,
        ),
      );

      await repo.saveAccount(
        AccountEntity(
          id: 'acc-arch',
          name: 'Vieja',
          type: AccountType.debit,
          balanceCents: 0,
          isArchived: true,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await repo.saveRecurringRule(
        RecurringRuleEntity(
          id: 'r-arch',
          title: 'Archivada',
          type: TransactionType.expense,
          amountCents: 1000,
          frequency: RecurringFrequency.monthly,
          anchorDay: 1,
          sourceAccountId: 'acc-arch',
          nextDueDate: DateTime(2026, 4, 1),
          autoRegister: true,
          createdAt: now,
          updatedAt: now,
        ),
      );

      final count = await repo.processDueAutoRecurring(now: DateTime(2026, 5, 2));
      expect(count, 2);

      final txs = await db.select(db.financeTransactions).get();
      expect(txs, hasLength(2));
      expect(txs.every((t) => t.title == 'Google One'), isTrue);
    });

    test('recurring transfer moves balance without counting as expense', () async {
      await repo.saveAccount(
        AccountEntity(
          id: 'acc-credit',
          name: 'Crédito',
          type: AccountType.credit,
          balanceCents: 0,
          creditLimitCents: 500000,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await repo.saveAccount(
        AccountEntity(
          id: 'acc-urbani',
          name: 'Urbani',
          type: AccountType.prepaid,
          balanceCents: 5000,
          createdAt: now,
          updatedAt: now,
        ),
      );

      final transferRule = RecurringRuleEntity(
        id: 'r-urbani',
        title: 'Recarga Urbani',
        type: TransactionType.transfer,
        amountCents: 30000,
        frequency: RecurringFrequency.weekly,
        anchorDay: DateTime.tuesday,
        sourceAccountId: 'acc-credit',
        destinationAccountId: 'acc-urbani',
        nextDueDate: DateTime(2026, 5, 5),
        autoRegister: true,
        createdAt: now,
        updatedAt: now,
      );
      await repo.saveRecurringRule(transferRule);
      await repo.executeRecurringRule(
        transferRule,
        occurredAt: DateTime(2026, 5, 5),
      );

      final credit = await (db.select(db.financeAccounts)
            ..where((t) => t.id.equals('acc-credit')))
          .getSingle();
      final urbani = await (db.select(db.financeAccounts)
            ..where((t) => t.id.equals('acc-urbani')))
          .getSingle();
      final tx = (await db.select(db.financeTransactions).get()).single;

      expect(tx.type, TransactionType.transfer.value);
      expect(credit.balanceCents, 30000);
      expect(urbani.balanceCents, 35000);
    });

    test('skipRecurringRule advances cycle without creating a transaction',
        () async {
      final rule = RecurringRuleEntity(
        id: 'r-skip',
        title: 'Spotify',
        type: TransactionType.expense,
        amountCents: 7400,
        frequency: RecurringFrequency.monthly,
        anchorDay: 5,
        sourceAccountId: 'acc-1',
        nextDueDate: DateTime(2026, 5, 5),
        createdAt: now,
        updatedAt: now,
      );
      await repo.saveRecurringRule(rule);

      await repo.skipRecurringRule(rule);

      expect(await db.select(db.financeTransactions).get(), isEmpty);
      final updated = await (db.select(db.financeRecurringRules)
            ..where((t) => t.id.equals('r-skip')))
          .getSingle();
      expect(updated.nextDueDate, DateTime(2026, 6, 5));
      expect(updated.isActive, isTrue);
    });

    test('PocketGoalProjection only returns date when goal and auto-save exist',
        () {
      final pocketNoGoal = PocketEntity(
        id: 'p-1',
        accountId: 'acc-1',
        name: 'Ahorro',
        balanceCents: 10000,
        createdAt: now,
        updatedAt: now,
      );
      final pocketWithGoal = PocketEntity(
        id: 'p-1',
        accountId: 'acc-1',
        name: 'Ahorro',
        balanceCents: 10000,
        goalCents: 110000,
        createdAt: now,
        updatedAt: now,
      );
      final feeder = RecurringRuleEntity(
        id: 'r-save',
        title: 'Ahorro semanal',
        type: TransactionType.transfer,
        amountCents: 50000,
        frequency: RecurringFrequency.weekly,
        anchorDay: DateTime.friday,
        sourceAccountId: 'acc-1',
        destinationPocketId: 'p-1',
        nextDueDate: DateTime(2026, 5, 8),
        createdAt: now,
        updatedAt: now,
      );

      expect(
        PocketGoalProjection.compute(
          pocket: pocketNoGoal,
          recurringRules: [feeder],
        ),
        isNull,
      );
      expect(
        PocketGoalProjection.compute(
          pocket: pocketWithGoal,
          recurringRules: const [],
        ),
        isNull,
      );

      final projection = PocketGoalProjection.compute(
        pocket: pocketWithGoal,
        recurringRules: [feeder],
      );
      expect(projection, isNotNull);
      expect(projection!.depositsCount, 2);
      expect(projection.estimatedDate, DateTime(2026, 5, 15));
    });
  });
}
