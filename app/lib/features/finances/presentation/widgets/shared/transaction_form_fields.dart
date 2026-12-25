import 'package:material_ui/material_ui.dart';
import '../../../../../core/theme/theme.dart';
import '../../../domain/entities/category_entity.dart';
import '../../../domain/entities/transaction_entity.dart';
import 'category_picker_row.dart';
import 'endpoint_dropdown_field.dart';
import 'money_endpoint.dart';

class TransactionEndpointFields extends StatelessWidget {
  final TransactionType type;
  final List<MoneyEndpoint> allOptions;
  final List<MoneyEndpoint> creditOptions;
  final List<MoneyEndpoint> nonCreditOptions;
  final MoneyEndpoint? source;
  final MoneyEndpoint? destination;
  final ValueChanged<MoneyEndpoint?> onSourceChanged;
  final ValueChanged<MoneyEndpoint?> onDestinationChanged;

  const TransactionEndpointFields({
    super.key,
    required this.type,
    required this.allOptions,
    required this.creditOptions,
    required this.nonCreditOptions,
    required this.source,
    required this.destination,
    required this.onSourceChanged,
    required this.onDestinationChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isPayment = type == TransactionType.creditPayment;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (type.needsSource) ...[
          const SizedBox(height: 12),
          EndpointDropdownField(
            label: isPayment ? 'Pagar desde' : 'Cuenta / apartado origen',
            options: isPayment ? nonCreditOptions : allOptions,
            value: source,
            onChanged: onSourceChanged,
          ),
        ],
        if (type.needsDestination) ...[
          const SizedBox(height: 12),
          EndpointDropdownField(
            label: isPayment
                ? 'Tarjeta de crédito destino'
                : 'Cuenta / apartado destino',
            options: isPayment ? creditOptions : allOptions,
            value: destination,
            onChanged: onDestinationChanged,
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

  const TransactionCategorySection({
    super.key,
    required this.type,
    required this.allCategories,
    required this.selectedId,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final filtered = _filter();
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
        ),
      ],
    );
  }

  List<CategoryEntity> _filter() {
    if (type == TransactionType.expense || type == TransactionType.refund) {
      return allCategories.where((c) => c.type == CategoryType.expense).toList();
    }
    if (type == TransactionType.income) {
      return allCategories.where((c) => c.type == CategoryType.income).toList();
    }
    return const [];
  }
}
