import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../../../core/utils/money_input_formatter.dart';
import '../../../domain/entities/transaction_entity.dart';
import '../../controllers/finances_providers.dart';
import '../../providers/finances_repository_provider.dart';
import 'money_endpoint.dart';
import 'transaction_form_fields.dart';
import 'transaction_type_selector.dart';

Future<void> showTransactionFormSheet(
  BuildContext context, {
  TransactionEntity? existing,
  TransactionType initialType = TransactionType.expense,
  String? preselectedSourceAccountId,
  String? preselectedSourcePocketId,
  String? preselectedDestinationAccountId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _TransactionFormSheet(
      existing: existing,
      initialType: existing?.type ?? initialType,
      preselectedSourceAccountId: preselectedSourceAccountId,
      preselectedSourcePocketId: preselectedSourcePocketId,
      preselectedDestinationAccountId: preselectedDestinationAccountId,
    ),
  );
}

class _TransactionFormSheet extends ConsumerStatefulWidget {
  final TransactionEntity? existing;
  final TransactionType initialType;
  final String? preselectedSourceAccountId;
  final String? preselectedSourcePocketId;
  final String? preselectedDestinationAccountId;

  const _TransactionFormSheet({
    this.existing,
    required this.initialType,
    this.preselectedSourceAccountId,
    this.preselectedSourcePocketId,
    this.preselectedDestinationAccountId,
  });

  @override
  ConsumerState<_TransactionFormSheet> createState() =>
      _TransactionFormSheetState();
}

class _TransactionFormSheetState extends ConsumerState<_TransactionFormSheet> {
  late TransactionType _type;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _notesCtrl;
  MoneyEndpoint? _source;
  MoneyEndpoint? _destination;
  String? _categoryId;
  late DateTime _occurredAt;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = widget.initialType;
    _amountCtrl = TextEditingController(
      text: e == null ? '' : MoneyFormatter.toEditableText(e.amountCents),
    );
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
    _categoryId = e?.categoryId;
    _occurredAt = e?.occurredAt ?? DateTime.now();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _titleCtrl.dispose();
    _notesCtrl.dispose();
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
            _FormHeader(
              isEditing: widget.existing != null,
              onDelete: widget.existing == null ? null : _delete,
            ),
            const SizedBox(height: 14),
            if (widget.existing?.type != TransactionType.adjustment) ...[
              TransactionTypeSelector(
                selected: _type,
                onChanged: (next) => setState(() {
                  _type = next;
                  _categoryId = null;
                  _error = null;
                }),
              ),
              const SizedBox(height: 14),
            ],
            TextField(
              controller: _amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: const [MoneyInputFormatter()],
              decoration: const InputDecoration(
                labelText: 'Monto (MXN)',
                prefixText: '\$ ',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: _type == TransactionType.transfer
                    ? 'Concepto (ej. Recarga Urbani)'
                    : 'Concepto (ej. Agua, Camión, Sueldo)',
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
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today, size: 16),
              label: Text(
                'Fecha: ${_occurredAt.day.toString().padLeft(2, '0')}/${_occurredAt.month.toString().padLeft(2, '0')}/${_occurredAt.year}',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesCtrl,
              decoration: const InputDecoration(labelText: 'Nota (opcional)'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: AppTypography.bodyMedium.copyWith(color: AppColors.error)),
            ],
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _submit,
              child: Text(widget.existing == null ? 'Guardar movimiento' : 'Actualizar'),
            ),
          ],
        ),
      ),
    );
  }

  void _hydrateEndpoints(List<MoneyEndpoint> all) {
    final e = widget.existing;
    if (e == null) {
      _source ??= MoneyEndpoint.resolveById(
        options: all,
        accountId: widget.preselectedSourceAccountId,
        pocketId: widget.preselectedSourcePocketId,
      );
      _destination ??= MoneyEndpoint.resolveById(
        options: all,
        accountId: widget.preselectedDestinationAccountId,
        pocketId: null,
      );
      return;
    }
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

  Future<void> _pickDate() async {
    final p = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (p == null) return;
    setState(() => _occurredAt = DateTime(p.year, p.month, p.day, _occurredAt.hour, _occurredAt.minute));
  }

  Future<void> _submit() async {
    final cents = MoneyFormatter.parseToCents(_amountCtrl.text);
    final title = _titleCtrl.text.trim();
    if (cents == null || cents <= 0 || title.isEmpty) {
      setState(() => _error = 'Completa el concepto y un monto mayor a 0.');
      return;
    }
    if ((_type.needsSource && _source == null) ||
        (_type.needsDestination && _destination == null)) {
      setState(() => _error = 'Selecciona cuenta origen y destino.');
      return;
    }
    if ((_type == TransactionType.transfer || _type == TransactionType.creditPayment) &&
        _source?.key == _destination?.key) {
      setState(() => _error = 'Origen y destino deben ser distintos.');
      return;
    }
    final now = DateTime.now();
    final tx = TransactionEntity(
      id: widget.existing?.id ?? const Uuid().v4(),
      type: _type,
      amountCents: cents,
      title: title,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      sourceAccountId: _type.needsSource ? _source?.accountId : null,
      sourcePocketId: _type.needsSource ? _source?.pocketId : null,
      destinationAccountId: _type.needsDestination ? _destination?.accountId : null,
      destinationPocketId: _type.needsDestination ? _destination?.pocketId : null,
      categoryId: _categoryId,
      occurredAt: _occurredAt,
      createdAt: widget.existing?.createdAt ?? now,
      updatedAt: now,
    );
    final repo = ref.read(financesRepositoryProvider);
    if (widget.existing == null) {
      await repo.recordTransaction(tx);
    } else {
      await repo.updateTransaction(tx);
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    await ref.read(financesRepositoryProvider).deleteTransaction(widget.existing!.id);
    if (mounted) Navigator.of(context).pop();
  }
}

class _FormHeader extends StatelessWidget {
  final bool isEditing;
  final VoidCallback? onDelete;
  const _FormHeader({required this.isEditing, this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(isEditing ? 'Editar movimiento' : 'Nuevo movimiento', style: AppTypography.titleLarge)),
        if (onDelete != null)
          IconButton(onPressed: onDelete, icon: const Icon(Icons.delete_outline, color: AppColors.error)),
      ],
    );
  }
}
