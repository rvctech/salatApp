import 'package:flutter_test/flutter_test.dart';
import 'package:salat/core/utils/calendar_date.dart';
import 'package:salat/features/prayer_times/domain/prayer.dart';
import 'package:salat/features/prayer_times/domain/prayer_calculation.dart';
import 'package:salat/features/prayer_times/domain/prayer_day.dart';
import 'package:salat/features/prayer_times/domain/timetable_share.dart';
import 'package:salat/features/settings/domain/app_settings.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  late tz.Location nairobi;

  setUpAll(() {
    tzdata.initializeTimeZones();
    nairobi = tz.getLocation('Africa/Nairobi');
  });

  final date = const CalendarDate(2026, 12, 22);
  tz.TZDateTime at(CalendarDate d, int hour, int minute) =>
      tz.TZDateTime(nairobi, d.year, d.month, d.day, hour, minute);

  PrayerDay makeDay(CalendarDate d, {bool withFajr = true}) => PrayerDay(
    date: d,
    timeZoneId: 'Africa/Nairobi',
    fajr: withFajr ? at(d, 5, 2) : null,
    sunrise: at(d, 6, 15),
    dhuhr: at(d, 12, 24),
    asr: at(d, 15, 36),
    sunset: at(d, 18, 35),
    maghrib: at(d, 18, 35),
    isha: at(d, 19, 44),
  );

  const defaultConfig = PrayerCalculationConfig();
  final adjustedConfig = const PrayerCalculationConfig(
    methodId: 'isna',
    asrMethod: AsrMethod.hanafi,
    adjustments: PrayerAdjustments(fajr: 2),
  );

  group('buildMonthlyShareText', () {
    test('includes header, method and one line per day', () {
      final days = [makeDay(date), makeDay(date.addDays(1), withFajr: false)];
      final text = buildMonthlyShareText(
        locationName: 'Nairobi, Kenya',
        year: 2026,
        month: 12,
        days: days,
        config: defaultConfig,
        use24Hour: false,
        showSunrise: true,
      );
      expect(text, startsWith('Salat — Prayer Times\nNairobi, Kenya\nDecember 2026\n'));
      expect(text, contains('Muslim World League (Fajr 18° · Isha 17°) · Standard Asr'));
      expect(text, isNot(contains('Includes per-prayer minute adjustments.')));
      expect(
        text,
        contains('Tue 22: Fajr 5:02 AM · Sunrise 6:15 AM · Dhuhr 12:24 PM · '
            'Asr 3:36 PM · Maghrib 6:35 PM · Isha 7:44 PM'),
      );
      expect(
        text,
        contains('Wed 23: Fajr — · Sunrise 6:15 AM · Dhuhr 12:24 PM · '
            'Asr 3:36 PM · Maghrib 6:35 PM · Isha 7:44 PM'),
      );
      expect(text, endsWith('mosque where it differs.'));
    });

    test('24-hour format, Hanafi Asr and adjustment notice', () {
      final text = buildMonthlyShareText(
        locationName: 'Nairobi, Kenya',
        year: 2026,
        month: 12,
        days: [makeDay(date)],
        config: adjustedConfig,
        use24Hour: true,
        showSunrise: true,
      );
      expect(text, contains('ISNA (North America) (Fajr 15° · Isha 15°) · Hanafi Asr'));
      expect(text, contains('Includes per-prayer minute adjustments.'));
      expect(
        text,
        contains('Tue 22: Fajr 05:02 · Sunrise 06:15 · Dhuhr 12:24 · '
            'Asr 15:36 · Maghrib 18:35 · Isha 19:44'),
      );
    });

    test('hides sunrise when disabled', () {
      final text = buildMonthlyShareText(
        locationName: 'Nairobi, Kenya',
        year: 2026,
        month: 12,
        days: [makeDay(date)],
        config: defaultConfig,
        use24Hour: true,
        showSunrise: false,
      );
      expect(text, isNot(contains('Sunrise')));
      expect(
        text,
        contains('Tue 22: Fajr 05:02 · Dhuhr 12:24 · Asr 15:36 · Maghrib 18:35 · Isha 19:44'),
      );
    });

    test('can omit the header and footer for embedding', () {
      final text = buildMonthlyShareText(
        locationName: 'Nairobi, Kenya',
        year: 2026,
        month: 12,
        days: [makeDay(date)],
        config: defaultConfig,
        use24Hour: true,
        showSunrise: false,
        includeHeader: false,
      );
      expect(text, isNot(contains('Salat — Prayer Times')));
      expect(text, isNot(contains('Calculated offline')));
      expect(text, startsWith('Tue 22: Fajr 05:02'));
    });

    test('unknown method ids fall back to the default method label', () {
      final text = buildMonthlyShareText(
        locationName: 'Home',
        year: 2026,
        month: 12,
        days: const [],
        config: const PrayerCalculationConfig(methodId: 'made-up'),
        use24Hour: true,
        showSunrise: true,
      );
      expect(text, contains('Muslim World League'));
    });
  });

  group('buildDayShareText', () {
    test('includes dates, Hijri date, all prayers and footer', () {
      final text = buildDayShareText(
        locationName: 'Nairobi, Kenya',
        day: makeDay(date),
        config: defaultConfig,
        use24Hour: false,
        showSunrise: true,
        hijriOffset: 0,
      );
      expect(text, contains('Salat — Prayer Times'));
      expect(text, contains('Nairobi, Kenya'));
      expect(text, contains('Tuesday, 22 December 2026'));
      expect(text, contains('13 Rajab 1448 AH'));
      expect(text, contains('Muslim World League · Standard Asr'));
      expect(text, contains('Fajr: 5:02 AM'));
      expect(text, contains('Sunrise (not a salah): 6:15 AM'));
      expect(text, contains('Dhuhr: 12:24 PM'));
      expect(text, contains('Asr: 3:36 PM'));
      expect(text, contains('Maghrib: 6:35 PM'));
      expect(text, contains('Isha: 7:44 PM'));
      expect(text, isNot(contains('Qibla')));
      expect(text, endsWith('Calculated offline on-device with Salat.\n'));
    });

    test('applies Hijri offset, 24-hour format, sunrise toggle and Qibla line', () {
      final text = buildDayShareText(
        locationName: 'Nairobi, Kenya',
        day: makeDay(date, withFajr: false),
        config: adjustedConfig,
        use24Hour: true,
        showSunrise: false,
        hijriOffset: 1,
        qiblaLine: shareQiblaLine(latitude: -1.2921, longitude: 36.8219),
      );
      expect(text, contains('14 Rajab 1448 AH'));
      expect(text, contains('ISNA (North America) · Hanafi Asr'));
      expect(text, contains('Fajr: —'));
      expect(text, isNot(contains('Sunrise')));
      expect(text, contains('Dhuhr: 12:24'));
      expect(text, contains('Asr: 15:36'));
      expect(text, contains('Qibla from true north: 7.2° (North, slightly east)'));
    });

    test('ignores an empty Qibla line', () {
      final text = buildDayShareText(
        locationName: 'Nairobi',
        day: makeDay(date),
        config: defaultConfig,
        use24Hour: false,
        showSunrise: true,
        hijriOffset: 0,
        qiblaLine: '',
      );
      expect(text, isNot(contains('Qibla')));
    });
  });

  group('share helpers', () {
    test('shareQiblaLine formats bearing and words', () {
      final line = shareQiblaLine(latitude: 51.5074, longitude: -0.1278);
      expect(line, 'Qibla from true north: 119.0° (South-east)');
      expect(shareQiblaLine(latitude: -4.0435, longitude: 39.6682), contains('0.3°'));
    });

    test('cardinalDirectionWord capitalizes the direction phrase', () {
      expect(cardinalDirectionWord(7.2), 'North, slightly east');
      expect(cardinalDirectionWord(45), 'North-east');
      expect(cardinalDirectionWord(119), 'South-east');
    });

    test('reminderSummary reflects global and per-prayer state', () {
      const base = AppSettings();
      expect(reminderSummary(base), 'Off');
      expect(
        reminderSummary(base.copyWith(notificationsEnabled: true)),
        'On · 5 of 5 prayers',
      );
      expect(
        reminderSummary(
          base.copyWith(
            notificationsEnabled: true,
            reminders: {Prayer.fajr: const PrayerReminder(enabled: false)},
          ),
        ),
        'On · 4 of 5 prayers',
      );
      expect(
        reminderSummary(
          base.copyWith(
            notificationsEnabled: true,
            reminders: {
              for (final prayer in Prayer.salahPrayers)
                prayer: const PrayerReminder(enabled: false),
            },
          ),
        ),
        'On · no prayers selected',
      );
    });

    test('hijriLabel formats with offset', () {
      expect(hijriLabel(date, 0), '13 Rajab 1448 AH');
      expect(hijriLabel(date, -2), '11 Rajab 1448 AH');
    });
  });
}
