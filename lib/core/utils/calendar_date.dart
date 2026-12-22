import 'package:flutter/foundation.dart';

/// A timezone-independent Gregorian calendar date (year, month, day).
///
/// Using a dedicated value type avoids daylight-saving bugs that come from
/// adding days to local [DateTime] values.
@immutable
class CalendarDate implements Comparable<CalendarDate> {
  /// Creates a calendar date. Values are expected to be a valid Gregorian
  /// date (month 1..12, day within the month).
  const CalendarDate(this.year, this.month, this.day);

  /// Creates a date from a [DateTime], ignoring its time and time zone.
  factory CalendarDate.fromDateTime(DateTime dateTime) =>
      CalendarDate(dateTime.year, dateTime.month, dateTime.day);

  factory CalendarDate.fromIso(String value) {
    final parts = value.split('-');
    if (parts.length != 3) {
      throw FormatException('Invalid calendar date: $value');
    }
    return CalendarDate(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  static CalendarDate todayIn(DateTime now) =>
      CalendarDate(now.year, now.month, now.day);

  final int year;
  final int month;
  final int day;

  DateTime get utcDateTime => DateTime.utc(year, month, day);

  /// Weekday with Monday = 1 ... Sunday = 7.
  int get weekday => utcDateTime.weekday;

  int daysInMonth() => DateTime.utc(year, month + 1, 0).day;

  CalendarDate addDays(int days) {
    final next = utcDateTime.add(Duration(days: days));
    return CalendarDate(next.year, next.month, next.day);
  }

  CalendarDate addMonths(int months) {
    final first = DateTime.utc(year, month + months, 1);
    return CalendarDate(first.year, first.month, 1);
  }

  /// Whole days from [other] to this date.
  int differenceInDays(CalendarDate other) =>
      utcDateTime.difference(other.utcDateTime).inDays;

  bool isSameDay(CalendarDate other) =>
      year == other.year && month == other.month && day == other.day;

  bool isBefore(CalendarDate other) => compareTo(other) < 0;
  bool isAfter(CalendarDate other) => compareTo(other) > 0;

  /// ISO-8601 date key, e.g. `2026-12-22`.
  String get iso =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';

  @override
  int compareTo(CalendarDate other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) =>
      other is CalendarDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => iso;
}
