import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/widgets/money_text.dart';
import '../../../domain/entities/pocket_entity.dart';
import '../../utils/finances_visuals.dart';
import 'account_glass_surface.dart';

/// Glass pocket card with blended watermark icon and no overflow menu.
class PocketCard extends StatelessWidget {
  final PocketEntity pocket;
  final String parentAccountName;
  final VoidCallback onEdit;
  final VoidCallback onAdjust;

  const PocketCard({
    super.key,
    required this.pocket,
    required this.parentAccountName,
    required this.onEdit,
    required this.onAdjust,
  });

  @override
  Widget build(BuildContext context) {
    final accent = FinancesVisuals.parseColor(pocket.colorHex);
    final progress = pocket.goalProgress;
    final subtitle = pocket.isCreditBacking
        ? '$parentAccountName · Respaldo TDC'
        : parentAccountName;

    return GestureDetector(
      onTap: onEdit,
      child: AccountGlassSurface(
        accent: accent,
        watermarkIcon: pocket.isCreditBacking
            ? LucideIcons.shieldCheck
            : LucideIcons.piggyBank,
        gradientStrength: 0.18,
        padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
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
                            width: 6.5,
                            height: 6.5,
                            decoration: BoxDecoration(
                              color: accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.labelSmall.copyWith(
                                color: accent.withValues(alpha: 0.9),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        pocket.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleMedium.copyWith(
                          color: AppColors.iceTextPrimary,
                          fontSize: 16.5,
                        ),
                      ),
                    ],
                  ),
                ),
                MoneyText(
                  pocket.balanceCents,
                  style: AppTypography.titleMedium.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.iceTextPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: onAdjust,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Icon(
                      LucideIcons.slidersHorizontal,
                      size: 13,
                      color: AppColors.iceTextSoft,
                    ),
                  ),
                ),
              ],
            ),
            if (progress != null && pocket.goalCents != null) ...[
              const SizedBox(height: 11),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 4,
                  backgroundColor: Colors.white.withValues(alpha: 0.08),
                  valueColor: AlwaysStoppedAnimation<Color>(accent),
                ),
              ),
              const SizedBox(height: 5),
              MoneyText(
                pocket.goalCents!,
                prefix: 'Meta ',
                compactZeroDecimals: true,
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.iceTextMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
