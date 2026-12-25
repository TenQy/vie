import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';
import '../../../../../core/theme/ice_input_decoration.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/date_helpers.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../../../core/utils/money_input_formatter.dart';
import '../../../../../core/widgets/ice_bottom_sheet.dart';
import '../../../../../core/widgets/ice_confirm_dialog.dart';
import '../../../../../core/widgets/ice_date_picker_panel.dart';
import '../../../../../core/widgets/ice_primary_button.dart';
import '../../../domain/entities/balance_check.dart';
import '../../../domain/entities/category_entity.dart';
import '../../../domain/entities/transaction_entity.dart';
import '../../controllers/finances_providers.dart';
import '../../providers/finances_repository_provider.dart';
import '../../utils/finances_visuals.dart';
import 'category_picker_panel.dart';
import 'endpoint_picker_panel.dart';
import 'money_endpoint.dart';
import 'transaction_form_fields.dart';
import 'transaction_type_selector.dart';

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
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
    _showNotes = (e?.notes?.trim().isNotEmpty ?? false);
    _categoryId = e?.categoryId;
    _occurredAt = e?.occurredAt ?? DateTime.now();
  }

  void _onAmountChanged() => setState(() => _error = null);

  @override
  void dispose() {
    _amountCtrl.removeListener(_onAmountChanged);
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
        _PickerMode.none => _buildForm(allCats, canSwap: canSwap),
      },
    );
  }

  Widget _buildForm(List<CategoryEntity> allCats, {required bool canSwap}) {
    final accent = FinancesVisuals.colorForTransactionType(_type);
    final balanceWarning = _evaluateBalance();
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
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _confirmDelete,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  child: Text(
                    'Eliminar',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.iceCoral,
                    ),
                  ),
                ),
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
        _HeroAmountField(controller: _amountCtrl, accent: accent),
        if (balanceWarning != null && balanceWarning.isInsufficient) ...[
          const SizedBox(height: 8),
          _BalanceWarningPill(
            result: balanceWarning,
            sourceLabel: _source?.label ?? 'esta cuenta',
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _titleCtrl,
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
            _DatePill(date: _occurredAt, onTap: _pickDate),
          ],
        ),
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
        const SizedBox(height: 18),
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
      final sourceName = _source?.label ?? 'la cuenta elegida';
      final shortfall = MoneyFormatter.format(
        balanceCheck.shortfallCents,
        compactZeroDecimals: true,
      );
      final title = balanceCheck.isCreditLimit
          ? 'Límite de crédito excedido'
          : 'Saldo insuficiente';
      final message = balanceCheck.isCreditLimit
          ? 'Este cargo supera tu crédito disponible en $sourceName por $shortfall. ¿Guardar de todos modos?'
          : 'Te faltan $shortfall en $sourceName para este movimiento. ¿Guardar de todos modos?';
      final proceed = await showIceConfirmDialog(
        context,
        title: title,
        message: message,
        confirmLabel: 'Guardar igual',
        icon: LucideIcons.triangleAlert,
      );
      if (!proceed) return;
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
      destinationAccountId:
          _type.needsDestination ? _destination?.accountId : null,
      destinationPocketId:
          _type.needsDestination ? _destination?.pocketId : null,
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

  BalanceCheckResult? _evaluateBalance() {
    if (!_type.needsSource || _source == null) return null;
    final cents = MoneyFormatter.parseToCents(_amountCtrl.text);
    if (cents == null || cents <= 0) return null;
    final e = widget.existing;
    final existingSourceKey = e == null || !e.type.needsSource
        ? null
        : (e.sourcePocketId != null
            ? 'pkt:${e.sourcePocketId}'
            : (e.sourceAccountId != null ? 'acc:${e.sourceAccountId}' : null));
    final refunded = existingSourceKey == _source!.key ? e!.amountCents : 0;
    return checkOutgoingBalance(
      amountCents: cents,
      balanceCents: _source!.balanceCents,
      creditLimitCents: _source!.creditLimitCents,
      isCredit: _source!.isCredit,
      refundedPreviousCents: refunded,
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
    if (!ok) return;
    await ref.read(financesRepositoryProvider).deleteTransaction(existing.id);
    if (mounted) Navigator.of(context).pop();
  }
}

class _HeroAmountField extends StatelessWidget {
  final TextEditingController controller;
  final Color accent;

  const _HeroAmountField({required this.controller, required this.accent});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.12),
            Colors.white.withValues(alpha: 0.02),
          ],
        ),
        border: Border.all(
          color: accent.withValues(alpha: 0.24),
          width: 0.85,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '\$',
            style: AppTypography.moneyHero.copyWith(
              fontSize: 28,
              color: accent.withValues(alpha: 0.82),
            ),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: IntrinsicWidth(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 16),
                child: TextField(
                  controller: controller,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: const [MoneyInputFormatter()],
                  textAlign: TextAlign.start,
                  cursorColor: accent,
                  cursorWidth: 2,
                  cursorHeight: 30,
                  style: AppTypography.moneyHero.copyWith(
                    fontSize: 34,
                    color: AppColors.iceTextPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: '0.00',
                    hintStyle: AppTypography.moneyHero.copyWith(
                      fontSize: 34,
                      color: AppColors.iceTextMuted.withValues(alpha: 0.45),
                    ),
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 4),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BalanceWarningPill extends StatelessWidget {
  final BalanceCheckResult result;
  final String sourceLabel;

  const _BalanceWarningPill({
    required this.result,
    required this.sourceLabel,
  });

  @override
  Widget build(BuildContext context) {
    final shortfall = MoneyFormatter.format(
      result.shortfallCents,
      compactZeroDecimals: true,
    );
    final text = result.isCreditLimit
        ? 'Excede tu crédito disponible por $shortfall'
        : 'Te faltan $shortfall en $sourceLabel';
    return Row(
      children: [
        const Icon(
          LucideIcons.triangleAlert,
          size: 13,
          color: AppColors.iceDebtAmber,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelSmall.copyWith(
              fontSize: 11.5,
              color: AppColors.iceDebtAmber,
            ),
          ),
        ),
      ],
    );
  }
}

class _DatePill extends StatelessWidget {
  final DateTime date;
  final VoidCallback onTap;

  const _DatePill({required this.date, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;
    final label = switch (diff) {
      0 => 'Hoy',
      1 => 'Ayer',
      2 => 'Antier',
      _ =>
        '${date.day} ${DateHelpers.getMonthName(date.month).substring(0, 3)}',
    };
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: Colors.white.withValues(alpha: 0.04),
          border: Border.all(
            color: AppColors.frostMist.withValues(alpha: 0.12),
            width: 0.85,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              LucideIcons.calendar,
              size: 14,
              color: AppColors.iceBlue,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTypography.labelSmall.copyWith(
                fontSize: 12,
                color: AppColors.iceTextSoft,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
