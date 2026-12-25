import '../../../domain/entities/account_entity.dart';
import '../../../domain/entities/pocket_entity.dart';

/// Represents either a standalone account or a pocket belonging to an account.
class MoneyEndpoint {
  final String accountId;
  final String? pocketId;
  final String label;
  final String subtitle;
  final bool isCredit;
  final int balanceCents;

  const MoneyEndpoint({
    required this.accountId,
    this.pocketId,
    required this.label,
    required this.subtitle,
    required this.isCredit,
    required this.balanceCents,
  });

  String get key => pocketId == null ? 'acc:$accountId' : 'pkt:$pocketId';

  bool get isPocket => pocketId != null;

  @override
  bool operator ==(Object other) =>
      other is MoneyEndpoint && other.key == key;

  @override
  int get hashCode => key.hashCode;

  static List<MoneyEndpoint> buildAll({
    required List<AccountEntity> accounts,
    required List<PocketEntity> pockets,
    bool creditOnly = false,
    bool excludeCredit = false,
    bool includePockets = true,
  }) {
    final result = <MoneyEndpoint>[];
    for (final account in accounts) {
      if (account.isArchived || account.isInstitution) continue;
      if (creditOnly && !account.isCredit) continue;
      if (excludeCredit && account.isCredit) continue;

      final parent = account.parentAccountId == null
          ? null
          : accounts.where((a) => a.id == account.parentAccountId).firstOrNull;
      final displayLabel = parent == null
          ? account.name
          : '${parent.name} · ${account.name}';

      result.add(
        MoneyEndpoint(
          accountId: account.id,
          label: displayLabel,
          subtitle: account.isCredit
              ? 'Crédito · deuda actual'
              : account.type.label,
          isCredit: account.isCredit,
          balanceCents: account.balanceCents,
        ),
      );

      if (!includePockets || account.isCredit) continue;
      final accountPockets = pockets.where(
        (p) => !p.isArchived && p.accountId == account.id,
      );
      for (final pocket in accountPockets) {
        result.add(
          MoneyEndpoint(
            accountId: account.id,
            pocketId: pocket.id,
            label: '${pocket.name} ($displayLabel)',
            subtitle: 'Apartado',
            isCredit: false,
            balanceCents: pocket.balanceCents,
          ),
        );
      }
    }
    return result;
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
