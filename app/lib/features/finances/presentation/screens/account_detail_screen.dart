import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/app_header.dart';
import 'package:vie/core/widgets/ice_background.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/presentation/controllers/finances_providers.dart';
import 'package:vie/features/finances/presentation/utils/finances_visuals.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/account_detail_actions.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/account_detail_hero.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/account_detail_sections.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/account_detail_tabs.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/account_form_sheet.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/adjust_balance_sheet.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/card_form_sheet.dart';
import 'package:vie/features/finances/presentation/widgets/shared/transaction_form_sheet.dart';

class AccountDetailScreen extends ConsumerWidget {
  final String accountId;

  const AccountDetailScreen({super.key, required this.accountId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(financeAccountsProvider).valueOrNull ?? const [];
    final allPockets = ref.watch(financePocketsProvider).valueOrNull ?? const [];
    final allTx = ref.watch(financeTransactionsProvider).valueOrNull ?? const [];
    final categories =
        ref.watch(financeCategoriesProvider).valueOrNull ?? const [];

    final account = accounts.where((a) => a.id == accountId).firstOrNull;
    if (account == null) {
      return IceBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppHeader(title: 'Cuenta', leading: _backButton(context)),
          body: const Center(child: Text('Cuenta no encontrada o archivada.')),
        ),
      );
    }

    final childCards = account.isInstitution
        ? accounts.where((a) => a.parentAccountId == account.id).toList()
        : const <AccountEntity>[];
    final debitCards = childCards.where((c) => c.isDebit).toList();
    final pocketOwnerIds = account.isInstitution
        ? debitCards.map((c) => c.id).toSet()
        : (account.isCash || account.isDebit ? {account.id} : <String>{});
    final pockets =
        allPockets.where((p) => pocketOwnerIds.contains(p.accountId)).toList();

    final relatedIds = {account.id, ...childCards.map((c) => c.id)};
    final pocketIds = pockets.map((p) => p.id).toSet();
    final cardTx = allTx
        .where((t) =>
            relatedIds.contains(t.sourceAccountId) ||
            relatedIds.contains(t.destinationAccountId))
        .take(10)
        .toList();
    final pocketTx = allTx
        .where((t) =>
            pocketIds.contains(t.sourcePocketId) ||
            pocketIds.contains(t.destinationPocketId))
        .take(10)
        .toList();
    final combinedTx = allTx
        .where((t) =>
            relatedIds.contains(t.sourceAccountId) ||
            relatedIds.contains(t.destinationAccountId) ||
            pocketIds.contains(t.sourcePocketId) ||
            pocketIds.contains(t.destinationPocketId))
        .take(10)
        .toList();

    final canHavePockets =
        account.isCash || account.isDebit || debitCards.isNotEmpty;
    final allowedPocketOwnerIds = account.isInstitution
        ? debitCards.map((c) => c.id).toList()
        : [account.id];
    final defaultPocketOwnerId = debitCards.firstOrNull?.id ?? account.id;
    final accent = FinancesVisuals.parseColor(account.colorHex);

    final hero = AccountDetailHero(
      account: account,
      childCards: childCards,
      pockets: pockets,
    );
    final actionItems = _buildActions(context, account: account, accent: accent);
    final actions =
        actionItems.isEmpty ? null : AccountDetailActions(items: actionItems);

    final useTabbedLayout = account.isInstitution && canHavePockets;
    final topPadding = MediaQuery.paddingOf(context).top + 58;

    return IceBackground(
      child: IceScrollHeaderScaffold(
        title: account.name,
        leading: _backButton(context),
        actions: [
          IconButton(
            tooltip: 'Editar',
            onPressed: () => _openEdit(context, accounts, account),
            icon: const Icon(
              LucideIcons.pencil,
              size: 19,
              color: AppColors.iceTextSoft,
            ),
          ),
        ],
        body: useTabbedLayout
            ? InstitutionTabbedBody(
                topPadding: topPadding,
                account: account,
                accent: accent,
                hero: hero,
                actions: actions,
                accounts: accounts,
                allPockets: allPockets,
                categories: categories,
                childCards: childCards,
                debitCards: debitCards,
                pockets: pockets,
                cardTx: cardTx,
                pocketTx: pocketTx,
                allowedPocketOwnerIds: allowedPocketOwnerIds,
                defaultPocketOwnerId: defaultPocketOwnerId,
              )
            : ListView(
                padding: EdgeInsets.fromLTRB(16, topPadding + 6, 16, 40),
                children: [
                  hero,
                  if (actions != null) ...[
                    const SizedBox(height: 14),
                    actions,
                  ],
                  if (account.isInstitution) ...[
                    const SizedBox(height: 22),
                    AccountCardsSection(
                      account: account,
                      debitCards: debitCards,
                      childCards: childCards,
                      pockets: pockets,
                    ),
                  ],
                  if (canHavePockets) ...[
                    const SizedBox(height: 22),
                    AccountPocketsSection(
                      account: account,
                      accounts: accounts,
                      pockets: pockets,
                      defaultPocketOwnerId: defaultPocketOwnerId,
                      allowedPocketOwnerIds: allowedPocketOwnerIds,
                    ),
                  ],
                  const SizedBox(height: 22),
                  AccountMovementsSection(
                    transactions: combinedTx,
                    accounts: accounts,
                    pockets: allPockets,
                    categories: categories,
                  ),
                ],
              ),
      ),
    );
  }

  Widget _backButton(BuildContext context) {
    return IconButton(
      tooltip: 'Volver',
      onPressed: () => Navigator.of(context).pop(),
      icon: const Icon(
        LucideIcons.chevronLeft,
        color: AppColors.iceTextSoft,
      ),
    );
  }

  void _openEdit(
    BuildContext context,
    List<AccountEntity> accounts,
    AccountEntity account,
  ) {
    void popIfMounted() {
      if (context.mounted) Navigator.of(context).pop();
    }

    if (account.parentAccountId != null &&
        (account.isDebit || account.isCredit)) {
      final parent = accounts
          .where((a) => a.id == account.parentAccountId)
          .firstOrNull;
      showCardFormSheet(
        context,
        parentAccountId: account.parentAccountId!,
        defaultColorHex: parent?.colorHex ?? account.colorHex,
        existing: account,
        onArchived: popIfMounted,
      );
      return;
    }
    showAccountFormSheet(
      context,
      existing: account,
      onArchived: popIfMounted,
    );
  }

  List<DetailActionItem> _buildActions(
    BuildContext context, {
    required AccountEntity account,
    required Color accent,
  }) {
    if (account.isInstitution) return const [];
    if (account.isCredit) {
      return [
        DetailActionItem(
          icon: LucideIcons.shoppingBag,
          label: 'Compra',
          accent: accent,
          onTap: () => showTransactionFormSheet(
            context,
            initialType: TransactionType.expense,
            preselectedSourceAccountId: account.id,
          ),
        ),
        DetailActionItem(
          icon: LucideIcons.arrowDownLeft,
          label: 'Pagar',
          accent: AppColors.iceMint,
          onTap: () => showTransactionFormSheet(
            context,
            initialType: TransactionType.creditPayment,
            preselectedDestinationAccountId: account.id,
          ),
        ),
        DetailActionItem(
          icon: LucideIcons.slidersHorizontal,
          label: 'Ajustar',
          accent: AppColors.iceDebtAmber,
          onTap: () => showAdjustBalanceSheet(
            context,
            title: account.name,
            currentBalanceCents: account.balanceCents,
            isCredit: true,
            accountId: account.id,
          ),
        ),
      ];
    }
    return [
      if (account.isDebit || account.isCash)
        DetailActionItem(
          icon: LucideIcons.arrowLeftRight,
          label: 'Transferir',
          accent: accent,
          onTap: () => showTransactionFormSheet(
            context,
            initialType: TransactionType.transfer,
            preselectedSourceAccountId: account.id,
          ),
        ),
      DetailActionItem(
        icon: LucideIcons.slidersHorizontal,
        label: 'Ajustar saldo',
        accent: account.isPrepaid ? accent : AppColors.iceBlue,
        onTap: () => showAdjustBalanceSheet(
          context,
          title: account.name,
          currentBalanceCents: account.balanceCents,
          isCredit: false,
          accountId: account.id,
        ),
      ),
    ];
  }
}
