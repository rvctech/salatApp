import 'package:flutter/foundation.dart';

import '../../../core/l10n/app_language.dart';
import '../../../core/utils/calendar_date.dart';
import '../../islamic_calendar/domain/hijri_calendar_service.dart';
import '../../prayer_times/domain/prayer.dart';

/// Completion state of the five daily prayers for one day (used in the
/// last-7-days grid).
@immutable
class TrackerDay {
  const TrackerDay({
    required this.date,
    required this.doneCount,
    required this.isToday,
  });

  final CalendarDate date;
  final int doneCount;
  final bool isToday;

  bool get complete => doneCount == Prayer.salahPrayers.length;

  /// Single-letter weekday label, e.g. `M` for Monday.
  String get weekdayInitial {
    if (currentAppLanguage.isArabic) {
      return switch (date.weekday) {
        DateTime.monday => 'ن',
        DateTime.tuesday => 'ث',
        DateTime.wednesday => 'ر',
        DateTime.thursday => 'خ',
        DateTime.friday => 'ج',
        DateTime.saturday => 'س',
        _ => 'ح',
      };
    }
    return switch (date.weekday) {
      DateTime.monday => 'M',
      DateTime.tuesday => 'T',
      DateTime.wednesday => 'W',
      DateTime.thursday => 'T',
      DateTime.friday => 'F',
      DateTime.saturday => 'S',
      _ => 'S',
    };
  }
}

/// State of today's Prayer Tracker plus the trailing week and streak.
@immutable
class PrayerTrackerState {
  const PrayerTrackerState({
    required this.date,
    required this.done,
    required this.lastSevenDays,
    required this.streak,
  });

  final CalendarDate date;

  /// Completion flags for the five salah prayers today.
  final Map<Prayer, bool> done;

  /// Seven days ending with [date], oldest first.
  final List<TrackerDay> lastSevenDays;

  /// Consecutive days with all five prayers marked done, ending today when
  /// today is complete, otherwise ending yesterday.
  final int streak;

  bool isDone(Prayer prayer) => done[prayer] ?? false;

  int get doneCount =>
      Prayer.salahPrayers.where((prayer) => done[prayer] ?? false).length;

  bool get isComplete => doneCount == Prayer.salahPrayers.length;
}

/// Counts consecutive complete days. A day counts only when all five prayers
/// are marked done. Today counts once it is complete; otherwise the streak is
/// anchored on yesterday so an in-progress day never breaks the chain.
int prayerStreak({
  required CalendarDate today,
  required bool Function(CalendarDate day) isComplete,
  int maxLookback = 3650,
}) {
  var day = isComplete(today) ? today : today.addDays(-1);
  var streak = 0;
  while (streak < maxLookback && isComplete(day)) {
    streak++;
    day = day.addDays(-1);
  }
  return streak;
}

/// Builds the trailing seven-day list ending at [today].
List<TrackerDay> lastSevenTrackerDays({
  required CalendarDate today,
  required int Function(CalendarDate day) doneCountFor,
}) {
  final days = <TrackerDay>[];
  for (var offset = -6; offset <= 0; offset++) {
    final day = today.addDays(offset);
    days.add(
      TrackerDay(
        date: day,
        doneCount: doneCountFor(day),
        isToday: offset == 0,
      ),
    );
  }
  return days;
}

/// Whether a Ramadan fast was kept or missed on a day.
enum FastingStatus {
  kept('kept', 'Fasted today'),
  missed('missed', 'Missed');

  const FastingStatus(this.id, this.label);
  final String id;
  final String label;

  static FastingStatus? fromId(String? id) {
    for (final value in FastingStatus.values) {
      if (value.id == id) return value;
    }
    return null;
  }
}

/// The days of Ramadan for the Hijri year that [today] falls in.
@immutable
class RamadanRange {
  const RamadanRange({required this.start, required this.end});

  final CalendarDate start;
  final CalendarDate end;

  List<CalendarDate> get dates {
    final result = <CalendarDate>[];
    var day = start;
    while (!day.isAfter(end)) {
      result.add(day);
      day = day.addDays(1);
    }
    return result;
  }
}

/// Returns the Ramadan range when [today] (after applying the user's Hijri
/// offset) falls in Ramadan, otherwise null. Used to show the Fasting Tracker
/// only during Ramadan.
RamadanRange? ramadanRangeFor(
  CalendarDate today, {
  int offsetDays = 0,
  HijriCalendarService service = const HijriCalendarService(),
}) {
  final hijri = service.hijriFor(today, offsetDays: offsetDays);
  if (hijri == null || hijri.month != 9) return null;

  bool sameRamadan(CalendarDate date) {
    final h = service.hijriFor(date, offsetDays: offsetDays);
    return h != null && h.year == hijri.year && h.month == 9;
  }

  var start = today;
  while (sameRamadan(start.addDays(-1))) {
    start = start.addDays(-1);
  }
  var end = today;
  while (sameRamadan(end.addDays(1))) {
    end = end.addDays(1);
  }
  return RamadanRange(start: start, end: end);
}
