import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';
import '../../../../../core/theme/ice_input_decoration.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../../../core/utils/money_input_formatter.dart';
import '../../../../../core/widgets/ice_bottom_sheet.dart';
import '../../../../../core/widgets/ice_confirm_dialog.dart';
import '../../../../../core/widgets/ice_primary_button.dart';
import '../../../domain/entities/account_entity.dart';
import '../../../domain/entities/pocket_entity.dart';
import '../../controllers/finances_providers.dart';
import '../../providers/finances_repository_provider.dart';
import '../shared/color_palette_sheet.dart';
import '../shared/color_swatch_row.dart';

/// Frosted sheet to create or edit a pocket scoped to its parent account.
///
/// When [allowedAccountIds] contains only 1 valid account (typical for Cash or
/// a bank with a single debit card), no owner selector is shown.
Future<void> showPocketFormSheet(
  BuildContext context, {
  PocketEntity? existing,
  String? preselectedAccountId,
  List<String>? allowedAccountIds,
}) {
  return showIceBottomSheet<void>(
    context,
    builder: (_) => _PocketFormSheet(
      existing: existing,
      preselectedAccountId: preselectedAccountId,
      allowedAccountIds: allowedAccountIds,
    ),
  );
}

class _PocketFormSheet extends ConsumerStatefulWidget {
  final PocketEntity? existing;
  final String? preselectedAccountId;
  final List<String>? allowedAccountIds;

  const _PocketFormSheet({
    this.existing,
    this.preselectedAccountId,
    this.allowedAccountIds,
  });

  @override
  ConsumerState<_PocketFormSheet> createState() => _PocketFormSheetState();
}

class _PocketFormSheetState extends ConsumerState<_PocketFormSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _balanceCtrl;
  late final TextEditingController _goalCtrl;
  String? _accountId;
  bool _isCreditBacking = false;
  late String _colorHex;
  bool _showingPalette = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _balanceCtrl = TextEditingController(
      text: e == null ? '' : MoneyFormatter.toEditableText(e.balanceCents),
    );
    _goalCtrl = TextEditingController(
      text: e?.goalCents == null
          ? ''
          : MoneyFormatter.toEditableText(e!.goalCents!),
    );
    _accountId = e?.accountId ?? widget.preselectedAccountId;
    _isCreditBacking = e?.isCreditBacking ?? false;
    _colorHex = e?.colorHex ?? '8ED4B8';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _balanceCtrl.dispose();
    _goalCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allEligible =
        (ref.watch(financeAccountsProvider).valueOrNull ?? const [])
            .where((a) => (a.isCash || a.isDebit) && !a.isArchived)
            .toList();
    final allowed = widget.allowedAccountIds;
    final candidates = allowed == null
        ? allEligible
        : allEligible.where((a) => allowed.contains(a.id)).toList();
    if ((_accountId == null || !candidates.any((a) => a.id == _accountId)) &&
        candidates.isNotEmpty) {
      _accountId = candidates.first.id;
    }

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
          : _buildForm(candidates),
    );
  }

  Widget _buildForm(List<AccountEntity> candidates) {
    final recent = ref.watch(recentFinanceColorsProvider);
    final showOwnerPicker =
        widget.existing == null && candidates.length > 1;
    return Column(
      key: const ValueKey('pocket_form'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.existing == null ? 'Nuevo apartado' : 'Editar apartado',
                style: AppTypography.titleLarge.copyWith(fontSize: 22),
              ),
            ),
            if (widget.existing != null)
              IceArchiveAction(
                tooltip: 'Archivar apartado',
                onTap: _confirmArchive,
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (showOwnerPicker) ...[
          Text('Tarjeta de débito', style: AppTypography.labelSmall),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final acc in candidates) ...[
                  _OwnerChip(
                    label: acc.name,
                    isSelected: acc.id == _accountId,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _accountId = acc.id);
                    },
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        TextField(
          controller: _nameCtrl,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          decoration: iceInputDecoration(
            label: 'Nombre',
            hint: 'Ej. Crédito, Ahorro, Navidad',
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _balanceCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: const [MoneyInputFormatter()],
                textInputAction: TextInputAction.next,
                decoration: iceInputDecoration(
                  label: widget.existing == null ? 'Saldo inicial' : 'Saldo',
                  hint: '0.00',
                  prefix: '\$ ',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _goalCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: const [MoneyInputFormatter()],
                decoration: iceInputDecoration(
                  label: 'Meta (opcional)',
                  hint: '0.00',
                  prefix: '\$ ',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _CreditBackingCard(
          value: _isCreditBacking,
          onChanged: (v) {
            HapticFeedback.selectionClick();
            setState(() => _isCreditBacking = v);
          },
        ),
        const SizedBox(height: 14),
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
            style: AppTypography.bodyMedium.copyWith(color: AppColors.error),
          ),
        ],
        const SizedBox(height: 20),
        IcePrimaryButton(
          label:
              widget.existing == null ? 'Crear apartado' : 'Guardar cambios',
          onTap: _submit,
        ),
      ],
    );
  }

  void _selectColor(String hex) {
    setState(() => _colorHex = hex);
    final curr = ref.read(recentFinanceColorsProvider);
    ref.read(recentFinanceColorsProvider.notifier).state = [
      hex,
      ...curr.where((c) => c.toUpperCase() != hex.toUpperCase()),
    ].take(2).toList();
  }

  Future<void> _confirmArchive() async {
    final existing = widget.existing;
    if (existing == null) return;
    final ok = await showIceConfirmDialog(
      context,
      title: 'Archivar apartado',
      message: '¿Archivar "${existing.name}"? Su saldo dejará de sumarse en Apartados.',
      confirmLabel: 'Archivar',
    );
    if (!ok) return;
    await ref.read(financesRepositoryProvider).archivePocket(existing.id);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (_accountId == null) {
      return setState(
        () => _error = 'Agrega primero una tarjeta de débito o efectivo.',
      );
    }
    if (name.isEmpty) {
      return setState(() => _error = 'Escribe un nombre para el apartado.');
    }
    final balanceCents = _balanceCtrl.text.trim().isEmpty
        ? 0
        : MoneyFormatter.parseToCents(_balanceCtrl.text);
    if (balanceCents == null || balanceCents < 0) {
      return setState(() => _error = 'Ingresa un saldo válido.');
    }
    final goalCents = _goalCtrl.text.trim().isEmpty
        ? null
        : MoneyFormatter.parseToCents(_goalCtrl.text);
    final now = DateTime.now();
    await ref.read(financesRepositoryProvider).savePocket(
          PocketEntity(
            id: widget.existing?.id ?? const Uuid().v4(),
            accountId: _accountId!,
            name: name,
            balanceCents: balanceCents,
            goalCents: goalCents,
            isCreditBacking: _isCreditBacking,
            colorHex: _colorHex,
            orderIndex: widget.existing?.orderIndex ?? 0,
            createdAt: widget.existing?.createdAt ?? now,
            updatedAt: now,
          ),
        );
    if (mounted) Navigator.of(context).pop();
  }
}

class _CreditBackingCard extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _CreditBackingCard({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final accent = value ? AppColors.iceBlue : AppColors.iceTextMuted;
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: value
                ? [
                    AppColors.iceBlue.withValues(alpha: 0.16),
                    AppColors.iceArcticSteel.withValues(alpha: 0.08),
                  ]
                : [
                    Colors.white.withValues(alpha: 0.04),
                    Colors.white.withValues(alpha: 0.025),
                  ],
          ),
          border: Border.all(
            color: value
                ? AppColors.frostMist.withValues(alpha: 0.30)
                : AppColors.frostMist.withValues(alpha: 0.09),
            width: 0.85,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    accent.withValues(alpha: value ? 0.28 : 0.12),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Icon(
                LucideIcons.shieldCheck,
                size: 18,
                color: value ? AppColors.iceTextPrimary : AppColors.iceTextMuted,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Respaldo de crédito',
                    style: AppTypography.bodyLarge.copyWith(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: value
                          ? AppColors.iceTextPrimary
                          : AppColors.iceTextSoft,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    'Se compara contra tu deuda TDC',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.iceTextMuted,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0.1,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            _IceToggleSwitch(value: value),
          ],
        ),
      ),
    );
  }
}

class _IceToggleSwitch extends StatelessWidget {
  final bool value;
  const _IceToggleSwitch({required this.value});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 25,
      child: Stack(
        children: [
          // Off base track.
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
          // Smoothly faded-in pastel ice gradient track (prevents abrupt snap).
          AnimatedOpacity(
            opacity: value ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: const LinearGradient(
                  colors: [AppColors.iceLight, AppColors.iceDeep],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.4),
                  width: 0.7,
                ),
              ),
            ),
          ),
          // Thumb stays light frost (never black).
          Padding(
            padding: const EdgeInsets.all(3),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 19,
                height: 19,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: value
                          ? AppColors.iceInk.withValues(alpha: 0.22)
                          : Colors.black.withValues(alpha: 0.18),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OwnerChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _OwnerChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: isSelected
              ? AppColors.iceBlue.withValues(alpha: 0.18)
              : Colors.white.withValues(alpha: 0.04),
          border: Border.all(
            color: isSelected
                ? AppColors.frostMist.withValues(alpha: 0.30)
                : AppColors.frostMist.withValues(alpha: 0.08),
            width: 0.8,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            fontSize: 12,
            color:
                isSelected ? AppColors.iceTextPrimary : AppColors.iceTextMuted,
          ),
        ),
      ),
    );
  }
}
