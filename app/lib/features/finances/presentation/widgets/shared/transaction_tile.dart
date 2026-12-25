import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../domain/entities/account_entity.dart';
import '../../../domain/entities/category_entity.dart';
import '../../../domain/entities/pocket_entity.dart';
import '../../../domain/entities/transaction_entity.dart';
import '../../utils/finances_visuals.dart';
import 'money_endpoint.dart';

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
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            _IconBadge(icon: icon, color: accentColor),
            const SizedBox(width: 12),
            Expanded(child: _TitleBlock(title: transaction.title, subtitle: _buildSubtitle())),
            const SizedBox(width: 8),
            _AmountLabel(transaction: transaction),
          ],
        ),
      ),
    );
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
            ? 'Ajuste + · $dst'
            : 'Ajuste − · $src',
    };
  }
}

class _IconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _IconBadge({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 19),
    );
  }
}

class _TitleBlock extends StatelessWidget {
  final String title;
  final String subtitle;

  const _TitleBlock({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _AmountLabel extends StatelessWidget {
  final TransactionEntity transaction;

  const _AmountLabel({required this.transaction});

  @override
  Widget build(BuildContext context) {
    final (sign, color) = switch (transaction.type) {
      TransactionType.expense => ('-', AppColors.error),
      TransactionType.income => ('+', AppColors.success),
      TransactionType.refund => ('+', AppColors.secondary),
      TransactionType.transfer => ('', AppColors.primary),
      TransactionType.creditPayment => ('', AppColors.legs),
      TransactionType.adjustment => ('±', AppColors.warning),
    };

    final formatted = MoneyFormatter.format(
      transaction.amountCents,
      compactZeroDecimals: true,
    );

    return Text(
      '$sign$formatted',
      style: AppTypography.titleMedium.copyWith(
        color: color,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
