import 'package:app/features/finances/domain/entities/category_breakdown.dart';
import 'package:app/features/finances/domain/entities/category_entity.dart';
import 'package:app/features/finances/domain/entities/transaction_entity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 15);
  final categories = [
    CategoryEntity(
      id: 'cat_food',
      name: 'Comida',
      type: CategoryType.expense,
      colorHex: 'EBB082',
      iconKey: 'utensils',
      createdAt: now,
      updatedAt: now,
    ),
    CategoryEntity(
      id: 'cat_snacks',
      name: 'Antojos',
      type: CategoryType.expense,
      colorHex: 'E8CE8E',
      iconKey: 'coffee',
      createdAt: now,
      updatedAt: now,
    ),
    CategoryEntity(
      id: 'cat_salary',
      name: 'Sueldo',
      type: CategoryType.income,
      colorHex: '96D6A6',
      iconKey: 'briefcase',
      createdAt: now,
      updatedAt: now,
    ),
  ];

  test('computes sorted expense breakdown net of refunds', () {
    final txs = [
      TransactionEntity(
        id: '1',
        type: TransactionType.expense,
        amountCents: 10000,
        title: 'Cena',
        categoryId: 'cat_food',
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
      ),
      TransactionEntity(
        id: '2',
        type: TransactionType.refund,
        amountCents: 2000,
        title: 'Reembolso Didi',
        categoryId: 'cat_food',
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
      ),
      TransactionEntity(
        id: '3',
        type: TransactionType.expense,
        amountCents: 2000,
        title: 'Agua',
        categoryId: 'cat_snacks',
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
      ),
      // Different month should be ignored.
      TransactionEntity(
        id: '4',
        type: TransactionType.expense,
        amountCents: 99999,
        title: 'Noviembre',
        categoryId: 'cat_food',
        occurredAt: DateTime(2026, 11, 20),
        createdAt: now,
        updatedAt: now,
      ),
    ];

    final result = CategoryBreakdown.compute(
      transactions: txs,
      categories: categories,
      month: DateTime(2026, 12),
      forExpenses: true,
    );

    expect(result.totalCents, 10000);
    expect(result.entries.length, 2);
    expect(result.entries.first.label, 'Comida');
    expect(result.entries.first.totalCents, 8000);
    expect(result.entries.first.ratio, closeTo(0.8, 0.001));
    expect(result.entries.last.label, 'Antojos');
    expect(result.entries.last.totalCents, 2000);
  });

  test('computes income breakdown independently from expenses', () {
    final txs = [
      TransactionEntity(
        id: '1',
        type: TransactionType.income,
        amountCents: 209100,
        title: 'Sueldo',
        categoryId: 'cat_salary',
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
      ),
      TransactionEntity(
        id: '2',
        type: TransactionType.expense,
        amountCents: 5000,
        title: 'Agua',
        categoryId: 'cat_snacks',
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
      ),
    ];

    final result = CategoryBreakdown.compute(
      transactions: txs,
      categories: categories,
      month: DateTime(2026, 12),
      forExpenses: false,
    );

    expect(result.totalCents, 209100);
    expect(result.entries.single.label, 'Sueldo');
    expect(result.entries.single.ratio, 1.0);
  });
}
