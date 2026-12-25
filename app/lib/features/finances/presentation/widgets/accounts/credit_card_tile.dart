import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/widgets/money_text.dart';
import '../../../domain/entities/account_entity.dart';
import '../../utils/finances_visuals.dart';
import 'account_glass_surface.dart';

/// Physical-style frosted credit card tile with a blended watermark icon.
class CreditCardTile extends StatelessWidget {
  final AccountEntity card;
  final VoidCallback onTap;
  final VoidCallback onPay;

  const CreditCardTile({
    super.key,
    required this.card,
    required this.onTap,
    required this.onPay,
  });

  @override
  Widget build(BuildContext context) {
    final accent = FinancesVisuals.parseColor(card.colorHex);
    final limit = card.creditLimitCents ?? 0;
    final ratio = card.creditUtilization.clamp(0.0, 1.0);

    return GestureDetector(
      onTap: onTap,
      child: AccountGlassSurface(
        accent: accent,
        watermarkIcon: LucideIcons.creditCard,
        gradientStrength: 0.25,
        padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            'Crédito',
                            style: AppTypography.labelSmall.copyWith(
                              color: accent.withValues(alpha: 0.92),
                              letterSpacing: 0.25,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        card.name,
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
                const SizedBox(width: 6),
                Icon(
                  LucideIcons.chevronRight,
                  size: 16,
                  color: AppColors.iceTextMuted.withValues(alpha: 0.8),
                ),
              ],
            ),
            const SizedBox(height: 14),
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
            MoneyText(
              card.availableCreditCents,
              prefix: 'Disponible ',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.iceTextSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
