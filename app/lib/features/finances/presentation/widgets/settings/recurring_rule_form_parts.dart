import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/ice_toggle_switch.dart';
import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';

/// Horizontal frequency pill selector for recurring rules.
class RecurringFrequencyRow extends StatelessWidget {
  final RecurringFrequency selected;
  final Color accent;
  final ValueChanged<RecurringFrequency> onChanged;

  const RecurringFrequencyRow({
    super.key,
    required this.selected,
    required this.accent,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final freq in RecurringFrequency.values) ...[
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                onChanged(freq);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6.5,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: selected == freq
                      ? accent.withValues(alpha: 0.22)
                      : Colors.white.withValues(alpha: 0.035),
                  border: Border.all(
                    color: selected == freq
                        ? accent.withValues(alpha: 0.55)
                        : AppColors.frostMist.withValues(alpha: 0.08),
                    width: 0.8,
                  ),
                ),
                child: Text(
                  freq.label,
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11.5,
                    color: selected == freq
                        ? AppColors.iceTextPrimary
                        : AppColors.iceTextMuted,
                    fontWeight:
                        selected == freq ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 7),
          ],
        ],
      ),
    );
  }
}

/// Compact clickable date pill used for recurring next/end dates.
class RuleDateOptionButton extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const RuleDateOptionButton({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: Colors.white.withValues(alpha: 0.04),
          border: Border.all(
            color: AppColors.frostMist.withValues(alpha: 0.10),
            width: 0.8,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTypography.labelSmall.copyWith(
                      fontSize: 10,
                      color: AppColors.iceTextMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: 12.5,
                      color: AppColors.iceTextPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (onClear != null)
              GestureDetector(
                onTap: onClear,
                child: const Icon(
                  LucideIcons.x,
                  size: 14,
                  color: AppColors.iceTextMuted,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Labeled compact toggle row reusing [IceToggleSwitch].
class RuleSwitchRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const RuleSwitchRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onChanged(!value);
      },
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.bodyMedium.copyWith(
                fontSize: 13.5,
                color: AppColors.iceTextSoft,
              ),
            ),
          ),
          IceToggleSwitch(
            value: value,
            width: 40,
            height: 23,
            thumbSize: 18,
            padding: 2.5,
          ),
        ],
      ),
    );
  }
}
