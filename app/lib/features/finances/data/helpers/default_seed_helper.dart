import 'package:drift/drift.dart';
import '../../../../core/database/app_database.dart';
import '../../domain/entities/account_entity.dart';
import '../mappers/finances_mappers.dart';
import '../seed/default_categories.dart';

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
        final current = existingById[category.id];
        if (current == null) {
          batch.insert(
            _db.financeCategories,
            category.toCompanion(),
            mode: InsertMode.insertOrIgnore,
          );
        } else if (current.isSystem &&
            (current.name != category.name ||
                current.iconKey != category.iconKey ||
                current.colorHex != category.colorHex ||
                current.orderIndex != category.orderIndex)) {
          batch.update(
            _db.financeCategories,
            FinanceCategoriesCompanion(
              name: Value(category.name),
              iconKey: Value(category.iconKey),
              colorHex: Value(category.colorHex),
              orderIndex: Value(category.orderIndex),
              updatedAt: Value(now),
            ),
            where: (t) => t.id.equals(category.id),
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
            id: 'acc_cash_default',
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
