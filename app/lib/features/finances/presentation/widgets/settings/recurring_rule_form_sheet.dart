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
import '../../../../../core/widgets/safe_action.dart';
import '../../../domain/entities/category_entity.dart';
import '../../../domain/entities/recurring_rule_entity.dart';
import '../../../domain/entities/transaction_entity.dart';
import '../../controllers/finances_providers.dart';
import '../../providers/finances_repository_provider.dart';
import '../shared/category_picker_panel.dart';
import '../shared/endpoint_picker_panel.dart';
import '../shared/money_endpoint.dart';
import '../shared/transaction_form_fields.dart';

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
    _categoryId = e?.categoryId ?? (widget.forIncome ? null : 'cat_subscriptions');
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
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final freq in RecurringFrequency.values) ...[
                GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _frequency = freq);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6.5,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: _frequency == freq
                          ? accent.withValues(alpha: 0.22)
                          : Colors.white.withValues(alpha: 0.035),
                      border: Border.all(
                        color: _frequency == freq
                            ? accent.withValues(alpha: 0.55)
                            : AppColors.frostMist.withValues(alpha: 0.08),
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      freq.label,
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 11.5,
                        color: _frequency == freq
                            ? AppColors.iceTextPrimary
                            : AppColors.iceTextMuted,
                        fontWeight: _frequency == freq
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 7),
              ],
            ],
          ),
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
              child: _DateOptionButton(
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
              child: _DateOptionButton(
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
        _MiniSwitchRow(
          label: 'Auto-registrar en su fecha',
          value: _autoRegister,
          onChanged: (v) => setState(() => _autoRegister = v),
        ),
        if (widget.existing != null) ...[
          const SizedBox(height: 8),
          _MiniSwitchRow(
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

class _DateOptionButton extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const _DateOptionButton({
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: Colors.white.withValues(alpha: 0.04),
          border: Border.all(
            color: AppColors.frostMist.withValues(alpha: 0.10),
            width: 0.8,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTypography.labelSmall.copyWith(
                      fontSize: 10,
                      color: AppColors.iceTextMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: 12.5,
                      color: AppColors.iceTextPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (onClear != null)
              GestureDetector(
                onTap: onClear,
                child: const Icon(
                  LucideIcons.x,
                  size: 14,
                  color: AppColors.iceTextMuted,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MiniSwitchRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _MiniSwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onChanged(!value);
      },
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.bodyMedium.copyWith(
                fontSize: 13.5,
                color: AppColors.iceTextSoft,
              ),
            ),
          ),
          SizedBox(
            width: 40,
            height: 23,
            child: Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: Colors.white.withValues(alpha: 0.08),
                    border: Border.all(
                      color: AppColors.frostMist.withValues(alpha: 0.14),
                      width: 0.7,
                    ),
                  ),
                ),
                AnimatedOpacity(
                  opacity: value ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: const LinearGradient(
                        colors: [AppColors.iceLight, AppColors.iceDeep],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(2.5),
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    alignment:
                        value ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
