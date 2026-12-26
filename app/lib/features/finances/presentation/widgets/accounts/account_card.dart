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
    final debitTotal = debitCards.fold(0, (s, c) => s + c.balanceCents);
    final creditDebt = creditCards.fold(0, (s, c) => s + c.balanceCents);
    final headerBalance = account.isInstitution
        ? (debitCards.isNotEmpty
            ? debitTotal + pocketsTotal - creditDebt
            : (creditCards.isNotEmpty ? creditDebt : null))
        : (pocketsTotal > 0
            ? account.balanceCents + pocketsTotal
            : account.balanceCents);
    final headerIsDebt =
        account.isInstitution && debitCards.isEmpty && creditCards.isNotEmpty;
    final headerIsNegative =
        account.isInstitution && headerBalance != null && headerBalance < 0;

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
                          : (headerIsNegative
                              ? AppColors.iceCoral
                              : AppColors.iceTextPrimary),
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
          ? 'Neto · ${MoneyFormatter.format(pocketsTotal, compactZeroDecimals: true)} apartados'
          : 'Neto';
    }
    final normalizedName = account.name.trim().toLowerCase();
    final sameAsType = normalizedName == account.type.label.toLowerCase() ||
        (account.isDebit && normalizedName == 'debito');
    if (pocketsTotal > 0) {
      final freeLabel =
          '${MoneyFormatter.format(account.balanceCents, compactZeroDecimals: true)} libre';
      final pocketsLabel =
          '${MoneyFormatter.format(pocketsTotal, compactZeroDecimals: true)} apartados';
      return 'Total · $freeLabel · $pocketsLabel';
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
    final hasLimit =
        card.isCredit && card.creditLimitCents != null && card.creditLimitCents! > 0;
    final usage = hasLimit
        ? (card.balanceCents / card.creditLimitCents!).clamp(0.0, 1.0)
        : 0.0;
    final dueHint = card.isCredit ? _upcomingCreditHint(card) : null;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(2, 6, 2, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  card.isCredit ? LucideIcons.creditCard : LucideIcons.wallet,
                  size: 14,
                  color: accent.withValues(alpha: 0.9),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        card.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.iceTextSoft,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (dueHint != null)
                        Text(
                          dueHint,
                          style: AppTypography.labelSmall.copyWith(
                            fontSize: 10,
                            color: AppColors.iceDebtAmber.withValues(alpha: 0.9),
                          ),
                        ),
                    ],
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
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
            if (hasLimit) ...[
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(left: 23),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: usage,
                    minHeight: 2.5,
                    backgroundColor: Colors.white.withValues(alpha: 0.08),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      usage >= 0.85 ? AppColors.iceCoral : accent,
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

  String? _upcomingCreditHint(AccountEntity card) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    int? daysUntil(int? targetDay) {
      if (targetDay == null || targetDay < 1 || targetDay > 31) return null;
      final daysInThisMonth = DateTime(today.year, today.month + 1, 0).day;
      var candidate = DateTime(
        today.year,
        today.month,
        targetDay.clamp(1, daysInThisMonth),
      );
      if (candidate.isBefore(today)) {
        final nextMonthDays = DateTime(today.year, today.month + 2, 0).day;
        candidate = DateTime(
          today.year,
          today.month + 1,
          targetDay.clamp(1, nextMonthDays),
        );
      }
      return candidate.difference(today).inDays;
    }

    if (card.balanceCents > 0) {
      final due = daysUntil(card.paymentDueDay);
      if (due != null && due <= 5) {
        return due == 0
            ? 'Pago hoy'
            : (due == 1 ? 'Pago mañana' : 'Pago en $due días');
      }
    }
    final cut = daysUntil(card.statementDay);
    if (cut != null && cut <= 3) {
      return cut == 0
          ? 'Corte hoy'
          : (cut == 1 ? 'Corte mañana' : 'Corte en $cut días');
    }
    return null;
  }
}
