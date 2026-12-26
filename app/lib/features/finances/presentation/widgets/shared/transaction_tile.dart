import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/money_text.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/category_entity.dart';
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';
import 'package:vie/features/finances/presentation/widgets/shared/money_endpoint.dart';

/// Clean borderless frosted transaction row using MoneyText and tabular decimals.
class TransactionTile extends StatelessWidget {
  final TransactionEntity transaction;
  final List<AccountEntity> accounts;
  final List<PocketEntity> pockets;
  final List<CategoryEntity> categories;
  final VoidCallback? onTap;

  const TransactionTile({
    super.key,
    required this.transaction,
    required this.accounts,
    required this.pockets,
    required this.categories,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final category = categories
        .where((c) => c.id == transaction.categoryId)
        .firstOrNull;
    final accentColor = category != null
        ? FinancesVisuals.parseColor(category.colorHex)
        : FinancesVisuals.colorForTransactionType(transaction.type);
    final icon = category != null
        ? FinancesVisuals.iconForKey(category.iconKey)
        : FinancesVisuals.iconForTransactionType(transaction.type);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.035),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.frostMist.withValues(alpha: 0.06),
            width: 0.7,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    accentColor.withValues(alpha: 0.24),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Icon(icon, color: accentColor, size: 17),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _displayTitle(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyLarge.copyWith(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.iceTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    _buildSubtitle(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.iceTextMuted,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0.1,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _AmountLabel(transaction: transaction),
          ],
        ),
      ),
    );
  }

  String _displayTitle() {
    if (transaction.type != TransactionType.adjustment) {
      return transaction.title;
    }
    // Strip legacy " (AccountName)" suffixes from older stored adjustments.
    return transaction.title.replaceFirst(RegExp(r'\s*\([^)]*\)\s*$'), '');
  }

  String _buildSubtitle() {
    final src = MoneyEndpoint.resolveLabel(
      accountId: transaction.sourceAccountId,
      pocketId: transaction.sourcePocketId,
      accounts: accounts,
      pockets: pockets,
    );
    final dst = MoneyEndpoint.resolveLabel(
      accountId: transaction.destinationAccountId,
      pocketId: transaction.destinationPocketId,
      accounts: accounts,
      pockets: pockets,
    );

    return switch (transaction.type) {
      TransactionType.expense => src,
      TransactionType.income => dst,
      TransactionType.refund => 'Reembolso · $dst',
      TransactionType.transfer => '$src → $dst',
      TransactionType.creditPayment => 'Pago TDC · $src → $dst',
      TransactionType.adjustment =>
        transaction.destinationAccountId != null ||
                transaction.destinationPocketId != null
            ? dst
            : src,
    };
  }
}

class _AmountLabel extends StatelessWidget {
  final TransactionEntity transaction;

  const _AmountLabel({required this.transaction});

  @override
  Widget build(BuildContext context) {
    final isPositiveAdjustment = transaction.destinationAccountId != null ||
        transaction.destinationPocketId != null;
    final (prefix, color) = switch (transaction.type) {
      TransactionType.expense => ('-', AppColors.iceCoral),
      TransactionType.income => ('+', AppColors.iceEmerald),
      TransactionType.refund => ('+', AppColors.iceBlue),
      TransactionType.transfer => ('', AppColors.iceTextSoft),
      TransactionType.creditPayment => ('', AppColors.iceLavender),
      TransactionType.adjustment => isPositiveAdjustment
          ? ('+', AppColors.iceMint)
          : ('-', AppColors.iceCoral),
    };

    return MoneyText(
      transaction.amountCents,
      prefix: prefix,
      compactZeroDecimals: true,
      style: AppTypography.titleMedium.copyWith(
        fontSize: 15,
        color: color,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
