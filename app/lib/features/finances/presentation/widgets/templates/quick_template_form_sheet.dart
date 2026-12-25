import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../../../core/utils/money_input_formatter.dart';
import '../../../domain/entities/quick_template_entity.dart';
import '../../../domain/entities/transaction_entity.dart';
import '../../controllers/finances_providers.dart';
import '../../providers/finances_repository_provider.dart';
import '../shared/category_picker_panel.dart';
import '../shared/endpoint_picker_panel.dart';
import '../shared/money_endpoint.dart';
import '../shared/transaction_form_fields.dart';
import '../shared/transaction_type_selector.dart';

enum _TemplatePickerMode { none, source, destination, category }

Future<void> showQuickTemplateFormSheet(
  BuildContext context, {
  QuickTemplateEntity? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _QuickTemplateFormSheet(existing: existing),
  );
}

class _QuickTemplateFormSheet extends ConsumerStatefulWidget {
  final QuickTemplateEntity? existing;

  const _QuickTemplateFormSheet({this.existing});

  @override
  ConsumerState<_QuickTemplateFormSheet> createState() =>
      _QuickTemplateFormSheetState();
}

class _QuickTemplateFormSheetState
    extends ConsumerState<_QuickTemplateFormSheet> {
  late TransactionType _type;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _amountCtrl;
  MoneyEndpoint? _source;
  MoneyEndpoint? _destination;
  String? _categoryId;
  _TemplatePickerMode _pickerMode = _TemplatePickerMode.none;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? TransactionType.expense;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _amountCtrl = TextEditingController(
      text: e == null ? '' : MoneyFormatter.toEditableText(e.amountCents),
    );
    _categoryId = e?.categoryId;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(financeAccountsProvider).valueOrNull ?? const [];
    final pockets = ref.watch(financePocketsProvider).valueOrNull ?? const [];
    final allCats = ref.watch(financeCategoriesProvider).valueOrNull ?? const [];
    final transactions =
        ref.watch(financeTransactionsProvider).valueOrNull ?? const [];
    final all = MoneyEndpoint.buildAll(accounts: accounts, pockets: pockets);
    final sourceOptions = MoneyEndpoint.sortByUsage(
      MoneyEndpoint.sourceOptionsFor(
        _type,
        accounts: accounts,
        pockets: pockets,
      ),
      transactions: transactions,
    );
    final destinationOptions = MoneyEndpoint.sortByUsage(
      MoneyEndpoint.destinationOptionsFor(
        _type,
        accounts: accounts,
        pockets: pockets,
      ),
      transactions: transactions,
    );
    _hydrateEndpoints(all);
    final isPayment = _type == TransactionType.creditPayment;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: switch (_pickerMode) {
          _TemplatePickerMode.source => EndpointPickerPanel(
              title: isPayment ? 'Pagar desde' : 'Elegir origen',
              options: sourceOptions,
              selectedKey: _source?.key,
              onSelect: (v) => setState(() {
                _source = v;
                _pickerMode = _TemplatePickerMode.none;
              }),
              onBack: () => setState(() => _pickerMode = _TemplatePickerMode.none),
            ),
          _TemplatePickerMode.destination => EndpointPickerPanel(
              title: isPayment ? 'Tarjeta destino' : 'Elegir destino',
              options: destinationOptions,
              selectedKey: _destination?.key,
              onSelect: (v) => setState(() {
                _destination = v;
                _pickerMode = _TemplatePickerMode.none;
              }),
              onBack: () => setState(() => _pickerMode = _TemplatePickerMode.none),
            ),
          _TemplatePickerMode.category => CategoryPickerPanel(
              categories: filterCategoriesForTransaction(_type, allCats),
              selectedId: _categoryId,
              onSelect: (id) => setState(() {
                _categoryId = id;
                _pickerMode = _TemplatePickerMode.none;
              }),
              onBack: () => setState(() => _pickerMode = _TemplatePickerMode.none),
            ),
          _TemplatePickerMode.none => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null
                  ? 'Nuevo acceso rápido'
                  : 'Editar acceso rápido',
              style: AppTypography.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              'Registra en 1 toque gastos o recargas frecuentes',
              style: AppTypography.bodyMedium,
            ),
            const SizedBox(height: 14),
            TransactionTypeSelector(
              selected: _type,
              secondaryOptions: const [TransactionType.creditPayment],
              onChanged: (next) => setState(() {
                _type = next;
                _categoryId = null;
              }),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nombre (ej. Camión, Transbordo, Agua)',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: const [MoneyInputFormatter()],
              decoration: const InputDecoration(
                labelText: 'Monto (MXN)',
                prefixText: '\$ ',
              ),
            ),
            TransactionEndpointFields(
              type: _type,
              source: _source,
              destination: _destination,
              onPickSource: () =>
                  setState(() => _pickerMode = _TemplatePickerMode.source),
              onPickDestination: () =>
                  setState(() => _pickerMode = _TemplatePickerMode.destination),
            ),
            TransactionCategorySection(
              type: _type,
              allCategories: allCats,
              selectedId: _categoryId,
              onChanged: (id) => setState(() => _categoryId = id),
              onOpenMore: () =>
                  setState(() => _pickerMode = _TemplatePickerMode.category),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: AppTypography.bodyMedium.copyWith(color: AppColors.error)),
            ],
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _submit,
              child: const Text('Guardar acceso rápido'),
            ),
          ],
        ),
        },
      ),
    );
  }

  void _hydrateEndpoints(List<MoneyEndpoint> all) {
    final e = widget.existing;
    if (e == null) return;
    _source ??= MoneyEndpoint.resolveById(
      options: all,
      accountId: e.sourceAccountId,
      pocketId: e.sourcePocketId,
    );
    _destination ??= MoneyEndpoint.resolveById(
      options: all,
      accountId: e.destinationAccountId,
      pocketId: e.destinationPocketId,
    );
  }

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    final cents = MoneyFormatter.parseToCents(_amountCtrl.text);
    if (title.isEmpty || cents == null || cents <= 0) {
      setState(() => _error = 'Completa nombre y un monto mayor a 0.');
      return;
    }
    if ((_type.needsSource && _source == null) ||
        (_type.needsDestination && _destination == null)) {
      setState(() => _error = 'Selecciona origen y destino según corresponda.');
      return;
    }
    final now = DateTime.now();
    await ref.read(financesRepositoryProvider).saveQuickTemplate(
          QuickTemplateEntity(
            id: widget.existing?.id ?? const Uuid().v4(),
            title: title,
            type: _type,
            amountCents: cents,
            sourceAccountId: _type.needsSource ? _source?.accountId : null,
            sourcePocketId: _type.needsSource ? _source?.pocketId : null,
            destinationAccountId:
                _type.needsDestination ? _destination?.accountId : null,
            destinationPocketId:
                _type.needsDestination ? _destination?.pocketId : null,
            categoryId: _categoryId,
            createdAt: widget.existing?.createdAt ?? now,
            updatedAt: now,
          ),
        );
    if (mounted) Navigator.of(context).pop();
  }
}
