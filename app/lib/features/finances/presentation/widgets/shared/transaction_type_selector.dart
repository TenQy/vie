import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../../domain/entities/transaction_entity.dart';
import '../../utils/finances_visuals.dart';

class TransactionTypeSelector extends StatelessWidget {
  final TransactionType selected;
  final ValueChanged<TransactionType> onChanged;
  final List<TransactionType> options;

  const TransactionTypeSelector({
    super.key,
    required this.selected,
    required this.onChanged,
    this.options = const [
      TransactionType.expense,
      TransactionType.income,
      TransactionType.transfer,
      TransactionType.creditPayment,
      TransactionType.refund,
    ],
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final type in options)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _TypeChip(
                type: type,
                isSelected: type == selected,
                onTap: () => onChanged(type),
              ),
            ),
        ],
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  final TransactionType type;
  final bool isSelected;
  final VoidCallback onTap;

  const _TypeChip({
    required this.type,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = FinancesVisuals.colorForTransactionType(type);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.2)
              : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : AppColors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text(
          type.label,
          style: AppTypography.labelSmall.copyWith(
            color: isSelected ? color : AppColors.textSecondary,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
