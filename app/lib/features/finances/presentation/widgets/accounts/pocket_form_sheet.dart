import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../domain/entities/pocket_entity.dart';
import '../../controllers/finances_providers.dart';
import '../../providers/finances_repository_provider.dart';
import '../shared/color_swatch_row.dart';

Future<void> showPocketFormSheet(
  BuildContext context, {
  PocketEntity? existing,
  String? preselectedAccountId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _PocketFormSheet(
      existing: existing,
      preselectedAccountId: preselectedAccountId,
    ),
  );
}

class _PocketFormSheet extends ConsumerStatefulWidget {
  final PocketEntity? existing;
  final String? preselectedAccountId;

  const _PocketFormSheet({this.existing, this.preselectedAccountId});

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
    _colorHex = e?.colorHex ?? '10B981';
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
    final accounts = (ref.watch(financeAccountsProvider).valueOrNull ?? const [])
        .where((a) => (a.isCash || a.isDebit) && !a.isArchived)
        .toList();
    if (_accountId == null && accounts.isNotEmpty) {
      _accountId = accounts.first.id;
    }
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null ? 'Nuevo apartado' : 'Editar apartado',
              style: AppTypography.titleLarge,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: accounts.any((a) => a.id == _accountId)
                  ? _accountId
                  : null,
              dropdownColor: AppColors.surfaceElevated,
              decoration: const InputDecoration(labelText: 'Cuenta padre'),
              items: accounts
                  .map(
                    (a) => DropdownMenuItem(value: a.id, child: Text(a.name)),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _accountId = v),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nombre (ej. Crédito, Ahorro, Navidad)',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _balanceCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Saldo inicial en apartado',
                prefixText: '\$ ',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _goalCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Meta (opcional)',
                prefixText: '\$ ',
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Es respaldo de tarjetas de crédito'),
              subtitle: Text(
                'Se compara contra tu deuda total en crédito',
                style: AppTypography.bodyMedium,
              ),
              value: _isCreditBacking,
              onChanged: (v) => setState(() => _isCreditBacking = v),
            ),
            const SizedBox(height: 8),
            ColorSwatchRow(
              selectedHex: _colorHex,
              onChanged: (hex) => setState(() => _colorHex = hex),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: AppTypography.bodyMedium.copyWith(color: AppColors.error),
              ),
            ],
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _submit,
              child: Text(
                widget.existing == null ? 'Crear apartado' : 'Guardar cambios',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (_accountId == null) {
      setState(() => _error = 'Crea primero una cuenta de débito o efectivo.');
      return;
    }
    if (name.isEmpty) {
      setState(() => _error = 'Escribe un nombre para el apartado.');
      return;
    }
    final balanceCents = _balanceCtrl.text.trim().isEmpty
        ? 0
        : MoneyFormatter.parseToCents(_balanceCtrl.text);
    if (balanceCents == null || balanceCents < 0) {
      setState(() => _error = 'Ingresa un saldo válido.');
      return;
    }
    final goalCents = _goalCtrl.text.trim().isEmpty
        ? null
        : MoneyFormatter.parseToCents(_goalCtrl.text);

    final now = DateTime.now();
    final pocket = PocketEntity(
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
    );

    await ref.read(financesRepositoryProvider).savePocket(pocket);
    if (mounted) Navigator.of(context).pop();
  }
}
