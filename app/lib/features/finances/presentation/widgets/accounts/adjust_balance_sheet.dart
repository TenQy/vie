import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/theme/theme.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../providers/finances_repository_provider.dart';

Future<void> showAdjustBalanceSheet(
  BuildContext context, {
  required String title,
  required int currentBalanceCents,
  required bool isCredit,
  String? accountId,
  String? pocketId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _AdjustBalanceSheet(
      title: title,
      currentBalanceCents: currentBalanceCents,
      isCredit: isCredit,
      accountId: accountId,
      pocketId: pocketId,
    ),
  );
}

class _AdjustBalanceSheet extends ConsumerStatefulWidget {
  final String title;
  final int currentBalanceCents;
  final bool isCredit;
  final String? accountId;
  final String? pocketId;

  const _AdjustBalanceSheet({
    required this.title,
    required this.currentBalanceCents,
    required this.isCredit,
    this.accountId,
    this.pocketId,
  });

  @override
  ConsumerState<_AdjustBalanceSheet> createState() =>
      _AdjustBalanceSheetState();
}

class _AdjustBalanceSheetState extends ConsumerState<_AdjustBalanceSheet> {
  late final TextEditingController _amountCtrl;
  final _notesCtrl = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _amountCtrl = TextEditingController(
      text: MoneyFormatter.toEditableText(widget.currentBalanceCents),
    );
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Ajustar ${widget.title}', style: AppTypography.titleLarge),
          const SizedBox(height: 6),
          Text(
            widget.isCredit
                ? 'Actual: deuda de ${MoneyFormatter.format(widget.currentBalanceCents)}'
                : 'Actual: ${MoneyFormatter.format(widget.currentBalanceCents)}',
            style: AppTypography.bodyMedium,
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _amountCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            autofocus: true,
            decoration: InputDecoration(
              labelText: widget.isCredit
                  ? 'Nueva deuda real (MXN)'
                  : 'Nuevo saldo real (MXN)',
              prefixText: '\$ ',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notesCtrl,
            decoration: const InputDecoration(
              labelText: 'Motivo (opcional)',
            ),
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
            child: const Text('Aplicar ajuste'),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    final target = MoneyFormatter.parseToCents(_amountCtrl.text);
    if (target == null) {
      setState(() => _error = 'Ingresa un monto válido.');
      return;
    }
    final repo = ref.read(financesRepositoryProvider);
    final note =
        _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim();
    if (widget.pocketId != null) {
      await repo.adjustPocketBalance(
        pocketId: widget.pocketId!,
        targetBalanceCents: target,
        notes: note,
      );
    } else if (widget.accountId != null) {
      await repo.adjustAccountBalance(
        accountId: widget.accountId!,
        targetBalanceCents: target,
        notes: note,
      );
    }
    if (mounted) Navigator.of(context).pop();
  }
}
