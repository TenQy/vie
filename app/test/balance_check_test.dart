import 'package:app/features/finances/domain/entities/balance_check.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('flags insufficient liquid balance with exact shortfall', () {
    final result = checkOutgoingBalance(
      amountCents: 15000,
      balanceCents: 10000,
      isCredit: false,
    );
    expect(result.isInsufficient, isTrue);
    expect(result.isCreditLimit, isFalse);
    expect(result.shortfallCents, 5000);
  });

  test('passes liquid balance when editing refunds previous amount', () {
    final result = checkOutgoingBalance(
      amountCents: 11000,
      balanceCents: 2000,
      isCredit: false,
      refundedPreviousCents: 10000,
    );
    expect(result.isInsufficient, isFalse);
    expect(result.availableCents, 12000);
  });

  test('checks credit cards against remaining credit limit', () {
    final result = checkOutgoingBalance(
      amountCents: 120000,
      balanceCents: 400000,
      creditLimitCents: 500000,
      isCredit: true,
    );
    expect(result.isInsufficient, isTrue);
    expect(result.isCreditLimit, isTrue);
    expect(result.availableCents, 100000);
    expect(result.shortfallCents, 20000);
  });

  test('allows credit charge when credit limit is not configured', () {
    final result = checkOutgoingBalance(
      amountCents: 999999,
      balanceCents: 0,
      creditLimitCents: null,
      isCredit: true,
    );
    expect(result.isInsufficient, isFalse);
  });
}
