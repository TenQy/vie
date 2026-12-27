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
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/presentation/controllers/finances_providers.dart';
import 'package:vie/features/finances/presentation/providers/finances_repository_provider.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/credit_backing_toggle.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/pocket_icon_picker.dart';

/// Frosted sheet to create or edit a pocket scoped to its parent account.
///
/// When [allowedAccountIds] contains only 1 valid account (typical for Cash or
/// a bank with a single debit card), no owner selector is shown.
Future<void> showPocketFormSheet(
  BuildContext context, {
  PocketEntity? existing,
  String? preselectedAccountId,
  List<String>? allowedAccountIds,
  bool showArchive = true,
}) {
  return showIceBottomSheet<void>(
    context,
    builder: (_) => _PocketFormSheet(
      existing: existing,
      preselectedAccountId: preselectedAccountId,
      allowedAccountIds: allowedAccountIds,
      showArchive: showArchive,
    ),
  );
}

class _PocketFormSheet extends ConsumerStatefulWidget {
  final PocketEntity? existing;
  final String? preselectedAccountId;
  final List<String>? allowedAccountIds;
  final bool showArchive;

  const _PocketFormSheet({
    this.existing,
    this.preselectedAccountId,
    this.allowedAccountIds,
    this.showArchive = true,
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
  late String _iconKey;
  late String _colorHex;
  bool _showingIcons = false;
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
    _iconKey = e?.iconKey ?? 'piggy_bank';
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
      child: _showingIcons
          ? PocketIconPalettePanel(
              key: const ValueKey('pocket_icons'),
              selectedKey: _iconKey,
              onSelect: (option) {
                _selectIcon(option);
                setState(() => _showingIcons = false);
              },
              onBack: () => setState(() => _showingIcons = false),
            )
          : _buildForm(candidates),
    );
  }

  void _selectIcon(PocketIconOption option) {
    setState(() {
      final wasShield = _iconKey == 'shield';
      _iconKey = option.key;
      _colorHex = option.colorHex;
      if (option.key == 'shield') {
        _isCreditBacking = true;
      } else if (wasShield) {
        _isCreditBacking = false;
      }
    });
  }

  Widget _buildForm(List<AccountEntity> candidates) {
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
            if (widget.existing != null && widget.showArchive)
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
        CreditBackingCard(
          value: _isCreditBacking,
          onChanged: (v) {
            HapticFeedback.selectionClick();
            setState(() => _isCreditBacking = v);
          },
        ),
        const SizedBox(height: 14),
        Text('Icono', style: AppTypography.labelSmall),
        const SizedBox(height: 10),
        PocketIconRow(
          selectedKey: _iconKey,
          onSelect: _selectIcon,
          onOpenMore: () {
            FocusScope.of(context).unfocus();
            setState(() => _showingIcons = true);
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
          label:
              widget.existing == null ? 'Crear apartado' : 'Guardar cambios',
          onTap: _submit,
        ),
      ],
    );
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
    if (!ok || !mounted) return;
    final repo = ref.read(financesRepositoryProvider);
    final archived = await runSafeAction(
      context,
      () => repo.archivePocket(existing.id),
      fallbackMessage: 'No se pudo archivar el apartado.',
    );
    if (!archived || !mounted) return;
    showIceToast(
      context,
      message: 'Archivado: ${existing.name}',
      icon: LucideIcons.archive,
      accent: AppColors.iceBlue,
      duration: const Duration(milliseconds: 4000),
      actionLabel: 'Deshacer',
      onAction: () => runDetachedAction(
        () => repo.restorePocket(existing.id),
        debugLabel: 'undo archive pocket',
      ),
    );
    Navigator.of(context).pop();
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
    final rawGoal = _goalCtrl.text.trim().isEmpty
        ? null
        : MoneyFormatter.parseToCents(_goalCtrl.text);
    // Treat zero or negative goals as empty so no broken progress bar renders.
    final goalCents = (rawGoal != null && rawGoal > 0) ? rawGoal : null;
    final now = DateTime.now();
    final saved = await runSafeAction(
      context,
      () => ref.read(financesRepositoryProvider).savePocket(
            PocketEntity(
              id: widget.existing?.id ?? const Uuid().v4(),
              accountId: _accountId!,
              name: name,
              balanceCents: balanceCents,
              goalCents: goalCents,
              isCreditBacking: _isCreditBacking,
              iconKey: _iconKey,
              colorHex: _colorHex,
              orderIndex: widget.existing?.orderIndex ?? 0,
              createdAt: widget.existing?.createdAt ?? now,
              updatedAt: now,
            ),
          ),
      fallbackMessage: 'No se pudo guardar el apartado.',
    );
    if (!saved || !mounted) return;
    showIceToast(
      context,
      message: widget.existing == null
          ? 'Apartado creado: $name'
          : 'Apartado guardado: $name',
    );
    Navigator.of(context).pop();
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
