import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/utils/money_formatter.dart';
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';

/// Compact frosted card on PocketDetailScreen to view or configure auto-savings.
class PocketAutoSaveCard extends StatelessWidget {
  final PocketEntity pocket;
  final List<RecurringRuleEntity> rules;
  final VoidCallback onTap;

  const PocketAutoSaveCard({
    super.key,
    required this.pocket,
    required this.rules,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final active = rules.where((r) => r.isActive).toList();
    final hasRule = active.isNotEmpty;
    final accent = hasRule ? AppColors.iceMint : AppColors.iceTextMuted;
    final subtitle = switch (active.length) {
      0 => 'Programar ahorro periódico',
      1 =>
        '${MoneyFormatter.format(active.first.amountCents, compactZeroDecimals: true)} · ${active.first.frequency.label}${active.first.autoRegister ? ' · Auto' : ''}',
      _ => '${active.length} ahorros automáticos activos',
    };

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: hasRule
                ? [
                    AppColors.iceMint.withValues(alpha: 0.14),
                    AppColors.iceArcticSteel.withValues(alpha: 0.06),
                  ]
                : [
                    Colors.white.withValues(alpha: 0.04),
                    Colors.white.withValues(alpha: 0.025),
                  ],
          ),
          border: Border.all(
            color: hasRule
                ? AppColors.iceMint.withValues(alpha: 0.30)
                : AppColors.frostMist.withValues(alpha: 0.09),
            width: 0.85,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    accent.withValues(alpha: hasRule ? 0.28 : 0.12),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Icon(
                LucideIcons.repeat,
                size: 17,
                color: hasRule
                    ? AppColors.iceTextPrimary
                    : AppColors.iceTextMuted,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ahorro automático',
                    style: AppTypography.bodyLarge.copyWith(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: hasRule
                          ? AppColors.iceTextPrimary
                          : AppColors.iceTextSoft,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.iceTextMuted,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0.1,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              LucideIcons.chevronRight,
              size: 16,
              color: hasRule ? AppColors.iceMint : AppColors.iceTextMuted,
            ),
          ],
        ),
      ),
    );
  }
}
