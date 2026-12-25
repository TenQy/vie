import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';

class DetailActionItem {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? accent;

  const DetailActionItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.accent,
  });
}

/// Single-row balanced frosted pill actions for detail screens (never wraps).
class AccountDetailActions extends StatelessWidget {
  final List<DetailActionItem> items;

  const AccountDetailActions({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    if (items.length == 1) {
      return Align(
        alignment: Alignment.centerLeft,
        child: _ActionPill(item: items.first),
      );
    }
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: _ActionPill(item: items[i], expand: true)),
        ],
      ],
    );
  }
}

class _ActionPill extends StatelessWidget {
  final DetailActionItem item;
  final bool expand;

  const _ActionPill({required this.item, this.expand = false});

  @override
  Widget build(BuildContext context) {
    final tint = item.accent ?? AppColors.iceBlue;
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        item.onTap();
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: expand ? 10 : 16,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: tint.withValues(alpha: 0.13),
          border: Border.all(
            color: tint.withValues(alpha: 0.24),
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(item.icon, size: 15, color: AppColors.iceTextPrimary),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelSmall.copyWith(
                  fontSize: 12,
                  color: AppColors.iceTextPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
