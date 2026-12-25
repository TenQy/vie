import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';
import '../../../../../core/theme/ice_input_decoration.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../../../core/widgets/ice_bottom_sheet.dart';
import '../../../../../core/widgets/ice_primary_button.dart';
import '../../../domain/entities/account_entity.dart';
import '../../controllers/finances_providers.dart';
import '../../providers/finances_repository_provider.dart';
import '../../utils/finances_visuals.dart';
import '../shared/color_palette_sheet.dart';
import '../shared/color_swatch_row.dart';
import 'account_preview_card.dart';
import 'account_type_chips.dart';

Future<void> showAccountFormSheet(
  BuildContext context, {
  AccountEntity? existing,
  AccountType initialType = AccountType.debit,
  String? parentAccountId,
}) {
  return showIceBottomSheet<void>(
    context,
    builder: (_) => _AccountFormSheet(
      existing: existing,
      initialType: existing?.type ?? initialType,
      parentAccountId: existing?.parentAccountId ?? parentAccountId,
    ),
  );
}

class _AccountFormSheet extends ConsumerStatefulWidget {
  final AccountEntity? existing;
  final AccountType initialType;
  final String? parentAccountId;

  const _AccountFormSheet({
    this.existing,
    required this.initialType,
    this.parentAccountId,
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
    final initialAmount = e == null
        ? ''
        : (_type == AccountType.credit
            ? MoneyFormatter.toEditableText(e.creditLimitCents ?? 0)
            : MoneyFormatter.toEditableText(e.balanceCents));
    _amountCtrl = TextEditingController(text: initialAmount);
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
          : _buildFormBody(isCredit, parsedAmount),
    );
  }

  Widget _buildFormBody(bool isCredit, int parsedAmount) {
    final recentColors = ref.watch(recentFinanceColorsProvider);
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
              IconButton(
                tooltip: 'Archivar cuenta',
                onPressed: _confirmArchive,
                icon: Icon(
                  LucideIcons.archive,
                  size: 19,
                  color: AppColors.error.withValues(alpha: 0.85),
                ),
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
        if (widget.existing == null && _type != AccountType.credit) ...[
          AccountTypeChips(
            selected: _type,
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
          textInputAction: TextInputAction.next,
          decoration: iceInputDecoration(
            label: 'Nombre',
            hint: _nameHintFor(_type),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _amountCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: iceInputDecoration(
            label: isCredit ? 'Límite de crédito' : 'Saldo libre actual',
            hint: '0.00',
            prefix: '\$ ',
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
            style: AppTypography.bodyMedium.copyWith(color: AppColors.error),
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
    final current = ref.read(recentFinanceColorsProvider);
    ref.read(recentFinanceColorsProvider.notifier).state = [
      hex,
      ...current.where((c) => c.toUpperCase() != hex.toUpperCase()),
    ].take(2).toList();
  }

  String _nameHintFor(AccountType type) => switch (type) {
        AccountType.cash => 'Ej. Cartera, Alcancía...',
        AccountType.debit => 'Ej. Mercado Pago, Nu',
        AccountType.prepaid => 'Ej. Urbani',
        AccountType.credit => 'Ej. Nu C, Mercado Pago C',
      };

  String _defaultColorFor(AccountType type) => switch (type) {
        AccountType.cash => '96D6A6',
        AccountType.debit => '7BBCE8',
        AccountType.prepaid => '8ED4B8',
        AccountType.credit => 'B3A4E8',
      };

  Future<void> _confirmArchive() async {
    final existing = widget.existing;
    if (existing == null || existing.type == AccountType.cash) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.iceDialogSurface,
        title: const Text('Archivar cuenta'),
        content: Text(
          '¿Archivar "${existing.name}"? Sus movimientos previos seguirán en tu historial.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Archivar',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(financesRepositoryProvider).archiveAccount(existing.id);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      return setState(() => _error = 'Escribe un nombre para la cuenta.');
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
    final now = DateTime.now();
    await ref.read(financesRepositoryProvider).saveAccount(
          AccountEntity(
            id: widget.existing?.id ?? const Uuid().v4(),
            name: name,
            type: _type,
            parentAccountId: widget.parentAccountId,
            balanceCents:
                isCredit ? (widget.existing?.balanceCents ?? 0) : amountCents,
            creditLimitCents: isCredit ? amountCents : null,
            colorHex: _colorHex,
            iconKey: widget.existing?.iconKey ??
                FinancesVisuals.defaultIconKeyForAccountType(_type),
            orderIndex: widget.existing?.orderIndex ?? 0,
            createdAt: widget.existing?.createdAt ?? now,
            updatedAt: now,
          ),
        );
    if (mounted) Navigator.of(context).pop();
  }
}
