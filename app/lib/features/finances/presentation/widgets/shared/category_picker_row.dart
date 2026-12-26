import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/ice_more_trigger.dart';
import 'package:vie/features/finances/domain/entities/category_entity.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';

export 'package:vie/features/finances/presentation/widgets/shared/category_picker_panel.dart';

/// Compact category row showing top quick categories plus an inline "Más" trigger.
class CategoryPickerRow extends StatelessWidget {
  final List<CategoryEntity> categories;
  final String? selectedId;
  final ValueChanged<String?> onChanged;
  final VoidCallback onOpenMore;

  const CategoryPickerRow({
    super.key,
    required this.categories,
    required this.selectedId,
    required this.onChanged,
    required this.onOpenMore,
  });

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) return const SizedBox.shrink();
    final quick = categories.take(3).toList();
    final selectedOutside = selectedId == null ||
            quick.any((c) => c.id == selectedId)
        ? null
        : categories.where((c) => c.id == selectedId).firstOrNull;
    final visible = [
      ?selectedOutside,
      ...quick,
    ];
    final showMore = categories.length > quick.length;

    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < visible.length; i++) ...[
                  if (i > 0) const SizedBox(width: 7),
                  _CategoryChip(
                    category: visible[i],
                    isSelected: visible[i].id == selectedId,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onChanged(
                        visible[i].id == selectedId ? null : visible[i].id,
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
        if (showMore) ...[
          const SizedBox(width: 8),
          IceMoreTrigger(icon: LucideIcons.layoutGrid, onTap: onOpenMore),
        ],
      ],
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final CategoryEntity category;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.category,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = FinancesVisuals.parseColor(category.colorHex);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6.5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: isSelected
              ? color.withValues(alpha: 0.22)
              : Colors.white.withValues(alpha: 0.035),
          border: Border.all(
            color: isSelected
                ? color.withValues(alpha: 0.56)
                : AppColors.frostMist.withValues(alpha: 0.08),
            width: isSelected ? 0.95 : 0.7,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              FinancesVisuals.iconForKey(category.iconKey),
              size: 13.5,
              color: isSelected ? color : AppColors.iceTextMuted,
            ),
            const SizedBox(width: 5),
            Text(
              category.name,
              style: AppTypography.labelSmall.copyWith(
                fontSize: 11.5,
                color: isSelected
                    ? AppColors.iceTextPrimary
                    : AppColors.iceTextSoft,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
