import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:vie/core/database/tables/finance_tables.dart';
import 'package:vie/core/database/tables/routine_tables.dart';
import 'package:vie/core/database/tables/workout_tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Routines,
    RoutineExercises,
    WorkoutSessions,
    SetRecords,
    FinanceAccounts,
    FinancePockets,
    FinanceCategories,
    FinanceTransactions,
    FinanceQuickTemplates,
    FinanceRecurringRules,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            // createTable uses the latest v6 schema with all columns included.
            await m.createTable(financeAccounts);
            await m.createTable(financePockets);
            await m.createTable(financeCategories);
            await m.createTable(financeTransactions);
            await m.createTable(financeQuickTemplates);
            await m.createTable(financeRecurringRules);
          } else {
            if (from < 3) {
              await m.addColumn(
                financeAccounts,
                financeAccounts.parentAccountId,
              );
            }
            if (from < 4) {
              await m.addColumn(financePockets, financePockets.iconKey);
            }
            if (from < 5) {
              await m.addColumn(financeAccounts, financeAccounts.statementDay);
              await m.addColumn(financeAccounts, financeAccounts.paymentDueDay);
            }
            if (from < 6) {
              await m.createTable(financeRecurringRules);
            }
          }
        },
      );

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'vie_database');
  }
}
