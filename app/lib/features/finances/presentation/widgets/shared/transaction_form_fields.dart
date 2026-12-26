import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/features/finances/domain/entities/category_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/presentation/widgets/shared/category_picker_row.dart';
import 'package:vie/features/finances/presentation/widgets/shared/endpoint_picker_panel.dart';
import 'package:vie/features/finances/presentation/widgets/shared/money_endpoint.dart';

class TransactionEndpointFields extends StatelessWidget {
  final TransactionType type;
  final MoneyEndpoint? source;
  final MoneyEndpoint? destination;
  final VoidCallback onPickSource;
  final VoidCallback onPickDestination;
  final VoidCallback? onSwap;

  const TransactionEndpointFields({
    super.key,
    required this.type,
    required this.source,
    required this.destination,
    required this.onPickSource,
    required this.onPickDestination,
    this.onSwap,
  });

  @override
  Widget build(BuildContext context) {
    final isPayment = type == TransactionType.creditPayment;
    final showSwap = type == TransactionType.transfer && onSwap != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (type.needsSource) ...[
          const SizedBox(height: 12),
          EndpointPickerField(
            label: isPayment ? 'Pagar desde' : 'Origen',
            value: source,
            showCreditAvailable: true,
            onTap: onPickSource,
          ),
        ],
        if (showSwap)
          Center(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                onSwap!();
              },
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.frostMist.withValues(alpha: 0.12),
                    width: 0.7,
                  ),
                ),
                child: const Icon(
                  LucideIcons.arrowUpDown,
                  size: 13,
                  color: AppColors.iceBlue,
                ),
              ),
            ),
          )
        else if (type.needsSource && type.needsDestination)
          const SizedBox(height: 10),
        if (type.needsDestination) ...[
          if (!type.needsSource) const SizedBox(height: 12),
          EndpointPickerField(
            label: isPayment ? 'Tarjeta destino' : 'Destino',
            value: destination,
            onTap: onPickDestination,
          ),
        ],
      ],
    );
  }
}

class TransactionCategorySection extends StatelessWidget {
  final TransactionType type;
  final List<CategoryEntity> allCategories;
  final String? selectedId;
  final ValueChanged<String?> onChanged;
  final VoidCallback onOpenMore;

  const TransactionCategorySection({
    super.key,
    required this.type,
    required this.allCategories,
    required this.selectedId,
    required this.onChanged,
    required this.onOpenMore,
  });

  @override
  Widget build(BuildContext context) {
    final filtered = filterCategoriesForTransaction(type, allCategories);
    if (filtered.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),
        Text('Categoría', style: AppTypography.labelSmall),
        const SizedBox(height: 8),
        CategoryPickerRow(
          categories: filtered,
          selectedId: selectedId,
          onChanged: onChanged,
          onOpenMore: onOpenMore,
        ),
      ],
    );
  }
}

List<CategoryEntity> filterCategoriesForTransaction(
  TransactionType type,
  List<CategoryEntity> allCategories,
) {
  if (type == TransactionType.expense || type == TransactionType.refund) {
    return allCategories.where((c) => c.type == CategoryType.expense).toList();
  }
  if (type == TransactionType.income) {
    return allCategories.where((c) => c.type == CategoryType.income).toList();
  }
  return const [];
}
