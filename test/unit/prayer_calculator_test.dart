import 'package:flutter_test/flutter_test.dart';
import 'package:salat/core/utils/calendar_date.dart';
import 'package:salat/features/prayer_times/domain/prayer_calculator.dart';
import 'package:salat/features/prayer_times/domain/prayer_calculation.dart';
import 'package:salat/features/prayer_times/domain/prayer_day.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// Reference values captured from the Aladhan API during development
/// (https://api.aladhan.com/v1/timings) for cross-checking the offline engine.
/// Times are local wall-clock (hour, minute) rounded down to the minute.
class _Reference {
  const _Reference({
    required this.label,
    required this.latitude,
    required this.longitude,
    required this.timeZoneId,
    required this.date,
    required this.methodId,
    required this.asr,
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asrTime,
    required this.maghrib,
    required this.isha,
    this.countryCode,
    this.highLatitudeRule = HighLatitudeRuleOption.automatic,
  });

  final String label;
  final double latitude;
  final double longitude;
  final String timeZoneId;
  final CalendarDate date;
  final String methodId;
  final AsrMethod asr;
  final String fajr;
  final String sunrise;
  final String dhuhr;
  final String asrTime;
  final String maghrib;
  final String isha;
  final String? countryCode;
  final HighLatitudeRuleOption highLatitudeRule;
}

const _references = [
  _Reference(
    label: 'Nairobi 2026-12-22 MWL',
    latitude: -1.2921,
    longitude: 36.8219,
    timeZoneId: 'Africa/Nairobi',
    date: CalendarDate(2026, 12, 22),
    methodId: 'mwl',
    asr: AsrMethod.standard,
    fajr: '05:10',
    sunrise: '06:25',
    dhuhr: '12:31',
    asrTime: '15:57',
    maghrib: '18:37',
    isha: '19:48',
    countryCode: 'KE',
  ),
  _Reference(
    label: 'Nairobi 2026-06-21 MWL',
    latitude: -1.2921,
    longitude: 36.8219,
    timeZoneId: 'Africa/Nairobi',
    date: CalendarDate(2026, 6, 21),
    methodId: 'mwl',
    asr: AsrMethod.standard,
    fajr: '05:18',
    sunrise: '06:33',
    dhuhr: '12:35',
    asrTime: '16:00',
    maghrib: '18:36',
    isha: '19:47',
    countryCode: 'KE',
  ),
  _Reference(
    label: 'Nairobi 2026-12-22 MWL Hanafi',
    latitude: -1.2921,
    longitude: 36.8219,
    timeZoneId: 'Africa/Nairobi',
    date: CalendarDate(2026, 12, 22),
    methodId: 'mwl',
    asr: AsrMethod.hanafi,
    fajr: '05:10',
    sunrise: '06:25',
    dhuhr: '12:31',
    asrTime: '16:55',
    maghrib: '18:37',
    isha: '19:48',
    countryCode: 'KE',
  ),
  _Reference(
    label: 'London 2026-06-21 MWL',
    latitude: 51.5074,
    longitude: -0.1278,
    timeZoneId: 'Europe/London',
    date: CalendarDate(2026, 6, 21),
    methodId: 'mwl',
    asr: AsrMethod.standard,
    fajr: '02:31',
    sunrise: '04:43',
    dhuhr: '13:02',
    asrTime: '17:25',
    maghrib: '21:22',
    isha: '23:27',
    countryCode: 'GB',
    // Aladhan applies the angle-based (angle ÷ 60 of the night) high-latitude
    // rule by default; select the equivalent rule for this fixture.
    highLatitudeRule: HighLatitudeRuleOption.twilightAngle,
  ),
  _Reference(
    label: 'London 2026-12-21 MWL',
    latitude: 51.5074,
    longitude: -0.1278,
    timeZoneId: 'Europe/London',
    date: CalendarDate(2026, 12, 21),
    methodId: 'mwl',
    asr: AsrMethod.standard,
    fajr: '05:59',
    sunrise: '08:04',
    dhuhr: '11:59',
    asrTime: '13:38',
    maghrib: '15:53',
    isha: '17:51',
    countryCode: 'GB',
  ),
  _Reference(
    label: 'New York 2026-03-08 ISNA (DST start)',
    latitude: 40.7128,
    longitude: -74.0060,
    timeZoneId: 'America/New_York',
    date: CalendarDate(2026, 3, 8),
    methodId: 'isna',
    asr: AsrMethod.standard,
    fajr: '06:04',
    sunrise: '07:19',
    dhuhr: '13:07',
    asrTime: '16:21',
    maghrib: '18:55',
    isha: '20:10',
    countryCode: 'US',
  ),
  _Reference(
    label: 'Karachi 2026-08-15 Karachi',
    latitude: 24.8607,
    longitude: 67.0011,
    timeZoneId: 'Asia/Karachi',
    date: CalendarDate(2026, 8, 15),
    methodId: 'karachi',
    asr: AsrMethod.standard,
    fajr: '04:45',
    sunrise: '06:06',
    dhuhr: '12:37',
    asrTime: '16:05',
    maghrib: '19:07',
    isha: '20:28',
    countryCode: 'PK',
  ),
  _Reference(
    label: 'Makkah 2026-03-01 Umm al-Qura (Ramadan)',
    latitude: 21.4225,
    longitude: 39.8262,
    timeZoneId: 'Asia/Riyadh',
    date: CalendarDate(2026, 3, 1),
    methodId: 'makkah',
    asr: AsrMethod.standard,
    fajr: '05:25',
    sunrise: '06:41',
    dhuhr: '12:33',
    asrTime: '15:54',
    maghrib: '18:25',
    isha: '20:25',
    countryCode: 'SA',
  ),
  _Reference(
    label: 'Sydney 2026-12-21 MWL',
    latitude: -33.8688,
    longitude: 151.2093,
    timeZoneId: 'Australia/Sydney',
    date: CalendarDate(2026, 12, 21),
    methodId: 'mwl',
    asr: AsrMethod.standard,
    fajr: '03:56',
    sunrise: '05:41',
    dhuhr: '12:53',
    asrTime: '16:38',
    maghrib: '20:05',
    isha: '21:43',
    countryCode: 'AU',
  ),
  _Reference(
    label: 'Istanbul 2026-05-15 Diyanet',
    latitude: 41.0082,
    longitude: 28.9784,
    timeZoneId: 'Europe/Istanbul',
    date: CalendarDate(2026, 5, 15),
    methodId: 'turkey',
    asr: AsrMethod.standard,
    fajr: '03:53',
    sunrise: '05:39',
    dhuhr: '13:05',
    asrTime: '17:00',
    maghrib: '20:22',
    isha: '22:01',
    countryCode: 'TR',
  ),
];

String _hhmm(DateTime? time) =>
    '${time!.hour.toString().padLeft(2, '0')}:'
    '${time.minute.toString().padLeft(2, '0')}';

int _minutesOfDay(String value) {
  final parts = value.split(':');
  return int.parse(parts[0]) * 60 + int.parse(parts[1]);
}

int _minutesBetween(String a, String b) =>
    (_minutesOfDay(a) - _minutesOfDay(b)).abs();

void main() {
  setUpAll(tzdata.initializeTimeZones);

  const calculator = PrayerTimePlusCalculator();

  group('PrayerTimePlusCalculator vs reference fixtures', () {
    for (final reference in _references) {
      test(reference.label, () {
        final day = calculator.calculate(
          CalculationRequest(
            latitude: reference.latitude,
            longitude: reference.longitude,
            date: reference.date,
            timeZoneId: reference.timeZoneId,
            countryCode: reference.countryCode,
            config: PrayerCalculationConfig(
              methodId: reference.methodId,
              asrMethod: reference.asr,
              highLatitudeRule: reference.highLatitudeRule,
            ),
          ),
        );

        final expected = {
          'fajr': reference.fajr,
          'sunrise': reference.sunrise,
          'dhuhr': reference.dhuhr,
          'asr': reference.asrTime,
          'maghrib': reference.maghrib,
          'isha': reference.isha,
        };
        final actual = {
          'fajr': _hhmm(day.fajr),
          'sunrise': _hhmm(day.sunrise),
          'dhuhr': _hhmm(day.dhuhr),
          'asr': _hhmm(day.asr),
          'maghrib': _hhmm(day.maghrib),
          'isha': _hhmm(day.isha),
        };

        // Reference caching rounds; allow the documented tolerance of
        // ±2 minutes, and ±3 minutes for Dhuhr where authorities add a
        // safety minute after solar noon.
        for (final entry in expected.entries) {
          final tolerance = entry.key == 'dhuhr' ? 3 : 2;
          final diff = _minutesBetween(entry.value, actual[entry.key]!);
          expect(
            diff,
            lessThanOrEqualTo(tolerance),
            reason:
                '${reference.label}: ${entry.key} expected ${entry.value}, '
                'got ${actual[entry.key]}',
          );
        }

        // Local calendar date and timezone must be preserved.
        expect(day.fajr!.year, reference.date.year);
        expect(day.fajr!.month, reference.date.month);
        expect(day.fajr!.day, reference.date.day);
        expect(day.timeZoneId, reference.timeZoneId);
      });
    }
  });

  test('Ramadan rule: Umm al-Qura Isha shifts 30 minutes in Ramadan (SA)', () {
    final ramadan = calculator.calculate(
      CalculationRequest(
        latitude: 21.4225,
        longitude: 39.8262,
        date: CalendarDate(2026, 3, 1),
        timeZoneId: 'Asia/Riyadh',
        countryCode: 'SA',
        config: const PrayerCalculationConfig(methodId: 'makkah'),
      ),
    );
    final afterRamadan = calculator.calculate(
      CalculationRequest(
        latitude: 21.4225,
        longitude: 39.8262,
        date: CalendarDate(2026, 4, 1),
        timeZoneId: 'Asia/Riyadh',
        countryCode: 'SA',
        config: const PrayerCalculationConfig(methodId: 'makkah'),
      ),
    );
    final ramadanGap = ramadan.isha!.difference(ramadan.maghrib!).inMinutes;
    final normalGap =
        afterRamadan.isha!.difference(afterRamadan.maghrib!).inMinutes;
    expect(ramadanGap, 120);
    expect(normalGap, 90);
  });

  test('Per-prayer adjustments shift times by the configured minutes', () {
    final base = calculator.calculate(
      CalculationRequest(
        latitude: -1.2921,
        longitude: 36.8219,
        date: CalendarDate(2026, 12, 22),
        timeZoneId: 'Africa/Nairobi',
        config: const PrayerCalculationConfig(),
      ),
    );
    final adjusted = calculator.calculate(
      CalculationRequest(
        latitude: -1.2921,
        longitude: 36.8219,
        date: CalendarDate(2026, 12, 22),
        timeZoneId: 'Africa/Nairobi',
        config: const PrayerCalculationConfig(
          adjustments: PrayerAdjustments(
            fajr: 3,
            dhuhr: -2,
            asr: 5,
            maghrib: -1,
            isha: 4,
          ),
        ),
      ),
    );

    expect(adjusted.fajr!.difference(base.fajr!).inMinutes, 3);
    expect(adjusted.dhuhr!.difference(base.dhuhr!).inMinutes, -2);
    expect(adjusted.asr!.difference(base.asr!).inMinutes, 5);
    expect(adjusted.maghrib!.difference(base.maghrib!).inMinutes, -1);
    expect(adjusted.isha!.difference(base.isha!).inMinutes, 4);
  });

  test('High-latitude rule none returns nulls when twilight is undefined', () {
    final day = calculator.calculate(
      CalculationRequest(
        latitude: 69.6492, // Tromsø, Norway — midnight sun in June
        longitude: 18.9553,
        date: CalendarDate(2026, 6, 21),
        timeZoneId: 'Europe/Oslo',
        config: const PrayerCalculationConfig(
          highLatitudeRule: HighLatitudeRuleOption.none,
        ),
      ),
    );
    expect(day.fajr, isNull);
    expect(day.isha, isNull);
    // Midnight sun: the sun never rises or sets on this date either.
    expect(day.sunrise, isNull);
    expect(day.maghrib, isNull);
    expect(day.dhuhr, isNotNull);
  });

  test('Automatic high-latitude rule falls back to one-seventh of the night', () {
    // London on the summer solstice: the sun never reaches 18° below the
    // horizon, so the seventh-of-the-night fallback applies.
    final day = calculator.calculate(
      CalculationRequest(
        latitude: 51.5074,
        longitude: -0.1278,
        date: CalendarDate(2026, 6, 21),
        timeZoneId: 'Europe/London',
        countryCode: 'GB',
        config: const PrayerCalculationConfig(methodId: 'mwl'),
      ),
    );
    // The night runs from Maghrib to the next morning's Sunrise.
    final nightMinutes = day.sunrise!
        .add(const Duration(days: 1))
        .difference(day.maghrib!)
        .inMinutes;
    expect(day.fajr, isNotNull);
    expect(day.isha, isNotNull);
    expect(nightMinutes, greaterThan(0));
    final fajrLead = day.sunrise!.difference(day.fajr!).inMinutes;
    final ishaLead = day.isha!.difference(day.maghrib!).inMinutes;
    // One seventh of the night, allowing for rounding.
    expect((fajrLead - nightMinutes / 7).abs(), lessThanOrEqualTo(2));
    expect((ishaLead - nightMinutes / 7).abs(), lessThanOrEqualTo(2));
  });

  test('High-latitude automatic rule provides fallback times at high latitude', () {
    final day = calculator.calculate(
      CalculationRequest(
        latitude: 59.3293, // Stockholm
        longitude: 18.0686,
        date: CalendarDate(2026, 6, 21),
        timeZoneId: 'Europe/Stockholm',
        config: const PrayerCalculationConfig(
          highLatitudeRule: HighLatitudeRuleOption.automatic,
        ),
      ),
    );
    expect(day.fajr, isNotNull);
    expect(day.isha, isNotNull);
    expect(day.fajr!.isBefore(day.sunrise!), isTrue);
    expect(day.isha!.isAfter(day.maghrib!), isTrue);
  });

  test('Daylight-saving offset is resolved for the target date', () {
    PrayerDay dayOn(int month, int day) => calculator.calculate(
      CalculationRequest(
        latitude: 40.7128,
        longitude: -74.0060,
        date: CalendarDate(2026, month, day),
        timeZoneId: 'America/New_York',
        config: const PrayerCalculationConfig(methodId: 'isna'),
      ),
    );

    final winter = dayOn(1, 15);
    final summer = dayOn(7, 15);
    expect(winter.dhuhr!.timeZoneOffset, const Duration(hours: -5));
    expect(summer.dhuhr!.timeZoneOffset, const Duration(hours: -4));
    // Solar noon in local clock time differs by about an hour due to DST.
    expect(winter.dhuhr!.hour, 12);
    expect(summer.dhuhr!.hour, 13);
  });
}
