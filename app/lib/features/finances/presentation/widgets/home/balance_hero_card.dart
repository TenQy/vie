import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../domain/entities/finances_summary_entity.dart';

class BalanceHeroCard extends StatelessWidget {
  final FinancesSummaryEntity summary;

  const BalanceHeroCard({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF132238), Color(0xFF182A46)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Disponible libre',
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.secondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            MoneyFormatter.format(summary.availableLiquidCents),
            style: AppTypography.displayMedium.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  label: 'Apartados',
                  value: MoneyFormatter.format(
                    summary.totalPocketsCents,
                    compactZeroDecimals: true,
                  ),
                  valueColor: AppColors.success,
                ),
              ),
              Expanded(
                child: _MiniStat(
                  label: 'Deuda TDC',
                  value: MoneyFormatter.format(
                    summary.totalCreditDebtCents,
                    compactZeroDecimals: true,
                  ),
                  valueColor: AppColors.warning,
                ),
              ),
              Expanded(
                child: _MiniStat(
                  label: 'Patrimonio',
                  value: MoneyFormatter.format(
                    summary.netWorthCents,
                    compactZeroDecimals: true,
                  ),
                  valueColor: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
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
            color: valueColor,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
