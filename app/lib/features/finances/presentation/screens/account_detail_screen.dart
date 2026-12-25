import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/ice_background.dart';
import '../../domain/entities/account_entity.dart';
import '../../domain/entities/pocket_entity.dart';
import '../../domain/entities/transaction_entity.dart';
import '../controllers/finances_providers.dart';
import '../utils/finances_visuals.dart';
import '../widgets/accounts/account_card.dart';
import '../widgets/accounts/account_detail_actions.dart';
import '../widgets/accounts/account_detail_hero.dart';
import '../widgets/accounts/account_form_sheet.dart';
import '../widgets/accounts/adjust_balance_sheet.dart';
import '../widgets/accounts/card_form_sheet.dart';
import '../widgets/accounts/credit_card_tile.dart';
import '../widgets/accounts/pocket_card.dart';
import '../widgets/accounts/pocket_form_sheet.dart';
import '../widgets/shared/transaction_form_sheet.dart';
import '../widgets/shared/transaction_tile.dart';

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
    final recentTx = allTx
        .where((t) =>
            relatedIds.contains(t.sourceAccountId) ||
            relatedIds.contains(t.destinationAccountId) ||
            pocketIds.contains(t.sourcePocketId) ||
            pocketIds.contains(t.destinationPocketId))
        .take(8)
        .toList();

    final canHavePockets =
        account.isCash || account.isDebit || debitCards.isNotEmpty;
    final accent = FinancesVisuals.parseColor(account.colorHex);

    return IceBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppHeader(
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
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 40),
          children: [
            AccountDetailHero(
              account: account,
              childCards: childCards,
              pockets: pockets,
            ),
            const SizedBox(height: 14),
            AccountDetailActions(
              items: _buildActions(
                context,
                account: account,
                accent: accent,
                canHavePockets: canHavePockets,
                allowedPocketOwnerIds: account.isInstitution
                    ? debitCards.map((c) => c.id).toList()
                    : [account.id],
                defaultPocketOwnerId:
                    debitCards.firstOrNull?.id ?? account.id,
              ),
            ),
            if (account.isInstitution) ...[
              const SizedBox(height: 22),
              _SectionTitle(
                title: 'Tarjetas',
                actionLabel: '+ Tarjeta',
                onAction: () => showCardFormSheet(
                  context,
                  parentAccountId: account.id,
                  defaultColorHex: account.colorHex,
                  initialType: debitCards.isEmpty
                      ? AccountType.debit
                      : AccountType.credit,
                ),
              ),
              const SizedBox(height: 8),
              if (childCards.isEmpty)
                Text(
                  'Aún no has agregado tarjetas a esta cuenta.',
                  style: AppTypography.bodyMedium,
                )
              else
                for (final card in childCards)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: card.isCredit
                        ? CreditCardTile(
                            card: card,
                            onTap: () => _openDetail(context, card.id),
                            onPay: () => showTransactionFormSheet(
                              context,
                              initialType: TransactionType.creditPayment,
                              preselectedDestinationAccountId: card.id,
                            ),
                          )
                        : AccountCard(
                            account: card,
                            linkedPockets: pockets
                                .where((p) => p.accountId == card.id)
                                .toList(),
                            onTap: () => _openDetail(context, card.id),
                          ),
                  ),
            ],
            if (canHavePockets) ...[
              const SizedBox(height: 22),
              _SectionTitle(
                title: 'Apartados',
                actionLabel: '+ Apartado',
                onAction: () => showPocketFormSheet(
                  context,
                  preselectedAccountId:
                      debitCards.firstOrNull?.id ?? account.id,
                  allowedAccountIds: account.isInstitution
                      ? debitCards.map((c) => c.id).toList()
                      : [account.id],
                ),
              ),
              const SizedBox(height: 8),
              if (pockets.isEmpty)
                Text(
                  account.isCash
                      ? 'Crea apartados como Alcancía o Guardado.'
                      : 'Crea apartados como Crédito, Ahorro o Navidad.',
                  style: AppTypography.bodyMedium,
                )
              else
                for (final PocketEntity pocket in pockets)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: PocketCard(
                      pocket: pocket,
                      parentAccountName: accounts
                              .where((a) => a.id == pocket.accountId)
                              .firstOrNull
                              ?.name ??
                          account.name,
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
            const SizedBox(height: 22),
            Text(
              'Últimos movimientos',
              style: AppTypography.titleMedium.copyWith(
                color: AppColors.iceTextPrimary,
              ),
            ),
            const SizedBox(height: 8),
            if (recentTx.isEmpty)
              Text(
                'Sin movimientos registrados todavía.',
                style: AppTypography.bodyMedium,
              )
            else
              for (final tx in recentTx)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TransactionTile(
                    transaction: tx,
                    accounts: accounts,
                    pockets: allPockets,
                    categories: categories,
                    onTap: () =>
                        showTransactionFormSheet(context, existing: tx),
                  ),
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

  void _openDetail(BuildContext context, String id) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AccountDetailScreen(accountId: id),
      ),
    );
  }

  void _openEdit(
    BuildContext context,
    List<AccountEntity> accounts,
    AccountEntity account,
  ) {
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
      );
      return;
    }
    showAccountFormSheet(context, existing: account);
  }

  List<DetailActionItem> _buildActions(
    BuildContext context, {
    required AccountEntity account,
    required Color accent,
    required bool canHavePockets,
    required List<String> allowedPocketOwnerIds,
    required String defaultPocketOwnerId,
  }) {
    if (account.isInstitution) {
      return [
        DetailActionItem(
          icon: LucideIcons.creditCard,
          label: 'Agregar tarjeta',
          accent: accent,
          onTap: () => showCardFormSheet(
            context,
            parentAccountId: account.id,
            defaultColorHex: account.colorHex,
          ),
        ),
        if (canHavePockets)
          DetailActionItem(
            icon: LucideIcons.piggyBank,
            label: 'Nuevo apartado',
            accent: AppColors.success,
            onTap: () => showPocketFormSheet(
              context,
              preselectedAccountId: defaultPocketOwnerId,
              allowedAccountIds: allowedPocketOwnerIds,
            ),
          ),
      ];
    }
    if (account.isCredit) {
      return [
        DetailActionItem(
          icon: LucideIcons.arrowDownLeft,
          label: 'Pagar',
          accent: accent,
          onTap: () => showTransactionFormSheet(
            context,
            initialType: TransactionType.creditPayment,
            preselectedDestinationAccountId: account.id,
          ),
        ),
        DetailActionItem(
          icon: LucideIcons.slidersHorizontal,
          label: 'Ajustar deuda',
          accent: AppColors.warning,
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
      DetailActionItem(
        icon: LucideIcons.slidersHorizontal,
        label: 'Ajustar saldo',
        accent: accent,
        onTap: () => showAdjustBalanceSheet(
          context,
          title: account.name,
          currentBalanceCents: account.balanceCents,
          isCredit: false,
          accountId: account.id,
        ),
      ),
      if (canHavePockets)
        DetailActionItem(
          icon: LucideIcons.piggyBank,
          label: 'Nuevo apartado',
          accent: AppColors.success,
          onTap: () => showPocketFormSheet(
            context,
            preselectedAccountId: account.id,
            allowedAccountIds: allowedPocketOwnerIds,
          ),
        ),
    ];
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  const _SectionTitle({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: AppTypography.titleMedium.copyWith(
              color: AppColors.iceTextPrimary,
            ),
          ),
        ),
        TextButton(
          onPressed: onAction,
          child: Text(
            actionLabel,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.iceBlue,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}
