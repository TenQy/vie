import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/ice_more_trigger.dart';
import 'package:vie/core/widgets/ice_panel_header.dart';
import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/presentation/widgets/shared/money_endpoint.dart';

String shortFrequencyLabel(RecurringFrequency freq) {
  return switch (freq) {
    RecurringFrequency.weekly => 'Semanal',
    RecurringFrequency.biweekly => '14 días',
    RecurringFrequency.semimonthly => 'Quincenal',
    RecurringFrequency.monthly => 'Mensual',
    RecurringFrequency.yearly => 'Anual',
  };
}

List<RecurringFrequency> quickFrequenciesFor(TransactionType type) {
  return switch (type) {
    TransactionType.income => const [
        RecurringFrequency.weekly,
        RecurringFrequency.semimonthly,
      ],
    TransactionType.transfer => const [
        RecurringFrequency.weekly,
        RecurringFrequency.semimonthly,
        RecurringFrequency.monthly,
      ],
    _ => const [
        RecurringFrequency.weekly,
        RecurringFrequency.monthly,
      ],
  };
}

/// Clean segmented frequency bar showing the most common options per type + "Más".
class RecurringFrequencyBar extends StatelessWidget {
  final TransactionType txType;
  final RecurringFrequency selected;
  final Color accent;
  final ValueChanged<RecurringFrequency> onChanged;
  final VoidCallback onOpenMore;

  const RecurringFrequencyBar({
    super.key,
    required this.txType,
    required this.selected,
    required this.accent,
    required this.onChanged,
    required this.onOpenMore,
  });

  @override
  Widget build(BuildContext context) {
    final quick = quickFrequenciesFor(txType);
    final options = [
      if (!quick.contains(selected)) selected,
      ...quick,
    ];
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(3.5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              color: Colors.white.withValues(alpha: 0.04),
              border: Border.all(
                color: AppColors.frostMist.withValues(alpha: 0.08),
                width: 0.7,
              ),
            ),
            child: Row(
              children: [
                for (final freq in options)
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onChanged(freq);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(9.5),
                          color: selected == freq
                              ? accent.withValues(alpha: 0.22)
                              : Colors.transparent,
                        ),
                        child: Text(
                          shortFrequencyLabel(freq),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: AppTypography.labelSmall.copyWith(
                            fontSize: 11.8,
                            color: selected == freq
                                ? AppColors.iceTextPrimary
                                : AppColors.iceTextMuted,
                            fontWeight: selected == freq
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        IceMoreTrigger(icon: LucideIcons.slidersHorizontal, onTap: onOpenMore),
      ],
    );
  }
}

/// In-sheet picker showing all recurring frequency options.
class RecurringFrequencyPanel extends StatelessWidget {
  final RecurringFrequency selected;
  final Color accent;
  final ValueChanged<RecurringFrequency> onSelect;
  final VoidCallback onBack;

  const RecurringFrequencyPanel({
    super.key,
    required this.selected,
    required this.accent,
    required this.onSelect,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IcePanelHeader(title: 'Frecuencia', onBack: onBack),
        const SizedBox(height: 12),
        for (final freq in RecurringFrequency.values) ...[
          GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onSelect(freq);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: selected == freq
                    ? accent.withValues(alpha: 0.18)
                    : Colors.white.withValues(alpha: 0.035),
                border: Border.all(
                  color: selected == freq
                      ? accent.withValues(alpha: 0.52)
                      : AppColors.frostMist.withValues(alpha: 0.08),
                  width: 0.85,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      freq.label,
                      style: AppTypography.bodyLarge.copyWith(
                        fontSize: 14,
                        fontWeight: selected == freq
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: selected == freq
                            ? AppColors.iceTextPrimary
                            : AppColors.iceTextSoft,
                      ),
                    ),
                  ),
                  if (selected == freq)
                    Icon(LucideIcons.check, size: 17, color: accent),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Compact side-by-side endpoint box for recurring rules.
class CompactEndpointBox extends StatelessWidget {
  final String label;
  final MoneyEndpoint? value;
  final VoidCallback onTap;

  const CompactEndpointBox({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: Colors.white.withValues(alpha: 0.04),
          border: Border.all(
            color: AppColors.frostMist.withValues(alpha: 0.10),
            width: 0.8,
          ),
        ),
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
              value?.label ?? 'Elegir',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodyMedium.copyWith(
                fontSize: 12.5,
                color: value == null
                    ? AppColors.iceTextMuted
                    : AppColors.iceTextPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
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

enum RuleExecutionMode { manual, auto, paused }

/// Single segmented control replacing stacked Auto/Active toggles.
class RuleModeBar extends StatelessWidget {
  final RuleExecutionMode selected;
  final bool allowPaused;
  final Color accent;
  final ValueChanged<RuleExecutionMode> onChanged;

  const RuleModeBar({
    super.key,
    required this.selected,
    required this.allowPaused,
    required this.accent,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final options = allowPaused
        ? const [
            RuleExecutionMode.manual,
            RuleExecutionMode.auto,
            RuleExecutionMode.paused,
          ]
        : const [
            RuleExecutionMode.manual,
            RuleExecutionMode.auto,
          ];

    return Container(
      padding: const EdgeInsets.all(3.5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        color: Colors.white.withValues(alpha: 0.04),
        border: Border.all(
          color: AppColors.frostMist.withValues(alpha: 0.08),
          width: 0.7,
        ),
      ),
      child: Row(
        children: [
          for (final mode in options)
            Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(mode);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(9.5),
                    color: selected == mode
                        ? _colorFor(mode).withValues(alpha: 0.22)
                        : Colors.transparent,
                  ),
                  child: Text(
                    _labelFor(mode),
                    textAlign: TextAlign.center,
                    style: AppTypography.labelSmall.copyWith(
                      fontSize: 11.8,
                      color: selected == mode
                          ? AppColors.iceTextPrimary
                          : AppColors.iceTextMuted,
                      fontWeight:
                          selected == mode ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Color _colorFor(RuleExecutionMode mode) {
    return switch (mode) {
      RuleExecutionMode.manual => AppColors.iceTextSoft,
      RuleExecutionMode.auto => accent,
      RuleExecutionMode.paused => AppColors.iceDebtAmber,
    };
  }

  String _labelFor(RuleExecutionMode mode) {
    return switch (mode) {
      RuleExecutionMode.manual => 'Manual',
      RuleExecutionMode.auto => 'Auto',
      RuleExecutionMode.paused => 'Pausada',
    };
  }
}
