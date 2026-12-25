import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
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
import '../widgets/accounts/pocket_form_sheet.dart';
import '../widgets/shared/transaction_form_sheet.dart';

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(financeAccountsProvider).valueOrNull ?? const [];
    final pockets = ref.watch(financePocketsProvider).valueOrNull ?? const [];

    final cashAndBanks = accounts
        .where((a) => a.type == AccountType.cash || a.type == AccountType.debit)
        .toList();
    final prepaid =
        accounts.where((a) => a.type == AccountType.prepaid).toList();
    final orphanCards = accounts
        .where((a) =>
            a.isCredit &&
            (a.parentAccountId == null ||
                !cashAndBanks.any((b) => b.id == a.parentAccountId)))
        .toList();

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
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 112),
              children: [
                for (final acc in cashAndBanks)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AccountCard(
                      account: acc,
                      linkedCards: accounts
                          .where(
                              (c) => c.isCredit && c.parentAccountId == acc.id)
                          .toList(),
                      linkedPockets:
                          pockets.where((p) => p.accountId == acc.id).toList(),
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
                      onAddPocket: () => showPocketFormSheet(
                        context,
                        preselectedAccountId: acc.id,
                      ),
                      onPayCard: (card) => showTransactionFormSheet(
                        context,
                        initialType: TransactionType.creditPayment,
                        preselectedDestinationAccountId: card.id,
                      ),
                      onEditCard: (card) =>
                          showAccountFormSheet(context, existing: card),
                      onEditPocket: (pocket) =>
                          showPocketFormSheet(context, existing: pocket),
                    ),
                  ),
                if (prepaid.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  const _GroupLabel('Prepago'),
                  const SizedBox(height: 8),
                  for (final acc in prepaid)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AccountCard(
                        account: acc,
                        linkedPockets: pockets
                            .where((p) => p.accountId == acc.id)
                            .toList(),
                        onEdit: () =>
                            showAccountFormSheet(context, existing: acc),
                        onAdjust: () => showAdjustBalanceSheet(
                          context,
                          title: acc.name,
                          currentBalanceCents: acc.balanceCents,
                          isCredit: false,
                          accountId: acc.id,
                        ),
                      ),
                    ),
                ],
                if (orphanCards.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  const _GroupLabel('Tarjetas'),
                  const SizedBox(height: 8),
                  for (final card in orphanCards)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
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
                ],
                const SizedBox(height: 8),
                Center(
                  child: IceGhostButton(
                    label: 'Agregar cuenta',
                    icon: LucideIcons.plus,
                    onTap: () => showAccountFormSheet(context),
                  ),
                ),
              ],
            ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  final String text;
  const _GroupLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: AppTypography.labelSmall.copyWith(
          color: AppColors.iceTextMuted,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}
