import 'package:hijri/hijri_calendar.dart';
import 'package:prayer_time_plus/prayer_time_plus.dart' as ptp;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/utils/calendar_date.dart';
import 'calculation_method.dart';
import 'prayer_calculation.dart';
import 'prayer_day.dart';

/// Everything needed to calculate one day of prayer times.
class CalculationRequest {
  const CalculationRequest({
    required this.latitude,
    required this.longitude,
    required this.date,
    required this.timeZoneId,
    required this.config,
    this.countryCode,
  });

  final double latitude;
  final double longitude;
  final CalendarDate date;
  final String timeZoneId;
  final PrayerCalculationConfig config;

  /// ISO-3166 alpha-2 code, used by a few method-specific rules.
  final String? countryCode;
}

/// Replaceable prayer-time calculation provider.
///
/// The rest of the app only depends on this interface, so the underlying
/// engine can be corrected or swapped without touching any UI or storage.
abstract interface class PrayerCalculator {
  /// Human-readable engine identifier included in cache keys.
  String get engineVersion;

  PrayerDay calculate(CalculationRequest request);
}

/// Default offline implementation backed by the pure-Dart
/// `prayer_time_plus` astronomical engine (no network, no platform channels).
class PrayerTimePlusCalculator implements PrayerCalculator {
  const PrayerTimePlusCalculator();

  @override
  String get engineVersion => 'prayer_time_plus-0.3.0';

  @override
  PrayerDay calculate(CalculationRequest request) {
    final zone = tz.getLocation(request.timeZoneId);
    final date = request.date;

    // Use the UTC offset in effect at local noon of the target day, so DST
    // transitions are respected on the date they occur.
    final localNoon = tz.TZDateTime(zone, date.year, date.month, date.day, 12);
    final utcOffset = localNoon.timeZoneOffset;

    final method = calculationMethodById(request.config.methodId);
    final params = method.preset.getParameters();
    params.madhab = request.config.asrMethod == AsrMethod.hanafi
        ? ptp.Madhab.hanafi
        : ptp.Madhab.shafi;
    params.highLatitudeRule = request.config.highLatitudeRule.preset;
    // Umm al-Qura lengthens Isha during Ramadan for locations in Saudi Arabia.
    // The engine only consults this flag for that method, so compute the
    // Hijri month of the target date (independent of the user's display offset).
    params.isRamadan =
        HijriCalendar.fromDate(DateTime(date.year, date.month, date.day)).hMonth ==
        9;
    params.adjustments.fajr = request.config.adjustments.fajr;
    params.adjustments.sunrise = request.config.adjustments.sunrise;
    params.adjustments.dhuhr = request.config.adjustments.dhuhr;
    params.adjustments.asr = request.config.adjustments.asr;
    params.adjustments.maghrib = request.config.adjustments.maghrib;
    params.adjustments.isha = request.config.adjustments.isha;

    final computed = ptp.PrayerTimes(
      ptp.Coordinates(request.latitude, request.longitude),
      ptp.DateComponents(date.year, date.month, date.day),
      params,
      utcOffset: utcOffset,
      countryCode: (request.countryCode ?? '').toUpperCase(),
    );

    tz.TZDateTime? toZoned(DateTime? wallClock) {
      if (wallClock == null) return null;
      // The engine returns local wall-clock fields. Re-attach the location's
      // time zone so the result is an unambiguous instant that survives DST.
      return tz.TZDateTime(
        zone,
        wallClock.year,
        wallClock.month,
        wallClock.day,
        wallClock.hour,
        wallClock.minute,
        wallClock.second,
      );
    }

    return PrayerDay(
      date: date,
      timeZoneId: request.timeZoneId,
      fajr: toZoned(computed.fajr),
      sunrise: toZoned(computed.sunrise),
      dhuhr: toZoned(computed.dhuhr),
      asr: toZoned(computed.asr),
      sunset: toZoned(computed.sunset),
      maghrib: toZoned(computed.maghrib),
      isha: toZoned(computed.isha),
    );
  }
}
