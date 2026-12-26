import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/ice_ghost_button.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/category_entity.dart';
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/presentation/screens/account_detail_screen.dart';
import 'package:vie/features/finances/presentation/screens/pocket_detail_screen.dart';
import 'package:vie/features/finances/presentation/widgets/shared/transaction_form_sheet.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/account_card.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/account_detail_tabs.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/card_form_sheet.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/credit_card_tile.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/pocket_card.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/pocket_form_sheet.dart';

/// Swipeable `Tarjetas | Apartados` layout for bank containers with debit cards.
class InstitutionTabbedBody extends StatefulWidget {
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

  const InstitutionTabbedBody({
    super.key,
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
  State<InstitutionTabbedBody> createState() => _InstitutionTabbedBodyState();
}

class _InstitutionTabbedBodyState extends State<InstitutionTabbedBody>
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
              AccountCardsSection(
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
              AccountPocketsSection(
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

/// Cards list section reused across tabbed and non-tabbed institution views.
class AccountCardsSection extends StatelessWidget {
  final AccountEntity account;
  final List<AccountEntity> debitCards;
  final List<AccountEntity> childCards;
  final List<PocketEntity> pockets;
  final bool showHeader;

  const AccountCardsSection({
    super.key,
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

/// Pockets list section reused across bank, cash, and standalone debit views.
class AccountPocketsSection extends StatelessWidget {
  final AccountEntity account;
  final List<AccountEntity> accounts;
  final List<PocketEntity> pockets;
  final String defaultPocketOwnerId;
  final List<String> allowedPocketOwnerIds;
  final bool showHeader;

  const AccountPocketsSection({
    super.key,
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
