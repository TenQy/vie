import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/ice_input_decoration.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/utils/money_formatter.dart';
import 'package:vie/core/utils/money_input_formatter.dart';
import 'package:vie/core/widgets/ice_bottom_sheet.dart';
import 'package:vie/core/widgets/ice_primary_button.dart';
import 'package:vie/core/widgets/money_text.dart';
import 'package:vie/core/widgets/safe_action.dart';
import 'package:vie/features/finances/presentation/providers/finances_repository_provider.dart';

/// Frosted sheet to reconcile an account or pocket balance with live delta preview.
Future<void> showAdjustBalanceSheet(
  BuildContext context, {
  required String title,
  required int currentBalanceCents,
  required bool isCredit,
  String? accountId,
  String? pocketId,
}) {
  return showIceBottomSheet<void>(
    context,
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
    _amountCtrl.addListener(() => setState(() => _error = null));
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final target = MoneyFormatter.parseToCents(_amountCtrl.text);
    final diff = target == null ? null : target - widget.currentBalanceCents;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Ajustar ${widget.title}',
          style: AppTypography.titleLarge.copyWith(fontSize: 22),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text(
              widget.isCredit ? 'Deuda actual ' : 'Saldo actual ',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.iceTextMuted,
              ),
            ),
            MoneyText(
              widget.currentBalanceCents,
              style: AppTypography.bodyMedium.copyWith(
                color: widget.isCredit
                    ? AppColors.iceDebtAmber
                    : AppColors.iceTextSoft,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _amountCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: const [MoneyInputFormatter()],
          textInputAction: TextInputAction.next,
          decoration: iceInputDecoration(
            label: widget.isCredit ? 'Deuda real' : 'Saldo real',
            hint: '0.00',
            prefix: '\$ ',
          ),
        ),
        if (diff != null && diff != 0) ...[
          const SizedBox(height: 10),
          _DeltaPreviewPill(diffCents: diff, isCredit: widget.isCredit),
        ],
        const SizedBox(height: 12),
        TextField(
          controller: _notesCtrl,
          textCapitalization: TextCapitalization.sentences,
          decoration: iceInputDecoration(
            label: 'Motivo (opcional)',
            hint: 'Ej. Diferencia en efectivo, redondeo',
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(
            _error!,
            style: AppTypography.bodyMedium.copyWith(color: AppColors.iceCoral),
          ),
        ],
        const SizedBox(height: 20),
        IcePrimaryButton(
          label: 'Aplicar ajuste',
          onTap: _submit,
        ),
      ],
    );
  }

  Future<void> _submit() async {
    final target = MoneyFormatter.parseToCents(_amountCtrl.text);
    if (target == null) {
      return setState(() => _error = 'Ingresa un monto válido.');
    }
    final repo = ref.read(financesRepositoryProvider);
    final note =
        _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim();
    final ok = await runSafeAction(
      context,
      () => widget.pocketId != null
          ? repo.adjustPocketBalance(
              pocketId: widget.pocketId!,
              targetBalanceCents: target,
              notes: note,
            )
          : repo.adjustAccountBalance(
              accountId: widget.accountId!,
              targetBalanceCents: target,
              notes: note,
            ),
      fallbackMessage: 'No se pudo aplicar el ajuste.',
    );
    if (ok && mounted) Navigator.of(context).pop();
  }
}

class _DeltaPreviewPill extends StatelessWidget {
  final int diffCents;
  final bool isCredit;

  const _DeltaPreviewPill({required this.diffCents, required this.isCredit});

  @override
  Widget build(BuildContext context) {
    final isPositive = diffCents > 0;
    final favorable = isCredit ? !isPositive : isPositive;
    final color = favorable ? AppColors.iceMint : AppColors.iceCoral;
    final prefix = isCredit
        ? (isPositive ? 'Sube deuda ' : 'Baja deuda ')
        : 'Diferencia ';

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(999),
        ),
        child: MoneyText(
          diffCents,
          showSign: true,
          prefix: prefix,
          style: AppTypography.labelSmall.copyWith(
            color: color,
            fontSize: 11.5,
          ),
        ),
      ),
    );
  }
}
