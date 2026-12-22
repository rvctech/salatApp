import 'package:flutter_test/flutter_test.dart';
import 'package:salat/core/utils/calendar_date.dart';
import 'package:salat/core/utils/formatters.dart';
import 'package:salat/core/utils/time_zone_utils.dart';
import 'package:salat/features/prayer_times/domain/prayer.dart';
import 'package:salat/shared/models/saved_location.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(tzdata.initializeTimeZones);

  group('CalendarDate', () {
    test('parses and formats ISO dates', () {
      const date = CalendarDate(2026, 12, 22);
      expect(date.iso, '2026-12-22');
      expect(CalendarDate.fromIso('2026-12-22'), date);
      expect(CalendarDate(2026, 3, 5).iso, '2026-03-05');
      expect(CalendarDate.fromIso('2026-03-05'), const CalendarDate(2026, 3, 5));
      expect(() => CalendarDate.fromIso('2026-12'), throwsFormatException);
      expect(() => CalendarDate.fromIso('not-a-date'), throwsFormatException);
    });

    test('fromDateTime ignores time fields', () {
      final date = CalendarDate.fromDateTime(DateTime(2026, 12, 22, 23, 59, 59));
      expect(date, const CalendarDate(2026, 12, 22));
    });

    test('weekday follows Monday=1..Sunday=7', () {
      // 22 December 2026 is a Tuesday.
      expect(const CalendarDate(2026, 12, 22).weekday, DateTime.tuesday);
      expect(const CalendarDate(2026, 12, 21).weekday, DateTime.monday);
      expect(const CalendarDate(2026, 12, 27).weekday, DateTime.sunday);
    });

    test('daysInMonth handles leap years', () {
      expect(const CalendarDate(2024, 2, 1).daysInMonth(), 29);
      expect(const CalendarDate(2025, 2, 1).daysInMonth(), 28);
      expect(const CalendarDate(2026, 2, 1).daysInMonth(), 28);
      expect(const CalendarDate(2026, 12, 1).daysInMonth(), 31);
      expect(const CalendarDate(2026, 4, 1).daysInMonth(), 30);
      expect(const CalendarDate(2000, 2, 1).daysInMonth(), 29);
      expect(const CalendarDate(2100, 2, 1).daysInMonth(), 28);
    });

    test('addDays crosses month, year and leap-day boundaries', () {
      expect(const CalendarDate(2026, 12, 31).addDays(1), const CalendarDate(2027, 1, 1));
      expect(const CalendarDate(2026, 12, 1).addDays(-1), const CalendarDate(2026, 11, 30));
      expect(const CalendarDate(2024, 2, 28).addDays(1), const CalendarDate(2024, 2, 29));
      expect(const CalendarDate(2024, 2, 28).addDays(2), const CalendarDate(2024, 3, 1));
      expect(const CalendarDate(2023, 2, 28).addDays(1), const CalendarDate(2023, 3, 1));
      expect(const CalendarDate(2026, 1, 1).addDays(-365), const CalendarDate(2025, 1, 1));
    });

    test('addMonths returns the first of the target month', () {
      expect(const CalendarDate(2026, 12, 22).addMonths(1), const CalendarDate(2027, 1, 1));
      expect(const CalendarDate(2026, 1, 15).addMonths(-1), const CalendarDate(2025, 12, 1));
      expect(const CalendarDate(2026, 6, 30).addMonths(7), const CalendarDate(2027, 1, 1));
    });

    test('differenceInDays and comparisons', () {
      const a = CalendarDate(2026, 12, 22);
      const b = CalendarDate(2026, 12, 25);
      expect(b.differenceInDays(a), 3);
      expect(a.differenceInDays(b), -3);
      expect(a.isBefore(b), isTrue);
      expect(a.isAfter(b), isFalse);
      expect(a.isBefore(a), isFalse);
      expect(a.isSameDay(const CalendarDate(2026, 12, 22)), isTrue);
      expect(a.compareTo(b), lessThan(0));
      expect(b.compareTo(a), greaterThan(0));
    });
  });

  group('formatters', () {
    test('weekday and month names', () {
      expect(weekdayName(DateTime.monday), 'Monday');
      expect(weekdayName(DateTime.tuesday), 'Tuesday');
      expect(weekdayName(DateTime.sunday), 'Sunday');
      expect(weekdayShortName(DateTime.thursday), 'Thu');
      expect(monthName(1), 'January');
      expect(monthName(12), 'December');
      expect(monthShortName(9), 'Sep');
    });

    test('date formatting', () {
      const date = CalendarDate(2026, 12, 22);
      expect(formatFullDate(date), 'Tuesday, 22 December 2026');
      expect(formatMediumDate(date), '22 Dec 2026');
      expect(formatMonthYear(2026, 12), 'December 2026');
    });

    test('formatClock handles midnight, noon and padding', () {
      expect(formatClock(DateTime(2026, 1, 1, 0, 5), use24Hour: false), '12:05 AM');
      expect(formatClock(DateTime(2026, 1, 1, 0, 5), use24Hour: true), '00:05');
      expect(formatClock(DateTime(2026, 1, 1, 12, 0), use24Hour: false), '12:00 PM');
      expect(formatClock(DateTime(2026, 1, 1, 12, 0), use24Hour: true), '12:00');
      expect(formatClock(DateTime(2026, 1, 1, 13, 7), use24Hour: false), '1:07 PM');
      expect(formatClock(DateTime(2026, 1, 1, 23, 59), use24Hour: false), '11:59 PM');
      expect(formatClock(DateTime(2026, 1, 1, 23, 59), use24Hour: true), '23:59');
      expect(formatClock(DateTime(2026, 1, 1, 5, 3), use24Hour: false), '5:03 AM');
    });

    test('formatClock24 always pads', () {
      expect(formatClock24(DateTime(2026, 1, 1, 5, 3)), '05:03');
      expect(formatClock24(DateTime(2026, 1, 1, 0, 0)), '00:00');
      expect(formatClock24(DateTime(2026, 1, 1, 23, 59)), '23:59');
    });

    test('formatCountdown clamps negatives and handles hours', () {
      expect(formatCountdown(const Duration(hours: 2, minutes: 3, seconds: 4)), '02:03:04');
      expect(formatCountdown(const Duration(seconds: 59)), '00:00:59');
      expect(formatCountdown(const Duration(hours: 25)), '25:00:00');
      expect(formatCountdown(const Duration(seconds: -10)), '00:00:00');
      expect(formatCountdown(Duration.zero), '00:00:00');
    });

    test('formatDurationCompact', () {
      expect(formatDurationCompact(Duration.zero), 'now');
      expect(formatDurationCompact(const Duration(seconds: -30)), 'now');
      expect(formatDurationCompact(const Duration(seconds: 30)), '<1m');
      expect(formatDurationCompact(const Duration(minutes: 1)), '1m');
      expect(formatDurationCompact(const Duration(minutes: 59, seconds: 30)), '59m');
      expect(formatDurationCompact(const Duration(hours: 2)), '2h');
      expect(formatDurationCompact(const Duration(hours: 2, minutes: 15)), '2h 15m');
    });

    test('formatUtcOffset', () {
      expect(formatUtcOffset(Duration.zero), 'UTC');
      expect(formatUtcOffset(const Duration(hours: 3)), 'UTC+03:00');
      expect(formatUtcOffset(const Duration(hours: -5)), 'UTC-05:00');
      expect(formatUtcOffset(const Duration(hours: 5, minutes: 30)), 'UTC+05:30');
      expect(formatUtcOffset(const Duration(hours: -3, minutes: -30)), 'UTC-03:30');
      expect(formatUtcOffset(const Duration(minutes: 45)), 'UTC+00:45');
    });

    test('formatRemainingWords', () {
      expect(formatRemainingWords(const Duration(minutes: 15)), '15 min');
      expect(formatRemainingWords(const Duration(minutes: 5)), '5 min');
      expect(formatRemainingWords(const Duration(minutes: 60)), '1 h');
      expect(formatRemainingWords(const Duration(minutes: 125)), '2 h 5 min');
      expect(formatRemainingWords(const Duration(seconds: -5)), '0 min');
    });

    test('formatSigned and formatKilometres', () {
      expect(formatSigned(2), '+2');
      expect(formatSigned(0), '0');
      expect(formatSigned(-1), '-1');
      expect(formatKilometres(2546.77), '2,547 km');
      expect(formatKilometres(999.4), '999 km');
      expect(formatKilometres(1000), '1,000 km');
      expect(formatKilometres(13236.25), '13,236 km');
      expect(formatKilometres(999999), '999,999 km');
    });
  });

  group('time zone helpers', () {
    test('resolves known and unknown time zones', () {
      expect(resolveTzLocation('Africa/Nairobi').name, 'Africa/Nairobi');
      expect(resolveTzLocation('Not/AZone'), tz.UTC);
    });

    test('localTimeIn and localDateIn convert instants across zones', () {
      final instant = DateTime.utc(2026, 12, 22, 22, 30);
      final nairobi = localTimeIn(instant, 'Africa/Nairobi');
      expect(nairobi.hour, 1);
      expect(nairobi.day, 23);
      expect(localDateIn(instant, 'Africa/Nairobi'), const CalendarDate(2026, 12, 23));
      expect(localDateIn(instant, 'UTC'), const CalendarDate(2026, 12, 22));
      expect(localDateIn(instant, 'America/Los_Angeles'), const CalendarDate(2026, 12, 22));
      expect(localDateIn(instant, 'Pacific/Kiritimati'), const CalendarDate(2026, 12, 23));
    });

    test('daylight saving changes the offset for the same zone', () {
      final winter = DateTime.utc(2026, 1, 15, 12);
      final summer = DateTime.utc(2026, 7, 15, 12);
      expect(localTimeIn(winter, 'Europe/London').hour, 12);
      expect(localTimeIn(summer, 'Europe/London').hour, 13);
      expect(localDateIn(DateTime.utc(2026, 7, 15, 23, 30), 'Europe/London'), const CalendarDate(2026, 7, 16));
    });

    test('localNoonOf is noon in the target zone', () {
      final noon = localNoonOf(const CalendarDate(2026, 12, 22), 'Asia/Tokyo');
      expect(noon.hour, 12);
      expect(noon.timeZoneName, 'JST');
      expect(noon.timeZoneOffset, const Duration(hours: 9));
    });

    test('timeZoneDisplayLabel includes zone and offset', () {
      final instant = DateTime.utc(2026, 12, 22, 12);
      expect(
        timeZoneDisplayLabel('Africa/Nairobi', instant),
        'Africa/Nairobi (UTC+03:00)',
      );
      expect(timeZoneDisplayLabel('UTC', instant), 'UTC (UTC)');
      expect(timeZoneDisplayLabel('Bogus/Zone', instant), 'UTC (UTC)');
      // London in July is on BST.
      expect(
        timeZoneDisplayLabel('Europe/London', DateTime.utc(2026, 7, 1, 12)),
        'Europe/London (UTC+01:00)',
      );
    });
  });

  group('SavedLocation', () {
    const location = SavedLocation(
      id: 'city:nairobi|KE|-1.292|36.822',
      displayName: 'Nairobi',
      region: 'Nairobi County',
      country: 'Kenya',
      countryCode: 'KE',
      latitude: -1.2921,
      longitude: 36.8219,
      timeZoneId: 'Africa/Nairobi',
      source: LocationSource.manual,
    );

    test('default location is clearly marked as a fallback', () {
      const nairobi = SavedLocation.nairobiDefault;
      expect(nairobi.source, LocationSource.defaultLocation);
      expect(nairobi.isDeviceLocation, isFalse);
      expect(nairobi.fullName, 'Nairobi, Kenya');
      expect(nairobi.timeZoneId, 'Africa/Nairobi');
    });

    test('names and coordinate labels', () {
      expect(location.fullName, 'Nairobi, Kenya');
      expect(location.detailedName, 'Nairobi, Nairobi County, Kenya');
      expect(location.coordinatesLabel, '-1.2921°, 36.8219°');
      expect(
        const SavedLocation(
          id: 'x',
          displayName: 'Nairobi',
          region: 'Nairobi',
          country: 'Kenya',
          latitude: 0,
          longitude: 0,
          timeZoneId: 'Africa/Nairobi',
          source: LocationSource.manual,
        ).detailedName,
        'Nairobi, Kenya',
      );
      expect(
        const SavedLocation(
          id: 'device-current',
          displayName: 'Current location',
          region: null,
          country: '',
          latitude: 0,
          longitude: 0,
          timeZoneId: 'UTC',
          source: LocationSource.device,
        ).fullName,
        'Current location',
      );
    });

    test('JSON round-trip preserves every field', () {
      final withTime = location.copyWith(updatedAt: DateTime.utc(2026, 12, 22, 10, 30));
      final restored = SavedLocation.fromJson(withTime.toJson());
      expect(restored, withTime);
      expect(restored.updatedAt, DateTime.utc(2026, 12, 22, 10, 30));
      expect(restored.toJson()['source'], 'manual');
      expect(restored.hashCode, withTime.hashCode);
    });

    test('fromJson applies safe fallbacks', () {
      final restored = SavedLocation.fromJson({
        'id': 'x',
        'displayName': 'Somewhere',
        'latitude': 1,
        'longitude': 2,
        'source': 'unknown-source',
      });
      expect(restored.source, LocationSource.manual);
      expect(restored.country, '');
      expect(restored.countryCode, '');
      expect(restored.timeZoneId, 'UTC');
      expect(restored.latitude, 1.0);
      expect(restored.updatedAt, isNull);
    });

    test('toJson/fromJson round-trip for device location', () {
      final device = SavedLocation(
        id: 'device-current',
        displayName: 'Nairobi',
        region: 'Nairobi County',
        country: 'Kenya',
        countryCode: 'KE',
        latitude: -1.29,
        longitude: 36.82,
        timeZoneId: 'Africa/Nairobi',
        source: LocationSource.device,
        updatedAt: DateTime.utc(2026, 1, 1),
      );
      expect(SavedLocation.fromJson(device.toJson()), device);
    });
  });

  group('Prayer enum', () {
    test('salah prayers exclude sunrise', () {
      expect(Prayer.salahPrayers, hasLength(5));
      expect(Prayer.salahPrayers, isNot(contains(Prayer.sunrise)));
      expect(Prayer.sunrise.isSalah, isFalse);
      expect(Prayer.values.where((p) => p.isSalah), Prayer.salahPrayers);
    });

    test('fromKey resolves keys and falls back to fajr', () {
      expect(Prayer.fromKey('dhuhr'), Prayer.dhuhr);
      expect(Prayer.fromKey('isha'), Prayer.isha);
      expect(Prayer.fromKey('nope'), Prayer.fajr);
    });

    test('keys and names are populated', () {
      for (final prayer in Prayer.values) {
        expect(prayer.key, isNotEmpty);
        expect(prayer.displayName, isNotEmpty);
        expect(prayer.arabicName, isNotEmpty);
        expect(prayer.description, isNotEmpty);
      }
    });
  });

  group('tz.TZDateTime helpers used by prayer day', () {
    test('TZDateTime.from converts instant to local wall clock', () {
      final instant = DateTime.utc(2026, 6, 21, 9, 0);
      final nairobi = tz.TZDateTime.from(instant, tz.getLocation('Africa/Nairobi'));
      expect(nairobi.hour, 12);
      expect(nairobi.toUtc(), instant);
    });
  });
}
