/// Result of validating whether an outgoing amount fits within available funds.
class BalanceCheckResult {
  final int availableCents;
  final int shortfallCents;
  final bool isCreditLimit;

  const BalanceCheckResult({
    required this.availableCents,
    required this.shortfallCents,
    required this.isCreditLimit,
  });

  bool get isInsufficient => shortfallCents > 0;
}

/// Checks if [amountCents] exceeds available liquid balance or credit limit.
///
/// Pass [refundedPreviousCents] when editing an existing outgoing movement
/// from the same source so its prior effect is restored before validating.
BalanceCheckResult checkOutgoingBalance({
  required int amountCents,
  required int balanceCents,
  int? creditLimitCents,
  required bool isCredit,
  int refundedPreviousCents = 0,
}) {
  if (isCredit) {
    if (creditLimitCents == null) {
      return const BalanceCheckResult(
        availableCents: 0,
        shortfallCents: 0,
        isCreditLimit: true,
      );
    }
    final available = creditLimitCents - balanceCents + refundedPreviousCents;
    final shortfall = amountCents > available ? amountCents - available : 0;
    return BalanceCheckResult(
      availableCents: available,
      shortfallCents: shortfall,
      isCreditLimit: true,
    );
  }

  final available = balanceCents + refundedPreviousCents;
  final shortfall = amountCents > available ? amountCents - available : 0;
  return BalanceCheckResult(
    availableCents: available,
    shortfallCents: shortfall,
    isCreditLimit: false,
  );
}
