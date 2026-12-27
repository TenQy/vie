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

/// Opens the frosted sheet to create a Bank/App container or Prepaid account,
/// or edit an existing account. Returns the saved entity when created/updated.
Future<AccountEntity?> showAccountFormSheet(
  BuildContext context, {
  AccountEntity? existing,
  AccountType initialType = AccountType.institution,
  VoidCallback? onArchived,
}) {
  return showIceBottomSheet<AccountEntity>(
    context,
    builder: (_) => _AccountFormSheet(
      existing: existing,
      initialType: existing?.type ?? initialType,
      onArchived: onArchived,
    ),
  );
}

class _AccountFormSheet extends ConsumerStatefulWidget {
  final AccountEntity? existing;
  final AccountType initialType;
  final VoidCallback? onArchived;

  const _AccountFormSheet({
    this.existing,
    required this.initialType,
    this.onArchived,
  });

  @override
  ConsumerState<_AccountFormSheet> createState() => _AccountFormSheetState();
}

class _AccountFormSheetState extends ConsumerState<_AccountFormSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _amountCtrl;
  late AccountType _type;
  late String _colorHex;
  late bool _hasPickedColor;
  bool _showingPalette = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = widget.initialType;
    _hasPickedColor = e != null;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _amountCtrl = TextEditingController(
      text: e == null || _type == AccountType.institution
          ? ''
          : MoneyFormatter.toEditableText(e.balanceCents),
    );
    _colorHex = e?.colorHex ?? _defaultColorFor(_type);
    _nameCtrl.addListener(_refresh);
    _amountCtrl.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
          : _buildFormBody(parsedAmount),
    );
  }

  Widget _buildFormBody(int parsedAmount) {
    final recentColors = ref.watch(recentFinanceColorsProvider);
    final isContainer = _type == AccountType.institution;
    final canArchive =
        widget.existing != null && widget.existing!.type != AccountType.cash;
    return Column(
      key: const ValueKey('form'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.existing == null ? 'Nueva cuenta' : 'Editar cuenta',
                style: AppTypography.titleLarge.copyWith(fontSize: 22),
              ),
            ),
            if (canArchive)
              IceArchiveAction(
                tooltip: 'Archivar cuenta',
                onTap: _confirmArchive,
              ),
          ],
        ),
        const SizedBox(height: 14),
        AccountPreviewCard(
          name: _nameCtrl.text,
          type: _type,
          colorHex: _colorHex,
          balanceCents: parsedAmount,
        ),
        const SizedBox(height: 16),
        if (widget.existing == null) ...[
          AccountTypeChips(
            selected: _type,
            options: const [AccountType.institution, AccountType.prepaid],
            onChanged: (next) => setState(() {
              _type = next;
              if (!_hasPickedColor) _colorHex = _defaultColorFor(next);
              _error = null;
            }),
          ),
          const SizedBox(height: 16),
        ],
        TextField(
          controller: _nameCtrl,
          textCapitalization: TextCapitalization.sentences,
          textInputAction:
              isContainer ? TextInputAction.done : TextInputAction.next,
          decoration: iceInputDecoration(
            label: 'Nombre',
            hint: _nameHintFor(_type),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 56,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: isContainer
                ? Container(
                    key: const ValueKey('container_hint'),
                    width: double.infinity,
                    height: 56,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      'Las tarjetas de débito y crédito se agregan dentro.',
                      style: AppTypography.bodyMedium.copyWith(
                        fontSize: 13,
                        color: AppColors.iceTextMuted,
                      ),
                    ),
                  )
                : TextField(
                    key: const ValueKey('balance_field'),
                    controller: _amountCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: const [MoneyInputFormatter()],
                    decoration: iceInputDecoration(
                      label: 'Saldo actual',
                      hint: '0.00',
                      prefix: '\$ ',
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Color', style: AppTypography.labelSmall),
        const SizedBox(height: 10),
        ColorSwatchRow(
          selectedHex: _colorHex,
          recentHexes: recentColors,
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
          label: widget.existing == null ? 'Crear cuenta' : 'Guardar cambios',
          onTap: _submit,
        ),
      ],
    );
  }

  void _selectColor(String hex) {
    setState(() {
      _colorHex = hex;
      _hasPickedColor = true;
    });
    pushRecentFinanceColor(ref, hex);
  }

  String _nameHintFor(AccountType type) => switch (type) {
        AccountType.cash => 'Efectivo',
        AccountType.institution => 'Ej. Mercado Pago, Nu, BBVA',
        AccountType.prepaid => 'Ej. Urbani, tarjeta de regalo',
        AccountType.debit => 'Ej. Débito',
        AccountType.credit => 'Ej. Crédito',
      };

  String _defaultColorFor(AccountType type) => switch (type) {
        AccountType.cash => '96D6A6',
        AccountType.institution => '7BBCE8',
        AccountType.prepaid => '8ED4B8',
        AccountType.debit => '7BBCE8',
        AccountType.credit => 'B3A4E8',
      };

  Future<void> _confirmArchive() async {
    final existing = widget.existing;
    if (existing == null || existing.type == AccountType.cash) return;
    final confirmed = await showIceConfirmDialog(
      context,
      title: 'Archivar cuenta',
      message:
          '¿Archivar "${existing.name}"? Sus movimientos previos seguirán en tu historial.',
      confirmLabel: 'Archivar',
    );
    if (!confirmed || !mounted) return;
    final repo = ref.read(financesRepositoryProvider);
    final archived = await runSafeAction(
      context,
      () => repo.archiveAccount(existing.id),
      fallbackMessage: 'No se pudo archivar la cuenta.',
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
        debugLabel: 'undo archive account',
      ),
    );
    Navigator.of(context).pop();
    widget.onArchived?.call();
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      return setState(() => _error = 'Escribe un nombre para la cuenta.');
    }
    final isContainer = _type == AccountType.institution;
    final amountCents = isContainer || _amountCtrl.text.trim().isEmpty
        ? 0
        : MoneyFormatter.parseToCents(_amountCtrl.text);
    if (amountCents == null) {
      return setState(() => _error = 'Ingresa un saldo válido.');
    }
    final now = DateTime.now();
    final saved = AccountEntity(
      id: widget.existing?.id ?? const Uuid().v4(),
      name: name,
      type: _type,
      parentAccountId: widget.existing?.parentAccountId,
      balanceCents: amountCents,
      creditLimitCents: widget.existing?.creditLimitCents,
      colorHex: _colorHex,
      iconKey: widget.existing?.iconKey ??
          FinancesVisuals.defaultIconKeyForAccountType(_type),
      orderIndex: widget.existing?.orderIndex ?? 0,
      createdAt: widget.existing?.createdAt ?? now,
      updatedAt: now,
    );
    final ok = await runSafeAction(
      context,
      () => ref.read(financesRepositoryProvider).saveAccount(saved),
      fallbackMessage: 'No se pudo guardar la cuenta.',
    );
    if (!ok || !mounted) return;
    showIceToast(
      context,
      message: widget.existing == null
          ? 'Cuenta creada: $name'
          : 'Cuenta guardada: $name',
    );
    Navigator.of(context).pop(saved);
  }
}
