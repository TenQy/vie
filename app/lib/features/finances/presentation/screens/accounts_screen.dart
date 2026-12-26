import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/app_header.dart';
import 'package:vie/core/widgets/empty_state.dart';
import 'package:vie/core/widgets/ice_loading_view.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';
import 'package:vie/features/finances/presentation/controllers/finances_providers.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/account_card.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/account_form_sheet.dart';
import 'package:vie/features/finances/presentation/widgets/accounts/credit_card_tile.dart';
import 'package:vie/features/finances/presentation/widgets/shared/transaction_form_sheet.dart';
import 'package:vie/features/finances/presentation/screens/account_detail_screen.dart';

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accountsAsync = ref.watch(financeAccountsProvider);
    final accounts = accountsAsync.valueOrNull ?? const [];
    final pockets = ref.watch(financePocketsProvider).valueOrNull ?? const [];

    final institutionIds =
        accounts.where((a) => a.isInstitution).map((a) => a.id).toSet();
    final primaryAccounts = accounts
        .where((a) =>
            a.isCash ||
            a.isInstitution ||
            (a.isDebit && !institutionIds.contains(a.parentAccountId)))
        .toList();
    final prepaid = accounts.where((a) => a.isPrepaid).toList();
    final orphanCards = accounts
        .where((a) => a.isCredit && !institutionIds.contains(a.parentAccountId))
        .toList();

    final topPadding = MediaQuery.paddingOf(context).top + 58;

    return IceScrollHeaderScaffold(
      title: 'Cuentas',
      actions: [
        IconButton(
          tooltip: 'Agregar cuenta',
          onPressed: () => _createAccount(context),
          icon: const Icon(
            LucideIcons.plus,
            size: 21,
            color: AppColors.iceTextSoft,
          ),
        ),
      ],
      body: !accountsAsync.hasValue
          ? const IceLoadingView()
          : accounts.isEmpty
          ? EmptyState(
              icon: LucideIcons.creditCard,
              title: 'Nada por aquí aún',
              description:
                  'Crea tus cuentas para ver tu disponible y crédito.',
              actionLabel: 'Nueva cuenta',
              actionIcon: LucideIcons.plus,
              onAction: () => _createAccount(context),
            )
          : ListView(
              padding: EdgeInsets.fromLTRB(16, topPadding + 6, 16, 112),
              children: [
                for (final acc in primaryAccounts) ...[
                  _buildAccountTile(context, acc, accounts, pockets),
                  const SizedBox(height: 12),
                ],
                if (prepaid.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  const _GroupLabel('Prepago'),
                  const SizedBox(height: 8),
                  for (final acc in prepaid) ...[
                    AccountCard(
                      account: acc,
                      onTap: () => _openDetail(context, acc.id),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
                if (orphanCards.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  const _GroupLabel('Tarjetas'),
                  const SizedBox(height: 8),
                  for (final card in orphanCards) ...[
                    CreditCardTile(
                      card: card,
                      onTap: () => _openDetail(context, card.id),
                      onPay: () => showTransactionFormSheet(
                        context,
                        initialType: TransactionType.creditPayment,
                        preselectedDestinationAccountId: card.id,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ],
            ),
    );
  }

  Widget _buildAccountTile(
    BuildContext context,
    AccountEntity acc,
    List<AccountEntity> accounts,
    List<PocketEntity> pockets,
  ) {
    final childCards = acc.isInstitution
        ? accounts.where((c) => c.parentAccountId == acc.id).toList()
        : const <AccountEntity>[];
    final pocketOwners = acc.isInstitution
        ? childCards.where((c) => c.isDebit).map((c) => c.id).toSet()
        : {acc.id};
    final linkedPockets =
        pockets.where((p) => pocketOwners.contains(p.accountId)).toList();

    return AccountCard(
      account: acc,
      linkedCards: childCards,
      linkedPockets: linkedPockets,
      onTap: () => _openDetail(context, acc.id),
      onTapCard: (card) => _openDetail(context, card.id),
      onPayCard: (card) => showTransactionFormSheet(
        context,
        initialType: TransactionType.creditPayment,
        preselectedDestinationAccountId: card.id,
      ),
    );
  }

  Future<void> _createAccount(BuildContext context) async {
    final created = await showAccountFormSheet(context);
    if (created != null && created.isInstitution && context.mounted) {
      _openDetail(context, created.id);
    }
  }

  void _openDetail(BuildContext context, String id) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AccountDetailScreen(accountId: id),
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
