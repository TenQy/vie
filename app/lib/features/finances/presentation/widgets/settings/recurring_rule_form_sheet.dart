import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';
import 'package:vie/core/theme/ice_input_decoration.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/utils/date_helpers.dart';
import 'package:vie/core/utils/money_formatter.dart';
import 'package:vie/core/utils/money_input_formatter.dart';
import 'package:vie/core/widgets/ice_bottom_sheet.dart';
import 'package:vie/core/widgets/ice_confirm_dialog.dart';
import 'package:vie/core/widgets/ice_date_picker_panel.dart';
import 'package:vie/core/widgets/ice_primary_button.dart';
import 'package:vie/core/widgets/safe_action.dart';
import 'package:vie/features/finances/domain/constants/finance_ids.dart';
import 'package:vie/features/finances/domain/entities/category_entity.dart';
import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/presentation/controllers/finances_providers.dart';
import 'package:vie/features/finances/presentation/providers/finances_repository_provider.dart';
import 'package:vie/features/finances/presentation/widgets/shared/category_picker_panel.dart';
import 'package:vie/features/finances/presentation/widgets/shared/endpoint_picker_panel.dart';
import 'package:vie/features/finances/presentation/widgets/shared/money_endpoint.dart';
import 'package:vie/features/finances/presentation/widgets/shared/transaction_form_fields.dart';
import 'package:vie/features/finances/presentation/widgets/settings/recurring_rule_form_parts.dart';

enum _RulePicker { none, endpoint, category, nextDate, endDate }

/// Frosted sheet to create or edit a recurring subscription or fixed income rule.
Future<void> showRecurringRuleFormSheet(
  BuildContext context, {
  required bool forIncome,
  RecurringRuleEntity? existing,
}) {
  return showIceBottomSheet<void>(
    context,
    builder: (_) => _RecurringRuleFormSheet(
      forIncome: existing?.isIncome ?? forIncome,
      existing: existing,
    ),
  );
}

class _RecurringRuleFormSheet extends ConsumerStatefulWidget {
  final bool forIncome;
  final RecurringRuleEntity? existing;

  const _RecurringRuleFormSheet({required this.forIncome, this.existing});

  @override
  ConsumerState<_RecurringRuleFormSheet> createState() =>
      _RecurringRuleFormSheetState();
}

class _RecurringRuleFormSheetState
    extends ConsumerState<_RecurringRuleFormSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _amountCtrl;
  late RecurringFrequency _frequency;
  late DateTime _nextDueDate;
  DateTime? _endDate;
  MoneyEndpoint? _endpoint;
  String? _categoryId;
  bool _autoRegister = false;
  bool _isActive = true;
  _RulePicker _picker = _RulePicker.none;
  String? _error;

  TransactionType get _txType =>
      widget.forIncome ? TransactionType.income : TransactionType.expense;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _amountCtrl = TextEditingController(
      text: e == null ? '' : MoneyFormatter.toEditableText(e.amountCents),
    );
    _frequency = e?.frequency ??
        (widget.forIncome
            ? RecurringFrequency.weekly
            : RecurringFrequency.monthly);
    final now = DateTime.now();
    _nextDueDate = e?.nextDueDate ?? DateTime(now.year, now.month, now.day);
    _endDate = e?.endDate;
    _categoryId =
        e?.categoryId ?? (widget.forIncome ? null : FinanceIds.catSubscriptions);
    _autoRegister = e?.autoRegister ?? false;
    _isActive = e?.isActive ?? true;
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
    final cats = ref.watch(financeCategoriesProvider).valueOrNull ?? const [];
    final txs = ref.watch(financeTransactionsProvider).valueOrNull ?? const [];

    final bundle = MoneyEndpoint.optionsBundleFor(
      _txType,
      accounts: accounts,
      pockets: pockets,
      transactions: txs,
    );
    final endpointOptions =
        widget.forIncome ? bundle.destination : bundle.source;
    _hydrateEndpoint(bundle.all);

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: switch (_picker) {
        _RulePicker.endpoint => EndpointPickerPanel(
            key: const ValueKey('r_ep'),
            title: widget.forIncome ? 'Cuenta destino' : 'Cuenta de cobro',
            options: endpointOptions,
            selectedKey: _endpoint?.key,
            showCreditAvailable: !widget.forIncome,
            onSelect: (v) => setState(() {
              _endpoint = v;
              _picker = _RulePicker.none;
            }),
            onBack: () => setState(() => _picker = _RulePicker.none),
          ),
        _RulePicker.category => CategoryPickerPanel(
            key: const ValueKey('r_cat'),
            categories: filterCategoriesForTransaction(_txType, cats),
            selectedId: _categoryId,
            onSelect: (id) => setState(() {
              _categoryId = id;
              _picker = _RulePicker.none;
            }),
            onBack: () => setState(() => _picker = _RulePicker.none),
          ),
        _RulePicker.nextDate => IceDatePickerPanel(
            key: const ValueKey('r_next'),
            selectedDate: _nextDueDate,
            onSelect: (d) => setState(() {
              _nextDueDate = DateTime(d.year, d.month, d.day);
              _picker = _RulePicker.none;
            }),
            onBack: () => setState(() => _picker = _RulePicker.none),
          ),
        _RulePicker.endDate => IceDatePickerPanel(
            key: const ValueKey('r_end'),
            selectedDate: _endDate ?? _nextDueDate,
            onSelect: (d) => setState(() {
              _endDate = DateTime(d.year, d.month, d.day);
              _picker = _RulePicker.none;
            }),
            onBack: () => setState(() => _picker = _RulePicker.none),
          ),
        _RulePicker.none => _buildForm(cats),
      },
    );
  }

  Widget _buildForm(List<CategoryEntity> allCats) {
    final accent =
        widget.forIncome ? AppColors.iceEmerald : AppColors.iceLavender;
    return Column(
      key: const ValueKey('r_form'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.existing == null
                    ? (widget.forIncome ? 'Nuevo ingreso fijo' : 'Nuevo gasto fijo')
                    : (widget.forIncome ? 'Editar ingreso fijo' : 'Editar gasto fijo'),
                style: AppTypography.titleLarge.copyWith(fontSize: 21),
              ),
            ),
            if (widget.existing != null)
              IceArchiveAction(
                tooltip: 'Eliminar regla',
                label: 'Eliminar',
                onTap: _confirmDelete,
              ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _titleCtrl,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          decoration: iceInputDecoration(
            label: 'Nombre',
            hint: widget.forIncome
                ? 'Ej. Sueldo'
                : 'Ej. Spotify, internet, renta',
          ),
        ),
        const SizedBox(height: 10),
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
        const SizedBox(height: 12),
        Text('Frecuencia', style: AppTypography.labelSmall),
        const SizedBox(height: 7),
        RecurringFrequencyRow(
          selected: _frequency,
          accent: accent,
          onChanged: (freq) => setState(() => _frequency = freq),
        ),
        const SizedBox(height: 12),
        EndpointPickerField(
          label: widget.forIncome ? 'Recibir en' : 'Cobrar de',
          value: _endpoint,
          showCreditAvailable: !widget.forIncome,
          onTap: () {
            FocusScope.of(context).unfocus();
            setState(() => _picker = _RulePicker.endpoint);
          },
        ),
        TransactionCategorySection(
          type: _txType,
          allCategories: allCats,
          selectedId: _categoryId,
          onChanged: (id) => setState(() => _categoryId = id),
          onOpenMore: () {
            FocusScope.of(context).unfocus();
            setState(() => _picker = _RulePicker.category);
          },
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: RuleDateOptionButton(
                label: 'Próximo',
                value: _shortDate(_nextDueDate),
                onTap: () {
                  FocusScope.of(context).unfocus();
                  setState(() => _picker = _RulePicker.nextDate);
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: RuleDateOptionButton(
                label: 'Fin (opcional)',
                value: _endDate == null ? 'Sin fin' : _shortDate(_endDate!),
                onTap: () {
                  FocusScope.of(context).unfocus();
                  setState(() => _picker = _RulePicker.endDate);
                },
                onClear: _endDate == null
                    ? null
                    : () => setState(() => _endDate = null),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        RuleSwitchRow(
          label: 'Auto-registrar en su fecha',
          value: _autoRegister,
          onChanged: (v) => setState(() => _autoRegister = v),
        ),
        if (widget.existing != null) ...[
          const SizedBox(height: 8),
          RuleSwitchRow(
            label: 'Regla activa',
            value: _isActive,
            onChanged: (v) => setState(() => _isActive = v),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          'Los cambios solo aplican a futuros registros; tu historial no cambia.',
          style: AppTypography.labelSmall.copyWith(
            color: AppColors.iceTextMuted,
            fontSize: 10.5,
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(
            _error!,
            style: AppTypography.bodyMedium.copyWith(color: AppColors.iceCoral),
          ),
        ],
        const SizedBox(height: 16),
        IcePrimaryButton(
          label: widget.existing == null ? 'Guardar' : 'Guardar cambios',
          onTap: () => _submit(allCats),
        ),
      ],
    );
  }

  String _shortDate(DateTime d) =>
      '${d.day} ${DateHelpers.getMonthName(d.month).substring(0, 3)} ${d.year}';

  void _hydrateEndpoint(List<MoneyEndpoint> all) {
    final e = widget.existing;
    if (e == null) return;
    _endpoint ??= MoneyEndpoint.resolveById(
      options: all,
      accountId: widget.forIncome ? e.destinationAccountId : e.sourceAccountId,
      pocketId: widget.forIncome ? e.destinationPocketId : e.sourcePocketId,
    );
  }

  Future<void> _confirmDelete() async {
    final existing = widget.existing;
    if (existing == null) return;
    final ok = await showIceConfirmDialog(
      context,
      title: 'Eliminar regla',
      message:
          '¿Eliminar "${existing.title}"? Los movimientos ya registrados no se borrarán.',
      confirmLabel: 'Eliminar',
      icon: LucideIcons.trash2,
    );
    if (!ok || !mounted) return;
    final deleted = await runSafeAction(
      context,
      () => ref
          .read(financesRepositoryProvider)
          .deleteRecurringRule(existing.id),
      fallbackMessage: 'No se pudo eliminar la regla.',
    );
    if (deleted && mounted) Navigator.of(context).pop();
  }

  Future<void> _submit(List<CategoryEntity> allCats) async {
    final title = _titleCtrl.text.trim();
    final cents = MoneyFormatter.parseToCents(_amountCtrl.text);
    if (title.isEmpty || cents == null || cents <= 0) {
      return setState(
        () => _error = 'Completa el nombre y un monto mayor a 0.',
      );
    }
    if (_endpoint == null) {
      return setState(() => _error = 'Selecciona la cuenta.');
    }
    if (_endDate != null) {
      final due = DateTime(
        _nextDueDate.year,
        _nextDueDate.month,
        _nextDueDate.day,
      );
      final end = DateTime(_endDate!.year, _endDate!.month, _endDate!.day);
      if (end.isBefore(due)) {
        return setState(
          () => _error = 'La fecha de fin no puede ser anterior al próximo cobro.',
        );
      }
    }
    final validCategoryId =
        _categoryId != null && allCats.any((c) => c.id == _categoryId)
            ? _categoryId
            : null;
    final anchorDay = switch (_frequency) {
      RecurringFrequency.weekly => _nextDueDate.weekday,
      RecurringFrequency.monthly ||
      RecurringFrequency.yearly =>
        _nextDueDate.day,
      _ => null,
    };
    final now = DateTime.now();
    final rule = RecurringRuleEntity(
      id: widget.existing?.id ?? const Uuid().v4(),
      title: title,
      type: _txType,
      amountCents: cents,
      frequency: _frequency,
      anchorDay: anchorDay,
      sourceAccountId: widget.forIncome ? null : _endpoint!.accountId,
      sourcePocketId: widget.forIncome ? null : _endpoint!.pocketId,
      destinationAccountId: widget.forIncome ? _endpoint!.accountId : null,
      destinationPocketId: widget.forIncome ? _endpoint!.pocketId : null,
      categoryId: validCategoryId,
      nextDueDate: _nextDueDate,
      endDate: _endDate,
      autoRegister: _autoRegister,
      isActive: _isActive,
      lastExecutedAt: widget.existing?.lastExecutedAt,
      createdAt: widget.existing?.createdAt ?? now,
      updatedAt: now,
    );
    final saved = await runSafeAction(
      context,
      () => ref.read(financesRepositoryProvider).saveRecurringRule(rule),
      fallbackMessage: 'No se pudo guardar la regla.',
    );
    if (saved && mounted) Navigator.of(context).pop();
  }
}
