import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/utils/date_helpers.dart';
import 'package:vie/core/utils/money_formatter.dart';
import 'package:vie/core/widgets/app_header.dart';
import 'package:vie/core/widgets/ice_background.dart';
import 'package:vie/core/widgets/ice_confirm_dialog.dart';
import 'package:vie/core/widgets/ice_ghost_button.dart';
import 'package:vie/core/widgets/ice_toast.dart';
import 'package:vie/core/widgets/money_text.dart';
import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';
import 'package:vie/features/finances/domain/repositories/finances_repository.dart';
import 'package:vie/features/finances/presentation/controllers/finances_providers.dart';
import 'package:vie/features/finances/presentation/providers/finances_repository_provider.dart';
import 'package:vie/features/finances/presentation/widgets/settings/recurring_rule_form_sheet.dart';
import 'package:vie/features/finances/presentation/widgets/settings/recurring_rule_group.dart';
import 'package:vie/features/finances/presentation/widgets/shared/hero_glass_surface.dart';

/// Lists and manages recurring fixed expenses, transfers, or recurring income.
class RecurringRulesScreen extends ConsumerWidget {
  final RecurringRuleMode mode;

  const RecurringRulesScreen({super.key, required this.mode});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allRules =
        ref.watch(financeRecurringRulesProvider).valueOrNull ?? const [];
    final accounts = ref.watch(financeAccountsProvider).valueOrNull ?? const [];
    final pockets = ref.watch(financePocketsProvider).valueOrNull ?? const [];
    final categories =
        ref.watch(financeCategoriesProvider).valueOrNull ?? const [];

    final rules = allRules.where((r) => switch (mode) {
          RecurringRuleMode.expense => r.isExpense,
          RecurringRuleMode.income => r.isIncome,
          RecurringRuleMode.transfer => r.isTransfer,
        }).toList();
    final active = rules.where((r) => r.isActive).toList()
      ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
    final paused = rules.where((r) => !r.isActive).toList();

    final monthlyEstimate =
        active.fold(0, (s, r) => s + r.monthlyEquivalentCents);
    final accent = switch (mode) {
      RecurringRuleMode.income => AppColors.iceEmerald,
      RecurringRuleMode.transfer => AppColors.iceBlue,
      RecurringRuleMode.expense => AppColors.iceLavender,
    };
    final title = switch (mode) {
      RecurringRuleMode.income => 'Ingresos fijos',
      RecurringRuleMode.transfer => 'Transferencias fijas',
      RecurringRuleMode.expense => 'Gastos fijos',
    };
    final addLabel = switch (mode) {
      RecurringRuleMode.income => 'Agregar ingreso',
      RecurringRuleMode.transfer => 'Agregar transferencia',
      RecurringRuleMode.expense => 'Agregar gasto fijo',
    };
    final topPadding = MediaQuery.paddingOf(context).top + 58;

    return IceBackground(
      child: IceScrollHeaderScaffold(
        title: title,
        leading: IconButton(
          tooltip: 'Volver',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            LucideIcons.chevronLeft,
            color: AppColors.iceTextSoft,
          ),
        ),
        actions: [
          IconButton(
            tooltip: addLabel,
            onPressed: () => showRecurringRuleFormSheet(context, mode: mode),
            icon: const Icon(
              LucideIcons.plus,
              size: 21,
              color: AppColors.iceTextSoft,
            ),
          ),
        ],
        body: ListView(
          padding: EdgeInsets.fromLTRB(16, topPadding + 8, 16, 40),
          children: [
            _RecurringSummaryHero(
              mode: mode,
              monthlyEstimate: monthlyEstimate,
              activeRules: active,
              accent: accent,
            ),
            const SizedBox(height: 18),
            if (rules.isEmpty) ...[
              Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
                child: Text(
                  switch (mode) {
                    RecurringRuleMode.income =>
                      'Ej. Sueldo semanal, quincenal o mensual.',
                    RecurringRuleMode.transfer =>
                      'Ej. Recarga Urbani semanal o ahorro automático.',
                    RecurringRuleMode.expense =>
                      'Ej. Spotify, internet, renta o planes anuales.',
                  },
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMedium,
                ),
              ),
              Center(
                child: IceGhostButton(
                  icon: LucideIcons.plus,
                  label: addLabel,
                  onTap: () => showRecurringRuleFormSheet(context, mode: mode),
                ),
              ),
            ] else ...[
              if (active.isNotEmpty)
                RecurringRuleGroup(
                  rules: active,
                  accounts: accounts,
                  pockets: pockets,
                  categories: categories,
                  accent: accent,
                  onTap: (rule) => showRecurringRuleFormSheet(
                    context,
                    mode: mode,
                    existing: rule,
                  ),
                  onExecuteEarly: (rule) => _executeNow(context, ref, rule),
                ),
              if (paused.isNotEmpty) ...[
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    'Pausadas',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.iceTextMuted,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                RecurringRuleGroup(
                  rules: paused,
                  accounts: accounts,
                  pockets: pockets,
                  categories: categories,
                  accent: accent,
                  dimmed: true,
                  onTap: (rule) => showRecurringRuleFormSheet(
                    context,
                    mode: mode,
                    existing: rule,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Text(
                'Los cambios solo aplican a futuros registros.',
                textAlign: TextAlign.center,
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.iceTextMuted.withValues(alpha: 0.8),
                  fontSize: 10.5,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _executeNow(
    BuildContext context,
    WidgetRef ref,
    RecurringRuleEntity rule,
  ) async {
    final label = rule.isIncome ? 'Registrar adelantado' : 'Registrar ahora';
    final ok = await showIceConfirmDialog(
      context,
      title: label,
      message:
          'Se registrará "${rule.title}" con fecha de hoy y su próxima fecha avanzará al siguiente ciclo.',
      confirmLabel: 'Registrar',
      icon: switch (rule) {
        _ when rule.isIncome => LucideIcons.arrowDownLeft,
        _ when rule.isTransfer => LucideIcons.arrowLeftRight,
        _ => LucideIcons.repeat,
      },
      isDestructive: false,
    );
    if (!ok || !context.mounted) return;
    try {
      await ref
          .read(financesRepositoryProvider)
          .executeRecurringRule(rule, occurredAt: DateTime.now());
      if (!context.mounted) return;
      showIceToast(
        context,
        message: 'Registrado: ${rule.title}',
        icon: LucideIcons.check,
        accent: switch (rule) {
          _ when rule.isIncome => AppColors.iceEmerald,
          _ when rule.isTransfer => AppColors.iceBlue,
          _ => AppColors.iceLavender,
        },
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
}

class _RecurringSummaryHero extends StatelessWidget {
  final RecurringRuleMode mode;
  final int monthlyEstimate;
  final List<RecurringRuleEntity> activeRules;
  final Color accent;

  const _RecurringSummaryHero({
    required this.mode,
    required this.monthlyEstimate,
    required this.activeRules,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final nextRule = activeRules.firstOrNull;
    final annualText = monthlyEstimate > 0
        ? '${MoneyFormatter.format(monthlyEstimate * 12, compactZeroDecimals: true)}/año'
        : null;

    return HeroGlassSurface(
      accent: accent,
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  mode == RecurringRuleMode.transfer
                      ? 'Movimiento mensual estimado'
                      : 'Estimado mensual',
                  style: AppTypography.labelSmall.copyWith(color: accent),
                ),
              ),
              if (annualText != null)
                Text(
                  annualText,
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.iceTextMuted,
                    fontSize: 11,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          MoneyText(
            monthlyEstimate,
            compactZeroDecimals: true,
            style: AppTypography.moneyHero.copyWith(
              fontSize: 30,
              color: AppColors.iceTextPrimary,
            ),
          ),
          const SizedBox(height: 8),
          if (nextRule == null)
            Text(
              switch (mode) {
                RecurringRuleMode.income =>
                  'Agrega tus ingresos para ver tu estimado.',
                RecurringRuleMode.transfer =>
                  'No cuentan como gasto ni duplican tus compras.',
                RecurringRuleMode.expense =>
                  'Agrega tus pagos fijos para ver tu estimado.',
              },
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.iceTextMuted,
                fontSize: 11.5,
              ),
            )
          else
            Row(
              children: [
                const Icon(
                  LucideIcons.calendarClock,
                  size: 13,
                  color: AppColors.iceTextMuted,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _nextSummaryText(nextRule),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.iceTextSoft,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  String _nextSummaryText(RecurringRuleEntity next) {
    final month =
        DateHelpers.getMonthName(next.nextDueDate.month).substring(0, 3);
    final base = 'Próximo: ${next.title} · ${next.nextDueDate.day} $month';
    if (activeRules.length > 1) {
      return '$base  ·  ${activeRules.length} activos';
    }
    return base;
  }
}
