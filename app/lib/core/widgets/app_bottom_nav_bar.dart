import 'dart:ui';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/app_colors.dart';
import 'package:vie/core/widgets/ice_nav_chrome.dart';

class AppNavItem {
  final IconData icon;
  final String label;
  final Widget Function(bool isSelected)? iconBuilder;

  const AppNavItem({
    required this.icon,
    required this.label,
    this.iconBuilder,
  });
}

/// Floating frosted-ice pill navigation bar with an optional detached circular action button.
class AppBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onTap;
  final List<AppNavItem> items;
  final VoidCallback? onPrimaryAction;
  final String primaryActionTooltip;

  static const _barHeight = 64.0;

  const AppBottomNavBar({
    super.key,
    this.currentIndex = 0,
    this.onTap,
    this.items = const [
      AppNavItem(icon: LucideIcons.dumbbell, label: 'Entrenamiento'),
    ],
    this.onPrimaryAction,
    this.primaryActionTooltip = 'Agregar',
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 14),
        child: Row(
          children: [
            Expanded(
              child: _FrostedNavPill(
                currentIndex: currentIndex,
                items: items,
                onTap: onTap,
              ),
            ),
            if (onPrimaryAction != null) ...[
              const SizedBox(width: 12),
              IceActionButton(
                size: _barHeight,
                tooltip: primaryActionTooltip,
                onTap: onPrimaryAction!,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FrostedNavPill extends StatelessWidget {
  final int currentIndex;
  final List<AppNavItem> items;
  final ValueChanged<int>? onTap;

  const _FrostedNavPill({
    required this.currentIndex,
    required this.items,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final safeIndex = items.isEmpty ? 0 : currentIndex.clamp(0, items.length - 1);
    return Container(
      height: AppBottomNavBar._barHeight,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(34),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.36),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: AppColors.iceBlue.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, -1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: CustomPaint(
            foregroundPainter: const CrystalRimPainter(radius: 34),
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(34),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(0xFF1F324A).withValues(alpha: 0.62),
                    const Color(0xFF0D1624).withValues(alpha: 0.70),
                    const Color(0xFF17283D).withValues(alpha: 0.62),
                  ],
                  stops: const [0.0, 0.55, 1.0],
                ),
              ),
              child: LayoutBuilder(
                builder: (_, constraints) {
                  final count = items.isEmpty ? 1 : items.length;
                  final slotWidth = constraints.maxWidth / count;
                  return Stack(
                    children: [
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        left: slotWidth * safeIndex,
                        top: 0,
                        bottom: 0,
                        width: slotWidth,
                        child: const _ActiveIceCapsule(),
                      ),
                      Row(
                        children: [
                          for (var i = 0; i < items.length; i++)
                            Expanded(
                              child: _NavPillTab(
                                item: items[i],
                                isSelected: safeIndex == i,
                                onTap: () {
                                  if (safeIndex != i) {
                                    HapticFeedback.selectionClick();
                                  }
                                  onTap?.call(i);
                                },
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActiveIceCapsule extends StatelessWidget {
  const _ActiveIceCapsule();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.frostMist.withValues(alpha: 0.22),
            AppColors.iceBlue.withValues(alpha: 0.12),
            AppColors.iceArcticSteel.withValues(alpha: 0.14),
          ],
        ),
        border: Border.all(
          color: AppColors.frostMist.withValues(alpha: 0.24),
          width: 0.7,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.iceBlue.withValues(alpha: 0.20),
            blurRadius: 14,
          ),
        ],
      ),
    );
  }
}

class _NavPillTab extends StatelessWidget {
  final AppNavItem item;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavPillTab({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? AppColors.iceTextPrimary : AppColors.iceTextMuted;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedScale(
            scale: isSelected ? 1.1 : 1.0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutBack,
            child: item.iconBuilder != null
                ? item.iconBuilder!(isSelected)
                : Icon(
                    item.icon,
                    color: color,
                    size: 21,
                    shadows: isSelected
                        ? [
                            Shadow(
                              color: AppColors.iceBlue.withValues(alpha: 0.55),
                              blurRadius: 10,
                            ),
                          ]
                        : null,
                  ),
          ),
          const SizedBox(height: 3),
          Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              color: color.withValues(alpha: isSelected ? 0.96 : 0.76),
              letterSpacing: 0.15,
            ),
          ),
        ],
      ),
    );
  }
}
