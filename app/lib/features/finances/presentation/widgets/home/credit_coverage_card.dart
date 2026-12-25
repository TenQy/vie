import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../domain/entities/finances_summary_entity.dart';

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
    final statusColor = isCovered ? AppColors.success : AppColors.error;
    final usageRatio = summary.totalCreditLimitCents > 0
        ? (summary.totalCreditDebtCents / summary.totalCreditLimitCents)
            .clamp(0.0, 1.0)
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isCovered ? LucideIcons.shieldCheck : LucideIcons.alertTriangle,
                size: 18,
                color: statusColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Respaldo de crédito',
                  style: AppTypography.titleMedium,
                ),
              ),
              Text(
                isCovered
                    ? 'Cubierto (+${MoneyFormatter.format(delta, compactZeroDecimals: true)})'
                    : 'Faltan ${MoneyFormatter.format(delta.abs(), compactZeroDecimals: true)}',
                style: AppTypography.labelSmall.copyWith(color: statusColor, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: usageRatio,
              minHeight: 7,
              backgroundColor: AppColors.surfaceElevated,
              valueColor: AlwaysStoppedAnimation<Color>(
                usageRatio > 0.7 ? AppColors.error : AppColors.legs,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Apartado: ${MoneyFormatter.format(summary.creditBackingCents, compactZeroDecimals: true)}',
                style: AppTypography.bodyMedium,
              ),
              Text(
                'Disponible: ${MoneyFormatter.format(summary.availableCreditCents, compactZeroDecimals: true)}',
                style: AppTypography.bodyMedium,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
