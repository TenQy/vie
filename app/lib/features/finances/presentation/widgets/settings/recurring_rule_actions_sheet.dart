import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/utils/date_helpers.dart';
import 'package:vie/core/widgets/ice_bottom_sheet.dart';
import 'package:vie/core/widgets/ice_confirm_dialog.dart';
import 'package:vie/core/widgets/ice_date_picker_panel.dart';
import 'package:vie/core/widgets/ice_grouped_list.dart';
import 'package:vie/core/widgets/ice_toast.dart';
import 'package:vie/core/widgets/money_text.dart';
import 'package:vie/core/widgets/safe_action.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';
import 'package:vie/features/finances/domain/repositories/finances_repository.dart';
import 'package:vie/features/finances/presentation/providers/finances_repository_provider.dart';
import 'package:vie/features/finances/presentation/widgets/settings/recurring_rule_form_parts.dart';
import 'package:vie/features/finances/presentation/widgets/settings/recurring_rule_form_sheet.dart';
import 'package:vie/features/finances/presentation/widgets/shared/money_endpoint.dart';

/// Quick contextual sheet for a recurring rule: execute now, skip next cycle,
/// reschedule next occurrence once (keeping anchor), or edit the full rule.
Future<void> showRecurringRuleActionsSheet(
  BuildContext context, {
  required RecurringRuleEntity rule,
  required RecurringRuleMode mode,
  required List<AccountEntity> accounts,
  required List<PocketEntity> pockets,
  required Color accent,
}) {
  return showIceBottomSheet<void>(
    context,
    builder: (_) => _RecurringRuleActionsSheet(
      rule: rule,
      mode: mode,
      accounts: accounts,
      pockets: pockets,
      accent: accent,
    ),
  );
}

class _RecurringRuleActionsSheet extends ConsumerStatefulWidget {
  final RecurringRuleEntity rule;
  final RecurringRuleMode mode;
  final List<AccountEntity> accounts;
  final List<PocketEntity> pockets;
  final Color accent;

  const _RecurringRuleActionsSheet({
    required this.rule,
    required this.mode,
    required this.accounts,
    required this.pockets,
    required this.accent,
  });

  @override
  ConsumerState<_RecurringRuleActionsSheet> createState() =>
      _RecurringRuleActionsSheetState();
}

class _RecurringRuleActionsSheetState
    extends ConsumerState<_RecurringRuleActionsSheet> {
  bool _pickingDate = false;

  @override
  Widget build(BuildContext context) {
    final rule = widget.rule;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: _pickingDate
          ? IceDatePickerPanel(
              key: const ValueKey('rr_resched'),
              selectedDate: rule.nextDueDate,
              onSelect: _rescheduleOnce,
              onBack: () => setState(() => _pickingDate = false),
            )
          : _buildActions(context, rule),
    );
  }

  Widget _buildActions(BuildContext context, RecurringRuleEntity rule) {
    final src = MoneyEndpoint.resolveLabel(
      accountId: rule.sourceAccountId,
      pocketId: rule.sourcePocketId,
      accounts: widget.accounts,
      pockets: widget.pockets,
      includeParent: true,
    );
    final dst = MoneyEndpoint.resolveLabel(
      accountId: rule.destinationAccountId,
      pocketId: rule.destinationPocketId,
      accounts: widget.accounts,
      pockets: widget.pockets,
      includeParent: true,
    );
    final accountText = rule.isTransfer
        ? '$src → $dst'
        : (rule.isIncome ? dst : src);
    final dueMonth =
        DateHelpers.getMonthName(rule.nextDueDate.month).substring(0, 3);
    final dueText = '${rule.nextDueDate.day} $dueMonth';

    return Column(
      key: const ValueKey('rr_actions'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rule.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.titleLarge.copyWith(fontSize: 21),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${shortFrequencyLabel(rule.frequency)} · $accountText · Próx. $dueText',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.iceTextMuted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            MoneyText(
              rule.amountCents,
              compactZeroDecimals: true,
              style: AppTypography.titleLarge.copyWith(
                fontSize: 20,
                color: rule.isIncome
                    ? AppColors.iceEmerald
                    : AppColors.iceTextPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        IceGroupedList(
          dividerIndent: 52,
          children: [
            if (rule.isActive) ...[
              _ActionRow(
                icon: rule.isIncome
                    ? LucideIcons.arrowDownLeft
                    : LucideIcons.check,
                color: widget.accent,
                label: rule.isIncome
                    ? 'Registrar adelantado'
                    : 'Registrar ahora',
                subtitle: 'Crea el movimiento hoy y avanza el ciclo',
                onTap: () => _executeNow(context),
              ),
              _ActionRow(
                icon: LucideIcons.calendarClock,
                color: AppColors.iceBlue,
                label: 'Cambiar próxima fecha',
                subtitle: 'Solo esta vez; el ciclo normal se mantiene',
                onTap: () => setState(() => _pickingDate = true),
              ),
              _ActionRow(
                icon: LucideIcons.skipForward,
                color: AppColors.iceDebtAmber,
                label: 'Omitir próximo ciclo',
                subtitle: 'Avanza al siguiente sin registrar movimiento',
                onTap: () => _skipNext(context),
              ),
            ],
            _ActionRow(
              icon: LucideIcons.pencil,
              color: AppColors.iceTextSoft,
              label: 'Editar regla',
              subtitle: 'Monto, cuenta, frecuencia o pausa',
              onTap: () {
                Navigator.of(context).pop();
                showRecurringRuleFormSheet(
                  context,
                  mode: widget.mode,
                  existing: rule,
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _executeNow(BuildContext context) async {
    final rule = widget.rule;
    final ok = await showIceConfirmDialog(
      context,
      title: rule.isIncome ? 'Registrar adelantado' : 'Registrar ahora',
      message:
          'Se registrará "${rule.title}" con fecha de hoy y su próxima fecha avanzará al siguiente ciclo.',
      confirmLabel: 'Registrar',
      icon: rule.isIncome ? LucideIcons.arrowDownLeft : LucideIcons.check,
      isDestructive: false,
    );
    if (!ok || !context.mounted) return;
    try {
      await ref
          .read(financesRepositoryProvider)
          .executeRecurringRule(rule, occurredAt: DateTime.now());
      if (!context.mounted) return;
      Navigator.of(context).pop();
      showIceToast(
        context,
        message: 'Registrado: ${rule.title}',
        icon: LucideIcons.check,
        accent: widget.accent,
      );
    } on ArchivedEndpointException catch (error) {
      if (!context.mounted) return;
      showIceToast(
        context,
        message: error.message,
        icon: LucideIcons.archive,
        accent: AppColors.iceDebtAmber,
      );
    } catch (_) {
      if (!context.mounted) return;
      showIceToast(
        context,
        message: 'No se pudo registrar "${rule.title}".',
        icon: LucideIcons.triangleAlert,
        accent: AppColors.iceCoral,
      );
    }
  }

  Future<void> _skipNext(BuildContext context) async {
    final rule = widget.rule;
    final ok = await showIceConfirmDialog(
      context,
      title: 'Omitir próximo ciclo',
      message:
          'Se saltará la fecha del ${rule.nextDueDate.day} ${DateHelpers.getMonthName(rule.nextDueDate.month).substring(0, 3)} sin crear movimiento.',
      confirmLabel: 'Omitir',
      icon: LucideIcons.skipForward,
      isDestructive: false,
    );
    if (!ok || !context.mounted) return;
    final skipped = await runSafeAction(
      context,
      () => ref.read(financesRepositoryProvider).skipRecurringRule(rule),
      fallbackMessage: 'No se pudo omitir el próximo ciclo.',
    );
    if (!skipped || !context.mounted) return;
    Navigator.of(context).pop();
    showIceToast(
      context,
      message: 'Ciclo omitido: ${rule.title}',
      icon: LucideIcons.skipForward,
      accent: AppColors.iceDebtAmber,
    );
  }

  Future<void> _rescheduleOnce(DateTime picked) async {
    final nextDate = DateTime(picked.year, picked.month, picked.day);
    final updated = widget.rule.copyWith(
      nextDueDate: nextDate,
      updatedAt: DateTime.now(),
    );
    final saved = await runSafeAction(
      context,
      () => ref.read(financesRepositoryProvider).saveRecurringRule(updated),
      fallbackMessage: 'No se pudo reprogramar la fecha.',
    );
    if (!saved || !mounted) return;
    Navigator.of(context).pop();
    final month = DateHelpers.getMonthName(nextDate.month).substring(0, 3);
    showIceToast(
      context,
      message: 'Reprogramado al ${nextDate.day} $month',
      icon: LucideIcons.calendarClock,
      accent: AppColors.iceBlue,
    );
  }
}

class _ActionRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTypography.bodyLarge.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.iceTextPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.iceTextMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              LucideIcons.chevronRight,
              size: 16,
              color: AppColors.iceTextMuted,
            ),
          ],
        ),
      ),
    );
  }
}
