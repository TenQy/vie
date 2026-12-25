import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/money_formatter.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../domain/entities/quick_template_entity.dart';
import '../controllers/finances_providers.dart';
import '../providers/finances_repository_provider.dart';
import '../widgets/accounts/account_form_sheet.dart';
import '../widgets/accounts/adjust_balance_sheet.dart';
import '../widgets/home/balance_hero_card.dart';
import '../widgets/home/credit_coverage_card.dart';
import '../widgets/home/pockets_strip.dart';
import '../widgets/home/quick_actions_row.dart';
import '../widgets/shared/transaction_form_sheet.dart';
import '../widgets/shared/transaction_tile.dart';
import '../widgets/templates/quick_template_form_sheet.dart';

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
    final summary = ref.watch(financesSummaryProvider);

    final recent = transactions.take(8).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppHeader(
        title: 'Vie · Finanzas',
        subtitle: 'Control local de tus cuentas y gastos',
        actions: [
          IconButton(
            tooltip: 'Agregar cuenta',
            onPressed: () => showAccountFormSheet(context),
            icon: const Icon(LucideIcons.plusCircle, color: AppColors.primary),
          ),
        ],
      ),
      body: accounts.isEmpty
          ? EmptyState(
              icon: LucideIcons.wallet,
              title: 'Configura tus cuentas',
              description:
                  'Agrega tu Efectivo, Urbani, Débito y Tarjetas de Crédito con sus saldos actuales.',
              action: ElevatedButton.icon(
                onPressed: () => showAccountFormSheet(context),
                icon: const Icon(LucideIcons.plus, size: 18),
                label: const Text('Agregar primera cuenta'),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                BalanceHeroCard(summary: summary),
                const SizedBox(height: 14),
                CreditCoverageCard(summary: summary),
                if (summary.totalCreditLimitCents > 0 ||
                    summary.totalCreditDebtCents > 0)
                  const SizedBox(height: 18),
                QuickActionsRow(
                  templates: templates,
                  onExecute: (t) => _executeTemplate(context, ref, t),
                  onAddTemplate: () => showQuickTemplateFormSheet(context),
                  onLongPressTemplate: (t) => _templateOptions(context, ref, t),
                ),
                const SizedBox(height: 18),
                PocketsStrip(
                  pockets: pockets,
                  accounts: accounts,
                  onTapPocket: (p) => showAdjustBalanceSheet(
                    context,
                    title: p.name,
                    currentBalanceCents: p.balanceCents,
                    isCredit: false,
                    pocketId: p.id,
                  ),
                ),
                if (pockets.isNotEmpty) const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Recientes',
                        style: AppTypography.titleMedium,
                      ),
                    ),
                    TextButton(
                      onPressed: onOpenAccounts,
                      child: const Text('Ver cuentas'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (recent.isEmpty)
                  Text(
                    'Aún no has registrado movimientos. Usa "+ Anotar" o un acceso rápido.',
                    style: AppTypography.bodyMedium,
                  )
                else
                  for (final tx in recent)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: TransactionTile(
                        transaction: tx,
                        accounts: accounts,
                        pockets: pockets,
                        categories: categories,
                        onTap: () =>
                            showTransactionFormSheet(context, existing: tx),
                      ),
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
    await ref.read(financesRepositoryProvider).executeQuickTemplate(template);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Registrado: ${template.title} (${MoneyFormatter.format(template.amountCents, compactZeroDecimals: true)})',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _templateOptions(
    BuildContext context,
    WidgetRef ref,
    QuickTemplateEntity template,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.pencil),
              title: Text('Editar "${template.title}"'),
              onTap: () {
                Navigator.of(ctx).pop();
                showQuickTemplateFormSheet(context, existing: template);
              },
            ),
            ListTile(
              leading: const Icon(LucideIcons.trash2, color: AppColors.error),
              title: const Text(
                'Eliminar acceso rápido',
                style: TextStyle(color: AppColors.error),
              ),
              onTap: () async {
                Navigator.of(ctx).pop();
                await ref
                    .read(financesRepositoryProvider)
                    .deleteQuickTemplate(template.id);
              },
            ),
          ],
        ),
      ),
    );
  }
}
