import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../../domain/entities/category_entity.dart';
import '../../../domain/entities/transaction_entity.dart';
import 'category_picker_row.dart';
import 'endpoint_picker_panel.dart';
import 'money_endpoint.dart';

class TransactionEndpointFields extends StatelessWidget {
  final TransactionType type;
  final MoneyEndpoint? source;
  final MoneyEndpoint? destination;
  final VoidCallback onPickSource;
  final VoidCallback onPickDestination;

  const TransactionEndpointFields({
    super.key,
    required this.type,
    required this.source,
    required this.destination,
    required this.onPickSource,
    required this.onPickDestination,
  });

  @override
  Widget build(BuildContext context) {
    final isPayment = type == TransactionType.creditPayment;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (type.needsSource) ...[
          const SizedBox(height: 12),
          EndpointPickerField(
            label: isPayment ? 'Pagar desde' : 'Origen',
            value: source,
            onTap: onPickSource,
          ),
        ],
        if (type.needsDestination) ...[
          const SizedBox(height: 10),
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
