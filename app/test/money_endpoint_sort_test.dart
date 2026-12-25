import 'package:app/features/finances/domain/entities/transaction_entity.dart';
import 'package:app/features/finances/presentation/widgets/shared/money_endpoint.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 25);

  MoneyEndpoint ep(String id, String group, String name) => MoneyEndpoint(
        accountId: id,
        shortLabel: name,
        label: name,
        groupLabel: group,
        colorHex: '9BC7E8',
        iconKey: 'wallet',
        isCredit: false,
        balanceCents: 10000,
      );

  TransactionEntity tx(String id, String accId, DateTime date) =>
      TransactionEntity(
        id: id,
        type: TransactionType.expense,
        amountCents: 1000,
        title: 'Test',
        sourceAccountId: accId,
        occurredAt: date,
        createdAt: date,
        updatedAt: date,
      );

  test('sorts most frequently used accounts and groups first', () {
    final options = [
      ep('cash', 'Efectivo', 'Efectivo'),
      ep('mp_d', 'Mercado Pago', 'Débito'),
      ep('urbani', 'Prepago', 'Urbani'),
    ];
    final txs = [
      tx('1', 'urbani', now.subtract(const Duration(days: 1))),
      tx('2', 'urbani', now.subtract(const Duration(days: 2))),
      tx('3', 'urbani', now.subtract(const Duration(days: 3))),
      tx('4', 'mp_d', now.subtract(const Duration(days: 1))),
      // Older than 30 days should not count toward frequency.
      tx('5', 'cash', now.subtract(const Duration(days: 45))),
      tx('6', 'cash', now.subtract(const Duration(days: 46))),
      tx('7', 'cash', now.subtract(const Duration(days: 47))),
      tx('8', 'cash', now.subtract(const Duration(days: 48))),
    ];

    final sorted = MoneyEndpoint.sortByUsage(
      options,
      transactions: txs,
      now: now,
    );
    expect(sorted.map((e) => e.accountId).toList(), [
      'urbani',
      'mp_d',
      'cash',
    ]);
  });

  test('breaks frequency ties by most recent transaction date', () {
    final options = [
      ep('a', 'Banco A', 'Débito'),
      ep('b', 'Banco B', 'Débito'),
    ];
    final txs = [
      tx('1', 'a', now.subtract(const Duration(days: 10))),
      tx('2', 'b', now.subtract(const Duration(days: 2))),
    ];

    final sorted = MoneyEndpoint.sortByUsage(
      options,
      transactions: txs,
      now: now,
    );
    expect(sorted.map((e) => e.accountId).toList(), ['b', 'a']);
  });
}
