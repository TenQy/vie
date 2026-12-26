import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/utils/money_formatter.dart';
import 'package:vie/core/widgets/app_header.dart';
import 'package:vie/core/widgets/empty_state.dart';
import 'package:vie/core/widgets/ice_toast.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/balance_check.dart';
import 'package:vie/features/finances/domain/entities/quick_template_entity.dart';
import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';
import 'package:vie/features/finances/domain/repositories/finances_repository.dart';
import 'package:vie/features/finances/presentation/controllers/finances_providers.dart';
import 'package:vie/features/finances/presentation/providers/finances_repository_provider.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/account_form_sheet.dart';
import 'package:vie/features/finances/presentation/widgets/home/balance_hero_card.dart';
import 'package:vie/features/finances/presentation/widgets/home/credit_coverage_card.dart';
import 'package:vie/features/finances/presentation/widgets/home/pending_recurring_card.dart';
import 'package:vie/features/finances/presentation/widgets/home/pockets_strip.dart';
import 'package:vie/features/finances/presentation/widgets/home/quick_actions_row.dart';
import 'package:vie/features/finances/presentation/widgets/shared/balance_warning_dialog.dart';
import 'package:vie/features/finances/presentation/widgets/shared/grouped_transactions_list.dart';
import 'package:vie/features/finances/presentation/widgets/templates/quick_template_form_sheet.dart';
import 'package:vie/features/finances/presentation/screens/finances_settings_screen.dart';
import 'package:vie/features/finances/presentation/screens/pocket_detail_screen.dart';

class FinancesHomeScreen extends ConsumerWidget {
  final VoidCallback onOpenAccounts;

  const FinancesHomeScreen({super.key, required this.onOpenAccounts});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(financeAccountsProvider).valueOrNull ?? const [];
    final pockets = ref.watch(financePocketsProvider).valueOrNull ?? const [];
    final categories =
        ref.watch(financeCategoriesProvider).valueOrNull ?? const [];
    final transactions =
        ref.watch(financeTransactionsProvider).valueOrNull ?? const [];
    final templates =
        ref.watch(financeQuickTemplatesProvider).valueOrNull ?? const [];
    final recurringRules =
        ref.watch(financeRecurringRulesProvider).valueOrNull ?? const [];
    final dueManualRules = recurringRules
        .where((r) => !r.autoRegister && r.isDueOn(DateTime.now()))
        .toList();
    final summary = ref.watch(financesSummaryProvider);

    final recent = transactions.take(8).toList();
    final onlyEmptyDefaultCash = accounts.isEmpty ||
        (accounts.every(
              (a) => a.type == AccountType.cash && a.balanceCents == 0,
            ) &&
            transactions.isEmpty &&
            pockets.isEmpty);

    final topPadding = MediaQuery.paddingOf(context).top + 58;

    return IceScrollHeaderScaffold(
      title: 'Finanzas',
      actions: [
        IconButton(
          tooltip: 'Ajustes',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const FinancesSettingsScreen(),
            ),
          ),
          icon: const Icon(
            LucideIcons.settings,
            size: 20,
            color: AppColors.iceTextSoft,
          ),
        ),
      ],
      body: onlyEmptyDefaultCash
          ? EmptyState(
              icon: LucideIcons.wallet,
              title: 'Agrega tus cuentas',
              description:
                  'Efectivo ya está listo por defecto. Añade tus cuentas bancarias o prepago.',
              actionLabel: 'Agregar cuenta',
              actionIcon: LucideIcons.plus,
              onAction: () => showAccountFormSheet(context),
            )
          : ListView(
              padding: EdgeInsets.fromLTRB(16, topPadding + 8, 16, 112),
              children: [
                BalanceHeroCard(summary: summary),
                if (dueManualRules.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  PendingRecurringCard(
                    dueRules: dueManualRules,
                    onConfirm: (r) => _executeRecurring(context, ref, r),
                    onSkip: (r) => _skipRecurring(context, ref, r),
                  ),
                ],
                const SizedBox(height: 14),
                CreditCoverageCard(summary: summary),
                if (summary.totalCreditLimitCents > 0 ||
                    summary.totalCreditDebtCents > 0)
                  const SizedBox(height: 18),
                QuickActionsRow(
                  templates: templates,
                  onExecute: (t) => _executeTemplate(context, ref, t),
                  onAddTemplate: () => showQuickTemplateFormSheet(context),
                  onLongPressTemplate: (t) =>
                      showQuickTemplateFormSheet(context, existing: t),
                ),
                const SizedBox(height: 18),
                PocketsStrip(
                  pockets: pockets,
                  accounts: accounts,
                  onTapPocket: (p) => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PocketDetailScreen(pocketId: p.id),
                    ),
                  ),
                ),
                if (pockets.isNotEmpty) const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Recientes',
                        style: AppTypography.titleMedium.copyWith(
                          color: AppColors.iceTextPrimary,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: onOpenAccounts,
                      child: Text(
                        'Ver cuentas',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.iceBlue,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                if (recent.isEmpty)
                  Text(
                    'Aún no has registrado movimientos. Usa "+ Anotar" o un acceso rápido.',
                    style: AppTypography.bodyMedium,
                  )
                else
                  GroupedTransactionsList(
                    transactions: recent,
                    accounts: accounts,
                    pockets: pockets,
                    categories: categories,
                  ),
              ],
            ),
    );
  }

  Future<void> _executeTemplate(
    BuildContext context,
    WidgetRef ref,
    QuickTemplateEntity template,
  ) async {
    if (template.sourcePocketId != null || template.sourceAccountId != null) {
      final accounts =
          ref.read(financeAccountsProvider).valueOrNull ?? const [];
      final pockets = ref.read(financePocketsProvider).valueOrNull ?? const [];
      final pocket = template.sourcePocketId == null
          ? null
          : pockets
              .where((p) => p.id == template.sourcePocketId)
              .firstOrNull;
      final account = template.sourceAccountId == null
          ? null
          : accounts
              .where((a) => a.id == template.sourceAccountId)
              .firstOrNull;
      final check = pocket != null
          ? checkOutgoingBalance(
              amountCents: template.amountCents,
              balanceCents: pocket.balanceCents,
              isCredit: false,
            )
          : (account != null
              ? checkOutgoingBalance(
                  amountCents: template.amountCents,
                  balanceCents: account.balanceCents,
                  creditLimitCents: account.creditLimitCents,
                  isCredit: account.isCredit,
                )
              : null);
      if (check != null && check.isInsufficient) {
        final proceed = await confirmOutgoingBalance(
          context,
          check: check,
          sourceName: pocket?.name ?? account?.name ?? 'tu cuenta',
          actionLabel: template.title,
          confirmLabel: 'Registrar igual',
        );
        if (!proceed) return;
      }
    }

    try {
      await ref.read(financesRepositoryProvider).executeQuickTemplate(template);
    } on ArchivedEndpointException catch (error) {
      if (!context.mounted) return;
      showIceToast(
        context,
        message: error.message,
        icon: LucideIcons.archive,
        accent: AppColors.iceDebtAmber,
      );
      return;
    } catch (_) {
      if (!context.mounted) return;
      showIceToast(
        context,
        message: 'No se pudo registrar "${template.title}".',
        icon: LucideIcons.triangleAlert,
        accent: AppColors.iceCoral,
      );
      return;
    }
    if (!context.mounted) return;
    showIceToast(
      context,
      message:
          '${template.title} · ${MoneyFormatter.format(template.amountCents, compactZeroDecimals: true)}',
      icon: LucideIcons.check,
      accent: FinancesVisuals.colorForTransactionType(template.type),
    );
  }

  Future<void> _executeRecurring(
    BuildContext context,
    WidgetRef ref,
    RecurringRuleEntity rule,
  ) async {
    try {
      await ref
          .read(financesRepositoryProvider)
          .executeRecurringRule(rule, occurredAt: DateTime.now());
    } on ArchivedEndpointException catch (error) {
      if (!context.mounted) return;
      showIceToast(
        context,
        message: error.message,
        icon: LucideIcons.archive,
        accent: AppColors.iceDebtAmber,
      );
      return;
    } catch (_) {
      if (!context.mounted) return;
      showIceToast(
        context,
        message: 'No se pudo registrar "${rule.title}".',
        icon: LucideIcons.triangleAlert,
        accent: AppColors.iceCoral,
      );
      return;
    }
    if (!context.mounted) return;
    showIceToast(
      context,
      message:
          '${rule.title} · ${MoneyFormatter.format(rule.amountCents, compactZeroDecimals: true)}',
      icon: LucideIcons.check,
      accent: switch (rule) {
        _ when rule.isIncome => AppColors.iceEmerald,
        _ when rule.isTransfer => AppColors.iceBlue,
        _ => AppColors.iceLavender,
      },
    );
  }

  Future<void> _skipRecurring(
    BuildContext context,
    WidgetRef ref,
    RecurringRuleEntity rule,
  ) async {
    try {
      await ref.read(financesRepositoryProvider).skipRecurringRule(rule);
    } catch (_) {
      if (!context.mounted) return;
      showIceToast(
        context,
        message: 'No se pudo omitir "${rule.title}".',
        icon: LucideIcons.triangleAlert,
        accent: AppColors.iceCoral,
      );
      return;
    }
    if (!context.mounted) return;
    showIceToast(
      context,
      message: 'Ciclo omitido: ${rule.title}',
      icon: LucideIcons.skipForward,
      accent: AppColors.iceDebtAmber,
    );
  }
}
