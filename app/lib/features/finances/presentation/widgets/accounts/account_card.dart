import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/utils/money_formatter.dart';
import 'package:vie/core/widgets/money_text.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/account_glass_surface.dart';

/// Clean tappable crystal account card with a blended watermark icon.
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
      child: AccountGlassSurface(
        accent: accent,
        watermarkIcon: FinancesVisuals.iconForKey(account.iconKey),
        padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_subtitle(pocketsTotal, headerIsDebt) case final sub?) ...[
                        Text(
                          sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelSmall.copyWith(
                            color: accent.withValues(alpha: 0.92),
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.25,
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],
                      Text(
                        account.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleLarge.copyWith(
                          fontSize: 18,
                          color: AppColors.iceTextPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (headerBalance != null) ...[
                  MoneyText(
                    headerBalance,
                    style: AppTypography.titleLarge.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: headerIsDebt
                          ? AppColors.iceDebtAmber
                          : AppColors.iceTextPrimary,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Icon(
                  LucideIcons.chevronRight,
                  size: 16,
                  color: AppColors.iceTextMuted.withValues(alpha: 0.8),
                ),
              ],
            ),
            if (linkedCards.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(top: 14, bottom: 6),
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

  String? _subtitle(int pocketsTotal, bool isDebtOnly) {
    if (account.isInstitution) {
      if (linkedCards.isEmpty) return 'Sin tarjetas';
      if (isDebtOnly) return 'Crédito · Deuda';
      return pocketsTotal > 0
          ? 'Libre · ${MoneyFormatter.format(pocketsTotal, compactZeroDecimals: true)} apartados'
          : 'Banco / App';
    }
    final normalizedName = account.name.trim().toLowerCase();
    final sameAsType = normalizedName == account.type.label.toLowerCase() ||
        (account.isDebit && normalizedName == 'debito');
    if (pocketsTotal > 0) {
      final pocketsLabel =
          '${MoneyFormatter.format(pocketsTotal, compactZeroDecimals: true)} apartados';
      return sameAsType ? pocketsLabel : '${account.type.label} · $pocketsLabel';
    }
    return sameAsType ? null : account.type.label;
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
        padding: const EdgeInsets.fromLTRB(2, 6, 2, 6),
        child: Row(
          children: [
            Icon(
              card.isCredit ? LucideIcons.creditCard : LucideIcons.wallet,
              size: 14,
              color: accent.withValues(alpha: 0.9),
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
                    ? AppColors.iceDebtAmber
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
