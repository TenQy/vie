/// Thrown when an imported JSON backup file is malformed, incompatible, or
/// does not belong to Vie Finances.
class InvalidBackupException implements Exception {
  final String message;
  const InvalidBackupException(this.message);

  @override
  String toString() => message;
}

/// Lightweight preview counts for a validated Finances JSON backup.
class FinancesBackupSummary {
  final int backupVersion;
  final DateTime exportedAt;
  final int accountsCount;
  final int pocketsCount;
  final int categoriesCount;
  final int transactionsCount;
  final int templatesCount;
  final int recurringRulesCount;

  const FinancesBackupSummary({
    required this.backupVersion,
    required this.exportedAt,
    required this.accountsCount,
    required this.pocketsCount,
    required this.categoriesCount,
    required this.transactionsCount,
    required this.templatesCount,
    required this.recurringRulesCount,
  });

  String get displayCounts {
    final parts = <String>[
      '$accountsCount ${accountsCount == 1 ? 'cuenta' : 'cuentas'}',
      if (pocketsCount > 0)
        '$pocketsCount ${pocketsCount == 1 ? 'apartado' : 'apartados'}',
      '$transactionsCount ${transactionsCount == 1 ? 'movimiento' : 'movimientos'}',
      if (recurringRulesCount > 0)
        '$recurringRulesCount ${recurringRulesCount == 1 ? 'regla' : 'reglas'}',
    ];
    return parts.join(' · ');
  }
}
