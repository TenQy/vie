import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/money_text.dart';
import 'package:vie/features/finances/domain/entities/quick_template_entity.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';

/// Horizontal strip of frosted 1-tap quick actions for frequent movements.
class QuickActionsRow extends StatelessWidget {
  final List<QuickTemplateEntity> templates;
  final ValueChanged<QuickTemplateEntity> onExecute;
  final VoidCallback onAddTemplate;
  final ValueChanged<QuickTemplateEntity> onLongPressTemplate;

  const QuickActionsRow({
    super.key,
    required this.templates,
    required this.onExecute,
    required this.onAddTemplate,
    required this.onLongPressTemplate,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Accesos rápidos',
                style: AppTypography.titleMedium.copyWith(
                  color: AppColors.iceTextPrimary,
                ),
              ),
            ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                onAddTemplate();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      LucideIcons.plus,
                      size: 14,
                      color: AppColors.iceBlue,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Crear',
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 12,
                        color: AppColors.iceBlue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (templates.isEmpty)
          _EmptyTemplatesHint(onAdd: onAddTemplate)
        else
          SizedBox(
            height: 74,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: templates.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, index) {
                final t = templates[index];
                return _TemplateCard(
                  template: t,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    onExecute(t);
                  },
                  onLongPress: () {
                    HapticFeedback.mediumImpact();
                    onLongPressTemplate(t);
                  },
                );
              },
            ),
          ),
      ],
    );
  }
}

class _TemplateCard extends StatelessWidget {
  final QuickTemplateEntity template;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _TemplateCard({
    required this.template,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final color = FinancesVisuals.colorForTransactionType(template.type);
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        width: 132,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              color.withValues(alpha: 0.14),
              Colors.white.withValues(alpha: 0.025),
            ],
          ),
          border: Border.all(
            color: color.withValues(alpha: 0.28),
            width: 0.8,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(LucideIcons.zap, size: 13, color: color),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    template.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.iceTextPrimary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            MoneyText(
              template.amountCents,
              compactZeroDecimals: true,
              style: AppTypography.titleMedium.copyWith(
                fontSize: 16,
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyTemplatesHint extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyTemplatesHint({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onAdd();
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Colors.white.withValues(alpha: 0.03),
          border: Border.all(
            color: AppColors.frostMist.withValues(alpha: 0.09),
            width: 0.75,
          ),
        ),
        child: Row(
          children: [
            const Icon(
              LucideIcons.zap,
              size: 15,
              color: AppColors.iceBlue,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Crea accesos de 1 toque para camión (\$17), transbordo (\$8.50) o agua (\$20).',
                style: AppTypography.bodyMedium.copyWith(
                  fontSize: 12.5,
                  color: AppColors.iceTextMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
