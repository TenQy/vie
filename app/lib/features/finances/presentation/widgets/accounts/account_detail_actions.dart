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

/// Horizontal row of compact frosted pill actions for AccountDetailScreen.
class AccountDetailActions extends StatelessWidget {
  final List<DetailActionItem> items;

  const AccountDetailActions({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final item in items) _ActionPill(item: item),
      ],
    );
  }
}

class _ActionPill extends StatelessWidget {
  final DetailActionItem item;

  const _ActionPill({required this.item});

  @override
  Widget build(BuildContext context) {
    final tint = item.accent ?? AppColors.iceBlue;
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        item.onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: tint.withValues(alpha: 0.13),
          border: Border.all(
            color: tint.withValues(alpha: 0.24),
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(item.icon, size: 15, color: AppColors.iceTextPrimary),
            const SizedBox(width: 7),
            Text(
              item.label,
              style: AppTypography.labelSmall.copyWith(
                fontSize: 12,
                color: AppColors.iceTextPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
