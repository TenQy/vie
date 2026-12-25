import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../utils/finances_visuals.dart';

/// In-sheet categorized pocket icon picker mirroring [ColorPalettePanel].
class PocketIconPalettePanel extends StatelessWidget {
  final String selectedKey;
  final ValueChanged<PocketIconOption> onSelect;
  final VoidCallback onBack;

  const PocketIconPalettePanel({
    super.key,
    required this.selectedKey,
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
              'Elige un icono',
              style: AppTypography.titleLarge.copyWith(fontSize: 20),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.56,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final group in FinancesVisuals.pocketIconGroups) ...[
                  Text(
                    group.title,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.iceTextMuted,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (var i = 0; i < group.icons.length; i++) ...[
                        if (i > 0) const SizedBox(width: 7),
                        Expanded(
                          child: _PaletteIconTile(
                            option: group.icons[i],
                            isSelected: group.icons[i].key == selectedKey,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              onSelect(group.icons[i]);
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PaletteIconTile extends StatelessWidget {
  final PocketIconOption option;
  final bool isSelected;
  final VoidCallback onTap;

  const _PaletteIconTile({
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = FinancesVisuals.parseColor(option.colorHex);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: isSelected
              ? color.withValues(alpha: 0.22)
              : Colors.white.withValues(alpha: 0.035),
          border: Border.all(
            color: isSelected
                ? color.withValues(alpha: 0.6)
                : AppColors.frostMist.withValues(alpha: 0.07),
            width: isSelected ? 1.1 : 0.7,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
  }
}
