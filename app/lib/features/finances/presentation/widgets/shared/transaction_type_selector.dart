import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';

/// Option A selector: 3 primary types in a fixed segmented bar, plus 2 subtle
/// secondary pills below (no horizontal scrolling required).
class TransactionTypeSelector extends StatelessWidget {
  final TransactionType selected;
  final ValueChanged<TransactionType> onChanged;
  final List<TransactionType> secondaryOptions;

  const TransactionTypeSelector({
    super.key,
    required this.selected,
    required this.onChanged,
    this.secondaryOptions = const [
      TransactionType.creditPayment,
      TransactionType.refund,
    ],
  });

  @override
  Widget build(BuildContext context) {
    const primary = [
      TransactionType.expense,
      TransactionType.income,
      TransactionType.transfer,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 40,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: Colors.white.withValues(alpha: 0.04),
            border: Border.all(
              color: AppColors.frostMist.withValues(alpha: 0.09),
              width: 0.8,
            ),
          ),
          child: Row(
            children: [
              for (final type in primary)
                Expanded(
                  child: _SegmentOption(
                    type: type,
                    isSelected: type == selected,
                    onTap: () => _pick(type),
                  ),
                ),
            ],
          ),
        ),
        if (secondaryOptions.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < secondaryOptions.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                _SecondaryPill(
                  type: secondaryOptions[i],
                  isSelected: secondaryOptions[i] == selected,
                  onTap: () => _pick(secondaryOptions[i]),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  void _pick(TransactionType type) {
    if (type == selected) return;
    HapticFeedback.selectionClick();
    onChanged(type);
  }
}

class _SegmentOption extends StatelessWidget {
  final TransactionType type;
  final bool isSelected;
  final VoidCallback onTap;

  const _SegmentOption({
    required this.type,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = FinancesVisuals.colorForTransactionType(type);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: isSelected
              ? color.withValues(alpha: 0.22)
              : Colors.transparent,
          border: Border.all(
            color: isSelected
                ? color.withValues(alpha: 0.48)
                : Colors.transparent,
            width: 0.8,
          ),
        ),
        child: Text(
          type.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.labelSmall.copyWith(
            color: isSelected ? AppColors.iceTextPrimary : AppColors.iceTextMuted,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _SecondaryPill extends StatelessWidget {
  final TransactionType type;
  final bool isSelected;
  final VoidCallback onTap;

  const _SecondaryPill({
    required this.type,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = FinancesVisuals.colorForTransactionType(type);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5.5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: isSelected
              ? color.withValues(alpha: 0.20)
              : Colors.white.withValues(alpha: 0.025),
          border: Border.all(
            color: isSelected
                ? color.withValues(alpha: 0.50)
                : AppColors.frostMist.withValues(alpha: 0.07),
            width: 0.75,
          ),
        ),
        child: Text(
          type.label,
          style: AppTypography.labelSmall.copyWith(
            fontSize: 11,
            color: isSelected ? AppColors.iceTextPrimary : AppColors.iceTextMuted,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
