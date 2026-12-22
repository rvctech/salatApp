import '../../../core/utils/calendar_date.dart';
import 'prayer_calculation.dart';

/// Builds deterministic cache keys for calculated prayer days.
///
/// A cached timetable is only valid for the exact combination of date,
/// coordinates, time zone and calculation settings that produced it. Every
/// one of those inputs is therefore part of the key.
class PrayerCacheKey {
  const PrayerCacheKey._();

  static const String schemaVersion = 'v1';

  static String build({
    required CalendarDate date,
    required double latitude,
    required double longitude,
    required String timeZoneId,
    required PrayerCalculationConfig config,
    required String engineVersion,
    String? countryCode,
  }) {
    final lat = latitude.toStringAsFixed(5);
    final lon = longitude.toStringAsFixed(5);
    final adjustments = config.adjustments.cacheToken;
    final country = (countryCode ?? '').toUpperCase();
    return [
      schemaVersion,
      engineVersion,
      date.iso,
      lat,
      lon,
      timeZoneId,
      config.methodId,
      config.asrMethod.name,
      config.highLatitudeRule.name,
      adjustments,
      country,
    ].join('|');
  }
}
