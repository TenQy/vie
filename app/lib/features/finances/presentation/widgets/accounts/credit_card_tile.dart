import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/widgets/money_text.dart';
import '../../../domain/entities/account_entity.dart';
import '../../utils/finances_visuals.dart';

/// Physical-style frosted credit card tile matching AccountPreviewCard.
class CreditCardTile extends StatelessWidget {
  final AccountEntity card;
  final VoidCallback onEdit;
  final VoidCallback onAdjust;
  final VoidCallback onPay;

  const CreditCardTile({
    super.key,
    required this.card,
    required this.onEdit,
    required this.onAdjust,
    required this.onPay,
  });

  @override
  Widget build(BuildContext context) {
    final accent = FinancesVisuals.parseColor(card.colorHex);
    final limit = card.creditLimitCents ?? 0;
    final ratio = card.creditUtilization.clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.24),
            const Color(0xFF0F1928).withValues(alpha: 0.88),
          ],
        ),
        border: Border.all(
          color: accent.withValues(alpha: 0.30),
          width: 0.85,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(LucideIcons.creditCard, color: accent, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      card.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleMedium.copyWith(
                        color: AppColors.iceTextPrimary,
                      ),
                    ),
                    Text(
                      'Crédito',
                      style: AppTypography.labelSmall.copyWith(
                        color: accent.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: onPay,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Pagar',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.iceTextPrimary,
                      fontSize: 11.5,
                    ),
                  ),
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
                  if (v == 'edit') onEdit();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'adjust', child: Text('Ajustar deuda')),
                  PopupMenuItem(value: 'edit', child: Text('Editar')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    MoneyText(
                      card.balanceCents,
                      prefix: 'Usado ',
                      style: AppTypography.bodyMedium.copyWith(
                        color: const Color(0xFFEFC999),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    MoneyText(
                      limit,
                      prefix: 'Límite ',
                      compactZeroDecimals: true,
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.iceTextMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 4.5,
                    backgroundColor: Colors.white.withValues(alpha: 0.08),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      ratio > 0.75 ? AppColors.error : accent,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: MoneyText(
                    card.availableCreditCents,
                    prefix: 'Disponible ',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.iceTextSoft,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
