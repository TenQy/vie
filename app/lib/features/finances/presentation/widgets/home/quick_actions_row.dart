import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../domain/entities/quick_template_entity.dart';
import '../../utils/finances_visuals.dart';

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
              child: Text('Accesos rápidos', style: AppTypography.titleMedium),
            ),
            TextButton.icon(
              onPressed: onAddTemplate,
              icon: const Icon(LucideIcons.plus, size: 16),
              label: const Text('Crear'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (templates.isEmpty)
          _EmptyTemplatesHint(onAdd: onAddTemplate)
        else
          SizedBox(
            height: 76,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: templates.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, index) {
                final t = templates[index];
                return _TemplateCard(
                  template: t,
                  onTap: () => onExecute(t),
                  onLongPress: () => onLongPressTemplate(t),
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
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 132,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(LucideIcons.zap, size: 14, color: color),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    template.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              MoneyFormatter.format(
                template.amountCents,
                compactZeroDecimals: true,
              ),
              style: AppTypography.titleMedium.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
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
    return InkWell(
      onTap: onAdd,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          'Crea botones de 1 toque para camión (\$17), transbordo (\$8.5), agua, etc.',
          style: AppTypography.bodyMedium.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
