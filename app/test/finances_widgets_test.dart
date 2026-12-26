import 'package:vie/features/finances/data/seed/default_categories.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/category_breakdown.dart';
import 'package:vie/features/finances/domain/entities/category_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';
import 'package:vie/features/finances/presentation/widgets/shared/category_picker_row.dart';
import 'package:vie/features/finances/presentation/widgets/shared/grouped_transactions_list.dart';
import 'package:vie/features/finances/presentation/widgets/transactions/category_donut_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('GroupedTransactionsList renders distinct headers per day',
      (tester) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 12);
    final yesterday = today.subtract(const Duration(days: 1));
    final accounts = [
      AccountEntity(
        id: 'acc_1',
        name: 'Efectivo',
        type: AccountType.cash,
        balanceCents: 50000,
        createdAt: today,
        updatedAt: today,
      ),
    ];
    final txs = [
      TransactionEntity(
        id: 't1',
        type: TransactionType.expense,
        amountCents: 2000,
        title: 'Agua',
        sourceAccountId: 'acc_1',
        occurredAt: today,
        createdAt: today,
        updatedAt: today,
      ),
      TransactionEntity(
        id: 't2',
        type: TransactionType.expense,
        amountCents: 1700,
        title: 'Camión',
        sourceAccountId: 'acc_1',
        occurredAt: yesterday,
        createdAt: yesterday,
        updatedAt: yesterday,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GroupedTransactionsList(
            transactions: txs,
            accounts: accounts,
            pockets: const [],
            categories: const [],
          ),
        ),
      ),
    );

    expect(find.text('Hoy'), findsOneWidget);
    expect(find.text('Ayer'), findsOneWidget);
    expect(find.text('Agua'), findsOneWidget);
    expect(find.text('Camión'), findsOneWidget);
  });

  testWidgets('CategoryDonutChart displays total readout and completes sweep',
      (tester) async {
    final now = DateTime(2026, 12, 20);
    final breakdown = CategoryBreakdown(
      totalCents: 10000,
      entries: [
        CategoryBreakdownEntry(
          category: CategoryEntity(
            id: 'cat_food',
            name: 'Comida',
            type: CategoryType.expense,
            colorHex: 'EBB082',
            iconKey: 'utensils',
            createdAt: now,
            updatedAt: now,
          ),
          label: 'Comida',
          colorHex: 'EBB082',
          iconKey: 'utensils',
          totalCents: 10000,
          ratio: 1.0,
          count: 1,
        ),
      ],
    );

    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: CategoryDonutChart(
              breakdown: breakdown,
              selectedKey: null,
              forExpenses: true,
              onSelect: (key) => selected = key,
            ),
          ),
        ),
      ),
    );

    // Advance past entrance delay and animation.
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 900));

    expect(find.text('Gasto total'), findsOneWidget);
    expect(find.textContaining('100'), findsOneWidget);

    // Tap the top of the ring to select the single Comida slice.
    final center = tester.getCenter(find.byType(CategoryDonutChart));
    await tester.tapAt(Offset(center.dx, center.dy - 92));
    await tester.pump();
    expect(selected, 'cat_food');
  });

  testWidgets('CategoryPickerRow promotes selected category outside top 3 first',
      (tester) async {
    final now = DateTime(2026, 12, 20);
    final categories = [
      CategoryEntity(
        id: 'c1',
        name: 'Antojos',
        type: CategoryType.expense,
        colorHex: 'E8CE8E',
        iconKey: 'coffee',
        createdAt: now,
        updatedAt: now,
      ),
      CategoryEntity(
        id: 'c2',
        name: 'Transporte',
        type: CategoryType.expense,
        colorHex: '7BBCE8',
        iconKey: 'bus',
        createdAt: now,
        updatedAt: now,
      ),
      CategoryEntity(
        id: 'c3',
        name: 'Comida',
        type: CategoryType.expense,
        colorHex: 'EBB082',
        iconKey: 'utensils',
        createdAt: now,
        updatedAt: now,
      ),
      CategoryEntity(
        id: 'c4',
        name: 'Suscripciones',
        type: CategoryType.expense,
        colorHex: 'B3A4E8',
        iconKey: 'repeat',
        createdAt: now,
        updatedAt: now,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CategoryPickerRow(
            categories: categories,
            selectedId: 'c4',
            onChanged: (_) {},
            onOpenMore: () {},
          ),
        ),
      ),
    );

    expect(
      tester.getTopLeft(find.text('Suscripciones')).dx,
      lessThan(tester.getTopLeft(find.text('Antojos')).dx),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CategoryPickerRow(
            categories: categories,
            selectedId: 'c2',
            onChanged: (_) {},
            onOpenMore: () {},
          ),
        ),
      ),
    );

    expect(
      tester.getTopLeft(find.text('Antojos')).dx,
      lessThan(tester.getTopLeft(find.text('Transporte')).dx),
    );
  });

  test('every default category icon exists in FinancesVisuals icon palette', () {
    final paletteKeys = FinancesVisuals.pocketIcons.map((i) => i.key).toSet();
    final defaults = buildDefaultCategories(DateTime(2026, 12, 25));
    for (final category in defaults) {
      final normalized = FinancesVisuals.normalizeIconKey(category.iconKey);
      expect(
        paletteKeys.contains(normalized),
        isTrue,
        reason: 'Missing icon "${category.iconKey}" for category "${category.name}"',
      );
    }
  });
}
