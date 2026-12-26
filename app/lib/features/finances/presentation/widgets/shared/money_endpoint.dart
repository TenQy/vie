import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';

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

  /// Convenience bundle returning all, sorted source, and sorted destination lists.
  static ({
    List<MoneyEndpoint> all,
    List<MoneyEndpoint> source,
    List<MoneyEndpoint> destination,
  }) optionsBundleFor(
    TransactionType type, {
    required List<AccountEntity> accounts,
    required List<PocketEntity> pockets,
    required List<TransactionEntity> transactions,
  }) {
    final all = buildAll(accounts: accounts, pockets: pockets);
    return (
      all: all,
      source: sortByUsage(
        sourceOptionsFor(type, accounts: accounts, pockets: pockets),
        transactions: transactions,
      ),
      destination: sortByUsage(
        destinationOptionsFor(type, accounts: accounts, pockets: pockets),
        transactions: transactions,
      ),
    );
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

  /// Sorts endpoints and their bank groups by recent usage (30-day frequency,
  /// then most recent transaction date, preserving original order as fallback).
  static List<MoneyEndpoint> sortByUsage(
    List<MoneyEndpoint> options, {
    required List<TransactionEntity> transactions,
    DateTime? now,
  }) {
    if (options.length <= 1 || transactions.isEmpty) return options;
    final cutoff = (now ?? DateTime.now()).subtract(const Duration(days: 30));
    final countByKey = <String, int>{};
    final lastUsedByKey = <String, DateTime>{};

    void record(String key, DateTime occurredAt) {
      if (!occurredAt.isBefore(cutoff)) {
        countByKey[key] = (countByKey[key] ?? 0) + 1;
      }
      final prev = lastUsedByKey[key];
      if (prev == null || occurredAt.isAfter(prev)) {
        lastUsedByKey[key] = occurredAt;
      }
    }

    for (final tx in transactions) {
      if (tx.sourcePocketId != null) {
        record('pkt:${tx.sourcePocketId}', tx.occurredAt);
      } else if (tx.sourceAccountId != null) {
        record('acc:${tx.sourceAccountId}', tx.occurredAt);
      }
      if (tx.destinationPocketId != null) {
        record('pkt:${tx.destinationPocketId}', tx.occurredAt);
      } else if (tx.destinationAccountId != null) {
        record('acc:${tx.destinationAccountId}', tx.occurredAt);
      }
    }

    final originalIndex = <String, int>{
      for (var i = 0; i < options.length; i++) options[i].key: i,
    };

    int compareKeys(String a, String b) {
      final countDiff = (countByKey[b] ?? 0).compareTo(countByKey[a] ?? 0);
      if (countDiff != 0) return countDiff;
      final dateA = lastUsedByKey[a];
      final dateB = lastUsedByKey[b];
      if (dateA != null && dateB != null) {
        final dateDiff = dateB.compareTo(dateA);
        if (dateDiff != 0) return dateDiff;
      } else if (dateA != null) {
        return -1;
      } else if (dateB != null) {
        return 1;
      }
      return (originalIndex[a] ?? 0).compareTo(originalIndex[b] ?? 0);
    }

    final grouped = <String, List<MoneyEndpoint>>{};
    for (final option in options) {
      grouped.putIfAbsent(option.groupLabel, () => []).add(option);
    }

    for (final items in grouped.values) {
      items.sort((a, b) => compareKeys(a.key, b.key));
    }

    final groupEntries = grouped.entries.toList()
      ..sort((a, b) {
        final countA = a.value.fold(0, (s, e) => s + (countByKey[e.key] ?? 0));
        final countB = b.value.fold(0, (s, e) => s + (countByKey[e.key] ?? 0));
        if (countA != countB) return countB.compareTo(countA);
        final lastA = a.value
            .map((e) => lastUsedByKey[e.key])
            .whereType<DateTime>()
            .fold<DateTime?>(
              null,
              (prev, d) => prev == null || d.isAfter(prev) ? d : prev,
            );
        final lastB = b.value
            .map((e) => lastUsedByKey[e.key])
            .whereType<DateTime>()
            .fold<DateTime?>(
              null,
              (prev, d) => prev == null || d.isAfter(prev) ? d : prev,
            );
        if (lastA != null && lastB != null) {
          final diff = lastB.compareTo(lastA);
          if (diff != 0) return diff;
        } else if (lastA != null) {
          return -1;
        } else if (lastB != null) {
          return 1;
        }
        return (originalIndex[a.value.first.key] ?? 0)
            .compareTo(originalIndex[b.value.first.key] ?? 0);
      });

    return [for (final entry in groupEntries) ...entry.value];
  }

  static String resolveLabel({
    required String? accountId,
    required String? pocketId,
    required List<AccountEntity> accounts,
    required List<PocketEntity> pockets,
    bool includeParent = false,
  }) {
    String withParent(AccountEntity? account, String name) {
      if (!includeParent || account?.parentAccountId == null) return name;
      final parent = accounts
          .where((a) => a.id == account!.parentAccountId)
          .firstOrNull;
      return parent == null ? name : '${parent.name} · $name';
    }

    if (pocketId != null) {
      final pocket = pockets.where((p) => p.id == pocketId).firstOrNull;
      if (pocket != null) {
        final owner =
            accounts.where((a) => a.id == pocket.accountId).firstOrNull;
        return withParent(owner, pocket.name);
      }
    }
    if (accountId != null) {
      final account = accounts.where((a) => a.id == accountId).firstOrNull;
      if (account != null) return withParent(account, account.name);
    }
    return 'Cuenta';
  }
}
