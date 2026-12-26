import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/money_text.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/account_glass_surface.dart';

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
    return AccountGlassSurface(
      accent: accent,
      watermarkIcon: FinancesVisuals.iconForKey(account.iconKey),
      borderRadius: 24,
      gradientStrength: 0.24,
      padding: const EdgeInsets.all(20),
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

    final netTotal = debitTotal + pocketsTotal - debtTotal;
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
                color: AppColors.iceMint,
              ),
            ),
            if (creditCards.isNotEmpty)
              Expanded(
                child: _SubMetric(
                  label: 'Deuda TDC',
                  cents: debtTotal,
                  color: AppColors.iceDebtAmber,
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
        if (creditCards.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            height: 0.7,
            color: AppColors.frostMist.withValues(alpha: 0.12),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total neto',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.iceTextMuted,
                ),
              ),
              MoneyText(
                netTotal,
                compactZeroDecimals: true,
                style: AppTypography.titleMedium.copyWith(
                  color: netTotal < 0
                      ? AppColors.iceCoral
                      : AppColors.iceTextPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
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
                  color: AppColors.iceMint,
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
      statementDay: account.statementDay,
      paymentDueDay: account.paymentDueDay,
    );
  }
}

class _CreditMetricBlock extends StatelessWidget {
  final String label;
  final int debtCents;
  final int limitCents;
  final double ratio;
  final Color accent;
  final int? statementDay;
  final int? paymentDueDay;

  const _CreditMetricBlock({
    required this.label,
    required this.debtCents,
    required this.limitCents,
    required this.ratio,
    required this.accent,
    this.statementDay,
    this.paymentDueDay,
  });

  @override
  Widget build(BuildContext context) {
    final cycleParts = <String>[
      if (statementDay != null) 'Corte día $statementDay',
      if (paymentDueDay != null) 'Pago día $paymentDueDay',
    ];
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
            color: AppColors.iceDebtAmber,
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
              ratio > 0.75 ? AppColors.iceCoral : accent,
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
        if (cycleParts.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            height: 0.7,
            color: AppColors.frostMist.withValues(alpha: 0.12),
          ),
          const SizedBox(height: 8),
          Text(
            cycleParts.join(' · '),
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.iceTextSoft,
              fontSize: 11.5,
            ),
          ),
        ],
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
