import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/widgets/money_text.dart';
import '../../../domain/entities/account_entity.dart';
import '../../../domain/entities/pocket_entity.dart';
import '../../utils/finances_visuals.dart';

/// Clean tappable crystal account card without overflow menus.
///
/// Opens AccountDetailScreen on tap; optionally previews linked cards & pockets.
class AccountCard extends StatelessWidget {
  final AccountEntity account;
  final List<AccountEntity> linkedCards;
  final List<PocketEntity> linkedPockets;
  final VoidCallback onTap;
  final ValueChanged<AccountEntity>? onPayCard;
  final ValueChanged<AccountEntity>? onTapCard;

  const AccountCard({
    super.key,
    required this.account,
    this.linkedCards = const [],
    this.linkedPockets = const [],
    required this.onTap,
    this.onPayCard,
    this.onTapCard,
  });

  @override
  Widget build(BuildContext context) {
    final accent = FinancesVisuals.parseColor(account.colorHex);
    final debitCards = linkedCards.where((c) => c.isDebit).toList();
    final creditCards = linkedCards.where((c) => c.isCredit).toList();
    final pocketsTotal = linkedPockets.fold(0, (s, p) => s + p.balanceCents);
    final headerBalance = account.isInstitution
        ? (debitCards.isNotEmpty
            ? debitCards.fold(0, (s, c) => s + c.balanceCents)
            : (creditCards.isNotEmpty
                ? creditCards.fold(0, (s, c) => s + c.balanceCents)
                : null))
        : account.balanceCents;
    final headerIsDebt =
        account.isInstitution && debitCards.isEmpty && creditCards.isNotEmpty;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accent.withValues(alpha: 0.20),
              const Color(0xFF0F1928).withValues(alpha: 0.86),
            ],
          ),
          border: Border.all(
            color: accent.withValues(alpha: 0.26),
            width: 0.85,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    FinancesVisuals.iconForKey(account.iconKey),
                    color: accent,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        account.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleMedium.copyWith(
                          color: AppColors.iceTextPrimary,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        _subtitle(pocketsTotal, headerIsDebt),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelSmall.copyWith(
                          color: accent.withValues(alpha: 0.88),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                if (headerBalance != null) ...[
                  MoneyText(
                    headerBalance,
                    style: AppTypography.titleMedium.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: headerIsDebt
                          ? const Color(0xFFEFC999)
                          : AppColors.iceTextPrimary,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                const Icon(
                  LucideIcons.chevronRight,
                  size: 17,
                  color: AppColors.iceTextMuted,
                ),
              ],
            ),
            if (linkedCards.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 6),
                child: Divider(
                  height: 1,
                  thickness: 0.6,
                  color: AppColors.frostMist.withValues(alpha: 0.10),
                ),
              ),
              for (final card in linkedCards)
                _NestedCardRow(
                  card: card,
                  onTap: () => onTapCard?.call(card),
                  onPay: card.isCredit ? () => onPayCard?.call(card) : null,
                ),
            ],
          ],
        ),
      ),
    );
  }

  String _subtitle(int pocketsTotal, bool isDebtOnly) {
    if (account.isInstitution) {
      if (linkedCards.isEmpty) return 'Sin tarjetas aún';
      if (isDebtOnly) return 'Crédito · Deuda';
      return pocketsTotal > 0
          ? 'Libre · \$${pocketsTotal ~/ 100} apartados'
          : 'Banco / App';
    }
    return pocketsTotal > 0
        ? '${account.type.label} · \$${pocketsTotal ~/ 100} apartados'
        : account.type.label;
  }
}

class _NestedCardRow extends StatelessWidget {
  final AccountEntity card;
  final VoidCallback onTap;
  final VoidCallback? onPay;

  const _NestedCardRow({
    required this.card,
    required this.onTap,
    this.onPay,
  });

  @override
  Widget build(BuildContext context) {
    final accent = FinancesVisuals.parseColor(card.colorHex);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 2, 6),
        child: Row(
          children: [
            Icon(
              card.isCredit ? LucideIcons.creditCard : LucideIcons.wallet,
              size: 14,
              color: accent,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                card.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.iceTextSoft,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            MoneyText(
              card.balanceCents,
              compactZeroDecimals: true,
              style: AppTypography.bodyMedium.copyWith(
                color: card.isCredit
                    ? const Color(0xFFEFC999)
                    : AppColors.iceTextPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (onPay != null) ...[
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onPay,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Pagar',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.iceTextPrimary,
                      fontSize: 10.5,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
