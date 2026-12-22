import 'package:flutter/foundation.dart';
import 'package:timezone/timezone.dart' as tz;

import 'prayer.dart';
import 'prayer_day.dart';

/// The upcoming prayer and the window leading up to it, used for the
/// countdown and progress bar on Home.
@immutable
class NextPrayerInfo {
  const NextPrayerInfo({
    required this.prayer,
    required this.time,
    required this.previousTime,
    required this.previousPrayer,
    required this.isTomorrow,
  });

  final Prayer prayer;
  final tz.TZDateTime time;

  /// Start of the interval used for the progress bar (the previous salah).
  final tz.TZDateTime previousTime;
  final Prayer? previousPrayer;

  /// True when the next prayer falls on the following calendar day.
  final bool isTomorrow;

  Duration remainingFrom(DateTime now) {
    final remaining = time.difference(now);
    return remaining.isNegative ? Duration.zero : remaining;
  }

  /// Progress through the current interval, clamped to `[0, 1]`.
  double progressAt(DateTime now) {
    final total = time.millisecondsSinceEpoch -
        previousTime.millisecondsSinceEpoch;
    if (total <= 0) return 0;
    final elapsed = now.millisecondsSinceEpoch -
        previousTime.millisecondsSinceEpoch;
    return (elapsed / total).clamp(0.0, 1.0);
  }

  @override
  String toString() =>
      'NextPrayerInfo(${prayer.displayName}, $time, tomorrow: $isTomorrow)';
}

/// Finds the next salah (never Sunrise) after [now].
///
/// [now] may be in any time zone; comparisons are instant-based. [today] and
/// [tomorrow] should be the prayer days for the active location's local date.
NextPrayerInfo? resolveNextPrayer({
  required PrayerDay today,
  PrayerDay? tomorrow,
  PrayerDay? yesterday,
  required DateTime now,
}) {
  tz.TZDateTime? previousSalahBefore(tz.TZDateTime moment) {
    tz.TZDateTime? best;
    for (final prayer in Prayer.salahPrayers) {
      final time = today.timeFor(prayer);
      if (time == null) continue;
      if (!time.isBefore(moment)) continue;
      if (best == null || time.isAfter(best)) best = time;
    }
    return best;
  }

  for (final prayer in Prayer.salahPrayers) {
    final time = today.timeFor(prayer);
    if (time == null || !time.isAfter(now)) continue;

    final previous = previousSalahBefore(time);
    if (previous != null) {
      final previousPrayer = Prayer.salahPrayers.firstWhere(
        (candidate) => today.timeFor(candidate) == previous,
        orElse: () => prayer,
      );
      return NextPrayerInfo(
        prayer: prayer,
        time: time,
        previousTime: previous,
        previousPrayer: previousPrayer,
        isTomorrow: false,
      );
    }

    // Before today's first available prayer: the window started at yesterday's
    // Isha (or, failing that, a few hours before Fajr so the bar is usable).
    final fallback = yesterday?.isha ??
        time.subtract(const Duration(hours: 6));
    return NextPrayerInfo(
      prayer: prayer,
      time: time,
      previousTime: fallback,
      previousPrayer: yesterday?.isha != null ? Prayer.isha : null,
      isTomorrow: false,
    );
  }

  // Nothing left today: look at tomorrow's prayers (normally Fajr).
  if (tomorrow != null) {
    final lastToday = today.isha ?? today.maghrib;
    for (final prayer in Prayer.salahPrayers) {
      final time = tomorrow.timeFor(prayer);
      if (time == null) continue;
      return NextPrayerInfo(
        prayer: prayer,
        time: time,
        previousTime: lastToday ??
            time.subtract(const Duration(hours: 6)),
        previousPrayer: today.isha != null
            ? Prayer.isha
            : (today.maghrib != null ? Prayer.maghrib : null),
        isTomorrow: true,
      );
    }
  }

  return null;
}
