import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/utils/money_formatter.dart';
import 'package:vie/core/widgets/app_header.dart';
import 'package:vie/core/widgets/empty_state.dart';
import 'package:vie/core/widgets/ice_loading_view.dart';
import 'package:vie/core/widgets/ice_toast.dart';
import 'package:vie/core/widgets/safe_action.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/balance_check.dart';
import 'package:vie/features/finances/domain/entities/home_alert.dart';
import 'package:vie/features/finances/domain/entities/quick_template_entity.dart';
import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/domain/repositories/finances_repository.dart';
import 'package:vie/features/finances/presentation/controllers/finances_providers.dart';
import 'package:vie/features/finances/presentation/providers/finances_repository_provider.dart';
import 'package:vie/features/finances/presentation/screens/finances_settings_screen.dart';
import 'package:vie/features/finances/presentation/screens/recurring_rules_screen.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/account_form_sheet.dart';
import 'package:vie/features/finances/presentation/widgets/home/balance_hero_card.dart';
import 'package:vie/features/finances/presentation/widgets/home/credit_coverage_card.dart';
import 'package:vie/features/finances/presentation/widgets/home/home_alerts_strip.dart';
import 'package:vie/features/finances/presentation/widgets/home/quick_actions_row.dart';
import 'package:vie/features/finances/presentation/widgets/shared/balance_warning_dialog.dart';
import 'package:vie/features/finances/presentation/widgets/shared/grouped_transactions_list.dart';
import 'package:vie/features/finances/presentation/widgets/shared/transaction_form_sheet.dart';
import 'package:vie/features/finances/presentation/widgets/templates/quick_template_form_sheet.dart';

class FinancesHomeScreen extends ConsumerStatefulWidget {
  final VoidCallback onOpenAccounts;

  const FinancesHomeScreen({super.key, required this.onOpenAccounts});

  @override
  ConsumerState<FinancesHomeScreen> createState() => _FinancesHomeScreenState();
}

class _FinancesHomeScreenState extends ConsumerState<FinancesHomeScreen> {
  String? _lockedTemplateId;

  @override
  Widget build(BuildContext context) {
    final accountsAsync = ref.watch(financeAccountsProvider);
    final initAsync = ref.watch(financesInitProvider);
    final accounts = accountsAsync.valueOrNull ?? const [];
    final pockets = ref.watch(financePocketsProvider).valueOrNull ?? const [];
    final categories =
        ref.watch(financeCategoriesProvider).valueOrNull ?? const [];
    final transactions =
        ref.watch(financeTransactionsProvider).valueOrNull ?? const [];
    final templates =
        ref.watch(financeQuickTemplatesProvider).valueOrNull ?? const [];
    final recurringRules =
        ref.watch(financeRecurringRulesProvider).valueOrNull ?? const [];
    final masked = ref.watch(privacyModeProvider);
    final summary = ref.watch(financesSummaryProvider);
    final isBooting = initAsync.isLoading || !accountsAsync.hasValue;

    final alerts = HomeAlert.build(
      accounts: accounts,
      pockets: pockets,
      recurringRules: recurringRules,
    );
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
      body: isBooting
          ? const IceLoadingView()
          : onlyEmptyDefaultCash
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
                BalanceHeroCard(
                  summary: summary,
                  masked: masked,
                  onTogglePrivacy: () => ref
                      .read(privacyModeProvider.notifier)
                      .state = !masked,
                ),
                if (alerts.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  HomeAlertsStrip(
                    alerts: alerts,
                    onConfirmRule: (r) => _executeRecurring(context, r),
                    onSkipRule: (r) => _skipRecurring(context, r),
                    onPayCreditCard: (acc) => showTransactionFormSheet(
                      context,
                      initialType: TransactionType.creditPayment,
                      preselectedDestinationAccountId: acc.id,
                    ),
                    onOpenRule: (r) => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => RecurringRulesScreen(
                          mode: r.isTransfer
                              ? RecurringRuleMode.transfer
                              : RecurringRuleMode.expense,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                CreditCoverageCard(summary: summary),
                if (summary.totalCreditLimitCents > 0 ||
                    summary.totalCreditDebtCents > 0)
                  const SizedBox(height: 18),
                QuickActionsRow(
                  templates: templates,
                  onExecute: (t) => _executeTemplate(context, t),
                  onAddTemplate: () => showQuickTemplateFormSheet(context),
                  onLongPressTemplate: (t) =>
                      showQuickTemplateFormSheet(context, existing: t),
                ),
                const SizedBox(height: 18),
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
                      onPressed: widget.onOpenAccounts,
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
    QuickTemplateEntity template,
  ) async {
    if (_lockedTemplateId == template.id) return;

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

    final repo = ref.read(financesRepositoryProvider);
    _lockedTemplateId = template.id;
    final String createdTxId;
    try {
      createdTxId = await repo.executeQuickTemplate(template);
    } on ArchivedEndpointException catch (error) {
      if (_lockedTemplateId == template.id) _lockedTemplateId = null;
      if (!context.mounted) return;
      showIceToast(
        context,
        message: error.message,
        icon: LucideIcons.archive,
        accent: AppColors.iceDebtAmber,
      );
      return;
    } catch (_) {
      if (_lockedTemplateId == template.id) _lockedTemplateId = null;
      if (!context.mounted) return;
      showIceToast(
        context,
        message: 'No se pudo registrar "${template.title}".',
        icon: LucideIcons.triangleAlert,
        accent: AppColors.iceCoral,
      );
      return;
    }
    if (!context.mounted) {
      if (_lockedTemplateId == template.id) _lockedTemplateId = null;
      return;
    }
    showIceToast(
      context,
      message:
          '${template.title} · ${MoneyFormatter.format(template.amountCents, compactZeroDecimals: true)}',
      icon: LucideIcons.check,
      accent: FinancesVisuals.colorForTransactionType(template.type),
      duration: const Duration(milliseconds: 4000),
      actionLabel: 'Deshacer',
      onAction: () => runDetachedAction(
        () async {
          try {
            await repo.deleteTransaction(createdTxId);
          } catch (_) {
            if (context.mounted) {
              _showErrorToast(context, 'No se pudo deshacer el movimiento.');
            }
            rethrow;
          }
        },
        debugLabel: 'undo quick template',
      ),
      onDismissed: () {
        if (_lockedTemplateId == template.id) {
          _lockedTemplateId = null;
        }
      },
    );
  }

  Future<void> _executeRecurring(
    BuildContext context,
    RecurringRuleEntity rule,
  ) async {
    try {
      await ref
          .read(financesRepositoryProvider)
          .executeRecurringRule(rule, occurredAt: DateTime.now());
    } on ArchivedEndpointException catch (error) {
      if (!context.mounted) return;
      _showArchivedToast(context, error.message);
      return;
    } catch (_) {
      if (!context.mounted) return;
      _showErrorToast(context, 'No se pudo registrar "${rule.title}".');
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
    RecurringRuleEntity rule,
  ) async {
    try {
      await ref.read(financesRepositoryProvider).skipRecurringRule(rule);
    } on ArchivedEndpointException catch (error) {
      if (!context.mounted) return;
      _showArchivedToast(context, error.message);
      return;
    } catch (_) {
      if (!context.mounted) return;
      _showErrorToast(context, 'No se pudo omitir "${rule.title}".');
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

  void _showArchivedToast(BuildContext context, String message) {
    showIceToast(
      context,
      message: message,
      icon: LucideIcons.archive,
      accent: AppColors.iceDebtAmber,
    );
  }

  void _showErrorToast(BuildContext context, String message) {
    showIceToast(
      context,
      message: message,
      icon: LucideIcons.triangleAlert,
      accent: AppColors.iceCoral,
    );
  }
}
