import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/ice_background.dart';
import '../../../../core/widgets/ice_ghost_button.dart';
import '../../domain/entities/account_entity.dart';
import '../../domain/entities/category_entity.dart';
import '../../domain/entities/pocket_entity.dart';
import '../../domain/entities/transaction_entity.dart';
import '../controllers/finances_providers.dart';
import '../utils/finances_visuals.dart';
import '../widgets/accounts/account_card.dart';
import '../widgets/accounts/account_detail_actions.dart';
import '../widgets/accounts/account_detail_hero.dart';
import '../widgets/accounts/account_detail_tabs.dart';
import '../widgets/accounts/account_form_sheet.dart';
import '../widgets/accounts/adjust_balance_sheet.dart';
import '../widgets/accounts/card_form_sheet.dart';
import '../widgets/accounts/credit_card_tile.dart';
import '../widgets/accounts/pocket_card.dart';
import '../widgets/accounts/pocket_form_sheet.dart';
import '../widgets/shared/transaction_form_sheet.dart';
import 'pocket_detail_screen.dart';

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
    final actions = actionItems.isEmpty
        ? null
        : AccountDetailActions(items: actionItems);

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
            ? _InstitutionTabbedBody(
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
                    _CardsListSection(
                      account: account,
                      debitCards: debitCards,
                      childCards: childCards,
                      pockets: pockets,
                    ),
                  ],
                  if (canHavePockets) ...[
                    const SizedBox(height: 22),
                    _PocketsListSection(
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
          accent: AppColors.success,
          onTap: () => showTransactionFormSheet(
            context,
            initialType: TransactionType.creditPayment,
            preselectedDestinationAccountId: account.id,
          ),
        ),
        DetailActionItem(
          icon: LucideIcons.slidersHorizontal,
          label: 'Ajustar',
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

class _InstitutionTabbedBody extends StatefulWidget {
  final double topPadding;
  final AccountEntity account;
  final Color accent;
  final Widget hero;
  final Widget? actions;
  final List<AccountEntity> accounts;
  final List<PocketEntity> allPockets;
  final List<CategoryEntity> categories;
  final List<AccountEntity> childCards;
  final List<AccountEntity> debitCards;
  final List<PocketEntity> pockets;
  final List<TransactionEntity> cardTx;
  final List<TransactionEntity> pocketTx;
  final List<String> allowedPocketOwnerIds;
  final String defaultPocketOwnerId;

  const _InstitutionTabbedBody({
    required this.topPadding,
    required this.account,
    required this.accent,
    required this.hero,
    required this.actions,
    required this.accounts,
    required this.allPockets,
    required this.categories,
    required this.childCards,
    required this.debitCards,
    required this.pockets,
    required this.cardTx,
    required this.pocketTx,
    required this.allowedPocketOwnerIds,
    required this.defaultPocketOwnerId,
  });

  @override
  State<_InstitutionTabbedBody> createState() => _InstitutionTabbedBodyState();
}

class _InstitutionTabbedBodyState extends State<_InstitutionTabbedBody>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NestedScrollView(
      headerSliverBuilder: (_, _) => [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, widget.topPadding + 6, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                widget.hero,
                if (widget.actions != null) ...[
                  const SizedBox(height: 14),
                  widget.actions!,
                ],
                const SizedBox(height: 18),
                AccountDetailSectionBar(
                  controller: _tabController,
                  cardsCount: widget.childCards.length,
                  pocketsCount: widget.pockets.length,
                  accent: widget.accent,
                ),
              ],
            ),
          ),
        ),
      ],
      body: TabBarView(
        controller: _tabController,
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
            children: [
              _CardsListSection(
                account: widget.account,
                debitCards: widget.debitCards,
                childCards: widget.childCards,
                pockets: widget.pockets,
                showHeader: false,
              ),
              const SizedBox(height: 18),
              AccountMovementsSection(
                transactions: widget.cardTx,
                accounts: widget.accounts,
                pockets: widget.allPockets,
                categories: widget.categories,
                emptyMessage: 'Sin movimientos en tarjetas todavía.',
              ),
            ],
          ),
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
            children: [
              _PocketsListSection(
                account: widget.account,
                accounts: widget.accounts,
                pockets: widget.pockets,
                defaultPocketOwnerId: widget.defaultPocketOwnerId,
                allowedPocketOwnerIds: widget.allowedPocketOwnerIds,
                showHeader: false,
              ),
              const SizedBox(height: 18),
              AccountMovementsSection(
                transactions: widget.pocketTx,
                accounts: widget.accounts,
                pockets: widget.allPockets,
                categories: widget.categories,
                emptyMessage: 'Sin movimientos en apartados todavía.',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CardsListSection extends StatelessWidget {
  final AccountEntity account;
  final List<AccountEntity> debitCards;
  final List<AccountEntity> childCards;
  final List<PocketEntity> pockets;
  final bool showHeader;

  const _CardsListSection({
    required this.account,
    required this.debitCards,
    required this.childCards,
    required this.pockets,
    this.showHeader = true,
  });

  @override
  Widget build(BuildContext context) {
    void openAddCard() => showCardFormSheet(
          context,
          parentAccountId: account.id,
          defaultColorHex: account.colorHex,
          initialType:
              debitCards.isEmpty ? AccountType.debit : AccountType.credit,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeader) ...[
          Text(
            'Tarjetas',
            style: AppTypography.titleMedium.copyWith(
              color: AppColors.iceTextPrimary,
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (childCards.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Aún no has agregado tarjetas a esta cuenta.',
              style: AppTypography.bodyMedium,
              textAlign: TextAlign.center,
            ),
          )
        else
          for (final card in childCards)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: card.isCredit
                  ? CreditCardTile(
                      card: card,
                      onTap: () => _openAccount(context, card.id),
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
                      onTap: () => _openAccount(context, card.id),
                    ),
            ),
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Center(
            child: IceGhostButton(
              icon: LucideIcons.plus,
              label: 'Agregar tarjeta',
              onTap: openAddCard,
            ),
          ),
        ),
      ],
    );
  }

  void _openAccount(BuildContext context, String id) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AccountDetailScreen(accountId: id),
      ),
    );
  }
}

class _PocketsListSection extends StatelessWidget {
  final AccountEntity account;
  final List<AccountEntity> accounts;
  final List<PocketEntity> pockets;
  final String defaultPocketOwnerId;
  final List<String> allowedPocketOwnerIds;
  final bool showHeader;

  const _PocketsListSection({
    required this.account,
    required this.accounts,
    required this.pockets,
    required this.defaultPocketOwnerId,
    required this.allowedPocketOwnerIds,
    this.showHeader = true,
  });

  @override
  Widget build(BuildContext context) {
    void openAddPocket() => showPocketFormSheet(
          context,
          preselectedAccountId: defaultPocketOwnerId,
          allowedAccountIds: allowedPocketOwnerIds,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeader) ...[
          Text(
            'Apartados',
            style: AppTypography.titleMedium.copyWith(
              color: AppColors.iceTextPrimary,
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (pockets.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              account.isCash
                  ? 'Crea apartados como Alcancía o Guardado.'
                  : 'Crea apartados como Crédito, Ahorro o Navidad.',
              style: AppTypography.bodyMedium,
              textAlign: TextAlign.center,
            ),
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
                    account.name,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PocketDetailScreen(pocketId: pocket.id),
                  ),
                ),
              ),
            ),
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Center(
            child: IceGhostButton(
              icon: LucideIcons.plus,
              label: 'Agregar apartado',
              onTap: openAddPocket,
            ),
          ),
        ),
      ],
    );
  }
}
