import 'package:flutter_test/flutter_test.dart';
import 'package:salat/core/utils/calendar_date.dart';
import 'package:salat/features/prayer_times/domain/next_prayer.dart';
import 'package:salat/features/prayer_times/domain/prayer.dart';
import 'package:salat/features/prayer_times/domain/prayer_day.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  tzdata.initializeTimeZones();
  final nairobi = tz.getLocation('Africa/Nairobi');

  tz.TZDateTime at(CalendarDate date, int hour, int minute) =>
      tz.TZDateTime(nairobi, date.year, date.month, date.day, hour, minute);

  final date = const CalendarDate(2026, 12, 22);
  final tomorrowDate = date.addDays(1);
  final yesterdayDate = date.addDays(-1);

  PrayerDay day({
    CalendarDate? on,
    bool includeFajr = true,
    bool includeSunrise = true,
    bool includeDhuhr = true,
    bool includeAsr = true,
    bool includeMaghrib = true,
    bool includeIsha = true,
  }) {
    final d = on ?? date;
    return PrayerDay(
      date: d,
      timeZoneId: 'Africa/Nairobi',
      fajr: includeFajr ? at(d, 5, 0) : null,
      sunrise: includeSunrise ? at(d, 6, 10) : null,
      dhuhr: includeDhuhr ? at(d, 12, 20) : null,
      asr: includeAsr ? at(d, 15, 30) : null,
      sunset: includeMaghrib ? at(d, 18, 30) : null,
      maghrib: includeMaghrib ? at(d, 18, 30) : null,
      isha: includeIsha ? at(d, 19, 40) : null,
    );
  }

  final today = day();
  final tomorrow = day(on: tomorrowDate);
  final yesterday = day(on: yesterdayDate);

  test('before Fajr resolves to today\'s Fajr using yesterday\'s Isha', () {
    final next = resolveNextPrayer(
      today: today,
      tomorrow: tomorrow,
      yesterday: yesterday,
      now: at(date, 4, 0),
    )!;
    expect(next.prayer, Prayer.fajr);
    expect(next.time, at(date, 5, 0));
    expect(next.isTomorrow, isFalse);
    expect(next.previousTime, at(yesterdayDate, 19, 40));
    expect(next.previousPrayer, Prayer.isha);
  });

  test('before Fajr without yesterday falls back to six hours earlier', () {
    final next = resolveNextPrayer(
      today: today,
      tomorrow: tomorrow,
      now: at(date, 4, 0),
    )!;
    expect(next.prayer, Prayer.fajr);
    expect(next.previousTime, at(date, 5, 0).subtract(const Duration(hours: 6)));
    expect(next.previousPrayer, isNull);
    expect(next.progressAt(at(date, 4, 0)), closeTo(5 / 6, 1e-9));
  });

  test('at the exact prayer time the next prayer is the following one', () {
    final next = resolveNextPrayer(
      today: today,
      tomorrow: tomorrow,
      yesterday: yesterday,
      now: at(date, 5, 0),
    )!;
    expect(next.prayer, Prayer.dhuhr);
    expect(next.previousTime, at(date, 5, 0));
    expect(next.previousPrayer, Prayer.fajr);
    expect(next.isTomorrow, isFalse);
  });

  test('between Fajr and Dhuhr skips Sunrise as a prayer', () {
    final next = resolveNextPrayer(
      today: today,
      tomorrow: tomorrow,
      yesterday: yesterday,
      now: at(date, 8, 20),
    )!;
    expect(next.prayer, Prayer.dhuhr);
    expect(next.time, at(date, 12, 20));
    expect(next.previousPrayer, Prayer.fajr);
    // 3h20m elapsed out of 7h20m.
    expect(next.progressAt(at(date, 8, 20)), closeTo(200 / 440, 1e-9));
    expect(
      next.remainingFrom(at(date, 8, 20)),
      const Duration(hours: 4),
    );
  });

  test('resolves each prayer window in order', () {
    expect(
      resolveNextPrayer(today: today, tomorrow: tomorrow, yesterday: yesterday, now: at(date, 12, 20))!.prayer,
      Prayer.asr,
    );
    expect(
      resolveNextPrayer(today: today, tomorrow: tomorrow, yesterday: yesterday, now: at(date, 15, 30))!.prayer,
      Prayer.maghrib,
    );
    expect(
      resolveNextPrayer(today: today, tomorrow: tomorrow, yesterday: yesterday, now: at(date, 18, 30))!.prayer,
      Prayer.isha,
    );
  });

  test('after Isha resolves to tomorrow\'s Fajr', () {
    final next = resolveNextPrayer(
      today: today,
      tomorrow: tomorrow,
      yesterday: yesterday,
      now: at(date, 21, 0),
    )!;
    expect(next.prayer, Prayer.fajr);
    expect(next.time, at(tomorrowDate, 5, 0));
    expect(next.isTomorrow, isTrue);
    expect(next.previousTime, at(date, 19, 40));
    expect(next.previousPrayer, Prayer.isha);
  });

  test('after Isha with no tomorrow returns null', () {
    final next = resolveNextPrayer(
      today: today,
      yesterday: yesterday,
      now: at(date, 21, 0),
    );
    expect(next, isNull);
  });

  test('before Isha but after Isha became null falls back to tomorrow Fajr', () {
    final partial = day(includeIsha: false);
    final next = resolveNextPrayer(
      today: partial,
      tomorrow: tomorrow,
      now: at(date, 20, 0),
    )!;
    expect(next.prayer, Prayer.fajr);
    expect(next.previousTime, at(date, 18, 30));
    expect(next.previousPrayer, Prayer.maghrib);
  });

  test('missing prayer times are skipped', () {
    final fajrMissing = day(includeFajr: false);
    final next = resolveNextPrayer(
      today: fajrMissing,
      tomorrow: tomorrow,
      yesterday: yesterday,
      now: at(date, 4, 0),
    )!;
    expect(next.prayer, Prayer.dhuhr);
    expect(next.previousTime, at(yesterdayDate, 19, 40));

    final tomorrowFajrMissing = day(on: tomorrowDate, includeFajr: false);
    final nextDay = resolveNextPrayer(
      today: today,
      tomorrow: tomorrowFajrMissing,
      now: at(date, 21, 0),
    )!;
    expect(nextDay.prayer, Prayer.dhuhr);
    expect(nextDay.isTomorrow, isTrue);
  });

  test('a day with no times at all yields null', () {
    final empty = PrayerDay(date: date, timeZoneId: 'Africa/Nairobi');
    expect(
      resolveNextPrayer(today: empty, tomorrow: empty, now: at(date, 12, 0)),
      isNull,
    );
    expect(empty.hasAnyTime, isFalse);
  });

  test('compares instants correctly when now is in another time zone', () {
    // 08:00 UTC is 11:00 in Nairobi: still before Dhuhr (12:20 local).
    final next = resolveNextPrayer(
      today: today,
      tomorrow: tomorrow,
      yesterday: yesterday,
      now: DateTime.utc(2026, 12, 22, 8, 0),
    )!;
    expect(next.prayer, Prayer.dhuhr);
    expect(next.remainingFrom(DateTime.utc(2026, 12, 22, 8, 0)), const Duration(hours: 1, minutes: 20));
  });

  test('remainingFrom clamps to zero once the prayer has passed', () {
    final next = resolveNextPrayer(
      today: today,
      tomorrow: tomorrow,
      now: at(date, 4, 0),
    )!;
    expect(next.remainingFrom(at(date, 5, 30)), Duration.zero);
    expect(next.remainingFrom(at(date, 4, 0)), const Duration(hours: 1));
  });

  test('progressAt clamps to [0, 1]', () {
    final next = resolveNextPrayer(
      today: today,
      tomorrow: tomorrow,
      yesterday: yesterday,
      now: at(date, 8, 0),
    )!;
    expect(next.progressAt(at(date, 4, 0)), 0);
    expect(next.progressAt(at(date, 5, 0)), 0);
    expect(next.progressAt(at(date, 12, 20)), 1);
    expect(next.progressAt(at(date, 14, 0)), 1);
    expect(
      next.progressAt(at(date, 8, 40)),
      closeTo(0.5, 1e-9),
    );
  });

  test('progressAt handles a zero-length interval', () {
    final info = NextPrayerInfo(
      prayer: Prayer.fajr,
      time: at(date, 5, 0),
      previousTime: at(date, 5, 0),
      previousPrayer: Prayer.isha,
      isTomorrow: false,
    );
    expect(info.progressAt(at(date, 5, 0)), 0);
    expect(info.remainingFrom(at(date, 4, 0)), const Duration(hours: 1));
  });

  test('toString is useful for debugging', () {
    final next = resolveNextPrayer(
      today: today,
      tomorrow: tomorrow,
      now: at(date, 4, 0),
    )!;
    expect(next.toString(), contains('Fajr'));
  });
}
