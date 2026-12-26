import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';

/// Frosted pastel pill filter bar matching the rest of the finances module.
class TransactionFilterBar extends StatelessWidget {
  final TransactionType? selectedType;
  final ValueChanged<TransactionType?> onSelected;

  const TransactionFilterBar({
    super.key,
    required this.selectedType,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final options = <TransactionType?>[
      null,
      TransactionType.expense,
      TransactionType.income,
      TransactionType.transfer,
      TransactionType.creditPayment,
      TransactionType.refund,
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) const SizedBox(width: 7),
            _FilterPill(
              label: options[i]?.label ?? 'Todos',
              accent: options[i] == null
                  ? AppColors.iceBlue
                  : FinancesVisuals.colorForTransactionType(options[i]!),
              isSelected: selectedType == options[i],
              onTap: () {
                HapticFeedback.selectionClick();
                onSelected(options[i]);
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final Color accent;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.accent,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: isSelected
              ? accent.withValues(alpha: 0.20)
              : Colors.white.withValues(alpha: 0.035),
          border: Border.all(
            color: isSelected
                ? accent.withValues(alpha: 0.52)
                : AppColors.frostMist.withValues(alpha: 0.08),
            width: isSelected ? 0.9 : 0.7,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            fontSize: 11.5,
            color: isSelected ? AppColors.iceTextPrimary : AppColors.iceTextMuted,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
