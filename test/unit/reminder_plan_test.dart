import 'package:flutter_test/flutter_test.dart';
import 'package:salat/core/constants/app_constants.dart';
import 'package:salat/core/utils/calendar_date.dart';
import 'package:salat/features/notifications/domain/reminder_plan.dart';
import 'package:salat/features/prayer_times/domain/prayer.dart';
import 'package:salat/features/prayer_times/domain/prayer_calculation.dart';
import 'package:salat/features/prayer_times/domain/prayer_day.dart';
import 'package:salat/features/settings/domain/app_settings.dart';
import 'package:salat/shared/models/saved_location.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  tzdata.initializeTimeZones();
  final nairobi = tz.getLocation('Africa/Nairobi');

  tz.TZDateTime at(CalendarDate date, int hour, int minute, [int second = 0]) =>
      tz.TZDateTime(
        nairobi,
        date.year,
        date.month,
        date.day,
        hour,
        minute,
        second,
      );

  final date = const CalendarDate(2026, 12, 22);
  final nextDate = date.addDays(1);

  PrayerDay makeDay(
    CalendarDate d, {
    bool includeFajr = true,
    bool includeDhuhr = true,
    bool includeAsr = true,
    bool includeMaghrib = true,
    bool includeIsha = true,
  }) {
    return PrayerDay(
      date: d,
      timeZoneId: 'Africa/Nairobi',
      fajr: includeFajr ? at(d, 5, 0) : null,
      sunrise: at(d, 6, 10),
      dhuhr: includeDhuhr ? at(d, 12, 20) : null,
      asr: includeAsr ? at(d, 15, 30) : null,
      sunset: at(d, 18, 30),
      maghrib: includeMaghrib ? at(d, 18, 30) : null,
      isha: includeIsha ? at(d, 19, 40) : null,
    );
  }

  final days = [makeDay(date), makeDay(nextDate)];

  List<PlannedReminder> plan({
    List<PrayerDay>? input,
    Map<Prayer, PrayerReminder> reminders = const {},
    bool notificationsEnabled = true,
    DateTime? now,
    bool use24Hour = false,
    int maxNotifications = 60,
  }) {
    return buildReminderPlan(
      locationName: 'Nairobi',
      days: input ?? days,
      reminders: reminders,
      notificationsEnabled: notificationsEnabled,
      now: now ?? at(date, 4, 30),
      use24Hour: use24Hour,
      maxNotifications: maxNotifications,
    );
  }

  group('reminderIdFor', () {
    test('is deterministic and follows the documented layout', () {
      expect(reminderIdFor(const CalendarDate(2026, 12, 22), Prayer.fajr), 2612221);
      expect(reminderIdFor(const CalendarDate(2026, 12, 22), Prayer.dhuhr), 2612222);
      expect(reminderIdFor(const CalendarDate(2026, 12, 22), Prayer.asr), 2612223);
      expect(reminderIdFor(const CalendarDate(2026, 12, 22), Prayer.maghrib), 2612224);
      expect(reminderIdFor(const CalendarDate(2026, 12, 22), Prayer.isha), 2612225);
      // Years are clamped to the two-digit range starting at 2000.
      expect(reminderIdFor(const CalendarDate(2000, 1, 1), Prayer.fajr), 1011);
      expect(reminderIdFor(const CalendarDate(1999, 1, 1), Prayer.fajr), 1011);
      expect(reminderIdFor(const CalendarDate(2077, 11, 16), Prayer.isha), 7711165);
    });

    test('all prayer IDs for a date are unique and fit in 32 bits', () {
      final ids = [
        for (final prayer in Prayer.salahPrayers)
          reminderIdFor(const CalendarDate(2077, 11, 16), prayer),
      ];
      expect(ids.toSet(), hasLength(5));
      for (final id in ids) {
        expect(id, greaterThan(0));
        expect(id, lessThan(0x7fffffff));
        expect(id, isNot(kTestNotificationId));
      }
    });

    test('different dates produce different IDs', () {
      expect(
        reminderIdFor(const CalendarDate(2026, 12, 22), Prayer.fajr),
        isNot(reminderIdFor(const CalendarDate(2026, 12, 23), Prayer.fajr)),
      );
      expect(
        reminderIdFor(const CalendarDate(2026, 12, 22), Prayer.fajr),
        isNot(reminderIdFor(const CalendarDate(2026, 11, 22), Prayer.fajr)),
      );
    });
  });

  group('buildReminderPlan', () {
    test('returns nothing when reminders are globally disabled', () {
      expect(plan(notificationsEnabled: false), isEmpty);
    });

    test('schedules all five prayers for each day, sorted by time', () {
      final result = plan();
      expect(result, hasLength(10));
      expect(result.map((r) => r.prayer).take(5), [
        Prayer.fajr,
        Prayer.dhuhr,
        Prayer.asr,
        Prayer.maghrib,
        Prayer.isha,
      ]);
      for (var i = 1; i < result.length; i++) {
        expect(
          result[i].scheduledAt.isBefore(result[i - 1].scheduledAt),
          isFalse,
        );
      }
      expect(result.first.date, date);
      expect(result.first.scheduledAt, at(date, 5, 0));
      expect(result.last.date, nextDate);
      expect(result.last.scheduledAt, at(nextDate, 19, 40));
      expect(result.map((r) => r.id).toSet(), hasLength(10));
    });

    test('at-time reminder copy and payload', () {
      final fajr = plan().first;
      expect(fajr.minutesBefore, 0);
      expect(fajr.style, ReminderStyle.sound);
      expect(fajr.title, 'Fajr time · 5:00 AM');
      expect(fajr.body, 'It is time for Fajr in Nairobi.');
      expect(fajr.payload, 'prayer:fajr:2026-12-22');
      expect(fajr.id, reminderIdFor(date, Prayer.fajr));
    });

    test('24-hour clock is used in titles and bodies', () {
      final fajr = plan(use24Hour: true).first;
      expect(fajr.title, 'Fajr time · 05:00');
      final earlier = plan(
        use24Hour: true,
        reminders: {
          Prayer.fajr: const PrayerReminder(minutesBefore: 15),
        },
      ).first;
      expect(earlier.title, 'Fajr in 15 min');
      expect(earlier.body, 'Fajr begins at 05:00 in Nairobi.');
    });

    test('advance reminders subtract minutes and describe the remaining time', () {
      final result = plan(
        reminders: {
          Prayer.fajr: const PrayerReminder(
            minutesBefore: 15,
            style: ReminderStyle.vibrate,
          ),
          Prayer.dhuhr: const PrayerReminder(
            minutesBefore: 60,
            style: ReminderStyle.silent,
          ),
        },
      );
      final fajr = result.firstWhere((r) => r.prayer == Prayer.fajr && r.date == date);
      expect(fajr.scheduledAt, at(date, 4, 45));
      expect(fajr.minutesBefore, 15);
      expect(fajr.style, ReminderStyle.vibrate);
      expect(fajr.title, 'Fajr in 15 min');
      expect(fajr.body, 'Fajr begins at 5:00 AM in Nairobi.');

      final dhuhr = result.firstWhere((r) => r.prayer == Prayer.dhuhr && r.date == date);
      expect(dhuhr.scheduledAt, at(date, 11, 20));
      expect(dhuhr.style, ReminderStyle.silent);
      expect(dhuhr.title, 'Dhuhr in 1 h');
    });

    test('disabled prayers are skipped', () {
      final result = plan(
        reminders: {
          Prayer.dhuhr: const PrayerReminder(enabled: false),
          Prayer.isha: const PrayerReminder(enabled: false),
        },
      );
      expect(result, hasLength(6));
      expect(result.map((r) => r.prayer).toSet(), {
        Prayer.fajr,
        Prayer.asr,
        Prayer.maghrib,
      });
    });

    test('all prayers disabled yields an empty plan', () {
      final result = plan(
        reminders: {
          for (final prayer in Prayer.salahPrayers)
            prayer: const PrayerReminder(enabled: false),
        },
      );
      expect(result, isEmpty);
    });

    test('missing prayer times are skipped', () {
      final partial = [
        makeDay(date, includeFajr: false, includeIsha: false),
      ];
      final result = plan(input: partial);
      expect(result.map((r) => r.prayer), [
        Prayer.dhuhr,
        Prayer.asr,
        Prayer.maghrib,
      ]);
    });

    test('past reminders are skipped', () {
      // At 14:00, only Asr, Maghrib and Isha remain today (plus tomorrow's).
      final result = plan(now: at(date, 14, 0));
      final today = result.where((r) => r.date == date).toList();
      expect(today.map((r) => r.prayer), [
        Prayer.asr,
        Prayer.maghrib,
        Prayer.isha,
      ]);
      expect(result, hasLength(8));
    });

    test('advance reminders that are already in the past are skipped', () {
      // At 04:50, Fajr at 05:00 with 15 minutes lead would trigger at 04:45.
      final result = plan(
        now: at(date, 4, 50),
        reminders: {
          Prayer.fajr: const PrayerReminder(minutesBefore: 15),
        },
      );
      expect(result.where((r) => r.date == date && r.prayer == Prayer.fajr), isEmpty);
      // Still scheduled for the following day.
      expect(result.where((r) => r.date == nextDate && r.prayer == Prayer.fajr), hasLength(1));
    });

    test('uses the 5 second safety lead at the cutoff boundary', () {
      // Fajr is at 05:00:00; cutoff = now + 5s. A trigger must be after it.
      expect(plan(now: at(date, 4, 59, 54)), hasLength(10)); // cutoff 04:59:59
      expect(plan(now: at(date, 4, 59, 55)), hasLength(9)); // cutoff 05:00:00
      expect(plan(now: at(date, 4, 59, 58)), hasLength(9)); // cutoff 05:00:03
      // Advance reminder at 04:45 is skipped once now + 5s reaches 04:45:00.
      final fajrReminder = {Prayer.fajr: const PrayerReminder(minutesBefore: 15)};
      expect(
        plan(now: at(date, 4, 44, 54), reminders: fajrReminder)
            .where((r) => r.date == date && r.prayer == Prayer.fajr),
        hasLength(1),
      );
      expect(
        plan(now: at(date, 4, 44, 55), reminders: fajrReminder)
            .where((r) => r.date == date && r.prayer == Prayer.fajr),
        isEmpty,
      );
    });

    test('a reminder exactly at the cutoff is skipped', () {
      final result = plan(now: at(date, 4, 59, 55));
      expect(result.first.prayer, Prayer.dhuhr);
      expect(result.first.scheduledAt, at(date, 12, 20));
      expect(result, hasLength(9));
    });

    test('yesterday\'s days produce no reminders', () {
      final result = plan(input: [makeDay(date.addDays(-1))]);
      expect(result, isEmpty);
    });

    test('respects maxNotifications', () {
      expect(plan(maxNotifications: 3), hasLength(3));
      expect(plan(maxNotifications: 3).map((r) => r.prayer), [
        Prayer.fajr,
        Prayer.dhuhr,
        Prayer.asr,
      ]);
      // At least one reminder is always returned when any is due.
      expect(plan(maxNotifications: 0), hasLength(1));
    });

    test('duplicate days never produce duplicate IDs', () {
      final result = plan(input: [makeDay(date), makeDay(date), makeDay(nextDate)]);
      expect(result, hasLength(10));
      expect(result.map((r) => r.id).toSet(), hasLength(10));
    });

    test('PlannedReminder equality is value based', () {
      final a = plan().first;
      final b = plan().first;
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.toString(), contains('Fajr'));
    });
  });

  group('reminderPlanSignature', () {
    final location = SavedLocation.nairobiDefault;
    const config = PrayerCalculationConfig();

    String signature({
      SavedLocation? loc,
      PrayerCalculationConfig config = const PrayerCalculationConfig(),
      Map<Prayer, PrayerReminder> reminders = const {},
      bool notificationsEnabled = true,
      AlertSound alertSound = AlertSound.ping,
      bool use24Hour = false,
      CalendarDate? fromDate,
      String engineVersion = 'engine-1',
      int horizonDays = kNotificationHorizonDays,
    }) {
      return reminderPlanSignature(
        location: loc ?? location,
        config: config,
        reminders: reminders,
        notificationsEnabled: notificationsEnabled,
        alertSound: alertSound,
        use24Hour: use24Hour,
        fromDate: fromDate ?? date,
        engineVersion: engineVersion,
        horizonDays: horizonDays,
      );
    }

    test('is stable for equal inputs', () {
      expect(signature(), signature());
    });

    test('omitted reminders match explicitly default reminders', () {
      expect(
        signature(),
        signature(
          reminders: {
            for (final prayer in Prayer.salahPrayers)
              prayer: AppSettings.defaultReminder,
          },
        ),
      );
    });

    test('changes with every scheduling input', () {
      final base = signature();
      expect(signature(loc: location.copyWith(displayName: 'Mombasa')), isNot(base));
      expect(signature(loc: location.copyWith(latitude: -1.3)), isNot(base));
      expect(signature(loc: location.copyWith(timeZoneId: 'UTC')), isNot(base));
      expect(signature(config: config.copyWith(methodId: 'isna')), isNot(base));
      expect(signature(config: config.copyWith(asrMethod: AsrMethod.hanafi)), isNot(base));
      expect(
        signature(
          config: config.copyWith(
            highLatitudeRule: HighLatitudeRuleOption.none,
          ),
        ),
        isNot(base),
      );
      expect(
        signature(
          config: config.copyWith(
            adjustments: const PrayerAdjustments(fajr: 1),
          ),
        ),
        isNot(base),
      );
      expect(signature(notificationsEnabled: false), isNot(base));
      expect(signature(alertSound: AlertSound.adhanShort), isNot(base));
      expect(signature(alertSound: AlertSound.adhanFull), isNot(base));
      expect(
        signature(alertSound: AlertSound.adhanShort),
        isNot(signature(alertSound: AlertSound.adhanFull)),
      );
      expect(signature(use24Hour: true), isNot(base));
      expect(signature(fromDate: date.addDays(1)), isNot(base));
      expect(signature(engineVersion: 'engine-2'), isNot(base));
      expect(signature(horizonDays: 7), isNot(base));
    });

    test('changes with each per-prayer reminder field', () {
      final base = signature();
      expect(
        signature(reminders: {Prayer.fajr: const PrayerReminder(minutesBefore: 5)}),
        isNot(base),
      );
      expect(
        signature(reminders: {Prayer.isha: const PrayerReminder(style: ReminderStyle.silent)}),
        isNot(base),
      );
      expect(
        signature(reminders: {Prayer.dhuhr: const PrayerReminder(enabled: false)}),
        isNot(base),
      );
    });
  });
}
