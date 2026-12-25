import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../domain/entities/account_entity.dart';
import '../../providers/finances_repository_provider.dart';
import '../../utils/finances_visuals.dart';
import '../shared/color_swatch_row.dart';

Future<void> showAccountFormSheet(
  BuildContext context, {
  AccountEntity? existing,
  AccountType initialType = AccountType.debit,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _AccountFormSheet(
      existing: existing,
      initialType: existing?.type ?? initialType,
    ),
  );
}

class _AccountFormSheet extends ConsumerStatefulWidget {
  final AccountEntity? existing;
  final AccountType initialType;

  const _AccountFormSheet({this.existing, required this.initialType});

  @override
  ConsumerState<_AccountFormSheet> createState() => _AccountFormSheetState();
}

class _AccountFormSheetState extends ConsumerState<_AccountFormSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _balanceCtrl;
  late final TextEditingController _limitCtrl;
  late AccountType _type;
  late String _colorHex;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = widget.initialType;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _balanceCtrl = TextEditingController(
      text: e == null ? '' : MoneyFormatter.toEditableText(e.balanceCents),
    );
    _limitCtrl = TextEditingController(
      text: e?.creditLimitCents == null
          ? ''
          : MoneyFormatter.toEditableText(e!.creditLimitCents!),
    );
    _colorHex = e?.colorHex ??
        (_type == AccountType.credit ? '8B5CF6' : '38BDF8');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _balanceCtrl.dispose();
    _limitCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCredit = _type == AccountType.credit;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null ? 'Nueva cuenta' : 'Editar cuenta',
              style: AppTypography.titleLarge,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<AccountType>(
              initialValue: _type,
              dropdownColor: AppColors.surfaceElevated,
              decoration: const InputDecoration(labelText: 'Tipo de cuenta'),
              items: AccountType.values
                  .map(
                    (t) => DropdownMenuItem(value: t, child: Text(t.label)),
                  )
                  .toList(),
              onChanged: widget.existing == null
                  ? (v) {
                      if (v != null) setState(() => _type = v);
                    }
                  : null,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: isCredit
                    ? 'Nombre (ej. Nu C, Mercado Pago C)'
                    : 'Nombre (ej. Efectivo, Urbani, MP)',
              ),
            ),
            const SizedBox(height: 12),
            if (isCredit) ...[
              TextField(
                controller: _limitCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Límite de crédito (MXN)',
                  prefixText: '\$ ',
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _balanceCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: isCredit
                    ? 'Saldo usado / deuda actual'
                    : 'Saldo libre actual (sin apartados)',
                prefixText: '\$ ',
              ),
            ),
            const SizedBox(height: 14),
            Text('Color', style: AppTypography.labelSmall),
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
                widget.existing == null ? 'Crear cuenta' : 'Guardar cambios',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Escribe un nombre para la cuenta.');
      return;
    }
    final balanceCents = _balanceCtrl.text.trim().isEmpty
        ? 0
        : MoneyFormatter.parseToCents(_balanceCtrl.text);
    if (balanceCents == null) {
      setState(() => _error = 'Ingresa un saldo válido.');
      return;
    }

    int? limitCents;
    if (_type == AccountType.credit) {
      limitCents = MoneyFormatter.parseToCents(_limitCtrl.text);
      if (limitCents == null || limitCents <= 0) {
        setState(() => _error = 'Ingresa el límite de crédito.');
        return;
      }
    }

    final now = DateTime.now();
    final account = AccountEntity(
      id: widget.existing?.id ?? const Uuid().v4(),
      name: name,
      type: _type,
      balanceCents: balanceCents,
      creditLimitCents: limitCents,
      colorHex: _colorHex,
      iconKey: widget.existing?.iconKey ??
          FinancesVisuals.defaultIconKeyForAccountType(_type),
      orderIndex: widget.existing?.orderIndex ?? 0,
      createdAt: widget.existing?.createdAt ?? now,
      updatedAt: now,
    );

    await ref.read(financesRepositoryProvider).saveAccount(account);
    if (mounted) Navigator.of(context).pop();
  }
}
