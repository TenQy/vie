import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/utils/money_formatter.dart';
import 'package:vie/core/widgets/ice_confirm_dialog.dart';
import 'package:vie/features/finances/domain/entities/balance_check.dart';

/// Shows a frosted confirmation when an outgoing movement exceeds available funds.
Future<bool> confirmOutgoingBalance(
  BuildContext context, {
  required BalanceCheckResult check,
  required String sourceName,
  String? actionLabel,
  String confirmLabel = 'Guardar igual',
}) {
  final shortfall = MoneyFormatter.format(
    check.shortfallCents,
    compactZeroDecimals: true,
  );
  final title = check.isCreditLimit
      ? 'Límite de crédito excedido'
      : 'Saldo insuficiente';
  final message = actionLabel == null
      ? (check.isCreditLimit
          ? 'Este cargo supera tu crédito disponible en $sourceName por $shortfall. ¿Guardar de todos modos?'
          : 'Te faltan $shortfall en $sourceName para este movimiento. ¿Guardar de todos modos?')
      : (check.isCreditLimit
          ? '"$actionLabel" supera el crédito disponible en $sourceName por $shortfall. ¿Registrar igual?'
          : 'Te faltan $shortfall en $sourceName para "$actionLabel". ¿Registrar igual?');

  return showIceConfirmDialog(
    context,
    title: title,
    message: message,
    confirmLabel: confirmLabel,
    icon: LucideIcons.triangleAlert,
  );
}
