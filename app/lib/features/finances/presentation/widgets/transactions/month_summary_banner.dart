import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/date_helpers.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../domain/entities/finances_summary_entity.dart';

class MonthSummaryBanner extends StatelessWidget {
  final DateTime month;
  final FinancesSummaryEntity summary;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;

  const MonthSummaryBanner({
    super.key,
    required this.month,
    required this.summary,
    required this.onPreviousMonth,
    required this.onNextMonth,
  });

  @override
  Widget build(BuildContext context) {
    final netColor =
        summary.monthNetFlowCents >= 0 ? AppColors.success : AppColors.error;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: onPreviousMonth,
                icon: const Icon(LucideIcons.chevronLeft, size: 20),
              ),
              Text(
                DateHelpers.formatMonthYear(month),
                style: AppTypography.titleMedium,
              ),
              IconButton(
                onPressed: onNextMonth,
                icon: const Icon(LucideIcons.chevronRight, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _FlowCol(
                  label: 'Ingresos',
                  value: MoneyFormatter.format(
                    summary.monthIncomeCents,
                    compactZeroDecimals: true,
                  ),
                  color: AppColors.success,
                ),
              ),
              Expanded(
                child: _FlowCol(
                  label: 'Gasto neto',
                  value: MoneyFormatter.format(
                    summary.monthExpenseCents,
                    compactZeroDecimals: true,
                  ),
                  color: AppColors.error,
                ),
              ),
              Expanded(
                child: _FlowCol(
                  label: 'Balance',
                  value: MoneyFormatter.format(
                    summary.monthNetFlowCents,
                    compactZeroDecimals: true,
                    showSign: true,
                  ),
                  color: netColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FlowCol extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _FlowCol({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.bodyLarge.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
