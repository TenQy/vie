import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'tables/finance_tables.dart';
import 'tables/routine_tables.dart';
import 'tables/workout_tables.dart';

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
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            // createTable uses the latest v5 schema with all columns included.
            await m.createTable(financeAccounts);
            await m.createTable(financePockets);
            await m.createTable(financeCategories);
            await m.createTable(financeTransactions);
            await m.createTable(financeQuickTemplates);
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
          }
        },
      );

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'vie_database');
  }
}
