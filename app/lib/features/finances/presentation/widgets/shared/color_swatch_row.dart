import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../utils/finances_visuals.dart';
import 'color_palette_sheet.dart';

/// Compact color row: 5 base swatches, up to 2 recent custom picks, and a "Más" trigger.
class ColorSwatchRow extends StatelessWidget {
  final String selectedHex;
  final List<String> recentHexes;
  final ValueChanged<String> onChanged;
  final VoidCallback? onOpenMore;

  const ColorSwatchRow({
    super.key,
    required this.selectedHex,
    required this.onChanged,
    this.recentHexes = const [],
    this.onOpenMore,
  });

  @override
  Widget build(BuildContext context) {
    final normalized = selectedHex.toUpperCase();
    final baseSet =
        FinancesVisuals.quickColorHex.map((h) => h.toUpperCase()).toSet();
    final extras = <String>[];
    for (final hex in [selectedHex, ...recentHexes]) {
      final up = hex.toUpperCase();
      if (!baseSet.contains(up) && !extras.any((e) => e.toUpperCase() == up)) {
        extras.add(hex);
      }
      if (extras.length == 2) break;
    }

    return Row(
      children: [
        for (final hex in FinancesVisuals.quickColorHex) ...[
          _SwatchDot(
            hex: hex,
            isSelected: hex.toUpperCase() == normalized,
            onTap: () {
              HapticFeedback.selectionClick();
              onChanged(hex);
            },
          ),
          const SizedBox(width: 8),
        ],
        if (extras.isNotEmpty) ...[
          Container(
            width: 1,
            height: 16,
            color: const Color(0xFFCFE4F5).withValues(alpha: 0.14),
          ),
          const SizedBox(width: 8),
          for (final hex in extras) ...[
            _SwatchDot(
              hex: hex,
              isSelected: hex.toUpperCase() == normalized,
              onTap: () {
                HapticFeedback.selectionClick();
                onChanged(hex);
              },
            ),
            const SizedBox(width: 8),
          ],
        ],
        const Spacer(),
        _PaletteTrigger(onTap: () => _handleMore(context)),
      ],
    );
  }

  Future<void> _handleMore(BuildContext context) async {
    HapticFeedback.selectionClick();
    if (onOpenMore != null) {
      onOpenMore!();
      return;
    }
    final picked = await showColorPaletteSheet(
      context,
      selectedHex: selectedHex,
    );
    if (picked != null) onChanged(picked);
  }
}

class _SwatchDot extends StatelessWidget {
  final String hex;
  final bool isSelected;
  final VoidCallback onTap;

  const _SwatchDot({
    required this.hex,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = FinancesVisuals.parseColor(hex);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 24,
        height: 24,
        padding: EdgeInsets.all(isSelected ? 2.5 : 0),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color:
                isSelected ? color.withValues(alpha: 0.92) : Colors.transparent,
            width: 1.4,
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.42),
                      blurRadius: 9,
                    ),
                  ]
                : null,
          ),
        ),
      ),
    );
  }
}

class _PaletteTrigger extends StatelessWidget {
  final VoidCallback onTap;

  const _PaletteTrigger({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: const Color(0xFFCFE4F5).withValues(alpha: 0.14),
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              LucideIcons.palette,
              size: 13,
              color: Color(0xFFB8D7EE),
            ),
            const SizedBox(width: 5),
            Text(
              'Más',
              style: AppTypography.labelSmall.copyWith(
                fontSize: 11,
                color: const Color(0xFFD6E9F7),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
