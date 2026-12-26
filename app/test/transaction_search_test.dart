import 'package:flutter_test/flutter_test.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_search.dart';
import 'package:vie/features/finances/presentation/widgets/shared/transaction_form_suggestions.dart';

void main() {
  final now = DateTime(2026, 12, 25);
  TransactionEntity tx(String id, String title, {String? notes}) =>
      TransactionEntity(
        id: id,
        type: TransactionType.expense,
        amountCents: 1700,
        title: title,
        notes: notes,
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
      );

  final sample = [
    tx('1', 'Camión'),
    tx('2', 'Agua Vida'),
    tx('3', 'Spotify'),
    tx('4', 'Recargar Urbani'),
    tx('5', 'Regalos Amorcito', notes: 'Aniversario'),
  ];

  test('matches ignoring accents and casing', () {
    final results = TransactionSearch.search(
      transactions: sample,
      query: 'camion',
      extraTextFor: (_) => '',
    );
    expect(results.map((t) => t.id), ['1']);
  });

  test('matches close typos with fuzzy distance', () {
    expect(
      TransactionSearch.search(
        transactions: sample,
        query: 'camon',
        extraTextFor: (_) => '',
      ).first.id,
      '1',
    );
    expect(
      TransactionSearch.search(
        transactions: sample,
        query: 'spoti',
        extraTextFor: (_) => '',
      ).first.id,
      '3',
    );
    expect(
      TransactionSearch.search(
        transactions: sample,
        query: 'urbni',
        extraTextFor: (_) => '',
      ).first.id,
      '4',
    );
  });

  test('matches account/category extra metadata and notes', () {
    final byMeta = TransactionSearch.search(
      transactions: sample,
      query: 'suscripciones',
      extraTextFor: (t) => t.id == '3' ? 'Suscripciones Mercado Pago' : '',
    );
    expect(byMeta.map((t) => t.id), ['3']);

    final byNote = TransactionSearch.search(
      transactions: sample,
      query: 'aniversario',
      extraTextFor: (_) => '',
    );
    expect(byNote.map((t) => t.id), ['5']);
  });

  test('buildTitleSuggestions ranks by frequency and hides single exact match',
      () {
    final repeated = [
      tx('a', 'Agua Vida'),
      tx('b', 'Camión'),
      tx('c', 'Camión'),
      tx('d', 'Didi'),
    ];
    final top = buildTitleSuggestions(
      transactions: repeated,
      type: TransactionType.expense,
      query: '',
    );
    expect(top.map((s) => s.title).toList(), ['Camión', 'Agua Vida', 'Didi']);

    final filtered = buildTitleSuggestions(
      transactions: repeated,
      type: TransactionType.expense,
      query: 'camion',
    );
    expect(filtered, isEmpty);
  });
}
