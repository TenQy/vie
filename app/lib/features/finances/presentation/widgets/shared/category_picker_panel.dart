import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../../domain/entities/category_entity.dart';
import '../../utils/finances_visuals.dart';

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
        Row(
          children: [
            IconButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                onBack();
              },
              tooltip: 'Volver',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              icon: const Icon(
                LucideIcons.chevronLeft,
                size: 22,
                color: AppColors.iceTextSoft,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                'Categoría',
                style: AppTypography.titleLarge.copyWith(fontSize: 20),
              ),
            ),
            if (selectedId != null)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onSelect(null);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  child: Text(
                    'Limpiar',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.iceTextMuted,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
          ],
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
