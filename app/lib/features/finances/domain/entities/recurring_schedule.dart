import 'package:vie/features/finances/domain/entities/recurring_rule_entity.dart';

/// Pure date-math helper for advancing recurring schedules without calendar drift.
abstract final class RecurringSchedule {
  /// Computes the next due date strictly after [currentDue] while preserving
  /// month-end clamping (e.g. Jan 31 -> Feb 28 -> Mar 31) and original anchors.
  static DateTime nextDueAfter(
    DateTime currentDue, {
    required RecurringFrequency frequency,
    int? anchorDay,
  }) {
    final base = DateTime(currentDue.year, currentDue.month, currentDue.day);
    return switch (frequency) {
      RecurringFrequency.weekly => _nextWeekly(base, anchorDay),
      RecurringFrequency.biweekly => base.add(const Duration(days: 14)),
      RecurringFrequency.semimonthly => _nextSemimonthly(base),
      RecurringFrequency.monthly => _addMonthsClamped(
          base.year,
          base.month + 1,
          anchorDay ?? base.day,
        ),
      RecurringFrequency.yearly => _addMonthsClamped(
          base.year + 1,
          base.month,
          anchorDay ?? base.day,
        ),
    };
  }

  /// True when [nextDue] has passed the optional [endDate].
  static bool isPastEndDate(DateTime nextDue, DateTime? endDate) {
    if (endDate == null) return false;
    final due = DateTime(nextDue.year, nextDue.month, nextDue.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    return due.isAfter(end);
  }

  /// Advances weekly rules back to [anchorDay] even after a one-time reschedule.
  static DateTime _nextWeekly(DateTime base, int? anchorDay) {
    if (anchorDay == null) return base.add(const Duration(days: 7));
    var daysAhead = (anchorDay - base.weekday + 7) % 7;
    if (daysAhead < 4) daysAhead += 7;
    return base.add(Duration(days: daysAhead));
  }

  /// Semimonthly Mexican pay schedule: 15th and last calendar day of each month.
  static DateTime _nextSemimonthly(DateTime base) {
    if (base.day < 15) {
      return DateTime(base.year, base.month, 15);
    }
    final lastOfMonth = _daysInMonth(base.year, base.month);
    if (base.day < lastOfMonth) {
      return DateTime(base.year, base.month, lastOfMonth);
    }
    return _addMonthsClamped(base.year, base.month + 1, 15);
  }

  static DateTime _addMonthsClamped(int year, int month, int desiredDay) {
    final normalizedYear = year + ((month - 1) ~/ 12);
    final normalizedMonth = ((month - 1) % 12) + 1;
    final maxDay = _daysInMonth(normalizedYear, normalizedMonth);
    final clampedDay = desiredDay.clamp(1, maxDay);
    return DateTime(normalizedYear, normalizedMonth, clampedDay);
  }

  static int _daysInMonth(int year, int month) {
    return DateTime(year, month + 1, 0).day;
  }
}
