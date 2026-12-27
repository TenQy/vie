import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';
import 'package:vie/core/theme/ice_input_decoration.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/utils/date_helpers.dart';
import 'package:vie/core/utils/money_formatter.dart';
import 'package:vie/core/widgets/ice_bottom_sheet.dart';
import 'package:vie/core/widgets/ice_confirm_dialog.dart';
import 'package:vie/core/widgets/ice_date_picker_panel.dart';
import 'package:vie/core/widgets/ice_primary_button.dart';
import 'package:vie/core/widgets/ice_toast.dart';
import 'package:vie/core/widgets/safe_action.dart';
import 'package:vie/features/finances/domain/constants/finance_ids.dart';
import 'package:vie/features/finances/domain/entities/category_entity.dart';
import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/presentation/controllers/finances_providers.dart';
import 'package:vie/features/finances/presentation/providers/finances_repository_provider.dart';
import 'package:vie/features/finances/presentation/widgets/settings/recurring_rule_form_parts.dart';
import 'package:vie/features/finances/presentation/widgets/shared/category_picker_panel.dart';
import 'package:vie/features/finances/presentation/widgets/shared/endpoint_picker_panel.dart';
import 'package:vie/features/finances/presentation/widgets/shared/money_endpoint.dart';
import 'package:vie/features/finances/presentation/widgets/shared/transaction_form_fields.dart';
import 'package:vie/features/finances/presentation/widgets/shared/transaction_form_parts.dart';

enum _RulePicker {
  none,
  frequency,
  source,
  destination,
  category,
  nextDate,
  endDate,
}

/// Compact frosted sheet to create or edit a recurring expense, transfer, or income rule.
Future<void> showRecurringRuleFormSheet(
  BuildContext context, {
  required RecurringRuleMode mode,
  RecurringRuleEntity? existing,
  String? preselectedTitle,
  String? preselectedSourceAccountId,
  String? preselectedDestinationPocketId,
}) {
  final initialType = existing?.type ??
      switch (mode) {
        RecurringRuleMode.income => TransactionType.income,
        RecurringRuleMode.transfer => TransactionType.transfer,
        RecurringRuleMode.expense => TransactionType.expense,
      };
  return showIceBottomSheet<void>(
    context,
    builder: (_) => _RecurringRuleFormSheet(
      initialType: initialType,
      existing: existing,
      preselectedTitle: preselectedTitle,
      preselectedSourceAccountId: preselectedSourceAccountId,
      preselectedDestinationPocketId: preselectedDestinationPocketId,
    ),
  );
}

class _RecurringRuleFormSheet extends ConsumerStatefulWidget {
  final TransactionType initialType;
  final RecurringRuleEntity? existing;
  final String? preselectedTitle;
  final String? preselectedSourceAccountId;
  final String? preselectedDestinationPocketId;

  const _RecurringRuleFormSheet({
    required this.initialType,
    this.existing,
    this.preselectedTitle,
    this.preselectedSourceAccountId,
    this.preselectedDestinationPocketId,
  });

  @override
  ConsumerState<_RecurringRuleFormSheet> createState() =>
      _RecurringRuleFormSheetState();
}

class _RecurringRuleFormSheetState
    extends ConsumerState<_RecurringRuleFormSheet> {
  late final TransactionType _txType;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _amountCtrl;
  late RecurringFrequency _frequency;
  late DateTime _nextDueDate;
  DateTime? _endDate;
  MoneyEndpoint? _source;
  MoneyEndpoint? _destination;
  String? _categoryId;
  bool _autoRegister = false;
  bool _isActive = true;
  _RulePicker _picker = _RulePicker.none;
  String? _error;

  bool get _isIncome => _txType == TransactionType.income;
  bool get _isTransfer => _txType == TransactionType.transfer;

  Color get _accent => switch (_txType) {
        TransactionType.income => AppColors.iceEmerald,
        TransactionType.transfer => AppColors.iceBlue,
        _ => AppColors.iceLavender,
      };

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _txType = e?.type ?? widget.initialType;
    _titleCtrl =
        TextEditingController(text: e?.title ?? widget.preselectedTitle ?? '');
    _amountCtrl = TextEditingController(
      text: e == null ? '' : MoneyFormatter.toEditableText(e.amountCents),
    );
    _frequency = e?.frequency ??
        (_isIncome ? RecurringFrequency.weekly : RecurringFrequency.monthly);
    final now = DateTime.now();
    _nextDueDate = e?.nextDueDate ?? DateTime(now.year, now.month, now.day);
    _endDate = e?.endDate;
    _categoryId = e?.categoryId ??
        (_txType == TransactionType.expense
            ? FinanceIds.catSubscriptions
            : null);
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
    _hydrateEndpoints(bundle.all);

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: switch (_picker) {
        _RulePicker.frequency => RecurringFrequencyPanel(
            key: const ValueKey('r_freq'),
            selected: _frequency,
            accent: _accent,
            onSelect: (freq) => setState(() {
              _frequency = freq;
              _picker = _RulePicker.none;
            }),
            onBack: () => setState(() => _picker = _RulePicker.none),
          ),
        _RulePicker.source => EndpointPickerPanel(
            key: const ValueKey('r_src'),
            title: _isTransfer ? 'Cuenta origen' : 'Cuenta de cobro',
            options: bundle.source,
            selectedKey: _source?.key,
            showCreditAvailable: true,
            onSelect: (v) => setState(() {
              _source = v;
              _picker = _RulePicker.none;
              _error = null;
            }),
            onBack: () => setState(() => _picker = _RulePicker.none),
          ),
        _RulePicker.destination => EndpointPickerPanel(
            key: const ValueKey('r_dst'),
            title: 'Cuenta destino',
            options: bundle.destination,
            selectedKey: _destination?.key,
            onSelect: (v) => setState(() {
              _destination = v;
              _picker = _RulePicker.none;
              _error = null;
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
    final titleText = widget.existing == null
        ? switch (_txType) {
            TransactionType.income => 'Nuevo ingreso fijo',
            TransactionType.transfer => 'Nueva transferencia',
            _ => 'Nuevo gasto fijo',
          }
        : switch (_txType) {
            TransactionType.income => 'Editar ingreso',
            TransactionType.transfer => 'Editar transferencia',
            _ => 'Editar gasto fijo',
          };

    return Column(
      key: const ValueKey('r_form'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                titleText,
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
        HeroAmountField(controller: _amountCtrl, accent: _accent),
        const SizedBox(height: 12),
        TextField(
          controller: _titleCtrl,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          decoration: iceInputDecoration(
            label: 'Nombre',
            hint: _isIncome
                ? 'Ej. Sueldo'
                : (_isTransfer
                    ? 'Ej. Recarga Urbani, Ahorro'
                    : 'Ej. Spotify, renta'),
          ),
        ),
        const SizedBox(height: 12),
        RecurringFrequencyBar(
          txType: _txType,
          selected: _frequency,
          accent: _accent,
          onChanged: (freq) => setState(() => _frequency = freq),
          onOpenMore: () {
            FocusScope.of(context).unfocus();
            setState(() => _picker = _RulePicker.frequency);
          },
        ),
        const SizedBox(height: 10),
        if (_isTransfer)
          Row(
            children: [
              Expanded(
                child: CompactEndpointBox(
                  label: 'Origen',
                  value: _source,
                  onTap: () {
                    FocusScope.of(context).unfocus();
                    setState(() => _picker = _RulePicker.source);
                  },
                ),
              ),
              GestureDetector(
                onTap: _source != null && _destination != null
                    ? () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          final temp = _source;
                          _source = _destination;
                          _destination = temp;
                        });
                      }
                    : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Icon(
                    LucideIcons.arrowLeftRight,
                    size: 15,
                    color: _source != null && _destination != null
                        ? AppColors.iceBlue
                        : AppColors.iceTextMuted,
                  ),
                ),
              ),
              Expanded(
                child: CompactEndpointBox(
                  label: 'Destino',
                  value: _destination,
                  onTap: () {
                    FocusScope.of(context).unfocus();
                    setState(() => _picker = _RulePicker.destination);
                  },
                ),
              ),
            ],
          )
        else
          CompactEndpointBox(
            label: _isIncome ? 'Recibir en' : 'Cobrar de',
            value: _isIncome ? _destination : _source,
            onTap: () {
              FocusScope.of(context).unfocus();
              setState(
                () => _picker =
                    _isIncome ? _RulePicker.destination : _RulePicker.source,
              );
            },
          ),
        if (!_isTransfer)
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
        const SizedBox(height: 10),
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
        RuleModeBar(
          selected: !_isActive
              ? RuleExecutionMode.paused
              : (_autoRegister
                  ? RuleExecutionMode.auto
                  : RuleExecutionMode.manual),
          allowPaused: widget.existing != null,
          accent: _accent,
          onChanged: (mode) => setState(() {
            switch (mode) {
              case RuleExecutionMode.manual:
                _isActive = true;
                _autoRegister = false;
              case RuleExecutionMode.auto:
                _isActive = true;
                _autoRegister = true;
              case RuleExecutionMode.paused:
                _isActive = false;
            }
          }),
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

  void _hydrateEndpoints(List<MoneyEndpoint> all) {
    final e = widget.existing;
    if (e == null) {
      _source ??= MoneyEndpoint.resolveById(
        options: all,
        accountId: widget.preselectedSourceAccountId,
        pocketId: null,
      );
      _destination ??= MoneyEndpoint.resolveById(
        options: all,
        accountId: null,
        pocketId: widget.preselectedDestinationPocketId,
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
    final repo = ref.read(financesRepositoryProvider);
    final deleted = await runSafeAction(
      context,
      () => repo.deleteRecurringRule(existing.id),
      fallbackMessage: 'No se pudo eliminar la regla.',
    );
    if (!deleted || !mounted) return;
    showIceToast(
      context,
      message: 'Regla eliminada: ${existing.title}',
      icon: LucideIcons.trash2,
      accent: AppColors.iceCoral,
      duration: const Duration(milliseconds: 4000),
      actionLabel: 'Deshacer',
      onAction: () => runDetachedAction(
        () => repo.saveRecurringRule(existing),
        debugLabel: 'undo delete recurring rule',
      ),
    );
    Navigator.of(context).pop();
  }

  Future<void> _submit(List<CategoryEntity> allCats) async {
    final title = _titleCtrl.text.trim();
    final cents = MoneyFormatter.parseToCents(_amountCtrl.text);
    if (title.isEmpty || cents == null || cents <= 0) {
      return setState(
        () => _error = 'Completa el nombre y un monto mayor a 0.',
      );
    }
    if ((_txType.needsSource && _source == null) ||
        (_txType.needsDestination && _destination == null)) {
      return setState(
        () => _error = _isTransfer
            ? 'Selecciona cuenta origen y destino.'
            : 'Selecciona la cuenta.',
      );
    }
    if (_isTransfer && _source?.key == _destination?.key) {
      return setState(() => _error = 'Origen y destino deben ser distintos.');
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
          () =>
              _error = 'La fecha de fin no puede ser anterior al próximo cobro.',
        );
      }
    }
    final validCategoryId = !_isTransfer &&
            _categoryId != null &&
            allCats.any((c) => c.id == _categoryId)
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
      sourceAccountId: _txType.needsSource ? _source?.accountId : null,
      sourcePocketId: _txType.needsSource ? _source?.pocketId : null,
      destinationAccountId:
          _txType.needsDestination ? _destination?.accountId : null,
      destinationPocketId:
          _txType.needsDestination ? _destination?.pocketId : null,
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
    if (!saved || !mounted) return;
    showIceToast(
      context,
      message: widget.existing == null
          ? 'Regla creada: $title'
          : 'Regla guardada: $title',
    );
    Navigator.of(context).pop();
  }
}
