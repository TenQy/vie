import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vie/core/theme/theme.dart';
import 'package:vie/core/widgets/money_text.dart';
import 'package:vie/core/widgets/privacy_mode_scope.dart';
import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/home_alert.dart';
import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';
import 'package:vie/features/finances/domain/entities/transaction_entity.dart';

void main() {
  final today = DateTime(2026, 12, 25);

  test('HomeAlert prioritizes manual due, credit due, low balance, and info',
      () {
    final accounts = [
      AccountEntity(
        id: 'deb',
        name: 'Débito',
        type: AccountType.debit,
        balanceCents: 5000,
        createdAt: today,
        updatedAt: today,
      ),
      AccountEntity(
        id: 'cc',
        name: 'Crédito',
        type: AccountType.credit,
        balanceCents: 40000,
        creditLimitCents: 50000,
        paymentDueDay: 27,
        statementDay: 26,
        createdAt: today,
        updatedAt: today,
      ),
    ];
    final rules = [
      RecurringRuleEntity(
        id: 'r-manual',
        title: 'Renta',
        type: TransactionType.expense,
        amountCents: 300000,
        frequency: RecurringFrequency.monthly,
        sourceAccountId: 'deb',
        nextDueDate: today,
        autoRegister: false,
        createdAt: today,
        updatedAt: today,
      ),
      RecurringRuleEntity(
        id: 'r-low',
        title: 'Google One',
        type: TransactionType.expense,
        amountCents: 10000,
        frequency: RecurringFrequency.monthly,
        sourceAccountId: 'deb',
        nextDueDate: today.add(const Duration(days: 1)),
        autoRegister: true,
        createdAt: today,
        updatedAt: today,
      ),
      RecurringRuleEntity(
        id: 'r-inc',
        title: 'Sueldo',
        type: TransactionType.income,
        amountCents: 209100,
        frequency: RecurringFrequency.weekly,
        destinationAccountId: 'deb',
        nextDueDate: today.add(const Duration(days: 1)),
        autoRegister: true,
        createdAt: today,
        updatedAt: today,
      ),
    ];

    final alerts = HomeAlert.build(
      accounts: accounts,
      pockets: const [],
      recurringRules: rules,
      now: today,
    );
    expect(alerts, hasLength(3));
    expect(alerts.map((a) => a.kind), [
      HomeAlertKind.manualDue,
      HomeAlertKind.creditDueSoon,
      HomeAlertKind.lowBalanceForAuto,
    ]);
  });

  testWidgets('MoneyText masks automatically inside PrivacyModeScope',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PrivacyModeScope(
          masked: true,
          child: Scaffold(
            body: MoneyText(
              123456,
              style: AppTypography.bodyLarge,
            ),
          ),
        ),
      ),
    );
    expect(find.text('\$••••'), findsOneWidget);
  });
}
