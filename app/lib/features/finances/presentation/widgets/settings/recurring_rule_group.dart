import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/date_helpers.dart';
import '../../../../../core/widgets/money_text.dart';
import '../../../domain/entities/account_entity.dart';
import '../../../domain/entities/category_entity.dart';
import '../../../domain/entities/pocket_entity.dart';
import '../../../domain/entities/recurring_rule_entity.dart';
import '../../utils/finances_visuals.dart';
import '../shared/money_endpoint.dart';

/// Compact frosted group container for recurring expense or income rows.
class RecurringRuleGroup extends StatelessWidget {
  final List<RecurringRuleEntity> rules;
  final List<AccountEntity> accounts;
  final List<PocketEntity> pockets;
  final List<CategoryEntity> categories;
  final Color accent;
  final bool dimmed;
  final ValueChanged<RecurringRuleEntity> onTap;
  final ValueChanged<RecurringRuleEntity>? onExecuteEarly;

  const RecurringRuleGroup({
    super.key,
    required this.rules,
    required this.accounts,
    required this.pockets,
    required this.categories,
    required this.accent,
    this.dimmed = false,
    required this.onTap,
    this.onExecuteEarly,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 160),
      opacity: dimmed ? 0.56 : 1.0,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: Colors.white.withValues(alpha: 0.035),
          border: Border.all(
            color: AppColors.frostMist.withValues(alpha: 0.09),
            width: 0.8,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var i = 0; i < rules.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 0.6,
                  thickness: 0.6,
                  indent: 62,
                  endIndent: 14,
                  color: AppColors.frostMist.withValues(alpha: 0.08),
                ),
              _RecurringRuleRow(
                rule: rules[i],
                accounts: accounts,
                pockets: pockets,
                categories: categories,
                accent: accent,
                onTap: () => onTap(rules[i]),
                onExecuteEarly: onExecuteEarly != null && rules[i].isActive
                    ? () => onExecuteEarly!(rules[i])
                    : null,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RecurringRuleRow extends StatelessWidget {
  final RecurringRuleEntity rule;
  final List<AccountEntity> accounts;
  final List<PocketEntity> pockets;
  final List<CategoryEntity> categories;
  final Color accent;
  final VoidCallback onTap;
  final VoidCallback? onExecuteEarly;

  const _RecurringRuleRow({
    required this.rule,
    required this.accounts,
    required this.pockets,
    required this.categories,
    required this.accent,
    required this.onTap,
    this.onExecuteEarly,
  });

  @override
  Widget build(BuildContext context) {
    final category = rule.categoryId == null
        ? null
        : categories.where((c) => c.id == rule.categoryId).firstOrNull;
    final iconColor = category != null
        ? FinancesVisuals.parseColor(category.colorHex, fallback: accent)
        : accent;
    final iconData = category != null
        ? FinancesVisuals.iconForKey(category.iconKey)
        : (rule.isIncome ? LucideIcons.briefcase : LucideIcons.repeat);

    final accountLabel = MoneyEndpoint.resolveLabel(
      accountId:
          rule.isIncome ? rule.destinationAccountId : rule.sourceAccountId,
      pocketId: rule.isIncome ? rule.destinationPocketId : rule.sourcePocketId,
      accounts: accounts,
      pockets: pockets,
    );
    final dueText = _shortDate(rule.nextDueDate);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: iconColor.withValues(alpha: 0.15),
              ),
              child: Icon(iconData, size: 17, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          rule.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodyLarge.copyWith(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.iceTextPrimary,
                          ),
                        ),
                      ),
                      if (rule.isActive && rule.autoRegister) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5.5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Auto',
                            style: AppTypography.labelSmall.copyWith(
                              fontSize: 9.2,
                              color: accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${rule.frequency.label} · $accountLabel · $dueText',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.iceTextMuted,
                      fontSize: 11,
                    ),
                  ),
                  if (rule.endDate != null) ...[
                    const SizedBox(height: 1.5),
                    Text(
                      'Hasta ${_shortDate(rule.endDate!)} ${rule.endDate!.year}',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.iceDebtAmber.withValues(alpha: 0.85),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                MoneyText(
                  rule.amountCents,
                  compactZeroDecimals: true,
                  style: AppTypography.bodyLarge.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: rule.isIncome
                        ? AppColors.iceEmerald
                        : AppColors.iceTextPrimary,
                  ),
                ),
                if (onExecuteEarly != null)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onExecuteEarly!();
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(top: 3, left: 8, bottom: 2),
                      child: Text(
                        rule.isIncome ? 'Adelantar' : 'Registrar',
                        style: AppTypography.labelSmall.copyWith(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: accent.withValues(alpha: 0.92),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _shortDate(DateTime d) =>
      '${d.day} ${DateHelpers.getMonthName(d.month).substring(0, 3)}';
}
