import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/ice_more_trigger.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';

export 'package:vie/features/finances/presentation/widgets/accounts/pocket_icon_palette_panel.dart';

/// Compact icon row: 5 quick pocket icons, current custom icon if different,
/// and a "Más" trigger matching [ColorSwatchRow].
class PocketIconRow extends StatelessWidget {
  final String selectedKey;
  final ValueChanged<PocketIconOption> onSelect;
  final VoidCallback onOpenMore;

  const PocketIconRow({
    super.key,
    required this.selectedKey,
    required this.onSelect,
    required this.onOpenMore,
  });

  @override
  Widget build(BuildContext context) {
    final normalized = FinancesVisuals.normalizeIconKey(selectedKey);
    final quick = FinancesVisuals.quickPocketIcons;
    final inQuick = quick.any((o) => o.key == normalized);
    final customOption =
        inQuick ? null : FinancesVisuals.pocketIconByKey(normalized);

    return Row(
      children: [
        for (final option in quick) ...[
          _QuickIconButton(
            option: option,
            isSelected: option.key == normalized,
            onTap: () => onSelect(option),
          ),
          const SizedBox(width: 6),
        ],
        if (customOption != null) ...[
          Container(
            width: 1,
            height: 18,
            color: AppColors.frostMist.withValues(alpha: 0.14),
          ),
          const SizedBox(width: 6),
          _QuickIconButton(
            option: customOption,
            isSelected: true,
            onTap: () => onSelect(customOption),
          ),
        ],
        const Spacer(),
        IceMoreTrigger(icon: LucideIcons.layoutGrid, onTap: onOpenMore),
      ],
    );
  }
}

class _QuickIconButton extends StatelessWidget {
  final PocketIconOption option;
  final bool isSelected;
  final VoidCallback onTap;

  const _QuickIconButton({
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = FinancesVisuals.parseColor(option.colorHex);
    return Tooltip(
      message: option.label,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            color: isSelected
                ? color.withValues(alpha: 0.22)
                : Colors.white.withValues(alpha: 0.04),
            border: Border.all(
              color: isSelected
                  ? color.withValues(alpha: 0.62)
                  : AppColors.frostMist.withValues(alpha: 0.09),
              width: isSelected ? 1.1 : 0.7,
            ),
          ),
          child: Icon(
            FinancesVisuals.iconForKey(option.key),
            size: 17,
            color: isSelected ? color : AppColors.iceTextSoft,
          ),
        ),
      ),
    );
  }
}
