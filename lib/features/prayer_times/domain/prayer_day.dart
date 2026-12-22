import 'package:flutter/foundation.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/utils/calendar_date.dart';
import 'prayer.dart';

/// Calculated prayer times for one local calendar day at one location.
///
/// Values are `TZDateTime` instances in the location's time zone. A value is
/// null only when the sun never reaches the required angle and the chosen
/// high-latitude rule leaves it undefined.
@immutable
class PrayerDay {
  const PrayerDay({
    required this.date,
    required this.timeZoneId,
    this.fajr,
    this.sunrise,
    this.dhuhr,
    this.asr,
    this.sunset,
    this.maghrib,
    this.isha,
  });

  final CalendarDate date;
  final String timeZoneId;
  final tz.TZDateTime? fajr;
  final tz.TZDateTime? sunrise;
  final tz.TZDateTime? dhuhr;
  final tz.TZDateTime? asr;

  /// Internal reference value (sunset). Maghrib usually equals this.
  final tz.TZDateTime? sunset;
  final tz.TZDateTime? maghrib;
  final tz.TZDateTime? isha;

  tz.TZDateTime? timeFor(Prayer prayer) => switch (prayer) {
    Prayer.fajr => fajr,
    Prayer.sunrise => sunrise,
    Prayer.dhuhr => dhuhr,
    Prayer.asr => asr,
    Prayer.maghrib => maghrib,
    Prayer.isha => isha,
  };

  bool get hasAnyTime =>
      fajr != null ||
      sunrise != null ||
      dhuhr != null ||
      asr != null ||
      maghrib != null ||
      isha != null;

  /// Wall-clock time used for display of the given prayer's local date.
  DateTime get localNoon => tz.TZDateTime(
    tz.getLocation(timeZoneId),
    date.year,
    date.month,
    date.day,
    12,
  );

  Map<String, dynamic> toJson() => {
    'date': date.iso,
    'timeZoneId': timeZoneId,
    'times': {
      for (final prayer in Prayer.values)
        prayer.key: timeFor(prayer)?.millisecondsSinceEpoch,
    },
    'sunset': sunset?.millisecondsSinceEpoch,
  };

  /// Rebuilds a cached day. Returns null if the payload is malformed or the
  /// stored time zone is no longer known.
  static PrayerDay? fromJson(Map<String, dynamic> json) {
    try {
      final date = CalendarDate.fromIso(json['date'] as String);
      final timeZoneId = json['timeZoneId'] as String;
      final location = tz.getLocation(timeZoneId);
      final times = (json['times'] as Map).cast<String, dynamic>();

      tz.TZDateTime? read(String key) {
        final value = times[key];
        if (value is! num) return null;
        return tz.TZDateTime.from(
          DateTime.fromMillisecondsSinceEpoch(value.toInt(), isUtc: true),
          location,
        );
      }

      final sunsetValue = json['sunset'];
      return PrayerDay(
        date: date,
        timeZoneId: timeZoneId,
        fajr: read(Prayer.fajr.key),
        sunrise: read(Prayer.sunrise.key),
        dhuhr: read(Prayer.dhuhr.key),
        asr: read(Prayer.asr.key),
        maghrib: read(Prayer.maghrib.key),
        isha: read(Prayer.isha.key),
        sunset: sunsetValue is num
            ? tz.TZDateTime.from(
                DateTime.fromMillisecondsSinceEpoch(
                  sunsetValue.toInt(),
                  isUtc: true,
                ),
                location,
              )
            : null,
      );
    } catch (_) {
      return null;
    }
  }
}
