import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/utils/date_helpers.dart';
import 'package:vie/core/utils/money_formatter.dart';
import 'package:vie/core/utils/money_input_formatter.dart';
import 'package:vie/features/finances/domain/entities/balance_check.dart';

/// Large centered frosted amount input tinted by the transaction type's accent.
class HeroAmountField extends StatelessWidget {
  final TextEditingController controller;
  final Color accent;

  const HeroAmountField({
    super.key,
    required this.controller,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.12),
            Colors.white.withValues(alpha: 0.02),
          ],
        ),
        border: Border.all(
          color: accent.withValues(alpha: 0.24),
          width: 0.85,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '\$',
            style: AppTypography.moneyHero.copyWith(
              fontSize: 28,
              color: accent.withValues(alpha: 0.82),
            ),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: IntrinsicWidth(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 16),
                child: TextField(
                  controller: controller,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: const [MoneyInputFormatter()],
                  textAlign: TextAlign.start,
                  cursorColor: accent,
                  cursorWidth: 2,
                  cursorHeight: 30,
                  style: AppTypography.moneyHero.copyWith(
                    fontSize: 34,
                    color: AppColors.iceTextPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: '0.00',
                    hintStyle: AppTypography.moneyHero.copyWith(
                      fontSize: 34,
                      color: AppColors.iceTextMuted.withValues(alpha: 0.45),
                    ),
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 4),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact frosted date pill showing Hoy, Ayer, Antier, or short day/month.
class TransactionDatePill extends StatelessWidget {
  final DateTime date;
  final VoidCallback onTap;

  const TransactionDatePill({
    super.key,
    required this.date,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;
    final label = switch (diff) {
      0 => 'Hoy',
      1 => 'Ayer',
      2 => 'Antier',
      _ =>
        '${date.day} ${DateHelpers.getMonthName(date.month).substring(0, 3)}',
    };
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: Colors.white.withValues(alpha: 0.04),
          border: Border.all(
            color: AppColors.frostMist.withValues(alpha: 0.12),
            width: 0.85,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              LucideIcons.calendar,
              size: 14,
              color: AppColors.iceBlue,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTypography.labelSmall.copyWith(
                fontSize: 12,
                color: AppColors.iceTextSoft,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Subtle inline warning row shown when the entered amount exceeds funds.
class BalanceWarningRow extends StatelessWidget {
  final BalanceCheckResult result;
  final String sourceLabel;

  const BalanceWarningRow({
    super.key,
    required this.result,
    required this.sourceLabel,
  });

  @override
  Widget build(BuildContext context) {
    final shortfall = MoneyFormatter.format(
      result.shortfallCents,
      compactZeroDecimals: true,
    );
    final text = result.isCreditLimit
        ? 'Excede tu crédito disponible por $shortfall'
        : 'Te faltan $shortfall en $sourceLabel';
    return Row(
      children: [
        const Icon(
          LucideIcons.triangleAlert,
          size: 13,
          color: AppColors.iceDebtAmber,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelSmall.copyWith(
              fontSize: 11.5,
              color: AppColors.iceDebtAmber,
            ),
          ),
        ),
      ],
    );
  }
}
