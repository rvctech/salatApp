import 'calendar_date.dart';

/// Formatting helpers that work on the wall-clock fields of any [DateTime]
/// (including `TZDateTime` for a location's timezone).

const List<String> _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const List<String> _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// Weekday name for a date with Monday = 1 ... Sunday = 7.
String weekdayName(int weekday) => _weekdays[(weekday - 1) % 7];

/// Short weekday name for a date with Monday = 1 ... Sunday = 7.
String weekdayShortName(int weekday) => weekdayName(weekday).substring(0, 3);

/// Month name for month 1..12.
String monthName(int month) => _months[(month - 1) % 12];

/// Short month name for month 1..12.
String monthShortName(int month) => monthName(month).substring(0, 3);

/// "Tuesday, 22 December 2026"
String formatFullDate(CalendarDate date) =>
    '${weekdayName(date.weekday)}, ${date.day} ${monthName(date.month)} '
    '${date.year}';

/// "22 Dec 2026"
String formatMediumDate(CalendarDate date) =>
    '${date.day} ${monthShortName(date.month)} ${date.year}';

/// "December 2026"
String formatMonthYear(int year, int month) =>
    '${monthName(month)} $year';

/// Formats the wall-clock time of [time].
String formatClock(DateTime time, {required bool use24Hour}) {
  final minute = time.minute.toString().padLeft(2, '0');
  if (use24Hour) {
    return '${time.hour.toString().padLeft(2, '0')}:$minute';
  }
  final period = time.hour >= 12 ? 'PM' : 'AM';
  final hour12 = time.hour % 12 == 0 ? 12 : time.hour % 12;
  return '$hour12:$minute $period';
}

/// "05:12" style clock with no AM/PM marker (used in compact tables).
String formatClock24(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:'
    '${time.minute.toString().padLeft(2, '0')}';

/// Countdown in HH:MM:SS. Negative durations clamp to zero.
String formatCountdown(Duration duration) {
  final totalSeconds = duration.inSeconds < 0 ? 0 : duration.inSeconds;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  return '${hours.toString().padLeft(2, '0')}:'
      '${minutes.toString().padLeft(2, '0')}:'
      '${seconds.toString().padLeft(2, '0')}';
}

/// Compact human duration such as "2h 15m" or "<1m".
String formatDurationCompact(Duration duration) {
  if (duration.isNegative || duration.inSeconds <= 0) return 'now';
  final hours = duration.inHours;
  final minutes = duration.inMinutes % 60;
  if (hours == 0 && minutes == 0) return '<1m';
  if (hours == 0) return '${minutes}m';
  if (minutes == 0) return '${hours}h';
  return '${hours}h ${minutes}m';
}

/// "UTC+03:00" / "UTC-05:00" / "UTC"
String formatUtcOffset(Duration offset) {
  if (offset == Duration.zero) return 'UTC';
  final sign = offset.isNegative ? '-' : '+';
  final absolute = offset.abs();
  final hours = absolute.inHours.toString().padLeft(2, '0');
  final minutes = (absolute.inMinutes % 60).toString().padLeft(2, '0');
  return 'UTC$sign$hours:$minutes';
}

/// "2 h 05 min" style remaining duration used in notification copy.
String formatRemainingWords(Duration duration) {
  final totalMinutes = duration.inMinutes < 0 ? 0 : duration.inMinutes;
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  if (hours == 0) return '$minutes min';
  if (minutes == 0) return '$hours h';
  return '$hours h $minutes min';
}

/// Formats a signed integer with an explicit plus sign, e.g. `+2`.
String formatSigned(int value) => value > 0 ? '+$value' : '$value';

/// Groups thousands with commas, e.g. `12,345`. Negative values keep a sign.
String formatNumber(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return value < 0 ? '-$buffer' : buffer.toString();
}

/// "2,547 km" — grouped kilometres for distances such as the Qibla distance.
String formatKilometres(double km) {
  final rounded = km.round();
  final digits = rounded.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return '$buffer km';
}
