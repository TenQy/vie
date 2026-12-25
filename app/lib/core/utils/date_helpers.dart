import 'package:intl/intl.dart';

abstract final class DateHelpers {
  /// Returns the current day of the week as 1 (Monday) to 7 (Sunday).
  static int get currentDayOfWeek => DateTime.now().weekday;

  /// Returns Spanish name for day of week (1..7).
  static String getDayName(int day) {
    return switch (day) {
      DateTime.monday => 'Lunes',
      DateTime.tuesday => 'Martes',
      DateTime.wednesday => 'Miércoles',
      DateTime.thursday => 'Jueves',
      DateTime.friday => 'Viernes',
      DateTime.saturday => 'Sábado',
      DateTime.sunday => 'Domingo',
      _ => 'Día Libre',
    };
  }

  /// Formats seconds into mm:ss or hh:mm:ss.
  static String formatDuration(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;

    final mStr = minutes.toString().padLeft(2, '0');
    final sStr = seconds.toString().padLeft(2, '0');

    if (hours > 0) {
      final hStr = hours.toString().padLeft(2, '0');
      return '$hStr:$mStr:$sStr';
    }
    return '$mStr:$sStr';
  }

  /// Returns Spanish month name for month number (1..12).
  static String getMonthName(int month) {
    return switch (month) {
      1 => 'enero',
      2 => 'febrero',
      3 => 'marzo',
      4 => 'abril',
      5 => 'mayo',
      6 => 'junio',
      7 => 'julio',
      8 => 'agosto',
      9 => 'septiembre',
      10 => 'octubre',
      11 => 'noviembre',
      12 => 'diciembre',
      _ => '',
    };
  }

  /// Formats a DateTime into a Spanish month-year label (e.g., "Diciembre 2026").
  static String formatMonthYear(DateTime date) {
    final month = getMonthName(date.month);
    if (month.isEmpty) return '${date.year}';
    final capitalized = month[0].toUpperCase() + month.substring(1);
    return '$capitalized ${date.year}';
  }

  /// Formats a DateTime as a day group header (e.g., "Hoy", "Ayer", "Miércoles 23 de diciembre").
  static String formatDayHeader(DateTime date, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final target = DateTime(date.year, date.month, date.day);
    final today = DateTime(ref.year, ref.month, ref.day);
    final diff = today.difference(target).inDays;

    if (diff == 0) return 'Hoy';
    if (diff == 1) return 'Ayer';

    final dayName = getDayName(date.weekday);
    final month = getMonthName(date.month);
    return '$dayName ${date.day} de $month';
  }

  /// Formats a DateTime into a friendly date string (e.g., "5 de Septiembre, 2026").
  static String formatFriendlyDate(DateTime date) {
    return DateFormat('d \'de\' MMMM, yyyy', 'es').format(date);
  }
}
