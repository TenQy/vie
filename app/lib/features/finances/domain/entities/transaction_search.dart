import 'dart:math' as math;
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';

/// Pure Dart accent-insensitive & typo-tolerant transaction search.
abstract final class TransactionSearch {
  /// Filters and ranks [transactions] against [query], tolerating accents and
  /// small typos across title, notes, category, and account/pocket labels.
  static List<TransactionEntity> search({
    required List<TransactionEntity> transactions,
    required String query,
    required String Function(TransactionEntity tx) extraTextFor,
  }) {
    final normalizedQuery = normalize(query);
    if (normalizedQuery.isEmpty) return transactions;
    final queryTokens =
        normalizedQuery.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();

    final scored = <({TransactionEntity tx, int score})>[];
    for (final tx in transactions) {
      final score = _scoreTransaction(tx, normalizedQuery, queryTokens, extraTextFor(tx));
      if (score > 0) {
        scored.add((tx: tx, score: score));
      }
    }

    scored.sort((a, b) {
      if (a.score != b.score) return b.score.compareTo(a.score);
      return b.tx.occurredAt.compareTo(a.tx.occurredAt);
    });
    return [for (final item in scored) item.tx];
  }

  /// Lowercases and strips common Spanish diacritics for forgiving comparison.
  static String normalize(String input) {
    return input
        .trim()
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ñ', 'n');
  }

  static int _scoreTransaction(
    TransactionEntity tx,
    String fullQuery,
    List<String> queryTokens,
    String extraRaw,
  ) {
    final title = normalize(tx.title);
    final notes = normalize(tx.notes ?? '');
    final extra = normalize(extraRaw);

    if (title == fullQuery) return 120;
    if (title.startsWith(fullQuery)) return 100;
    if (title.contains(fullQuery)) return 88;
    if (notes.contains(fullQuery) || extra.contains(fullQuery)) return 70;

    final haystackWords = <String>{
      ...title.split(RegExp(r'[^a-z0-9]+')).where((w) => w.isNotEmpty),
      ...notes.split(RegExp(r'[^a-z0-9]+')).where((w) => w.isNotEmpty),
      ...extra.split(RegExp(r'[^a-z0-9]+')).where((w) => w.isNotEmpty),
    };
    if (haystackWords.isEmpty) return 0;

    var totalScore = 0;
    for (final token in queryTokens) {
      final tokenScore = _bestTokenScore(token, haystackWords);
      if (tokenScore == 0) return 0;
      totalScore += tokenScore;
    }
    return totalScore;
  }

  static int _bestTokenScore(String token, Set<String> words) {
    var best = 0;
    final maxDist = token.length <= 2
        ? 0
        : (token.length <= 5 ? 1 : 2);

    for (final word in words) {
      if (word == token) return 60;
      if (word.startsWith(token)) {
        if (52 > best) best = 52;
        continue;
      }
      if (word.contains(token)) {
        if (46 > best) best = 46;
        continue;
      }
      if (maxDist == 0) continue;
      if ((word.length - token.length).abs() > maxDist) continue;
      final dist = _levenshtein(token, word);
      if (dist <= maxDist) {
        final candidate = 40 - dist * 10;
        if (candidate > best) best = candidate;
      }
      // Also compare against word prefixes of similar length for partial typos.
      if (word.length > token.length) {
        final prefix = word.substring(0, token.length);
        final prefixDist = _levenshtein(token, prefix);
        if (prefixDist <= maxDist) {
          final candidate = 36 - prefixDist * 10;
          if (candidate > best) best = candidate;
        }
      }
    }
    return best;
  }

  static int _levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    var prev = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final curr = List<int>.filled(b.length + 1, 0);
      curr[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        curr[j] = math.min(
          math.min(curr[j - 1] + 1, prev[j] + 1),
          prev[j - 1] + cost,
        );
      }
      prev = curr;
    }
    return prev[b.length];
  }
}
