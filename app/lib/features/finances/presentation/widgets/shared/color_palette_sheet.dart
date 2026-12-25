import 'dart:ui';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../utils/finances_visuals.dart';

/// Opens the curated palette in its own modal (fallback when no parent sheet hosts it).
Future<String?> showColorPaletteSheet(
  BuildContext context, {
  required String selectedHex,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 280),
      reverseDuration: Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
    ),
    builder: (ctx) {
      final bottomPadding = MediaQuery.paddingOf(ctx).bottom;
      return ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomPadding),
            decoration: BoxDecoration(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF152235).withValues(alpha: 0.94),
                  const Color(0xFF0A111D).withValues(alpha: 0.97),
                ],
              ),
              border: Border(
                top: BorderSide(
                  color: const Color(0xFFCFE4F5).withValues(alpha: 0.2),
                  width: 0.9,
                ),
              ),
            ),
            child: ColorPalettePanel(
              selectedHex: selectedHex,
              onSelect: (hex) => Navigator.of(ctx).pop(hex),
              onBack: () => Navigator.of(ctx).pop(),
            ),
          ),
        ),
      );
    },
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
                color: Color(0xFFD6E9F7),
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
              color: const Color(0xFF8CA2BA),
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
                      color: Color(0xFF0A111D),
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
                  ? const Color(0xFFECF6FC)
                  : const Color(0xFF8CA2BA),
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
