import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/money_text.dart';
import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';

/// Compact frosted card shown on Inicio only when manual recurring rules are due.
class PendingRecurringCard extends StatelessWidget {
  final List<RecurringRuleEntity> dueRules;
  final ValueChanged<RecurringRuleEntity> onConfirm;

  const PendingRecurringCard({
    super.key,
    required this.dueRules,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    if (dueRules.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < dueRules.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _DueRuleRow(rule: dueRules[i], onConfirm: onConfirm),
        ],
      ],
    );
  }
}

class _DueRuleRow extends StatelessWidget {
  final RecurringRuleEntity rule;
  final ValueChanged<RecurringRuleEntity> onConfirm;

  const _DueRuleRow({required this.rule, required this.onConfirm});

  @override
  Widget build(BuildContext context) {
    final accent =
        rule.isIncome ? AppColors.iceEmerald : AppColors.iceLavender;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [
            accent.withValues(alpha: 0.14),
            Colors.white.withValues(alpha: 0.025),
          ],
        ),
        border: Border.all(
          color: accent.withValues(alpha: 0.30),
          width: 0.8,
        ),
      ),
      child: Row(
        children: [
          Icon(
            rule.isIncome ? LucideIcons.briefcase : LucideIcons.repeat,
            size: 16,
            color: accent,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rule.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyLarge.copyWith(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.iceTextPrimary,
                  ),
                ),
                MoneyText(
                  rule.amountCents,
                  prefix: rule.isIncome ? 'Pendiente · +' : 'Pendiente · -',
                  compactZeroDecimals: true,
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11,
                    color: AppColors.iceTextMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              onConfirm(rule);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: accent.withValues(alpha: 0.22),
              ),
              child: Text(
                'Registrar',
                style: AppTypography.labelSmall.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.iceTextPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
