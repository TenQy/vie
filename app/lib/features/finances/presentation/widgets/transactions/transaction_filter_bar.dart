import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../../domain/entities/transaction_entity.dart';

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
          for (final type in options)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(type?.label ?? 'Todos'),
                selected: selectedType == type,
                onSelected: (_) => onSelected(type),
                selectedColor: AppColors.primary.withValues(alpha: 0.22),
                backgroundColor: AppColors.surfaceCard,
                labelStyle: AppTypography.labelSmall.copyWith(
                  color: selectedType == type
                      ? AppColors.primary
                      : AppColors.textSecondary,
                ),
                side: BorderSide(
                  color: selectedType == type
                      ? AppColors.primary
                      : AppColors.border,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
