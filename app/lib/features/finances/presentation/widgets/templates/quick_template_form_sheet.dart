import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../domain/entities/quick_template_entity.dart';
import '../../../domain/entities/transaction_entity.dart';
import '../../controllers/finances_providers.dart';
import '../../providers/finances_repository_provider.dart';
import '../shared/money_endpoint.dart';
import '../shared/transaction_form_fields.dart';
import '../shared/transaction_type_selector.dart';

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
    final all = MoneyEndpoint.buildAll(accounts: accounts, pockets: pockets);
    final credit = MoneyEndpoint.buildAll(
      accounts: accounts,
      pockets: pockets,
      creditOnly: true,
      includePockets: false,
    );
    final nonCredit = MoneyEndpoint.buildAll(
      accounts: accounts,
      pockets: pockets,
      excludeCredit: true,
    );
    _hydrateEndpoints(all);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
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
              options: const [
                TransactionType.expense,
                TransactionType.income,
                TransactionType.transfer,
                TransactionType.creditPayment,
              ],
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
              decoration: const InputDecoration(
                labelText: 'Monto (MXN)',
                prefixText: '\$ ',
              ),
            ),
            TransactionEndpointFields(
              type: _type,
              allOptions: all,
              creditOptions: credit,
              nonCreditOptions: nonCredit,
              source: _source,
              destination: _destination,
              onSourceChanged: (v) => setState(() => _source = v),
              onDestinationChanged: (v) => setState(() => _destination = v),
            ),
            TransactionCategorySection(
              type: _type,
              allCategories: allCats,
              selectedId: _categoryId,
              onChanged: (id) => setState(() => _categoryId = id),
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
      ),
    );
  }

  void _hydrateEndpoints(List<MoneyEndpoint> all) {
    final e = widget.existing;
    if (e == null) return;
    if (_source == null && e.sourceAccountId != null) {
      final k = e.sourcePocketId != null
          ? 'pkt:${e.sourcePocketId}'
          : 'acc:${e.sourceAccountId}';
      _source = all.where((o) => o.key == k).firstOrNull;
    }
    if (_destination == null && e.destinationAccountId != null) {
      final k = e.destinationPocketId != null
          ? 'pkt:${e.destinationPocketId}'
          : 'acc:${e.destinationAccountId}';
      _destination = all.where((o) => o.key == k).firstOrNull;
    }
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
