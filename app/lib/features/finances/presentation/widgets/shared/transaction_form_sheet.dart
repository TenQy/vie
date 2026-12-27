import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';
import 'package:vie/core/theme/ice_input_decoration.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/utils/money_formatter.dart';
import 'package:vie/core/widgets/ice_bottom_sheet.dart';
import 'package:vie/core/widgets/ice_confirm_dialog.dart';
import 'package:vie/core/widgets/ice_date_picker_panel.dart';
import 'package:vie/core/widgets/ice_primary_button.dart';
import 'package:vie/core/widgets/ice_toast.dart';
import 'package:vie/core/widgets/safe_action.dart';
import 'package:vie/features/finances/domain/entities/balance_check.dart';
import 'package:vie/features/finances/domain/entities/category_entity.dart';
import 'package:vie/features/finances/domain/entities/quick_template_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/presentation/controllers/finances_providers.dart';
import 'package:vie/features/finances/presentation/providers/finances_repository_provider.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';
import 'package:vie/features/finances/presentation/widgets/shared/balance_warning_dialog.dart';
import 'package:vie/features/finances/presentation/widgets/shared/category_picker_panel.dart';
import 'package:vie/features/finances/presentation/widgets/shared/endpoint_picker_panel.dart';
import 'package:vie/features/finances/presentation/widgets/shared/money_endpoint.dart';
import 'package:vie/features/finances/presentation/widgets/shared/transaction_form_fields.dart';
import 'package:vie/features/finances/presentation/widgets/shared/transaction_form_parts.dart';
import 'package:vie/features/finances/presentation/widgets/shared/transaction_form_suggestions.dart';
import 'package:vie/features/finances/presentation/widgets/shared/transaction_type_selector.dart';

enum _PickerMode { none, source, destination, date, category }

Future<void> showTransactionFormSheet(
  BuildContext context, {
  TransactionEntity? existing,
  TransactionType initialType = TransactionType.expense,
  String? preselectedSourceAccountId,
  String? preselectedSourcePocketId,
  String? preselectedDestinationAccountId,
}) {
  return showIceBottomSheet<void>(
    context,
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
  late final FocusNode _titleFocus;
  MoneyEndpoint? _source;
  MoneyEndpoint? _destination;
  String? _categoryId;
  late DateTime _occurredAt;
  bool _showNotes = false;
  _PickerMode _pickerMode = _PickerMode.none;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = widget.initialType;
    _amountCtrl = TextEditingController(
      text: e == null ? '' : MoneyFormatter.toEditableText(e.amountCents),
    );
    _amountCtrl.addListener(_onAmountChanged);
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _titleCtrl.addListener(_onTitleChanged);
    _titleFocus = FocusNode()..addListener(_onTitleChanged);
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
    _showNotes = (e?.notes?.trim().isNotEmpty ?? false);
    _categoryId = e?.categoryId;
    _occurredAt = e?.occurredAt ?? DateTime.now();
  }

  void _onAmountChanged() => setState(() => _error = null);
  void _onTitleChanged() => setState(() {});

  @override
  void dispose() {
    _amountCtrl.removeListener(_onAmountChanged);
    _amountCtrl.dispose();
    _titleCtrl.removeListener(_onTitleChanged);
    _titleCtrl.dispose();
    _titleFocus.removeListener(_onTitleChanged);
    _titleFocus.dispose();
    _notesCtrl.dispose();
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
    if (_source != null && !sourceOptions.any((o) => o.key == _source!.key)) {
      _source = null;
    }
    if (_destination != null &&
        !destinationOptions.any((o) => o.key == _destination!.key)) {
      _destination = null;
    }
    final canSwap = _type == TransactionType.transfer &&
        _source != null &&
        _destination != null &&
        sourceOptions.any((o) => o.key == _destination!.key) &&
        destinationOptions.any((o) => o.key == _source!.key);

    final isPayment = _type == TransactionType.creditPayment;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: switch (_pickerMode) {
        _PickerMode.source => EndpointPickerPanel(
            key: const ValueKey('pick_src'),
            title: isPayment ? 'Pagar desde' : 'Elegir origen',
            options: sourceOptions,
            selectedKey: _source?.key,
            showCreditAvailable: true,
            onSelect: (v) => setState(() {
              _source = v;
              _pickerMode = _PickerMode.none;
              _error = null;
            }),
            onBack: () => setState(() => _pickerMode = _PickerMode.none),
          ),
        _PickerMode.destination => EndpointPickerPanel(
            key: const ValueKey('pick_dst'),
            title: isPayment ? 'Tarjeta destino' : 'Elegir destino',
            options: destinationOptions,
            selectedKey: _destination?.key,
            onSelect: (v) => setState(() {
              _destination = v;
              _pickerMode = _PickerMode.none;
              _error = null;
            }),
            onBack: () => setState(() => _pickerMode = _PickerMode.none),
          ),
        _PickerMode.date => IceDatePickerPanel(
            key: const ValueKey('pick_date'),
            selectedDate: _occurredAt,
            onSelect: (picked) => setState(() {
              _occurredAt = picked;
              _pickerMode = _PickerMode.none;
            }),
            onBack: () => setState(() => _pickerMode = _PickerMode.none),
          ),
        _PickerMode.category => CategoryPickerPanel(
            key: const ValueKey('pick_cat'),
            categories: filterCategoriesForTransaction(_type, allCats),
            selectedId: _categoryId,
            onSelect: (id) => setState(() {
              _categoryId = id;
              _pickerMode = _PickerMode.none;
            }),
            onBack: () => setState(() => _pickerMode = _PickerMode.none),
          ),
        _PickerMode.none => _buildForm(
            allCats,
            allTx: transactions,
            allEndpoints: all,
            canSwap: canSwap,
          ),
      },
    );
  }

  Widget _buildForm(
    List<CategoryEntity> allCats, {
    required List<TransactionEntity> allTx,
    required List<MoneyEndpoint> allEndpoints,
    required bool canSwap,
  }) {
    final accent = FinancesVisuals.colorForTransactionType(_type);
    final balanceWarning = _evaluateBalance();
    final amountCents = MoneyFormatter.parseToCents(_amountCtrl.text) ?? 0;
    final showSuggestions = widget.existing == null &&
        (_titleFocus.hasFocus || _titleCtrl.text.trim().isNotEmpty);
    final suggestions = showSuggestions
        ? buildTitleSuggestions(
            transactions: allTx,
            type: _type,
            query: _titleCtrl.text,
          )
        : const <TitleSuggestion>[];
    final canSaveTemplate =
        widget.existing != null && _type != TransactionType.adjustment;
    return Column(
      key: const ValueKey('tx_form'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.existing == null
                    ? 'Nuevo movimiento'
                    : 'Editar movimiento',
                style: AppTypography.titleLarge.copyWith(fontSize: 22),
              ),
            ),
            if (widget.existing != null)
              IceArchiveAction(
                tooltip: 'Eliminar movimiento',
                label: 'Eliminar',
                onTap: _confirmDelete,
              ),
          ],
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
        HeroAmountField(controller: _amountCtrl, accent: accent),
        if (balanceWarning != null && balanceWarning.isInsufficient) ...[
          const SizedBox(height: 8),
          BalanceWarningRow(
            result: balanceWarning,
            sourceLabel: _source?.label ?? 'esta cuenta',
          ),
        ] else if (_type.needsSource && _source != null && amountCents > 0)
          ProjectedBalanceLine(
            source: _source!,
            amountCents: amountCents,
            refundedPreviousCents: _refundedPreviousCents(),
          ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _titleCtrl,
                focusNode: _titleFocus,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                decoration: iceInputDecoration(
                  label: 'Concepto',
                  hint: _type == TransactionType.transfer
                      ? 'Ej. Recarga Urbani'
                      : 'Ej. Agua, Camión, Sueldo',
                ),
              ),
            ),
            const SizedBox(width: 8),
            TransactionDatePill(date: _occurredAt, onTap: _pickDate),
          ],
        ),
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: 8),
          TitleSuggestionsStrip(
            suggestions: suggestions,
            onSelect: (suggestion) =>
                _applySuggestion(suggestion, allEndpoints),
          ),
        ],
        TransactionEndpointFields(
          type: _type,
          source: _source,
          destination: _destination,
          onSwap: canSwap
              ? () => setState(() {
                    final temp = _source;
                    _source = _destination;
                    _destination = temp;
                  })
              : null,
          onPickSource: () {
            FocusScope.of(context).unfocus();
            setState(() => _pickerMode = _PickerMode.source);
          },
          onPickDestination: () {
            FocusScope.of(context).unfocus();
            setState(() => _pickerMode = _PickerMode.destination);
          },
        ),
        TransactionCategorySection(
          type: _type,
          allCategories: allCats,
          selectedId: _categoryId,
          onChanged: (id) => setState(() => _categoryId = id),
          onOpenMore: () {
            FocusScope.of(context).unfocus();
            setState(() => _pickerMode = _PickerMode.category);
          },
        ),
        const SizedBox(height: 10),
        if (_showNotes)
          TextField(
            controller: _notesCtrl,
            textCapitalization: TextCapitalization.sentences,
            decoration: iceInputDecoration(label: 'Nota', hint: 'Opcional'),
          )
        else
          Align(
            alignment: Alignment.centerLeft,
            child: GestureDetector(
              onTap: () => setState(() => _showNotes = true),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      LucideIcons.plus,
                      size: 13,
                      color: AppColors.iceTextMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Agregar nota',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.iceTextMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(
            _error!,
            style: AppTypography.bodyMedium.copyWith(color: AppColors.iceCoral),
          ),
        ],
        if (canSaveTemplate) ...[
          const SizedBox(height: 12),
          Center(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _saveAsQuickTemplate,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.zap,
                      size: 13.5,
                      color: AppColors.iceBlue,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Guardar como acceso rápido',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.iceBlue,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        IcePrimaryButton(
          label:
              widget.existing == null ? 'Guardar movimiento' : 'Actualizar',
          onTap: _submit,
        ),
      ],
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

  void _pickDate() {
    HapticFeedback.selectionClick();
    FocusScope.of(context).unfocus();
    setState(() => _pickerMode = _PickerMode.date);
  }

  Future<void> _submit() async {
    final cents = MoneyFormatter.parseToCents(_amountCtrl.text);
    final title = _titleCtrl.text.trim();
    if (cents == null || cents <= 0 || title.isEmpty) {
      return setState(
        () => _error = 'Completa el concepto y un monto mayor a 0.',
      );
    }
    if ((_type.needsSource && _source == null) ||
        (_type.needsDestination && _destination == null)) {
      return setState(() => _error = 'Selecciona cuenta origen y destino.');
    }
    if ((_type == TransactionType.transfer ||
            _type == TransactionType.creditPayment) &&
        _source?.key == _destination?.key) {
      return setState(() => _error = 'Origen y destino deben ser distintos.');
    }
    final balanceCheck = _evaluateBalance();
    if (balanceCheck != null && balanceCheck.isInsufficient) {
      final proceed = await confirmOutgoingBalance(
        context,
        check: balanceCheck,
        sourceName: _source?.label ?? 'la cuenta elegida',
      );
      if (!proceed || !mounted) return;
    }
    final now = DateTime.now();
    final existing = widget.existing;
    final isAdjustment = _type == TransactionType.adjustment;
    final tx = TransactionEntity(
      id: existing?.id ?? const Uuid().v4(),
      type: _type,
      amountCents: cents,
      title: title,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      // Adjustments hide endpoint pickers, so preserve their original target IDs.
      sourceAccountId: isAdjustment
          ? existing?.sourceAccountId
          : (_type.needsSource ? _source?.accountId : null),
      sourcePocketId: isAdjustment
          ? existing?.sourcePocketId
          : (_type.needsSource ? _source?.pocketId : null),
      destinationAccountId: isAdjustment
          ? existing?.destinationAccountId
          : (_type.needsDestination ? _destination?.accountId : null),
      destinationPocketId: isAdjustment
          ? existing?.destinationPocketId
          : (_type.needsDestination ? _destination?.pocketId : null),
      categoryId: _categoryId,
      occurredAt: _occurredAt,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    final repo = ref.read(financesRepositoryProvider);
    final saved = await runSafeAction(
      context,
      () => existing == null
          ? repo.recordTransaction(tx)
          : repo.updateTransaction(tx),
      fallbackMessage: 'No se pudo guardar el movimiento.',
    );
    if (!saved || !mounted) return;
    final formatted = MoneyFormatter.format(
      tx.amountCents,
      compactZeroDecimals: true,
    );
    final accent = FinancesVisuals.colorForTransactionType(tx.type);
    if (existing == null) {
      showIceToast(
        context,
        message: '${tx.title} · $formatted',
        accent: accent,
        duration: const Duration(milliseconds: 4000),
        actionLabel: 'Deshacer',
        onAction: () => runDetachedAction(
          () => repo.deleteTransaction(tx.id),
          debugLabel: 'undo create transaction',
        ),
      );
    } else {
      showIceToast(
        context,
        message: 'Movimiento actualizado',
        accent: accent,
        duration: const Duration(milliseconds: 4000),
        actionLabel: 'Deshacer',
        onAction: () => runDetachedAction(
          () => repo.updateTransaction(existing),
          debugLabel: 'undo update transaction',
        ),
      );
    }
    Navigator.of(context).pop();
  }

  int _refundedPreviousCents() {
    final e = widget.existing;
    if (e == null || !e.type.needsSource || _source == null) return 0;
    final existingSourceKey = e.sourcePocketId != null
        ? 'pkt:${e.sourcePocketId}'
        : (e.sourceAccountId != null ? 'acc:${e.sourceAccountId}' : null);
    return existingSourceKey == _source!.key ? e.amountCents : 0;
  }

  void _applySuggestion(
    TitleSuggestion suggestion,
    List<MoneyEndpoint> allEndpoints,
  ) {
    setState(() {
      _titleCtrl.text = suggestion.title;
      _titleCtrl.selection = TextSelection.collapsed(
        offset: suggestion.title.length,
      );
      _categoryId = suggestion.categoryId ?? _categoryId;
      if (_type.needsSource) {
        _source = MoneyEndpoint.resolveById(
              options: allEndpoints,
              accountId: suggestion.sourceAccountId,
              pocketId: suggestion.sourcePocketId,
            ) ??
            _source;
      }
      if (_type.needsDestination) {
        _destination = MoneyEndpoint.resolveById(
              options: allEndpoints,
              accountId: suggestion.destinationAccountId,
              pocketId: suggestion.destinationPocketId,
            ) ??
            _destination;
      }
      _error = null;
    });
    _titleFocus.unfocus();
  }

  Future<void> _saveAsQuickTemplate() async {
    final cents = MoneyFormatter.parseToCents(_amountCtrl.text);
    final title = _titleCtrl.text.trim();
    if (cents == null || cents <= 0 || title.isEmpty) {
      return setState(
        () => _error = 'Completa el concepto y un monto mayor a 0.',
      );
    }
    if ((_type.needsSource && _source == null) ||
        (_type.needsDestination && _destination == null)) {
      return setState(() => _error = 'Selecciona cuenta origen y destino.');
    }
    final now = DateTime.now();
    final template = QuickTemplateEntity(
      id: const Uuid().v4(),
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
      createdAt: now,
      updatedAt: now,
    );
    final saved = await runSafeAction(
      context,
      () => ref.read(financesRepositoryProvider).saveQuickTemplate(template),
      fallbackMessage: 'No se pudo crear el acceso rápido.',
    );
    if (!saved || !mounted) return;
    showIceToast(
      context,
      message: 'Acceso rápido creado: $title',
      icon: LucideIcons.zap,
      accent: AppColors.iceBlue,
    );
  }

  BalanceCheckResult? _evaluateBalance() {
    if (!_type.needsSource || _source == null) return null;
    final cents = MoneyFormatter.parseToCents(_amountCtrl.text);
    if (cents == null || cents <= 0) return null;
    return checkOutgoingBalance(
      amountCents: cents,
      balanceCents: _source!.balanceCents,
      creditLimitCents: _source!.creditLimitCents,
      isCredit: _source!.isCredit,
      refundedPreviousCents: _refundedPreviousCents(),
    );
  }

  Future<void> _confirmDelete() async {
    final existing = widget.existing;
    if (existing == null) return;
    final ok = await showIceConfirmDialog(
      context,
      title: 'Eliminar movimiento',
      message:
          '¿Eliminar "${existing.title}"? Se revertirá su efecto en el saldo.',
      confirmLabel: 'Eliminar',
      icon: LucideIcons.trash2,
    );
    if (!ok || !mounted) return;
    final repo = ref.read(financesRepositoryProvider);
    final deleted = await runSafeAction(
      context,
      () => repo.deleteTransaction(existing.id),
      fallbackMessage: 'No se pudo eliminar el movimiento.',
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
        () => repo.recordTransaction(existing),
        debugLabel: 'undo delete transaction',
      ),
    );
    Navigator.of(context).pop();
  }
}
