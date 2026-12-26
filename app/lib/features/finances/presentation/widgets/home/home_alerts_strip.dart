import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/money_text.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/home_alert.dart';
import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';

/// Unified compact alert strip on Inicio displaying up to 3 prioritized items.
class HomeAlertsStrip extends StatelessWidget {
  final List<HomeAlert> alerts;
  final ValueChanged<RecurringRuleEntity> onConfirmRule;
  final ValueChanged<RecurringRuleEntity> onSkipRule;
  final ValueChanged<AccountEntity> onPayCreditCard;
  final ValueChanged<RecurringRuleEntity> onOpenRule;

  const HomeAlertsStrip({
    super.key,
    required this.alerts,
    required this.onConfirmRule,
    required this.onSkipRule,
    required this.onPayCreditCard,
    required this.onOpenRule,
  });

  @override
  Widget build(BuildContext context) {
    if (alerts.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < alerts.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _AlertRow(
            alert: alerts[i],
            onConfirmRule: onConfirmRule,
            onSkipRule: onSkipRule,
            onPayCreditCard: onPayCreditCard,
            onOpenRule: onOpenRule,
          ),
        ],
      ],
    );
  }
}

class _AlertRow extends StatelessWidget {
  final HomeAlert alert;
  final ValueChanged<RecurringRuleEntity> onConfirmRule;
  final ValueChanged<RecurringRuleEntity> onSkipRule;
  final ValueChanged<AccountEntity> onPayCreditCard;
  final ValueChanged<RecurringRuleEntity> onOpenRule;

  const _AlertRow({
    required this.alert,
    required this.onConfirmRule,
    required this.onSkipRule,
    required this.onPayCreditCard,
    required this.onOpenRule,
  });

  @override
  Widget build(BuildContext context) {
    final (accent, icon) = switch (alert.kind) {
      HomeAlertKind.manualDue => (
          alert.rule?.isIncome == true
              ? AppColors.iceEmerald
              : (alert.rule?.isTransfer == true
                  ? AppColors.iceBlue
                  : AppColors.iceLavender),
          alert.rule?.isIncome == true
              ? LucideIcons.briefcase
              : (alert.rule?.isTransfer == true
                  ? LucideIcons.arrowLeftRight
                  : LucideIcons.repeat),
        ),
      HomeAlertKind.creditDueSoon => (
          AppColors.iceDebtAmber,
          LucideIcons.creditCard,
        ),
      HomeAlertKind.lowBalanceForAuto => (
          AppColors.iceCoral,
          LucideIcons.triangleAlert,
        ),
      HomeAlertKind.creditCutoffSoon => (
          AppColors.iceBlue,
          LucideIcons.calendarClock,
        ),
      HomeAlertKind.incomeSoon => (
          AppColors.iceEmerald,
          LucideIcons.briefcase,
        ),
    };

    VoidCallback? rowTap;
    if (alert.kind == HomeAlertKind.creditDueSoon && alert.account != null) {
      rowTap = () => onPayCreditCard(alert.account!);
    } else if (alert.kind == HomeAlertKind.lowBalanceForAuto &&
        alert.rule != null) {
      rowTap = () => onOpenRule(alert.rule!);
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: rowTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              rowTap!();
            },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [
              accent.withValues(alpha: 0.13),
              Colors.white.withValues(alpha: 0.025),
            ],
          ),
          border: Border.all(
            color: accent.withValues(alpha: 0.28),
            width: 0.8,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: accent),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    alert.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyLarge.copyWith(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.iceTextPrimary,
                    ),
                  ),
                  if (alert.kind == HomeAlertKind.manualDue &&
                      alert.amountCents != null)
                    MoneyText(
                      alert.amountCents!,
                      prefix: alert.amountPrefix,
                      compactZeroDecimals: true,
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 11,
                        color: AppColors.iceTextMuted,
                      ),
                    )
                  else
                    Text(
                      alert.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 11,
                        color: AppColors.iceTextMuted,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (alert.kind == HomeAlertKind.manualDue && alert.rule != null) ...[
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onSkipRule(alert.rule!);
                },
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(
                    LucideIcons.skipForward,
                    size: 16,
                    color: AppColors.iceTextMuted,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  onConfirmRule(alert.rule!);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 5.5,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: accent.withValues(alpha: 0.22),
                  ),
                  child: Text(
                    'Registrar',
                    style: AppTypography.labelSmall.copyWith(
                      fontSize: 11.2,
                      fontWeight: FontWeight.w700,
                      color: AppColors.iceTextPrimary,
                    ),
                  ),
                ),
              ),
            ] else if (alert.kind == HomeAlertKind.creditDueSoon)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: accent.withValues(alpha: 0.18),
                ),
                child: Text(
                  'Pagar',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.iceTextPrimary,
                  ),
                ),
              )
            else if (alert.amountCents != null)
              MoneyText(
                alert.amountCents!,
                prefix: alert.amountPrefix,
                compactZeroDecimals: true,
                style: AppTypography.labelSmall.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
