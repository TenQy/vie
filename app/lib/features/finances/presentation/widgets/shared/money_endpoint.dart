import '../../../domain/entities/account_entity.dart';
import '../../../domain/entities/pocket_entity.dart';
import '../../../domain/entities/transaction_entity.dart';

/// Represents a selectable account or pocket endpoint with grouping metadata.
class MoneyEndpoint {
  final String accountId;
  final String? pocketId;
  /// Short label shown inside the grouped picker panel (e.g. "Débito", "Navidad").
  final String shortLabel;
  /// Concise label shown in collapsed fields (e.g. "Nu · Débito", "Efectivo").
  final String label;
  /// Group header inside the picker panel (e.g. "Nu", "Efectivo", "Prepago").
  final String groupLabel;
  final String colorHex;
  final String iconKey;
  final bool isCredit;
  final bool isPrepaid;
  final int balanceCents;
  final int? creditLimitCents;

  const MoneyEndpoint({
    required this.accountId,
    this.pocketId,
    required this.shortLabel,
    required this.label,
    required this.groupLabel,
    required this.colorHex,
    required this.iconKey,
    required this.isCredit,
    this.isPrepaid = false,
    required this.balanceCents,
    this.creditLimitCents,
  });

  String get key => pocketId == null ? 'acc:$accountId' : 'pkt:$pocketId';

  bool get isPocket => pocketId != null;

  int get availableCents => isCredit && creditLimitCents != null
      ? creditLimitCents! - balanceCents
      : balanceCents;

  @override
  bool operator ==(Object other) =>
      other is MoneyEndpoint && other.key == key;

  @override
  int get hashCode => key.hashCode;

  /// Builds all active selectable endpoints ordered by parent bank/group.
  static List<MoneyEndpoint> buildAll({
    required List<AccountEntity> accounts,
    required List<PocketEntity> pockets,
    bool creditOnly = false,
    bool excludeCredit = false,
    bool excludePrepaid = false,
    bool includePockets = true,
  }) {
    final result = <MoneyEndpoint>[];
    final activeAccounts = accounts.where((a) => !a.isArchived).toList();
    final institutionById = {
      for (final a in activeAccounts)
        if (a.isInstitution) a.id: a,
    };

    for (final account in activeAccounts) {
      if (account.isInstitution) continue;
      if (creditOnly && !account.isCredit) continue;
      if (excludeCredit && account.isCredit) continue;
      if (excludePrepaid && account.isPrepaid) continue;

      final parent = account.parentAccountId == null
          ? null
          : institutionById[account.parentAccountId];
      final groupLabel = parent?.name ??
          (account.isPrepaid ? 'Prepago' : account.name);
      final displayLabel = parent == null
          ? account.name
          : '${parent.name} · ${account.name}';

      result.add(
        MoneyEndpoint(
          accountId: account.id,
          shortLabel: account.name,
          label: displayLabel,
          groupLabel: groupLabel,
          colorHex: account.colorHex,
          iconKey: account.iconKey,
          isCredit: account.isCredit,
          isPrepaid: account.isPrepaid,
          balanceCents: account.balanceCents,
          creditLimitCents: account.creditLimitCents,
        ),
      );

      if (!includePockets || account.isCredit) continue;
      final accountPockets = pockets.where(
        (p) => !p.isArchived && p.accountId == account.id,
      );
      for (final pocket in accountPockets) {
        final pocketDisplay =
            parent == null ? pocket.name : '${parent.name} · ${pocket.name}';
        result.add(
          MoneyEndpoint(
            accountId: account.id,
            pocketId: pocket.id,
            shortLabel: pocket.name,
            label: pocketDisplay,
            groupLabel: groupLabel,
            colorHex: pocket.colorHex,
            iconKey: pocket.iconKey,
            isCredit: false,
            balanceCents: pocket.balanceCents,
          ),
        );
      }
    }
    return result;
  }

  /// Smart source options per transaction type (prevents nonsensical picks).
  static List<MoneyEndpoint> sourceOptionsFor(
    TransactionType type, {
    required List<AccountEntity> accounts,
    required List<PocketEntity> pockets,
  }) {
    return switch (type) {
      TransactionType.expense => buildAll(accounts: accounts, pockets: pockets),
      TransactionType.transfer => buildAll(
          accounts: accounts,
          pockets: pockets,
          excludePrepaid: true,
        ),
      TransactionType.creditPayment => buildAll(
          accounts: accounts,
          pockets: pockets,
          excludeCredit: true,
          excludePrepaid: true,
        ),
      _ => const [],
    };
  }

  /// Smart destination options per transaction type.
  static List<MoneyEndpoint> destinationOptionsFor(
    TransactionType type, {
    required List<AccountEntity> accounts,
    required List<PocketEntity> pockets,
  }) {
    return switch (type) {
      TransactionType.income => buildAll(
          accounts: accounts,
          pockets: pockets,
          excludeCredit: true,
          excludePrepaid: true,
        ),
      TransactionType.refund => buildAll(accounts: accounts, pockets: pockets),
      TransactionType.transfer => buildAll(
          accounts: accounts,
          pockets: pockets,
          excludeCredit: true,
        ),
      TransactionType.creditPayment => buildAll(
          accounts: accounts,
          pockets: pockets,
          creditOnly: true,
          includePockets: false,
        ),
      _ => const [],
    };
  }

  static MoneyEndpoint? resolveById({
    required List<MoneyEndpoint> options,
    required String? accountId,
    required String? pocketId,
  }) {
    if (accountId == null && pocketId == null) return null;
    final key = pocketId != null ? 'pkt:$pocketId' : 'acc:$accountId';
    return options.where((o) => o.key == key).firstOrNull;
  }

  static String resolveLabel({
    required String? accountId,
    required String? pocketId,
    required List<AccountEntity> accounts,
    required List<PocketEntity> pockets,
  }) {
    if (pocketId != null) {
      final pocket = pockets.where((p) => p.id == pocketId).firstOrNull;
      if (pocket != null) return pocket.name;
    }
    if (accountId != null) {
      final account = accounts.where((a) => a.id == accountId).firstOrNull;
      if (account != null) return account.name;
    }
    return 'Cuenta';
  }
}
