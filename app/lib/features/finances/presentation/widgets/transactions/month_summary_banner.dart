import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/date_helpers.dart';
import '../../../../../core/widgets/money_text.dart';
import '../../../domain/entities/finances_summary_entity.dart';
import '../accounts/account_glass_surface.dart';

/// Frosted crystal hero card summarizing the selected month's cash flow.
class MonthSummaryBanner extends StatelessWidget {
  final DateTime month;
  final FinancesSummaryEntity summary;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final VoidCallback onOpenBreakdown;

  const MonthSummaryBanner({
    super.key,
    required this.month,
    required this.summary,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onOpenBreakdown,
  });

  @override
  Widget build(BuildContext context) {
    final isPositive = summary.monthNetFlowCents >= 0;
    final netColor = isPositive ? AppColors.iceMint : AppColors.iceCoral;

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onOpenBreakdown();
      },
      child: AccountGlassSurface(
        accent: AppColors.iceBlue,
        watermarkIcon: LucideIcons.chartPie,
        borderRadius: 24,
        gradientStrength: 0.22,
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _MonthChevron(
                  icon: LucideIcons.chevronLeft,
                  onTap: onPreviousMonth,
                ),
                Expanded(
                  child: Text(
                    DateHelpers.formatMonthYear(month),
                    textAlign: TextAlign.center,
                    style: AppTypography.bodyLarge.copyWith(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.iceTextSoft,
                    ),
                  ),
                ),
                _MonthChevron(
                  icon: LucideIcons.chevronRight,
                  onTap: onNextMonth,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Balance del mes',
              textAlign: TextAlign.center,
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.iceTextMuted,
              ),
            ),
            const SizedBox(height: 2),
            Center(
              child: MoneyText(
                summary.monthNetFlowCents,
                showSign: true,
                style: AppTypography.moneyHero.copyWith(
                  fontSize: 32,
                  color: netColor,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _FlowMetric(
                    label: 'Ingresos',
                    cents: summary.monthIncomeCents,
                    color: AppColors.iceEmerald,
                    prefix: '+',
                  ),
                ),
                Container(
                  width: 0.7,
                  height: 28,
                  color: AppColors.frostMist.withValues(alpha: 0.12),
                ),
                Expanded(
                  child: _FlowMetric(
                    label: 'Gasto neto',
                    cents: summary.monthExpenseCents,
                    color: AppColors.iceCoral,
                    prefix: '-',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              height: 0.7,
              color: AppColors.frostMist.withValues(alpha: 0.10),
            ),
            const SizedBox(height: 9),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  LucideIcons.chartPie,
                  size: 13,
                  color: AppColors.iceBlue,
                ),
                const SizedBox(width: 6),
                Text(
                  'Ver desglose por categoría',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11.5,
                    color: AppColors.iceBlue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(
                  LucideIcons.chevronRight,
                  size: 13,
                  color: AppColors.iceBlue,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthChevron extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MonthChevron({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: 19, color: AppColors.iceTextSoft),
      ),
    );
  }
}

class _FlowMetric extends StatelessWidget {
  final String label;
  final int cents;
  final Color color;
  final String prefix;

  const _FlowMetric({
    required this.label,
    required this.cents,
    required this.color,
    required this.prefix,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: AppColors.iceTextMuted,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 2),
        MoneyText(
          cents,
          prefix: cents == 0 ? '' : prefix,
          compactZeroDecimals: true,
          style: AppTypography.titleMedium.copyWith(
            color: cents == 0 ? AppColors.iceTextSoft : color,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ],
    );
  }
}
