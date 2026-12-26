import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/utils/money_formatter.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_search.dart';
import 'package:vie/features/finances/presentation/widgets/shared/money_endpoint.dart';

/// Compact auto-fill suggestion built from the user's real transaction history.
class TitleSuggestion {
  final String title;
  final String? categoryId;
  final String? sourceAccountId;
  final String? sourcePocketId;
  final String? destinationAccountId;
  final String? destinationPocketId;
  final int count;

  const TitleSuggestion({
    required this.title,
    this.categoryId,
    this.sourceAccountId,
    this.sourcePocketId,
    this.destinationAccountId,
    this.destinationPocketId,
    required this.count,
  });
}

/// Returns up to 3 relevant recent concepts for [type] and [query].
List<TitleSuggestion> buildTitleSuggestions({
  required List<TransactionEntity> transactions,
  required TransactionType type,
  required String query,
}) {
  if (type == TransactionType.adjustment) return const [];
  final normQuery = TransactionSearch.normalize(query);
  final grouped = <String, _SuggestionAcc>{};

  for (final tx in transactions) {
    if (tx.type != type) continue;
    final cleanTitle = tx.title.trim();
    if (cleanTitle.isEmpty) continue;
    final key = TransactionSearch.normalize(cleanTitle);
    if (normQuery.isNotEmpty && !key.contains(normQuery)) continue;

    final existing = grouped[key];
    if (existing == null) {
      grouped[key] = _SuggestionAcc(
        latest: tx,
        count: 1,
      );
    } else {
      final newest = tx.occurredAt.isAfter(existing.latest.occurredAt)
          ? tx
          : existing.latest;
      grouped[key] = _SuggestionAcc(
        latest: newest,
        count: existing.count + 1,
      );
    }
  }

  // Hide suggestions if the user already typed the single exact match.
  if (grouped.length == 1 && grouped.containsKey(normQuery)) {
    return const [];
  }

  final items = grouped.values.toList()
    ..sort((a, b) {
      final aStarts = normQuery.isNotEmpty &&
          TransactionSearch.normalize(a.latest.title).startsWith(normQuery);
      final bStarts = normQuery.isNotEmpty &&
          TransactionSearch.normalize(b.latest.title).startsWith(normQuery);
      if (aStarts != bStarts) return aStarts ? -1 : 1;
      if (a.count != b.count) return b.count.compareTo(a.count);
      return b.latest.occurredAt.compareTo(a.latest.occurredAt);
    });

  return items.take(3).map((acc) {
    final tx = acc.latest;
    return TitleSuggestion(
      title: tx.title.trim(),
      categoryId: tx.categoryId,
      sourceAccountId: tx.sourceAccountId,
      sourcePocketId: tx.sourcePocketId,
      destinationAccountId: tx.destinationAccountId,
      destinationPocketId: tx.destinationPocketId,
      count: acc.count,
    );
  }).toList();
}

class _SuggestionAcc {
  final TransactionEntity latest;
  final int count;

  const _SuggestionAcc({required this.latest, required this.count});
}

/// Subtle horizontal strip of tappable concept suggestions.
class TitleSuggestionsStrip extends StatelessWidget {
  final List<TitleSuggestion> suggestions;
  final ValueChanged<TitleSuggestion> onSelect;

  const TitleSuggestionsStrip({
    super.key,
    required this.suggestions,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    if (suggestions.isEmpty) return const SizedBox.shrink();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < suggestions.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                onSelect(suggestions[i]);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: Colors.white.withValues(alpha: 0.045),
                  border: Border.all(
                    color: AppColors.frostMist.withValues(alpha: 0.11),
                    width: 0.7,
                  ),
                ),
                child: Text(
                  suggestions[i].title,
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11.2,
                    color: AppColors.iceTextSoft,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Quiet live readout showing remaining balance or credit after the movement.
class ProjectedBalanceLine extends StatelessWidget {
  final MoneyEndpoint source;
  final int amountCents;
  final int refundedPreviousCents;

  const ProjectedBalanceLine({
    super.key,
    required this.source,
    required this.amountCents,
    this.refundedPreviousCents = 0,
  });

  @override
  Widget build(BuildContext context) {
    final effective = amountCents - refundedPreviousCents;
    final String text;
    if (source.isCredit) {
      if (source.creditLimitCents != null) {
        final remaining =
            source.creditLimitCents! - (source.balanceCents + effective);
        text =
            'Disponible TDC: ${MoneyFormatter.format(remaining, compactZeroDecimals: true)}';
      } else {
        final debt = source.balanceCents + effective;
        text =
            'Deuda quedaría en ${MoneyFormatter.format(debt, compactZeroDecimals: true)}';
      }
    } else {
      final remaining = source.balanceCents - effective;
      text =
          'Quedarían ${MoneyFormatter.format(remaining, compactZeroDecimals: true)}';
    }

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppTypography.labelSmall.copyWith(
          fontSize: 11,
          color: AppColors.iceTextMuted,
        ),
      ),
    );
  }
}
