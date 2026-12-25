import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/widgets/money_text.dart';
import '../../../domain/entities/account_entity.dart';
import '../../../domain/entities/pocket_entity.dart';
import '../../utils/finances_visuals.dart';

/// Smart hero card adapted to institution, debit/cash/prepaid, or credit account.
class AccountDetailHero extends StatelessWidget {
  final AccountEntity account;
  final List<AccountEntity> childCards;
  final List<PocketEntity> pockets;

  const AccountDetailHero({
    super.key,
    required this.account,
    this.childCards = const [],
    this.pockets = const [],
  });

  @override
  Widget build(BuildContext context) {
    final accent = FinancesVisuals.parseColor(account.colorHex);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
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
          width: 0.9,
        ),
      ),
      child: _buildBody(accent),
    );
  }

  Widget _buildBody(Color accent) {
    if (account.isInstitution) return _buildInstitutionBody(accent);
    if (account.isCredit) return _buildCreditBody(accent);
    return _buildLiquidBody(accent);
  }

  Widget _buildInstitutionBody(Color accent) {
    final debitCards = childCards.where((c) => c.isDebit).toList();
    final creditCards = childCards.where((c) => c.isCredit).toList();
    if (debitCards.isEmpty && creditCards.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            account.type.label,
            style: AppTypography.labelSmall.copyWith(color: accent),
          ),
          const SizedBox(height: 6),
          Text(
            'Agrega tu tarjeta de débito o crédito',
            style: AppTypography.titleMedium.copyWith(
              color: AppColors.iceTextSoft,
            ),
          ),
        ],
      );
    }

    final debitTotal = debitCards.fold(0, (s, c) => s + c.balanceCents);
    final pocketsTotal = pockets.fold(0, (s, p) => s + p.balanceCents);
    final debtTotal = creditCards.fold(0, (s, c) => s + c.balanceCents);
    final limitTotal =
        creditCards.fold(0, (s, c) => s + (c.creditLimitCents ?? 0));

    if (debitCards.isEmpty) {
      final ratio =
          limitTotal > 0 ? (debtTotal / limitTotal).clamp(0.0, 1.0) : 0.0;
      return _CreditMetricBlock(
        label: 'Deuda total',
        debtCents: debtTotal,
        limitCents: limitTotal,
        ratio: ratio,
        accent: accent,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Saldo libre',
          style: AppTypography.labelSmall.copyWith(color: accent),
        ),
        const SizedBox(height: 4),
        MoneyText(
          debitTotal,
          style: AppTypography.moneyHero.copyWith(
            color: AppColors.iceTextPrimary,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _SubMetric(
                label: 'Apartados',
                cents: pocketsTotal,
                color: AppColors.success,
              ),
            ),
            if (creditCards.isNotEmpty)
              Expanded(
                child: _SubMetric(
                  label: 'Deuda TDC',
                  cents: debtTotal,
                  color: const Color(0xFFEFC999),
                ),
              )
            else
              Expanded(
                child: _SubMetric(
                  label: 'Total',
                  cents: debitTotal + pocketsTotal,
                  color: AppColors.iceTextPrimary,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildLiquidBody(Color accent) {
    final pocketsTotal = pockets.fold(0, (s, p) => s + p.balanceCents);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          account.isCash ? 'Saldo en efectivo' : 'Saldo disponible',
          style: AppTypography.labelSmall.copyWith(color: accent),
        ),
        const SizedBox(height: 4),
        MoneyText(
          account.balanceCents,
          style: AppTypography.moneyHero.copyWith(
            color: AppColors.iceTextPrimary,
          ),
        ),
        if (pocketsTotal > 0) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _SubMetric(
                  label: 'Apartados',
                  cents: pocketsTotal,
                  color: AppColors.success,
                ),
              ),
              Expanded(
                child: _SubMetric(
                  label: 'Total',
                  cents: account.balanceCents + pocketsTotal,
                  color: AppColors.iceTextPrimary,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildCreditBody(Color accent) {
    final limit = account.creditLimitCents ?? 0;
    final ratio = account.creditUtilization.clamp(0.0, 1.0);
    return _CreditMetricBlock(
      label: 'Deuda actual',
      debtCents: account.balanceCents,
      limitCents: limit,
      ratio: ratio,
      accent: accent,
    );
  }
}

class _CreditMetricBlock extends StatelessWidget {
  final String label;
  final int debtCents;
  final int limitCents;
  final double ratio;
  final Color accent;

  const _CreditMetricBlock({
    required this.label,
    required this.debtCents,
    required this.limitCents,
    required this.ratio,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(color: accent),
        ),
        const SizedBox(height: 4),
        MoneyText(
          debtCents,
          style: AppTypography.moneyHero.copyWith(
            color: const Color(0xFFEFC999),
          ),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 5,
            backgroundColor: Colors.white.withValues(alpha: 0.08),
            valueColor: AlwaysStoppedAnimation<Color>(
              ratio > 0.75 ? AppColors.error : accent,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            MoneyText(
              limitCents - debtCents,
              prefix: 'Disponible ',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.iceTextSoft,
              ),
            ),
            MoneyText(
              limitCents,
              prefix: 'Límite ',
              compactZeroDecimals: true,
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.iceTextMuted,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SubMetric extends StatelessWidget {
  final String label;
  final int cents;
  final Color color;

  const _SubMetric({
    required this.label,
    required this.cents,
    required this.color,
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
          ),
        ),
        const SizedBox(height: 2),
        MoneyText(
          cents,
          compactZeroDecimals: true,
          style: AppTypography.titleMedium.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
