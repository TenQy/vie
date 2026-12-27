import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';
import 'package:vie/core/theme/ice_input_decoration.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/utils/money_formatter.dart';
import 'package:vie/core/utils/money_input_formatter.dart';
import 'package:vie/core/widgets/ice_bottom_sheet.dart';
import 'package:vie/core/widgets/ice_confirm_dialog.dart';
import 'package:vie/core/widgets/ice_primary_button.dart';
import 'package:vie/core/widgets/ice_toast.dart';
import 'package:vie/core/widgets/safe_action.dart';
import 'package:vie/features/finances/domain/entities/category_entity.dart';
import 'package:vie/features/finances/domain/entities/quick_template_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/presentation/controllers/finances_providers.dart';
import 'package:vie/features/finances/presentation/providers/finances_repository_provider.dart';
import 'package:vie/features/finances/presentation/widgets/shared/category_picker_panel.dart';
import 'package:vie/features/finances/presentation/widgets/shared/endpoint_picker_panel.dart';
import 'package:vie/features/finances/presentation/widgets/shared/money_endpoint.dart';
import 'package:vie/features/finances/presentation/widgets/shared/transaction_form_fields.dart';
import 'package:vie/features/finances/presentation/widgets/shared/transaction_type_selector.dart';

enum _TemplatePickerMode { none, source, destination, category }

/// Frosted sheet to create, edit, or delete a 1-tap quick template.
Future<void> showQuickTemplateFormSheet(
  BuildContext context, {
  QuickTemplateEntity? existing,
}) {
  return showIceBottomSheet<void>(
    context,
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
    final bundle = MoneyEndpoint.optionsBundleFor(
      _type,
      accounts: accounts,
      pockets: pockets,
      transactions: transactions,
    );
    final all = bundle.all;
    final sourceOptions = bundle.source;
    final destinationOptions = bundle.destination;
    _hydrateEndpoints(all);
    final isPayment = _type == TransactionType.creditPayment;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: switch (_pickerMode) {
        _TemplatePickerMode.source => EndpointPickerPanel(
            key: const ValueKey('tpl_src'),
            title: isPayment ? 'Pagar desde' : 'Elegir origen',
            options: sourceOptions,
            selectedKey: _source?.key,
            showCreditAvailable: true,
            onSelect: (v) => setState(() {
              _source = v;
              _pickerMode = _TemplatePickerMode.none;
              _error = null;
            }),
            onBack: () => setState(() => _pickerMode = _TemplatePickerMode.none),
          ),
        _TemplatePickerMode.destination => EndpointPickerPanel(
            key: const ValueKey('tpl_dst'),
            title: isPayment ? 'Tarjeta destino' : 'Elegir destino',
            options: destinationOptions,
            selectedKey: _destination?.key,
            onSelect: (v) => setState(() {
              _destination = v;
              _pickerMode = _TemplatePickerMode.none;
              _error = null;
            }),
            onBack: () => setState(() => _pickerMode = _TemplatePickerMode.none),
          ),
        _TemplatePickerMode.category => CategoryPickerPanel(
            key: const ValueKey('tpl_cat'),
            categories: filterCategoriesForTransaction(_type, allCats),
            selectedId: _categoryId,
            onSelect: (id) => setState(() {
              _categoryId = id;
              _pickerMode = _TemplatePickerMode.none;
            }),
            onBack: () => setState(() => _pickerMode = _TemplatePickerMode.none),
          ),
        _TemplatePickerMode.none => _buildForm(allCats),
      },
    );
  }

  Widget _buildForm(List<CategoryEntity> allCats) {
    return Column(
      key: const ValueKey('tpl_form'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.existing == null
                    ? 'Nuevo acceso rápido'
                    : 'Editar acceso rápido',
                style: AppTypography.titleLarge.copyWith(fontSize: 22),
              ),
            ),
            if (widget.existing != null)
              IceArchiveAction(
                tooltip: 'Eliminar acceso rápido',
                label: 'Eliminar',
                onTap: _confirmDelete,
              ),
          ],
        ),
        const SizedBox(height: 14),
        TransactionTypeSelector(
          selected: _type,
          secondaryOptions: const [TransactionType.creditPayment],
          onChanged: (next) => setState(() {
            _type = next;
            _categoryId = null;
            _error = null;
          }),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _titleCtrl,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          decoration: iceInputDecoration(
            label: 'Nombre',
            hint: 'Ej. Camión, Transbordo, Agua',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _amountCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: const [MoneyInputFormatter()],
          decoration: iceInputDecoration(
            label: 'Monto',
            hint: '0.00',
            prefix: '\$ ',
          ),
        ),
        TransactionEndpointFields(
          type: _type,
          source: _source,
          destination: _destination,
          onPickSource: () {
            FocusScope.of(context).unfocus();
            setState(() => _pickerMode = _TemplatePickerMode.source);
          },
          onPickDestination: () {
            FocusScope.of(context).unfocus();
            setState(() => _pickerMode = _TemplatePickerMode.destination);
          },
        ),
        TransactionCategorySection(
          type: _type,
          allCategories: allCats,
          selectedId: _categoryId,
          onChanged: (id) => setState(() => _categoryId = id),
          onOpenMore: () {
            FocusScope.of(context).unfocus();
            setState(() => _pickerMode = _TemplatePickerMode.category);
          },
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(
            _error!,
            style: AppTypography.bodyMedium.copyWith(color: AppColors.iceCoral),
          ),
        ],
        const SizedBox(height: 20),
        IcePrimaryButton(
          label: widget.existing == null
              ? 'Guardar acceso rápido'
              : 'Guardar cambios',
          onTap: _submit,
        ),
      ],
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

  Future<void> _confirmDelete() async {
    final existing = widget.existing;
    if (existing == null) return;
    final ok = await showIceConfirmDialog(
      context,
      title: 'Eliminar acceso rápido',
      message: '¿Eliminar "${existing.title}" de tus accesos rápidos?',
      confirmLabel: 'Eliminar',
      icon: LucideIcons.trash2,
    );
    if (!ok || !mounted) return;
    final repo = ref.read(financesRepositoryProvider);
    final deleted = await runSafeAction(
      context,
      () => repo.deleteQuickTemplate(existing.id),
      fallbackMessage: 'No se pudo eliminar el acceso rápido.',
    );
    if (!deleted || !mounted) return;
    showIceToast(
      context,
      message: 'Eliminado: ${existing.title}',
      icon: LucideIcons.trash2,
      accent: AppColors.iceCoral,
      duration: const Duration(milliseconds: 4000),
      actionLabel: 'Deshacer',
      onAction: () => runDetachedAction(
        () => repo.saveQuickTemplate(existing),
        debugLabel: 'undo delete quick template',
      ),
    );
    Navigator.of(context).pop();
  }

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    final cents = MoneyFormatter.parseToCents(_amountCtrl.text);
    if (title.isEmpty || cents == null || cents <= 0) {
      return setState(
        () => _error = 'Completa nombre y un monto mayor a 0.',
      );
    }
    if ((_type.needsSource && _source == null) ||
        (_type.needsDestination && _destination == null)) {
      return setState(
        () => _error = 'Selecciona origen y destino según corresponda.',
      );
    }
    final now = DateTime.now();
    final saved = await runSafeAction(
      context,
      () => ref.read(financesRepositoryProvider).saveQuickTemplate(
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
          ),
      fallbackMessage: 'No se pudo guardar el acceso rápido.',
    );
    if (!saved || !mounted) return;
    showIceToast(
      context,
      message: widget.existing == null
          ? 'Acceso rápido creado: $title'
          : 'Acceso rápido guardado: $title',
    );
    Navigator.of(context).pop();
  }
}
