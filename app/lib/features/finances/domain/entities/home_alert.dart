import 'package:vie/features/finances/domain/entities/account_entity.dart';
import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';

enum HomeAlertKind {
  manualDue,
  creditDueSoon,
  lowBalanceForAuto,
  creditCutoffSoon,
  incomeSoon,
}

/// Prioritized, calm actionable alert displayed on Inicio.
class HomeAlert {
  final HomeAlertKind kind;
  final int priority;
  final String title;
  final String subtitle;
  final int? amountCents;
  final String? amountPrefix;
  final RecurringRuleEntity? rule;
  final AccountEntity? account;

  const HomeAlert({
    required this.kind,
    required this.priority,
    required this.title,
    required this.subtitle,
    this.amountCents,
    this.amountPrefix,
    this.rule,
    this.account,
  });

  /// Builds up to [limit] prioritized alerts covering manual recurring due,
  /// credit payments due soon, insufficient balance for upcoming auto rules,
  /// credit cutoffs, and imminent recurring income.
  static List<HomeAlert> build({
    required List<AccountEntity> accounts,
    required List<PocketEntity> pockets,
    required List<RecurringRuleEntity> recurringRules,
    DateTime? now,
    int limit = 3,
  }) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final alerts = <HomeAlert>[];

    final accountById = {
      for (final a in accounts)
        if (!a.isArchived) a.id: a,
    };
    final pocketById = {
      for (final p in pockets)
        if (!p.isArchived) p.id: p,
    };

    String accountLabel(AccountEntity account) {
      final parent = account.parentAccountId == null
          ? null
          : accountById[account.parentAccountId];
      return parent == null ? account.name : '${parent.name} · ${account.name}';
    }

    int? daysUntilMonthDay(int? day) {
      if (day == null || day < 1 || day > 31) return null;
      final daysInMonth = DateTime(today.year, today.month + 1, 0).day;
      var candidate =
          DateTime(today.year, today.month, day.clamp(1, daysInMonth));
      if (candidate.isBefore(today)) {
        final nextDays = DateTime(today.year, today.month + 2, 0).day;
        candidate =
            DateTime(today.year, today.month + 1, day.clamp(1, nextDays));
      }
      return candidate.difference(today).inDays;
    }

    // 1. Manual recurring rules due today or overdue.
    for (final rule in recurringRules) {
      if (!rule.autoRegister && rule.isDueOn(today)) {
        final prefix = switch (rule) {
          _ when rule.isIncome => 'Pendiente · +',
          _ when rule.isTransfer => 'Pendiente · ',
          _ => 'Pendiente · -',
        };
        alerts.add(
          HomeAlert(
            kind: HomeAlertKind.manualDue,
            priority: 1,
            title: rule.title,
            subtitle: prefix,
            amountCents: rule.amountCents,
            amountPrefix: prefix,
            rule: rule,
          ),
        );
      }
    }

    // 2. Credit cards with debt due within 3 days.
    for (final acc in accountById.values) {
      if (!acc.isCredit || acc.balanceCents <= 0) continue;
      final days = daysUntilMonthDay(acc.paymentDueDay);
      if (days != null && days <= 3) {
        final when = days == 0
            ? 'Vence hoy'
            : (days == 1 ? 'Vence mañana' : 'Vence en $days días');
        alerts.add(
          HomeAlert(
            kind: HomeAlertKind.creditDueSoon,
            priority: 2,
            title: accountLabel(acc),
            subtitle: when,
            amountCents: acc.balanceCents,
            account: acc,
          ),
        );
      }
    }

    // 3. Auto expenses/transfers within 3 days lacking liquid source balance.
    for (final rule in recurringRules) {
      if (!rule.isActive || !rule.autoRegister || rule.isIncome) continue;
      final due = DateTime(
        rule.nextDueDate.year,
        rule.nextDueDate.month,
        rule.nextDueDate.day,
      );
      final days = due.difference(today).inDays;
      if (days < 0 || days > 3) continue;

      int? available;
      String? srcName;
      if (rule.sourcePocketId != null) {
        final pkt = pocketById[rule.sourcePocketId];
        if (pkt != null) {
          available = pkt.balanceCents;
          srcName = pkt.name;
        }
      } else if (rule.sourceAccountId != null) {
        final acc = accountById[rule.sourceAccountId];
        if (acc != null && !acc.isCredit) {
          available = acc.balanceCents;
          srcName = accountLabel(acc);
        }
      }

      if (available != null && available < rule.amountCents) {
        final when = days == 0
            ? 'hoy'
            : (days == 1 ? 'mañana' : 'en $days días');
        alerts.add(
          HomeAlert(
            kind: HomeAlertKind.lowBalanceForAuto,
            priority: 3,
            title: '${rule.title} ($when)',
            subtitle: 'Saldo bajo en $srcName',
            amountCents: rule.amountCents,
            rule: rule,
          ),
        );
      }
    }

    // 4a. Credit cutoff within 2 days (only when not already warning on payment).
    for (final acc in accountById.values) {
      if (!acc.isCredit) continue;
      final days = daysUntilMonthDay(acc.statementDay);
      if (days != null && days <= 2) {
        final when = days == 0
            ? 'Corte hoy'
            : (days == 1 ? 'Corte mañana' : 'Corte en $days días');
        alerts.add(
          HomeAlert(
            kind: HomeAlertKind.creditCutoffSoon,
            priority: 4,
            title: accountLabel(acc),
            subtitle: when,
            account: acc,
          ),
        );
      }
    }

    // 4b. Upcoming auto income within 2 days.
    for (final rule in recurringRules) {
      if (!rule.isActive || !rule.autoRegister || !rule.isIncome) continue;
      final due = DateTime(
        rule.nextDueDate.year,
        rule.nextDueDate.month,
        rule.nextDueDate.day,
      );
      final days = due.difference(today).inDays;
      if (days >= 0 && days <= 2) {
        final when = days == 0
            ? 'Entra hoy'
            : (days == 1 ? 'Entra mañana' : 'Entra en $days días');
        alerts.add(
          HomeAlert(
            kind: HomeAlertKind.incomeSoon,
            priority: 4,
            title: rule.title,
            subtitle: when,
            amountCents: rule.amountCents,
            amountPrefix: '+',
            rule: rule,
          ),
        );
      }
    }

    alerts.sort((a, b) => a.priority.compareTo(b.priority));
    return alerts.take(limit).toList();
  }
}
