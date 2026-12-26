import 'package:vie/features/finances/domain/entities/category_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';

/// Aggregated total and share for a single category within a period.
class CategoryBreakdownEntry {
  final CategoryEntity? category;
  final String label;
  final String colorHex;
  final String iconKey;
  final int totalCents;
  final double ratio;
  final int count;

  const CategoryBreakdownEntry({
    required this.category,
    required this.label,
    required this.colorHex,
    required this.iconKey,
    required this.totalCents,
    required this.ratio,
    required this.count,
  });

  String get key => category?.id ?? '__uncategorized__';
}

/// Computes category breakdown for a month's expenses (net of refunds) or income.
class CategoryBreakdown {
  final int totalCents;
  final List<CategoryBreakdownEntry> entries;

  const CategoryBreakdown({
    required this.totalCents,
    required this.entries,
  });

  static CategoryBreakdown compute({
    required List<TransactionEntity> transactions,
    required List<CategoryEntity> categories,
    required DateTime month,
    required bool forExpenses,
  }) {
    final categoryById = {for (final c in categories) c.id: c};
    final totalsByKey = <String, int>{};
    final countsByKey = <String, int>{};

    for (final tx in transactions) {
      if (tx.occurredAt.year != month.year ||
          tx.occurredAt.month != month.month) {
        continue;
      }
      final delta = forExpenses
          ? switch (tx.type) {
              TransactionType.expense => tx.amountCents,
              TransactionType.refund => -tx.amountCents,
              _ => 0,
            }
          : (tx.type == TransactionType.income ? tx.amountCents : 0);
      if (delta == 0) continue;

      final key = tx.categoryId != null && categoryById.containsKey(tx.categoryId)
          ? tx.categoryId!
          : '__uncategorized__';
      totalsByKey[key] = (totalsByKey[key] ?? 0) + delta;
      countsByKey[key] = (countsByKey[key] ?? 0) + 1;
    }

    // Ignore categories whose refunds cancel out all spending.
    final positiveTotals = <String, int>{
      for (final e in totalsByKey.entries)
        if (e.value > 0) e.key: e.value,
    };
    final grandTotal = positiveTotals.values.fold(0, (a, b) => a + b);
    if (grandTotal <= 0) {
      return const CategoryBreakdown(totalCents: 0, entries: []);
    }

    final entries = positiveTotals.entries.map((entry) {
      final category = categoryById[entry.key];
      return CategoryBreakdownEntry(
        category: category,
        label: category?.name ?? 'Sin categoría',
        colorHex: category?.colorHex ?? 'A7B6C8',
        iconKey: category?.iconKey ?? 'tag',
        totalCents: entry.value,
        ratio: entry.value / grandTotal,
        count: countsByKey[entry.key] ?? 1,
      );
    }).toList()
      ..sort((a, b) => b.totalCents.compareTo(a.totalCents));

    return CategoryBreakdown(totalCents: grandTotal, entries: entries);
  }
}
