import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';

class AccountTypeChips extends StatelessWidget {
  final AccountType selected;
  final List<AccountType> options;
  final bool enabled;
  final ValueChanged<AccountType> onChanged;

  const AccountTypeChips({
    super.key,
    required this.selected,
    required this.onChanged,
    this.options = const [AccountType.institution, AccountType.prepaid],
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: _TypeTile(
              type: options[i],
              isSelected: options[i] == selected,
              enabled: enabled,
              onTap: () {
                if (!enabled) return;
                HapticFeedback.selectionClick();
                onChanged(options[i]);
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _TypeTile extends StatelessWidget {
  final AccountType type;
  final bool isSelected;
  final bool enabled;
  final VoidCallback onTap;

  const _TypeTile({
    required this.type,
    required this.isSelected,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fgColor = isSelected
        ? AppColors.iceTextPrimary
        : AppColors.iceTextMuted.withValues(alpha: enabled ? 0.9 : 0.45);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: isSelected
              ? AppColors.iceBlue.withValues(alpha: 0.16)
              : Colors.white.withValues(alpha: 0.03),
          border: Border.all(
            color: isSelected
                ? AppColors.frostMist.withValues(alpha: 0.30)
                : AppColors.frostMist.withValues(alpha: 0.07),
            width: 0.85,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              FinancesVisuals.defaultIconForAccountType(type),
              size: 17,
              color: fgColor,
            ),
            const SizedBox(width: 7),
            Text(
              type.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelSmall.copyWith(
                fontSize: 12,
                color: fgColor,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
