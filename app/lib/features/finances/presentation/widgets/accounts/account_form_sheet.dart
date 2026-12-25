import 'dart:ui';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/money_formatter.dart';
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
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 300),
      reverseDuration: Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    ),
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
    // Always 2 inputs: for credit it edits limit; for others it edits free balance.
    final initialAmount = e == null
        ? ''
        : (_type == AccountType.credit
            ? MoneyFormatter.toEditableText(e.creditLimitCents ?? 0)
            : MoneyFormatter.toEditableText(e.balanceCents));
    _amountCtrl = TextEditingController(text: initialAmount);
    _colorHex = e?.colorHex ?? _defaultColorFor(_type);
    _nameCtrl.addListener(_refreshPreview);
    _amountCtrl.addListener(_refreshPreview);
  }

  void _refreshPreview() => setState(() {});

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCredit = _type == AccountType.credit;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final parsedAmount = MoneyFormatter.parseToCents(_amountCtrl.text) ?? 0;

    // Keeping keyboard padding outside the blur avoids re-blurring hidden area per frame.
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: RepaintBoundary(
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
              decoration: BoxDecoration(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFF152235).withValues(alpha: 0.92),
                    const Color(0xFF0A111D).withValues(alpha: 0.96),
                  ],
                ),
                border: Border(
                  top: BorderSide(
                    color: const Color(0xFFCFE4F5).withValues(alpha: 0.2),
                    width: 0.9,
                  ),
                ),
              ),
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color:
                              const Color(0xFFCFE4F5).withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    AnimatedSwitcher(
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
                              onBack: () =>
                                  setState(() => _showingPalette = false),
                            )
                          : _buildFormBody(isCredit, parsedAmount),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormBody(bool isCredit, int parsedAmount) {
    final recentColors = ref.watch(recentFinanceColorsProvider);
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
            if (widget.existing != null &&
                widget.existing!.type != AccountType.cash)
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
          decoration: _fieldDecoration(
            label: 'Nombre',
            hint: _nameHintFor(_type),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _amountCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: _fieldDecoration(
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
        _IceSubmitButton(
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
    final next = [
      hex,
      ...current.where((c) => c.toUpperCase() != hex.toUpperCase()),
    ].take(2).toList();
    ref.read(recentFinanceColorsProvider.notifier).state = next;
  }

  InputDecoration _fieldDecoration({
    required String label,
    String? hint,
    String? prefix,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(
        color: const Color(0xFFCFE4F5).withValues(alpha: 0.10),
      ),
    );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixText: prefix,
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.045),
      enabledBorder: border,
      border: border,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF9BC7E8), width: 1.1),
      ),
    );
  }

  String _nameHintFor(AccountType type) {
    return switch (type) {
      AccountType.cash => 'Ej. Cartera, Alcancía...',
      AccountType.debit => 'Ej. Mercado Pago, Nu',
      AccountType.prepaid => 'Ej. Urbani',
      AccountType.credit => 'Ej. Nu C, Mercado Pago C',
    };
  }

  String _defaultColorFor(AccountType type) {
    return switch (type) {
      AccountType.cash => '96D6A6',
      AccountType.debit => '7BBCE8',
      AccountType.prepaid => '8ED4B8',
      AccountType.credit => 'B3A4E8',
    };
  }

  Future<void> _confirmArchive() async {
    final existing = widget.existing;
    if (existing == null || existing.type == AccountType.cash) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF132033),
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
      setState(() => _error = 'Escribe un nombre para la cuenta.');
      return;
    }
    final amountCents = _amountCtrl.text.trim().isEmpty
        ? 0
        : MoneyFormatter.parseToCents(_amountCtrl.text);
    if (amountCents == null) {
      setState(() => _error = 'Ingresa un monto válido.');
      return;
    }
    final isCredit = _type == AccountType.credit;
    if (isCredit && amountCents <= 0) {
      setState(() => _error = 'Ingresa el límite de crédito.');
      return;
    }
    final now = DateTime.now();
    await ref.read(financesRepositoryProvider).saveAccount(
          AccountEntity(
            id: widget.existing?.id ?? const Uuid().v4(),
            name: name,
            type: _type,
            parentAccountId: widget.parentAccountId,
            balanceCents: isCredit
                ? (widget.existing?.balanceCents ?? 0)
                : amountCents,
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

class _IceSubmitButton extends StatefulWidget {
  final String label;
  final VoidCallback onTap;

  const _IceSubmitButton({required this.label, required this.onTap});

  @override
  State<_IceSubmitButton> createState() => _IceSubmitButtonState();
}

class _IceSubmitButtonState extends State<_IceSubmitButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.lightImpact();
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 110),
        child: Container(
          height: 50,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              colors: [Color(0xFFCDE5F7), Color(0xFF8ABBE0)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF9BC7E8).withValues(alpha: 0.24),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Text(
            widget.label,
            style: AppTypography.titleMedium.copyWith(
              color: const Color(0xFF0A111D),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
