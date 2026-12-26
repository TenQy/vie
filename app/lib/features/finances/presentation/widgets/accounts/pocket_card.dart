import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/money_text.dart';
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/account_glass_surface.dart';

/// Glass pocket card with blended watermark icon navigating to pocket detail.
class PocketCard extends StatelessWidget {
  final PocketEntity pocket;
  final String parentAccountName;
  final VoidCallback onTap;

  const PocketCard({
    super.key,
    required this.pocket,
    required this.parentAccountName,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = FinancesVisuals.parseColor(pocket.colorHex);
    final progress = pocket.goalProgress;
    final normParent = parentAccountName.trim().toLowerCase();
    final isGenericParent =
        normParent == 'débito' || normParent == 'debito';
    final String? subtitle = switch ((isGenericParent, pocket.isCreditBacking)) {
      (true, true) => 'Respaldo TDC',
      (true, false) => null,
      (false, true) => '$parentAccountName · Respaldo TDC',
      (false, false) => parentAccountName,
    };

    return GestureDetector(
      onTap: onTap,
      child: AccountGlassSurface(
        accent: accent,
        watermarkIcon: FinancesVisuals.iconForKey(pocket.iconKey),
        gradientStrength: 0.18,
        padding: const EdgeInsets.fromLTRB(18, 15, 16, 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (subtitle != null) ...[
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelSmall.copyWith(
                            color: accent.withValues(alpha: 0.9),
                          ),
                        ),
                        const SizedBox(height: 3),
                      ],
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
