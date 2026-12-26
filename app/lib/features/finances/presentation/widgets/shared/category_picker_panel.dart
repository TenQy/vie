import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/ice_panel_header.dart';
import 'package:vie/features/finances/domain/entities/category_entity.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';

/// In-sheet 3-column frosted category picker panel.
class CategoryPickerPanel extends StatelessWidget {
  final List<CategoryEntity> categories;
  final String? selectedId;
  final ValueChanged<String?> onSelect;
  final VoidCallback onBack;

  const CategoryPickerPanel({
    super.key,
    required this.categories,
    required this.selectedId,
    required this.onSelect,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IcePanelHeader(
          title: 'Categoría',
          onBack: onBack,
          trailing: selectedId == null
              ? null
              : GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onSelect(null);
                  },
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                    child: Text(
                      'Limpiar',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.iceTextMuted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.52,
          ),
          child: GridView.builder(
            shrinkWrap: true,
            itemCount: categories.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.45,
            ),
            itemBuilder: (_, index) {
              final category = categories[index];
              final isSelected = category.id == selectedId;
              final color = FinancesVisuals.parseColor(category.colorHex);
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onSelect(isSelected ? null : category.id);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: isSelected
                        ? color.withValues(alpha: 0.22)
                        : Colors.white.withValues(alpha: 0.035),
                    border: Border.all(
                      color: isSelected
                          ? color.withValues(alpha: 0.60)
                          : AppColors.frostMist.withValues(alpha: 0.07),
                      width: isSelected ? 1.05 : 0.7,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        FinancesVisuals.iconForKey(category.iconKey),
                        size: 19,
                        color: isSelected ? color : AppColors.iceTextSoft,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        category.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: AppTypography.labelSmall.copyWith(
                          fontSize: 11,
                          color: isSelected
                              ? AppColors.iceTextPrimary
                              : AppColors.iceTextMuted,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
