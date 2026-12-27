import 'package:flutter/services.dart';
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
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/presentation/controllers/finances_providers.dart';
import 'package:vie/features/finances/presentation/providers/finances_repository_provider.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';
import 'package:vie/features/finances/presentation/widgets/shared/color_palette_sheet.dart';
import 'package:vie/features/finances/presentation/widgets/shared/color_swatch_row.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/account_preview_card.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/account_type_chips.dart';

/// Frosted sheet to add or edit a Debit or Credit card inside a bank container.
Future<void> showCardFormSheet(
  BuildContext context, {
  required String parentAccountId,
  required String defaultColorHex,
  AccountEntity? existing,
  AccountType initialType = AccountType.debit,
  VoidCallback? onArchived,
}) {
  return showIceBottomSheet<void>(
    context,
    builder: (_) => _CardFormSheet(
      parentAccountId: existing?.parentAccountId ?? parentAccountId,
      defaultColorHex: defaultColorHex,
      existing: existing,
      initialType: existing?.type ?? initialType,
      onArchived: onArchived,
    ),
  );
}

class _CardFormSheet extends ConsumerStatefulWidget {
  final String parentAccountId;
  final String defaultColorHex;
  final AccountEntity? existing;
  final AccountType initialType;
  final VoidCallback? onArchived;

  const _CardFormSheet({
    required this.parentAccountId,
    required this.defaultColorHex,
    this.existing,
    required this.initialType,
    this.onArchived,
  });

  @override
  ConsumerState<_CardFormSheet> createState() => _CardFormSheetState();
}

class _CardFormSheetState extends ConsumerState<_CardFormSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _statementDayCtrl;
  late final TextEditingController _dueDayCtrl;
  late AccountType _type;
  late String _colorHex;
  bool _showingPalette = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = widget.initialType;
    _colorHex = e?.colorHex ?? widget.defaultColorHex;
    _nameCtrl = TextEditingController(
      text: e?.name ?? (_type == AccountType.credit ? 'Crédito' : 'Débito'),
    );
    final initAmt = e == null
        ? ''
        : (_type == AccountType.credit
            ? MoneyFormatter.toEditableText(e.creditLimitCents ?? 0)
            : MoneyFormatter.toEditableText(e.balanceCents));
    _amountCtrl = TextEditingController(text: initAmt);
    _statementDayCtrl = TextEditingController(
      text: e?.statementDay?.toString() ?? '',
    );
    _dueDayCtrl = TextEditingController(
      text: e?.paymentDueDay?.toString() ?? '',
    );
    _nameCtrl.addListener(_refresh);
    _amountCtrl.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    _statementDayCtrl.dispose();
    _dueDayCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCredit = _type == AccountType.credit;
    final parsedAmount = MoneyFormatter.parseToCents(_amountCtrl.text) ?? 0;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: _showingPalette
          ? ColorPalettePanel(
              key: const ValueKey('palette'),
              selectedHex: _colorHex,
              onSelect: (hex) {
                _selectColor(hex);
                setState(() => _showingPalette = false);
              },
              onBack: () => setState(() => _showingPalette = false),
            )
          : _buildForm(isCredit, parsedAmount),
    );
  }

  Widget _buildForm(bool isCredit, int parsedAmount) {
    final recent = ref.watch(recentFinanceColorsProvider);
    return Column(
      key: const ValueKey('card_form'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.existing == null ? 'Nueva tarjeta' : 'Editar tarjeta',
                style: AppTypography.titleLarge.copyWith(fontSize: 22),
              ),
            ),
            if (widget.existing != null)
              IceArchiveAction(
                tooltip: 'Archivar tarjeta',
                onTap: _confirmArchive,
              ),
          ],
        ),
        const SizedBox(height: 14),
        AccountPreviewCard(
          name: _nameCtrl.text,
          type: _type,
          colorHex: _colorHex,
          balanceCents:
              isCredit ? (widget.existing?.balanceCents ?? 0) : parsedAmount,
          limitCents: isCredit ? parsedAmount : null,
        ),
        const SizedBox(height: 16),
        if (widget.existing == null) ...[
          AccountTypeChips(
            selected: _type,
            options: const [AccountType.debit, AccountType.credit],
            onChanged: (next) => setState(() {
              _type = next;
              final curr = _nameCtrl.text.trim();
              if (curr == 'Débito' || curr == 'Crédito' || curr.isEmpty) {
                _nameCtrl.text =
                    next == AccountType.credit ? 'Crédito' : 'Débito';
              }
              _error = null;
            }),
          ),
          const SizedBox(height: 16),
        ],
        TextField(
          controller: _nameCtrl,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          decoration: iceInputDecoration(
            label: 'Nombre',
            hint: isCredit ? 'Ej. Crédito, Oro, Virtual' : 'Ej. Débito',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _amountCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: const [MoneyInputFormatter()],
          decoration: iceInputDecoration(
            label: isCredit ? 'Límite de crédito' : 'Saldo disponible',
            hint: '0.00',
            prefix: '\$ ',
          ),
        ),
        if (isCredit) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _statementDayCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(2),
                  ],
                  textInputAction: TextInputAction.next,
                  decoration: iceInputDecoration(
                    label: 'Día de corte',
                    hint: 'Ej. 15',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _dueDayCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(2),
                  ],
                  decoration: iceInputDecoration(
                    label: 'Día de pago',
                    hint: 'Ej. 5',
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        Text('Color', style: AppTypography.labelSmall),
        const SizedBox(height: 10),
        ColorSwatchRow(
          selectedHex: _colorHex,
          recentHexes: recent,
          onChanged: _selectColor,
          onOpenMore: () {
            FocusScope.of(context).unfocus();
            setState(() => _showingPalette = true);
          },
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(
            _error!,
            style: AppTypography.bodyMedium.copyWith(color: AppColors.iceCoral),
          ),
        ],
        const SizedBox(height: 20),
        IcePrimaryButton(
          label: widget.existing == null ? 'Agregar tarjeta' : 'Guardar cambios',
          onTap: _submit,
        ),
      ],
    );
  }

  void _selectColor(String hex) {
    setState(() => _colorHex = hex);
    pushRecentFinanceColor(ref, hex);
  }

  Future<void> _confirmArchive() async {
    final existing = widget.existing;
    if (existing == null) return;
    final ok = await showIceConfirmDialog(
      context,
      title: 'Archivar tarjeta',
      message: '¿Archivar "${existing.name}"? Sus movimientos previos seguirán en tu historial.',
      confirmLabel: 'Archivar',
    );
    if (!ok || !mounted) return;
    final repo = ref.read(financesRepositoryProvider);
    final archived = await runSafeAction(
      context,
      () => repo.archiveAccount(existing.id),
      fallbackMessage: 'No se pudo archivar la tarjeta.',
    );
    if (!archived || !mounted) return;
    showIceToast(
      context,
      message: 'Archivada: ${existing.name}',
      icon: LucideIcons.archive,
      accent: AppColors.iceBlue,
      duration: const Duration(milliseconds: 4000),
      actionLabel: 'Deshacer',
      onAction: () => runDetachedAction(
        () => repo.restoreAccount(existing.id),
        debugLabel: 'undo archive card',
      ),
    );
    Navigator.of(context).pop();
    widget.onArchived?.call();
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      return setState(() => _error = 'Escribe un nombre para la tarjeta.');
    }
    final amountCents = _amountCtrl.text.trim().isEmpty
        ? 0
        : MoneyFormatter.parseToCents(_amountCtrl.text);
    if (amountCents == null) {
      return setState(() => _error = 'Ingresa un monto válido.');
    }
    final isCredit = _type == AccountType.credit;
    if (isCredit && amountCents <= 0) {
      return setState(() => _error = 'Ingresa el límite de crédito.');
    }
    int? statementDay;
    int? paymentDueDay;
    if (isCredit) {
      statementDay = _parseDay(_statementDayCtrl.text);
      if (_statementDayCtrl.text.trim().isNotEmpty && statementDay == null) {
        return setState(() => _error = 'El día de corte debe ser del 1 al 31.');
      }
      paymentDueDay = _parseDay(_dueDayCtrl.text);
      if (_dueDayCtrl.text.trim().isNotEmpty && paymentDueDay == null) {
        return setState(() => _error = 'El día de pago debe ser del 1 al 31.');
      }
    }
    final now = DateTime.now();
    final saved = await runSafeAction(
      context,
      () => ref.read(financesRepositoryProvider).saveAccount(
            AccountEntity(
              id: widget.existing?.id ?? const Uuid().v4(),
              name: name,
              type: _type,
              parentAccountId: widget.parentAccountId,
              balanceCents:
                  isCredit ? (widget.existing?.balanceCents ?? 0) : amountCents,
              creditLimitCents: isCredit ? amountCents : null,
              statementDay: isCredit ? statementDay : null,
              paymentDueDay: isCredit ? paymentDueDay : null,
              colorHex: _colorHex,
              iconKey: widget.existing?.iconKey ??
                  FinancesVisuals.defaultIconKeyForAccountType(_type),
              orderIndex: widget.existing?.orderIndex ?? 0,
              createdAt: widget.existing?.createdAt ?? now,
              updatedAt: now,
            ),
          ),
      fallbackMessage: 'No se pudo guardar la tarjeta.',
    );
    if (!saved || !mounted) return;
    showIceToast(
      context,
      message: widget.existing == null
          ? 'Tarjeta agregada: $name'
          : 'Tarjeta guardada: $name',
    );
    Navigator.of(context).pop();
  }

  int? _parseDay(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final value = int.tryParse(trimmed);
    if (value == null || value < 1 || value > 31) return null;
    return value;
  }
}
