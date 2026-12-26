import 'package:vie/features/finances/domain/entities/pocket_entity.dart';
import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';
import 'package:vie/features/finances/domain/entities/recurring_schedule.dart';

/// Projected completion date for a pocket that has both a goal and active
/// recurring transfer rules feeding it.
class PocketGoalProjection {
  final DateTime estimatedDate;
  final int depositsCount;

  const PocketGoalProjection({
    required this.estimatedDate,
    required this.depositsCount,
  });

  /// Returns `null` unless [pocket] has an unreached goal AND at least one
  /// active recurring transfer targeting it.
  static PocketGoalProjection? compute({
    required PocketEntity pocket,
    required List<RecurringRuleEntity> recurringRules,
  }) {
    final goal = pocket.goalCents;
    if (goal == null || goal <= pocket.balanceCents) return null;

    final feeders = recurringRules
        .where(
          (r) =>
              r.isActive &&
              r.isTransfer &&
              r.destinationPocketId == pocket.id &&
              r.amountCents > 0,
        )
        .toList();
    if (feeders.isEmpty) return null;

    // Simulate up to 2000 scheduled deposits across all active feeders.
    final nextDates = [
      for (final r in feeders)
        DateTime(r.nextDueDate.year, r.nextDueDate.month, r.nextDueDate.day),
    ];
    final active = [
      for (final r in feeders)
        !RecurringSchedule.isPastEndDate(r.nextDueDate, r.endDate),
    ];

    var projected = pocket.balanceCents;
    var deposits = 0;

    while (deposits < 2000) {
      int? earliestIndex;
      for (var i = 0; i < feeders.length; i++) {
        if (!active[i]) continue;
        if (earliestIndex == null ||
            nextDates[i].isBefore(nextDates[earliestIndex])) {
          earliestIndex = i;
        }
      }
      if (earliestIndex == null) return null;

      final due = nextDates[earliestIndex];
      final rule = feeders[earliestIndex];
      projected += rule.amountCents;
      deposits++;

      if (projected >= goal) {
        return PocketGoalProjection(
          estimatedDate: due,
          depositsCount: deposits,
        );
      }

      final following = RecurringSchedule.nextDueAfter(
        due,
        frequency: rule.frequency,
        anchorDay: rule.anchorDay,
      );
      if (RecurringSchedule.isPastEndDate(following, rule.endDate)) {
        active[earliestIndex] = false;
      } else {
        nextDates[earliestIndex] = following;
      }
    }

    return null;
  }
}
