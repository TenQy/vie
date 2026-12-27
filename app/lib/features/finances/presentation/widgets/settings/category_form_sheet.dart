import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';
import 'package:vie/core/theme/ice_input_decoration.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/ice_bottom_sheet.dart';
import 'package:vie/core/widgets/ice_confirm_dialog.dart';
import 'package:vie/core/widgets/ice_primary_button.dart';
import 'package:vie/core/widgets/ice_toast.dart';
import 'package:vie/core/widgets/safe_action.dart';
import 'package:vie/features/finances/domain/entities/category_entity.dart';
import 'package:vie/features/finances/presentation/controllers/finances_providers.dart';
import 'package:vie/features/finances/presentation/providers/finances_repository_provider.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/pocket_icon_picker.dart';
import 'package:vie/features/finances/presentation/widgets/shared/color_palette_sheet.dart';
import 'package:vie/features/finances/presentation/widgets/shared/color_swatch_row.dart';

enum _CategoryPicker { none, icon, color }

/// Frosted sheet to create or customize a category (pastel color + icon).
Future<void> showCategoryFormSheet(
  BuildContext context, {
  required CategoryType initialType,
  CategoryEntity? existing,
  int nextOrderIndex = 0,
}) {
  return showIceBottomSheet<void>(
    context,
    builder: (_) => _CategoryFormSheet(
      initialType: existing?.type ?? initialType,
      existing: existing,
      nextOrderIndex: nextOrderIndex,
    ),
  );
}

class _CategoryFormSheet extends ConsumerStatefulWidget {
  final CategoryType initialType;
  final CategoryEntity? existing;
  final int nextOrderIndex;

  const _CategoryFormSheet({
    required this.initialType,
    this.existing,
    required this.nextOrderIndex,
  });

  @override
  ConsumerState<_CategoryFormSheet> createState() => _CategoryFormSheetState();
}

class _CategoryFormSheetState extends ConsumerState<_CategoryFormSheet> {
  late final TextEditingController _nameCtrl;
  late CategoryType _type;
  late String _iconKey;
  late String _colorHex;
  bool _hasCustomColor = false;
  _CategoryPicker _picker = _CategoryPicker.none;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _type = e?.type ?? widget.initialType;
    _iconKey = e?.iconKey ?? 'sparkles';
    _colorHex = e?.colorHex ?? '9BC7E8';
    _hasCustomColor = e != null;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recentColors = ref.watch(recentFinanceColorsProvider);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: switch (_picker) {
        _CategoryPicker.icon => PocketIconPalettePanel(
            key: const ValueKey('cat_icon_panel'),
            selectedKey: _iconKey,
            onSelect: (option) => setState(() {
              _iconKey = option.key;
              if (!_hasCustomColor) _colorHex = option.colorHex;
              _picker = _CategoryPicker.none;
            }),
            onBack: () => setState(() => _picker = _CategoryPicker.none),
          ),
        _CategoryPicker.color => ColorPalettePanel(
            key: const ValueKey('cat_color_panel'),
            selectedHex: _colorHex,
            onSelect: (hex) {
              pushRecentFinanceColor(ref, hex);
              setState(() {
                _colorHex = hex;
                _hasCustomColor = true;
                _picker = _CategoryPicker.none;
              });
            },
            onBack: () => setState(() => _picker = _CategoryPicker.none),
          ),
        _CategoryPicker.none => _buildForm(recentColors),
      },
    );
  }

  Widget _buildForm(List<String> recentColors) {
    final color = FinancesVisuals.parseColor(_colorHex);
    final previewName =
        _nameCtrl.text.trim().isEmpty ? 'Categoría' : _nameCtrl.text.trim();
    final canDelete = widget.existing != null && !widget.existing!.isSystem;

    return Column(
      key: const ValueKey('cat_form'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.existing == null
                    ? 'Nueva categoría'
                    : 'Editar categoría',
                style: AppTypography.titleLarge.copyWith(fontSize: 21),
              ),
            ),
            if (canDelete)
              IceArchiveAction(
                tooltip: 'Eliminar categoría',
                label: 'Eliminar',
                onTap: _confirmDelete,
              ),
          ],
        ),
        const SizedBox(height: 12),
        Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: color.withValues(alpha: 0.18),
              border: Border.all(
                color: color.withValues(alpha: 0.48),
                width: 0.9,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  FinancesVisuals.iconForKey(_iconKey),
                  size: 16,
                  color: color,
                ),
                const SizedBox(width: 7),
                Text(
                  previewName,
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.iceTextPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (widget.existing == null) ...[
          Row(
            children: [
              for (final type in CategoryType.values) ...[
                if (type != CategoryType.values.first)
                  const SizedBox(width: 8),
                Expanded(
                  child: _TypePill(
                    label: type.label,
                    selected: _type == type,
                    accent: type == CategoryType.income
                        ? AppColors.iceEmerald
                        : AppColors.iceBlue,
                    onTap: () => setState(() => _type = type),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          controller: _nameCtrl,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          decoration: iceInputDecoration(
            label: 'Nombre',
            hint: _type == CategoryType.income
                ? 'Ej. Freelance, Beca'
                : 'Ej. Mascotas, Gym, Café',
          ),
        ),
        const SizedBox(height: 14),
        Text('Icono', style: AppTypography.labelSmall),
        const SizedBox(height: 8),
        PocketIconRow(
          selectedKey: _iconKey,
          onSelect: (option) => setState(() {
            _iconKey = option.key;
            if (!_hasCustomColor) _colorHex = option.colorHex;
          }),
          onOpenMore: () {
            FocusScope.of(context).unfocus();
            setState(() => _picker = _CategoryPicker.icon);
          },
        ),
        const SizedBox(height: 14),
        Text('Color', style: AppTypography.labelSmall),
        const SizedBox(height: 8),
        ColorSwatchRow(
          selectedHex: _colorHex,
          recentHexes: recentColors,
          onChanged: (hex) => setState(() {
            _colorHex = hex;
            _hasCustomColor = true;
          }),
          onOpenMore: () {
            FocusScope.of(context).unfocus();
            setState(() => _picker = _CategoryPicker.color);
          },
        ),
        if (widget.existing?.isSystem == true) ...[
          const SizedBox(height: 10),
          Text(
            'Categoría base: puedes cambiar su nombre, icono o color.',
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.iceTextMuted,
              fontSize: 10.5,
            ),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(
            _error!,
            style: AppTypography.bodyMedium.copyWith(color: AppColors.iceCoral),
          ),
        ],
        const SizedBox(height: 16),
        IcePrimaryButton(
          label: widget.existing == null ? 'Crear categoría' : 'Guardar cambios',
          onTap: _submit,
        ),
      ],
    );
  }

  Future<void> _confirmDelete() async {
    final existing = widget.existing;
    if (existing == null || existing.isSystem) return;
    final ok = await showIceConfirmDialog(
      context,
      title: 'Eliminar categoría',
      message:
          '¿Eliminar "${existing.name}"? Tus movimientos se conservarán sin categoría.',
      confirmLabel: 'Eliminar',
      icon: LucideIcons.trash2,
    );
    if (!ok || !mounted) return;
    final deleted = await runSafeAction(
      context,
      () => ref.read(financesRepositoryProvider).deleteCategory(existing.id),
      fallbackMessage: 'No se pudo eliminar la categoría.',
    );
    if (!deleted || !mounted) return;
    showIceToast(
      context,
      message: 'Categoría eliminada: ${existing.name}',
      icon: LucideIcons.trash2,
      accent: AppColors.iceCoral,
    );
    Navigator.of(context).pop();
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      return setState(() => _error = 'Escribe un nombre para la categoría.');
    }
    final now = DateTime.now();
    final existing = widget.existing;
    final category = CategoryEntity(
      id: existing?.id ?? const Uuid().v4(),
      name: name,
      type: existing?.type ?? _type,
      iconKey: _iconKey,
      colorHex: _colorHex,
      isSystem: existing?.isSystem ?? false,
      orderIndex: existing?.orderIndex ?? widget.nextOrderIndex,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    final saved = await runSafeAction(
      context,
      () => ref.read(financesRepositoryProvider).saveCategory(category),
      fallbackMessage: 'No se pudo guardar la categoría.',
    );
    if (!saved || !mounted) return;
    showIceToast(
      context,
      message: existing == null
          ? 'Categoría creada: $name'
          : 'Categoría guardada: $name',
    );
    Navigator.of(context).pop();
  }
}

class _TypePill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _TypePill({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: selected
              ? accent.withValues(alpha: 0.18)
              : Colors.white.withValues(alpha: 0.035),
          border: Border.all(
            color: selected
                ? accent.withValues(alpha: 0.50)
                : AppColors.frostMist.withValues(alpha: 0.08),
            width: 0.8,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppTypography.labelSmall.copyWith(
            fontSize: 12.5,
            color: selected ? AppColors.iceTextPrimary : AppColors.iceTextMuted,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
