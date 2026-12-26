import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/money_text.dart';
import 'package:vie/features/finances/domain/entities/finances_summary_entity.dart';
import 'package:vie/features/finances/presentation/widgets/shared/hero_glass_surface.dart';

/// Main aurora-frost summary card for the Finances home screen.
class BalanceHeroCard extends StatelessWidget {
  final FinancesSummaryEntity summary;

  const BalanceHeroCard({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final netWorthColor = summary.netWorthCents < 0
        ? AppColors.iceCoral
        : AppColors.iceTextPrimary;

    return HeroGlassSurface(
      accent: AppColors.iceBlue,
      borderRadius: 24,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Disponible libre',
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.iceBlue,
              fontSize: 12,
              letterSpacing: 0.25,
            ),
          ),
          const SizedBox(height: 4),
          MoneyText(
            summary.availableLiquidCents,
            style: AppTypography.moneyHero.copyWith(
              fontSize: 34,
              color: AppColors.iceTextPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            height: 0.7,
            color: AppColors.frostMist.withValues(alpha: 0.11),
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  label: 'Apartados',
                  cents: summary.totalPocketsCents,
                  valueColor: AppColors.iceMint,
                ),
              ),
              Expanded(
                child: _MiniStat(
                  label: 'Deuda TDC',
                  cents: summary.totalCreditDebtCents,
                  valueColor: AppColors.iceDebtAmber,
                ),
              ),
              Expanded(
                child: _MiniStat(
                  label: 'Patrimonio',
                  cents: summary.netWorthCents,
                  valueColor: netWorthColor,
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
  final int cents;
  final Color valueColor;

  const _MiniStat({
    required this.label,
    required this.cents,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: AppColors.iceTextMuted,
            fontSize: 10.5,
          ),
        ),
        const SizedBox(height: 2),
        MoneyText(
          cents,
          compactZeroDecimals: true,
          style: AppTypography.bodyLarge.copyWith(
            fontSize: 15,
            color: valueColor,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
