import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../utils/finances_visuals.dart';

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
    final quick = FinancesVisuals.quickPocketIcons;
    final inQuick = quick.any((o) => o.key == selectedKey);
    final customOption =
        inQuick ? null : FinancesVisuals.pocketIconByKey(selectedKey);

    return Row(
      children: [
        for (final option in quick) ...[
          _QuickIconButton(
            option: option,
            isSelected: option.key == selectedKey,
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
        _MoreIconsTrigger(onTap: onOpenMore),
      ],
    );
  }
}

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

class _MoreIconsTrigger extends StatelessWidget {
  final VoidCallback onTap;

  const _MoreIconsTrigger({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: AppColors.frostMist.withValues(alpha: 0.14),
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              LucideIcons.layoutGrid,
              size: 13,
              color: Color(0xFFB8D7EE),
            ),
            const SizedBox(width: 5),
            Text(
              'Más',
              style: AppTypography.labelSmall.copyWith(
                fontSize: 11,
                color: AppColors.iceTextSoft,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
