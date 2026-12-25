import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../domain/entities/account_entity.dart';
import '../../domain/entities/transaction_entity.dart';
import '../controllers/finances_providers.dart';
import '../widgets/accounts/account_card.dart';
import '../widgets/accounts/account_form_sheet.dart';
import '../widgets/accounts/adjust_balance_sheet.dart';
import '../widgets/accounts/credit_card_tile.dart';
import '../widgets/accounts/pocket_card.dart';
import '../widgets/accounts/pocket_form_sheet.dart';
import '../widgets/shared/transaction_form_sheet.dart';

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(financeAccountsProvider).valueOrNull ?? const [];
    final pockets = ref.watch(financePocketsProvider).valueOrNull ?? const [];

    final liquidAccounts = accounts.where((a) => !a.isCredit).toList();
    final creditCards = accounts.where((a) => a.isCredit).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: const AppHeader(title: 'Cuentas'),
      body: accounts.isEmpty
          ? EmptyState(
              icon: LucideIcons.creditCard,
              title: 'Nada por aquí aún',
              description:
                  'Crea tus cuentas para ver tu disponible y crédito.',
              actionLabel: 'Nueva cuenta',
              actionIcon: LucideIcons.plus,
              onAction: () => showAccountFormSheet(context),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                _SectionHeader(
                  title: 'Cuentas disponibles',
                  actionLabel: '+ Cuenta',
                  onAction: () => showAccountFormSheet(context),
                ),
                const SizedBox(height: 8),
                for (final acc in liquidAccounts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AccountCard(
                      account: acc,
                      pocketsTotalCents: pockets
                          .where((p) => p.accountId == acc.id)
                          .fold(0, (sum, p) => sum + p.balanceCents),
                      onEdit: () =>
                          showAccountFormSheet(context, existing: acc),
                      onAdjust: () => showAdjustBalanceSheet(
                        context,
                        title: acc.name,
                        currentBalanceCents: acc.balanceCents,
                        isCredit: false,
                        accountId: acc.id,
                      ),
                      onAddCreditCard: acc.type == AccountType.debit
                          ? () => showAccountFormSheet(
                                context,
                                initialType: AccountType.credit,
                                parentAccountId: acc.id,
                              )
                          : null,
                    ),
                  ),
                const SizedBox(height: 16),
                _SectionHeader(
                  title: 'Tarjetas de crédito',
                  actionLabel: '+ Tarjeta',
                  onAction: () => showAccountFormSheet(
                    context,
                    initialType: AccountType.credit,
                  ),
                ),
                const SizedBox(height: 8),
                if (creditCards.isEmpty)
                  Text(
                    'Agrega Nu C o Mercado Pago C para llevar control de límite y deuda.',
                    style: AppTypography.bodyMedium,
                  )
                else
                  for (final card in creditCards)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: CreditCardTile(
                        card: card,
                        onEdit: () =>
                            showAccountFormSheet(context, existing: card),
                        onAdjust: () => showAdjustBalanceSheet(
                          context,
                          title: card.name,
                          currentBalanceCents: card.balanceCents,
                          isCredit: true,
                          accountId: card.id,
                        ),
                        onPay: () => showTransactionFormSheet(
                          context,
                          initialType: TransactionType.creditPayment,
                          preselectedDestinationAccountId: card.id,
                        ),
                      ),
                    ),
                const SizedBox(height: 16),
                _SectionHeader(
                  title: 'Apartados',
                  actionLabel: '+ Apartado',
                  onAction: () => showPocketFormSheet(context),
                ),
                const SizedBox(height: 8),
                if (pockets.isEmpty)
                  Text(
                    'Crea apartados como Crédito, Ahorro o Navidad ligados a una cuenta.',
                    style: AppTypography.bodyMedium,
                  )
                else
                  for (final pocket in pockets)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: PocketCard(
                        pocket: pocket,
                        parentAccountName: accounts
                                .where((a) => a.id == pocket.accountId)
                                .firstOrNull
                                ?.name ??
                            'Cuenta',
                        onEdit: () =>
                            showPocketFormSheet(context, existing: pocket),
                        onAdjust: () => showAdjustBalanceSheet(
                          context,
                          title: pocket.name,
                          currentBalanceCents: pocket.balanceCents,
                          isCredit: false,
                          pocketId: pocket.id,
                        ),
                      ),
                    ),
              ],
            ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: AppTypography.titleMedium)),
        TextButton(onPressed: onAction, child: Text(actionLabel)),
      ],
    );
  }
}
