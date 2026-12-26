import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/utils/date_helpers.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/category_entity.dart';
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/presentation/widgets/shared/transaction_form_sheet.dart';
import 'package:vie/features/finances/presentation/widgets/shared/transaction_tile.dart';

/// Displays transactions grouped under clean day headers (Hoy, Ayer, etc.).
class GroupedTransactionsList extends StatelessWidget {
  final List<TransactionEntity> transactions;
  final List<AccountEntity> accounts;
  final List<PocketEntity> pockets;
  final List<CategoryEntity> categories;

  const GroupedTransactionsList({
    super.key,
    required this.transactions,
    required this.accounts,
    required this.pockets,
    required this.categories,
  });

  @override
  Widget build(BuildContext context) {
    final grouped = <DateTime, List<TransactionEntity>>{};
    for (final tx in transactions) {
      final day = DateTime(
        tx.occurredAt.year,
        tx.occurredAt.month,
        tx.occurredAt.day,
      );
      grouped.putIfAbsent(day, () => []).add(tx);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in grouped.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 7, left: 2),
            child: Text(
              DateHelpers.formatDayHeader(entry.key),
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.iceTextMuted,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          for (final tx in entry.value)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TransactionTile(
                transaction: tx,
                accounts: accounts,
                pockets: pockets,
                categories: categories,
                onTap: () => showTransactionFormSheet(context, existing: tx),
              ),
            ),
        ],
      ],
    );
  }
}
