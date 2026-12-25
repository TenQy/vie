import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/widgets/ice_bottom_sheet.dart';
import '../../utils/finances_visuals.dart';

/// Opens the curated palette in its own modal (fallback when no parent sheet hosts it).
Future<String?> showColorPaletteSheet(
  BuildContext context, {
  required String selectedHex,
}) {
  return showIceBottomSheet<String>(
    context,
    includeHandle: false,
    contentPadding: EdgeInsets.fromLTRB(
      20,
      14,
      20,
      20 + MediaQuery.paddingOf(context).bottom,
    ),
    duration: const Duration(milliseconds: 280),
    reverseDuration: const Duration(milliseconds: 200),
    builder: (ctx) => ColorPalettePanel(
      selectedHex: selectedHex,
      onSelect: (hex) => Navigator.of(ctx).pop(hex),
      onBack: () => Navigator.of(ctx).pop(),
    ),
  );
}

/// Reusable in-sheet curated 20-color palette organized in 4 harmonious families.
class ColorPalettePanel extends StatelessWidget {
  final String selectedHex;
  final ValueChanged<String> onSelect;
  final VoidCallback onBack;

  const ColorPalettePanel({
    super.key,
    required this.selectedHex,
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
            Text(
              'Elige un color',
              style: AppTypography.titleLarge.copyWith(fontSize: 20),
            ),
          ],
        ),
        const SizedBox(height: 14),
        for (final group in FinancesVisuals.colorGroups) ...[
          Text(
            group.title,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.iceTextMuted,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              for (var i = 0; i < group.colors.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _PaletteTile(
                    option: group.colors[i],
                    isSelected: group.colors[i].hex.toUpperCase() ==
                        selectedHex.toUpperCase(),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onSelect(group.colors[i].hex);
                    },
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _PaletteTile extends StatelessWidget {
  final FinanceColorOption option;
  final bool isSelected;
  final VoidCallback onTap;

  const _PaletteTile({
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = FinancesVisuals.parseColor(option.hex);
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 42,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.85)
                    : Colors.transparent,
                width: 2.0,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.45),
                        blurRadius: 12,
                      ),
                    ]
                  : null,
            ),
            child: isSelected
                ? const Center(
                    child: Icon(
                      LucideIcons.check,
                      size: 18,
                      color: AppColors.iceInk,
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 5),
          Text(
            option.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelSmall.copyWith(
              fontSize: 10,
              color: isSelected
                  ? AppColors.iceTextPrimary
                  : AppColors.iceTextMuted,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
