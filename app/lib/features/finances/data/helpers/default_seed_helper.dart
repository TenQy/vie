import 'package:drift/drift.dart';
import 'package:vie/core/database/app_database.dart';
import 'package:vie/features/finances/data/mappers/finances_mappers.dart';
import 'package:vie/features/finances/data/seed/default_categories.dart';
import 'package:vie/features/finances/domain/constants/finance_ids.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';

/// Seeds default categories and the unique Cash account idempotently.
class DefaultSeedHelper {
  final AppDatabase _db;

  const DefaultSeedHelper(this._db);

  Future<void> ensureDefaults() async {
    final now = DateTime.now();
    final defaults = buildDefaultCategories(now);
    final existing = await _db.select(_db.financeCategories).get();
    final existingById = {for (final row in existing) row.id: row};

    await _db.batch((batch) {
      for (final category in defaults) {
        if (!existingById.containsKey(category.id)) {
          batch.insert(
            _db.financeCategories,
            category.toCompanion(),
            mode: InsertMode.insertOrIgnore,
          );
        }
      }
    });
    await _ensureDefaultCashAccount();
  }

  Future<void> _ensureDefaultCashAccount() async {
    final existingCash = await (_db.select(_db.financeAccounts)
          ..where((t) => t.type.equals(AccountType.cash.value)))
        .get();
    if (existingCash.isNotEmpty) return;

    final now = DateTime.now();
    await _db.into(_db.financeAccounts).insert(
          AccountEntity(
            id: FinanceIds.defaultCashAccount,
            name: 'Efectivo',
            type: AccountType.cash,
            balanceCents: 0,
            colorHex: '96D6A6',
            iconKey: 'banknote',
            orderIndex: -1,
            createdAt: now,
            updatedAt: now,
          ).toCompanion(),
          mode: InsertMode.insertOrIgnore,
        );
  }
}
