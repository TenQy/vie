import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/money_text.dart';
import 'package:vie/features/finances/domain/entities/finances_summary_entity.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/account_glass_surface.dart';

/// Frosted credit-backing status card comparing reserved pockets against TDC debt.
class CreditCoverageCard extends StatelessWidget {
  final FinancesSummaryEntity summary;

  const CreditCoverageCard({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    if (summary.totalCreditLimitCents <= 0 &&
        summary.totalCreditDebtCents <= 0) {
      return const SizedBox.shrink();
    }

    final delta = summary.creditCoverageDeltaCents;
    final isCovered = delta >= 0;
    final statusColor = isCovered ? AppColors.iceMint : AppColors.iceCoral;
    final usageRatio = summary.totalCreditLimitCents > 0
        ? (summary.totalCreditDebtCents / summary.totalCreditLimitCents)
            .clamp(0.0, 1.0)
        : 0.0;

    return AccountGlassSurface(
      accent: statusColor,
      watermarkIcon: LucideIcons.shieldCheck,
      gradientStrength: 0.14,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isCovered ? LucideIcons.shieldCheck : LucideIcons.triangleAlert,
                size: 16,
                color: statusColor,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Respaldo de crédito',
                  style: AppTypography.bodyLarge.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.iceTextPrimary,
                  ),
                ),
              ),
              MoneyText(
                isCovered ? delta : delta.abs(),
                prefix: isCovered ? 'Cubierto +' : 'Faltan ',
                compactZeroDecimals: true,
                style: AppTypography.labelSmall.copyWith(
                  color: statusColor,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: usageRatio,
              minHeight: 4.5,
              backgroundColor: Colors.white.withValues(alpha: 0.08),
              valueColor: AlwaysStoppedAnimation<Color>(
                usageRatio > 0.7 ? AppColors.iceCoral : AppColors.iceLavender,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              MoneyText(
                summary.creditBackingCents,
                prefix: 'Apartado ',
                compactZeroDecimals: true,
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.iceTextSoft,
                  fontSize: 11.5,
                ),
              ),
              MoneyText(
                summary.availableCreditCents,
                prefix: 'Disponible ',
                compactZeroDecimals: true,
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.iceTextMuted,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
