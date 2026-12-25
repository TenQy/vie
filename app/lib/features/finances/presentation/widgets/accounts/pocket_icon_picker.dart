import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../utils/finances_visuals.dart';

/// Curated grid of pocket icons where each icon brings its own pastel color.
class PocketIconPicker extends StatelessWidget {
  final String selectedKey;
  final ValueChanged<PocketIconOption> onSelect;

  const PocketIconPicker({
    super.key,
    required this.selectedKey,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final icons = FinancesVisuals.pocketIcons;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: icons.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.15,
      ),
      itemBuilder: (_, index) {
        final option = icons[index];
        final isSelected = option.key == selectedKey;
        final color = FinancesVisuals.parseColor(option.colorHex);
        return GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            onSelect(option);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: isSelected
                  ? color.withValues(alpha: 0.20)
                  : Colors.white.withValues(alpha: 0.035),
              border: Border.all(
                color: isSelected
                    ? color.withValues(alpha: 0.55)
                    : AppColors.frostMist.withValues(alpha: 0.07),
                width: isSelected ? 1.0 : 0.7,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  FinancesVisuals.iconForKey(option.key),
                  size: 19,
                  color: isSelected ? color : AppColors.iceTextSoft,
                ),
                const SizedBox(height: 4),
                Text(
                  option.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 9.5,
                    color: isSelected
                        ? AppColors.iceTextPrimary
                        : AppColors.iceTextMuted,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
