import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/widgets/money_text.dart';
import '../../../domain/entities/account_entity.dart';
import '../../../domain/entities/pocket_entity.dart';
import '../../utils/finances_visuals.dart';

/// Sleek crystal account card matching the live preview from the account sheet.
///
/// Optionally displays linked credit cards and pockets nestled directly underneath.
class AccountCard extends StatelessWidget {
  final AccountEntity account;
  final List<AccountEntity> linkedCards;
  final List<PocketEntity> linkedPockets;
  final VoidCallback onEdit;
  final VoidCallback onAdjust;
  final VoidCallback? onAddCreditCard;
  final VoidCallback? onAddPocket;
  final ValueChanged<AccountEntity>? onPayCard;
  final ValueChanged<AccountEntity>? onEditCard;
  final ValueChanged<PocketEntity>? onEditPocket;

  const AccountCard({
    super.key,
    required this.account,
    this.linkedCards = const [],
    this.linkedPockets = const [],
    required this.onEdit,
    required this.onAdjust,
    this.onAddCreditCard,
    this.onAddPocket,
    this.onPayCard,
    this.onEditCard,
    this.onEditPocket,
  });

  @override
  Widget build(BuildContext context) {
    final accent = FinancesVisuals.parseColor(account.colorHex);
    final hasNested = linkedCards.isNotEmpty || linkedPockets.isNotEmpty;
    final pocketsTotal = linkedPockets.fold(0, (s, p) => s + p.balanceCents);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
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
                      pocketsTotal > 0
                          ? '${account.type.label} · ${_compactShort(pocketsTotal)} apartados'
                          : account.type.label,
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
              MoneyText(
                account.balanceCents,
                style: AppTypography.titleMedium.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.iceTextPrimary,
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(
                  LucideIcons.moreVertical,
                  size: 17,
                  color: AppColors.iceTextMuted,
                ),
                color: AppColors.iceDialogSurface,
                onSelected: (v) {
                  if (v == 'adjust') onAdjust();
                  if (v == 'add_credit') onAddCreditCard?.call();
                  if (v == 'add_pocket') onAddPocket?.call();
                  if (v == 'edit') onEdit();
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'adjust',
                    child: Text('Ajustar saldo'),
                  ),
                  if (onAddCreditCard != null)
                    const PopupMenuItem(
                      value: 'add_credit',
                      child: Text('Agregar tarjeta de crédito'),
                    ),
                  if (onAddPocket != null)
                    const PopupMenuItem(
                      value: 'add_pocket',
                      child: Text('Agregar apartado'),
                    ),
                  const PopupMenuItem(value: 'edit', child: Text('Editar')),
                ],
              ),
            ],
          ),
          if (hasNested) ...[
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 8, right: 6),
              child: Divider(
                height: 1,
                thickness: 0.6,
                color: AppColors.frostMist.withValues(alpha: 0.10),
              ),
            ),
            for (final card in linkedCards)
              _NestedCreditRow(
                card: card,
                onPay: () => onPayCard?.call(card),
                onTap: () => onEditCard?.call(card),
              ),
            for (final pocket in linkedPockets)
              _NestedPocketRow(
                pocket: pocket,
                onTap: () => onEditPocket?.call(pocket),
              ),
          ],
        ],
      ),
    );
  }

  String _compactShort(int cents) {
    final pesos = cents ~/ 100;
    return '\$$pesos';
  }
}

class _NestedCreditRow extends StatelessWidget {
  final AccountEntity card;
  final VoidCallback onPay;
  final VoidCallback onTap;

  const _NestedCreditRow({
    required this.card,
    required this.onPay,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = FinancesVisuals.parseColor(card.colorHex);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 8, 6),
        child: Row(
          children: [
            Icon(LucideIcons.creditCard, size: 15, color: accent),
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
                color: const Color(0xFFEFC999),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 10),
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
        ),
      ),
    );
  }
}

class _NestedPocketRow extends StatelessWidget {
  final PocketEntity pocket;
  final VoidCallback onTap;

  const _NestedPocketRow({required this.pocket, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final accent = FinancesVisuals.parseColor(pocket.colorHex);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 8, 6),
        child: Row(
          children: [
            Icon(
              pocket.isCreditBacking
                  ? LucideIcons.shieldCheck
                  : LucideIcons.piggyBank,
              size: 15,
              color: accent,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                pocket.isCreditBacking
                    ? '${pocket.name} · Respaldo'
                    : pocket.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.iceTextSoft,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            MoneyText(
              pocket.balanceCents,
              compactZeroDecimals: true,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.iceTextPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
