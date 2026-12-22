import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salat/core/providers/core_providers.dart';
import 'package:salat/core/services/haptics_service.dart';
import 'package:salat/core/services/sound_service.dart';
import 'package:salat/core/utils/calendar_date.dart';
import 'package:salat/core/utils/formatters.dart';
import 'package:salat/features/islamic_calendar/domain/hijri_calendar_service.dart';
import 'package:salat/features/prayer_times/application/prayer_providers.dart';
import 'package:salat/features/prayer_times/domain/prayer.dart';
import 'package:salat/features/settings/application/settings_providers.dart';
import 'package:salat/features/worship/application/worship_providers.dart';
import 'package:salat/features/worship/data/worship_store.dart';
import 'package:salat/features/worship/domain/dhikr.dart';
import 'package:salat/features/worship/domain/divine_name.dart';
import 'package:salat/features/worship/domain/dua.dart';
import 'package:salat/features/worship/domain/tracker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../support/app_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(tzdata.initializeTimeZones);

  const hijri = HijriCalendarService();

  group('Dhikr data', () {
    test('six phrases with unique ids and default targets', () {
      expect(kDhikrItems, hasLength(6));
      expect(kDhikrItems.map((d) => d.id).toSet(), hasLength(6));
      expect(kDhikrItems.map((d) => d.id), [
        'subhan',
        'hamd',
        'akbar',
        'istighfar',
        'tahlil',
        'hawla',
      ]);
      expect(kDhikrItems.map((d) => d.target), [33, 33, 34, 100, 100, 100]);
      for (final item in kDhikrItems) {
        expect(item.arabic, isNotEmpty);
        expect(item.transliteration, isNotEmpty);
        expect(item.target, greaterThan(0));
      }
      expect(kDhikrTargetOptions, [33, 100, 500, 1000, 5000, 10000]);
      expect(kDhikrMinTarget, 1);
      expect(kDhikrMaxTarget, 100000);
      expect(dhikrById('tahlil')!.transliteration, 'La ilaha illa Allah');
      expect(dhikrById('missing'), isNull);
    });
  });

  group('Duas data', () {
    test('15 duas across four occasions with unique ids', () {
      expect(kDuaOccasions, ['Morning', 'Evening', 'After Prayer', 'Daily Life']);
      expect(kDuas, hasLength(15));
      expect(kDuas.map((d) => d.id).toSet(), hasLength(15));
      for (final dua in kDuas) {
        expect(dua.arabic, isNotEmpty, reason: dua.id);
        expect(dua.transliteration, isNotEmpty, reason: dua.id);
        expect(dua.translation, isNotEmpty, reason: dua.id);
        expect(dua.reference, isNotEmpty, reason: dua.id);
        expect(dua.categories, isNotEmpty, reason: dua.id);
        expect(kDuaOccasions, containsAll(dua.categories), reason: dua.id);
      }
      // Every occasion has at least one dua.
      for (final occasion in kDuaOccasions) {
        expect(
          kDuas.where((d) => d.categories.contains(occasion)),
          isNotEmpty,
          reason: occasion,
        );
      }
      // Repetition badges from the reference collection.
      final byId = {for (final d in kDuas) d.id: d};
      expect(byId['contentment']!.repeat, '3x');
      expect(byId['sufficient']!.repeat, '7x');
      expect(byId['morning-sovereignty']!.repeat, isNull);
    });

    test('matches searches arabic, transliteration, translation, reference and categories', () {
      final morning = kDuas.firstWhere((d) => d.id == 'morning-sovereignty');
      expect(morning.matches(''), isTrue);
      expect(morning.matches('   '), isTrue);
      expect(morning.matches('sovereignty'), isTrue);
      expect(morning.matches('SOVEREIGNTY'), isTrue);
      expect(morning.matches('sahih muslim'), isTrue);
      expect(morning.matches('morning'), isTrue);
      expect(morning.matches('أَصْبَحْنَا'), isTrue);
      expect(morning.matches('evening-bika'), isFalse);

      // Combined with an occasion filter keeps only that occasion's duas.
      bool inOccasion(DuaItem d, String query) =>
          d.categories.contains('Evening') && d.matches(query);
      final eveningDuas = kDuas.where((d) => inOccasion(d, 'evening')).toList();
      expect(eveningDuas, isNotEmpty);
      expect(
        eveningDuas.any((d) => d.id == 'evening-bika'),
        isTrue,
      );
      expect(
        eveningDuas.every((d) => d.categories.contains('Evening')),
        isTrue,
      );
      // 'Morning' duas are excluded by the Evening filter.
      expect(eveningDuas.any((d) => d.id == 'morning-bika'), isFalse);
    });
  });

  group('99 Names data', () {
    test('exactly 99 names numbered 1..99 in order', () {
      expect(kDivineNames, hasLength(99));
      expect(kDivineNames.map((n) => n.id).toList(),
          [for (var i = 1; i <= 99; i++) i]);
      expect(kDivineNames.map((n) => n.id).toSet(), hasLength(99));
      for (final name in kDivineNames) {
        expect(name.arabic, isNotEmpty, reason: '${name.id}');
        expect(name.transliteration, isNotEmpty, reason: '${name.id}');
        expect(name.meaning, isNotEmpty, reason: '${name.id}');
      }
      expect(kDivineNames.first.transliteration, 'Ar-Rahman');
      expect(kDivineNames.first.meaning, 'The Most Merciful');
      expect(kDivineNames.last.id, 99);
      expect(kDivineNamesPreviewCount, 9);
    });

    test('matches by transliteration, meaning, arabic and number', () {
      final rahman = kDivineNames.first;
      expect(rahman.matches(''), isTrue);
      expect(rahman.matches('rahman'), isTrue);
      expect(rahman.matches('MOST merciful'), isTrue);
      expect(rahman.matches('ٱلرَّحْمَٰنُ'), isTrue);
      expect(rahman.matches('1'), isTrue);
      expect(rahman.matches('01'), isFalse);
      expect(rahman.matches('11'), isFalse);
      final malik = kDivineNames[2];
      expect(malik.matches('al-malik'), isTrue);
      expect(malik.matches('3'), isTrue);
      expect(
        kDivineNames.where((n) => n.matches('merciful')).length,
        greaterThanOrEqualTo(2),
      );
    });

    test('name of the day is deterministic and advances daily', () {
      final day = divineNameForDate(const CalendarDate(2026, 12, 22));
      expect(divineNameForDate(const CalendarDate(2026, 12, 22)), same(day));
      expect(divineNameForDate(const CalendarDate(2026, 12, 22)).id, day.id);
      final next = divineNameForDate(const CalendarDate(2026, 12, 23));
      expect(next.id, day.id == 99 ? 1 : day.id + 1);
      // Works for dates before the reference epoch too.
      final earlier = divineNameForDate(const CalendarDate(2020, 1, 1));
      expect(earlier.id, inInclusiveRange(1, 99));
      // A full cycle of 99 days visits every name exactly once.
      final seen = <int>{};
      for (var i = 0; i < 99; i++) {
        seen.add(
          divineNameForDate(const CalendarDate(2026, 1, 1).addDays(i)).id,
        );
      }
      expect(seen, hasLength(99));
    });
  });

  group('Tracker domain', () {
    test('prayerStreak counts consecutive complete days', () {
      final today = const CalendarDate(2026, 12, 22);
      bool never(CalendarDate _) => false;
      expect(prayerStreak(today: today, isComplete: never), 0);

      final completeDays = {today};
      expect(
        prayerStreak(today: today, isComplete: completeDays.contains),
        1,
      );

      final three = {today, today.addDays(-1), today.addDays(-2)};
      expect(prayerStreak(today: today, isComplete: three.contains), 3);
      // Gap breaks the streak.
      final withGap = {today, today.addDays(-2)};
      expect(prayerStreak(today: today, isComplete: withGap.contains), 1);
      // Today not complete yet: streak is anchored on yesterday.
      expect(
        prayerStreak(
          today: today,
          isComplete: {today.addDays(-1), today.addDays(-2)}.contains,
        ),
        2,
      );
      expect(
        prayerStreak(today: today, isComplete: {today.addDays(-2)}.contains),
        0,
      );
    });

    test('lastSevenTrackerDays returns seven days ending today', () {
      final today = const CalendarDate(2026, 12, 22);
      final days = lastSevenTrackerDays(
        today: today,
        doneCountFor: (day) => day == today ? 5 : (day.day % 5),
      );
      expect(days, hasLength(7));
      expect(days.first.date, const CalendarDate(2026, 12, 16));
      expect(days.last.date, today);
      expect(days.last.isToday, isTrue);
      expect(days.last.complete, isTrue);
      expect(days.last.doneCount, 5);
      expect(days.where((d) => d.isToday), hasLength(1));
      // 22 Dec 2026 is a Tuesday → Wednesday 16th is the oldest day shown.
      expect(days.map((d) => d.weekdayInitial), ['W', 'T', 'F', 'S', 'S', 'M', 'T']);
      expect(days.first.complete, isFalse);
    });

    test('FastingStatus ids round-trip', () {
      expect(FastingStatus.fromId('kept'), FastingStatus.kept);
      expect(FastingStatus.fromId('missed'), FastingStatus.missed);
      expect(FastingStatus.fromId('maybe'), isNull);
      expect(FastingStatus.fromId(null), isNull);
      expect(FastingStatus.kept.label, 'Fasted today');
      expect(FastingStatus.missed.label, 'Missed');
    });
  });

  group('Ramadan range', () {
    test('is null outside Ramadan', () {
      // 22 Dec 2026 is 13 Rajab 1448.
      expect(hijri.hijriFor(const CalendarDate(2026, 12, 22))!.month, 7);
      expect(ramadanRangeFor(const CalendarDate(2026, 12, 22)), isNull);
    });

    test('covers every day of Ramadan for a date inside Ramadan', () {
      // 5 March 2026 falls in Ramadan 1447.
      final today = const CalendarDate(2026, 3, 5);
      final h = hijri.hijriFor(today)!;
      expect(h.month, 9);

      final range = ramadanRangeFor(today)!;
      expect(range.start.isBefore(today) || range.start == today, isTrue);
      expect(range.end.isAfter(today) || range.end == today, isTrue);
      final days = range.dates;
      expect(days, hasLength(inInclusiveRange(29, 30)));
      expect(days.first, range.start);
      expect(days.last, range.end);
      expect(days.contains(today), isTrue);
      for (final day in days) {
        final dh = hijri.hijriFor(day)!;
        expect(dh.month, 9, reason: day.iso);
        expect(dh.year, h.year, reason: day.iso);
      }
      expect(range.start.addDays(-1).differenceInDays(today), lessThan(0));
      expect(hijri.hijriFor(range.start.addDays(-1))!.month, 8);
      expect(hijri.hijriFor(range.end.addDays(1))!.month, 10);
      // Same range from any day of that Ramadan.
      expect(ramadanRangeFor(range.end)!.start, range.start);
      expect(ramadanRangeFor(range.start)!.end, range.end);
    });

    test('the Hijri offset shifts which days count as Ramadan', () {
      final ramadanStart = hijri.eventsInMonth(2026, 2)
          .firstWhere((e) => e.event.id == 'ramadan-begins')
          .gregorianDate;
      expect(ramadanRangeFor(ramadanStart), isNotNull);
      final dayBefore = ramadanStart.addDays(-1);
      expect(ramadanRangeFor(dayBefore), isNull);
      // With a +1 day offset the day before already displays 1 Ramadan.
      final shifted = ramadanRangeFor(dayBefore, offsetDays: 1);
      expect(shifted, isNotNull);
      expect(shifted!.start, dayBefore);
      // Same month length, shifted one day earlier.
      final original = ramadanRangeFor(ramadanStart)!;
      expect(shifted.dates.length, original.dates.length);
      expect(shifted.end, dayBefore.addDays(original.dates.length - 1));
    });
  });

  group('WorshipStore', () {
    late SharedPreferences prefs;
    late WorshipStore store;
    final date = const CalendarDate(2026, 12, 22);

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      store = WorshipStore(prefs);
    });

    test('prayer tracker saves, loads and clears a day', () async {
      expect(store.loadTracker(date), isEmpty);
      await store.saveTracker(date, {Prayer.fajr, Prayer.isha});
      expect(store.loadTracker(date), {Prayer.fajr, Prayer.isha});
      expect(prefs.getStringList('salat.track.2026-12-22'), ['fajr', 'isha']);
      // Other days are independent.
      expect(store.loadTracker(date.addDays(1)), isEmpty);
      // Unknown keys never leak in.
      await prefs.setStringList('salat.track.2026-12-23', ['fajr', 'sunrise', 'bogus']);
      expect(store.loadTracker(date.addDays(1)), {Prayer.fajr});
      // Saving an empty set removes the entry.
      await store.saveTracker(date, {});
      expect(store.loadTracker(date), isEmpty);
      expect(prefs.getStringList('salat.track.2026-12-22'), isNull);
    });

    test('fasting status saves, updates and clears', () async {
      expect(store.loadFasting(date), isNull);
      await store.saveFasting(date, FastingStatus.kept);
      expect(store.loadFasting(date), FastingStatus.kept);
      expect(prefs.getString('salat.fast.2026-12-22'), 'kept');
      await store.saveFasting(date, FastingStatus.missed);
      expect(store.loadFasting(date), FastingStatus.missed);
      await store.saveFasting(date, null);
      expect(store.loadFasting(date), isNull);
      expect(prefs.getString('salat.fast.2026-12-22'), isNull);
    });

    test('dhikr counts, targets and daily totals are stored separately', () async {
      expect(store.loadDhikrCount('subhan'), 0);
      expect(store.loadDhikrTarget('subhan'), isNull);
      expect(store.loadDhikrTotal(date), 0);

      await store.saveDhikrCount('subhan', 12);
      await store.saveDhikrCount('hamd', 4);
      await store.saveDhikrTarget('subhan', 5000);
      await store.saveDhikrTotal(date, 16);
      expect(store.loadDhikrCount('subhan'), 12);
      expect(store.loadDhikrCount('hamd'), 4);
      expect(store.loadDhikrCount('akbar'), 0);
      expect(store.loadDhikrTarget('subhan'), 5000);
      expect(store.loadDhikrTarget('hamd'), isNull);
      expect(store.loadDhikrTotal(date), 16);
      expect(store.loadDhikrTotal(date.addDays(1)), 0);
      expect(prefs.getInt('salat.dhikr.count.subhan'), 12);
      expect(prefs.getInt('salat.dhikr.target.subhan'), 5000);
      expect(prefs.getInt('salat.dhikr.total.2026-12-22'), 16);

      // Negative values clamp to zero.
      await store.saveDhikrCount('subhan', -5);
      await store.saveDhikrTotal(date, -1);
      expect(store.loadDhikrCount('subhan'), 0);
      expect(store.loadDhikrTotal(date), 0);
    });
  });

  group('Worship controllers', () {
    late SharedPreferences prefs;
    late FakeSoundService sound;
    late FakeHapticsService haptics;

    Future<ProviderContainer> makeContainer({
      DateTime? now,
      Map<String, Object> initialPrefs = const {},
      SharedPreferences? existingPrefs,
    }) async {
      late SharedPreferences p;
      if (existingPrefs != null) {
        p = existingPrefs;
      } else {
        SharedPreferences.setMockInitialValues(initialPrefs);
        p = await SharedPreferences.getInstance();
      }
      prefs = p;
      sound = FakeSoundService();
      haptics = FakeHapticsService();
      final fixed = now ?? DateTime.utc(2026, 12, 22, 6, 0);
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(p),
          clockProvider.overrideWithValue(() => fixed),
          nowProvider.overrideWithValue(fixed),
          soundServiceProvider.overrideWithValue(sound),
          hapticsServiceProvider.overrideWithValue(haptics),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    Future<void> flush() => Future<void>.delayed(Duration.zero);

    test('prayer tracker toggles, completes, chimes once and persists', () async {
      final container = await makeContainer();
      final initial = container.read(prayerTrackerProvider);
      expect(initial.date, const CalendarDate(2026, 12, 22));
      expect(initial.doneCount, 0);
      expect(initial.isComplete, isFalse);
      expect(initial.streak, 0);
      expect(initial.lastSevenDays, hasLength(7));
      expect(initial.lastSevenDays.last.isToday, isTrue);
      expect(initial.isDone(Prayer.fajr), isFalse);

      final controller = container.read(prayerTrackerProvider.notifier);
      controller.toggle(Prayer.fajr);
      await flush();
      var state = container.read(prayerTrackerProvider);
      expect(state.doneCount, 1);
      expect(state.isDone(Prayer.fajr), isTrue);
      expect(state.lastSevenDays.last.doneCount, 1);
      expect(sound.calls, isEmpty);
      expect(haptics.selectionCalls, 1);
      expect(prefs.getStringList('salat.track.2026-12-22'), ['fajr']);

      // Sunrise is not a salah and is ignored.
      controller.toggle(Prayer.sunrise);
      expect(container.read(prayerTrackerProvider).doneCount, 1);

      // Focused reads rebuild the same state.
      expect(container.read(prayerTrackerProvider).isComplete, isFalse);

      for (final prayer in [Prayer.dhuhr, Prayer.asr, Prayer.maghrib]) {
        controller.toggle(prayer);
        await flush();
      }
      expect(container.read(prayerTrackerProvider).doneCount, 4);
      expect(container.read(prayerTrackerProvider).isComplete, isFalse);
      expect(sound.calls, isEmpty);

      // The fifth prayer completes the day: chime + stronger haptic once.
      controller.toggle(Prayer.isha);
      await flush();
      state = container.read(prayerTrackerProvider);
      expect(state.doneCount, 5);
      expect(state.isComplete, isTrue);
      expect(state.streak, 1);
      expect(state.lastSevenDays.last.complete, isTrue);
      expect(sound.chimeCalls, 1);
      expect(haptics.dhikrTargetCalls, 1);
      expect(
        prefs.getStringList('salat.track.2026-12-22'),
        ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'],
      );

      // A brand new container (app restart) restores the same day.
      final restarted = await makeContainer(existingPrefs: prefs);
      final restored = restarted.read(prayerTrackerProvider);
      expect(restored.doneCount, 5);
      expect(restored.isComplete, isTrue);
      expect(restored.streak, 1);
      expect(restored.date, const CalendarDate(2026, 12, 22));

      // Unchecking breaks completion and the streak.
      controller.toggle(Prayer.fajr);
      await flush();
      state = container.read(prayerTrackerProvider);
      expect(state.doneCount, 4);
      expect(state.isComplete, isFalse);
      expect(state.streak, 0);
      expect(prefs.getStringList('salat.track.2026-12-22'), [
        'dhuhr',
        'asr',
        'maghrib',
        'isha',
      ]);
    });

    test('streak continues from previously completed days', () async {
      final container = await makeContainer(
        initialPrefs: {
          'salat.track.2026-12-21': ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'],
          'salat.track.2026-12-20': ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'],
          'salat.track.2026-12-19': ['fajr', 'isha'],
        },
      );
      final initial = container.read(prayerTrackerProvider);
      // Yesterday and the day before were complete → a 2-day streak even
      // before today is done.
      expect(initial.streak, 2);
      // 16–22 Dec: 16th–18th not stored, 19th partial, 20th & 21st complete,
      // today (22nd) not yet started.
      expect(initial.lastSevenDays.map((d) => d.doneCount).toList(), [
        0,
        0,
        0,
        2,
        5,
        5,
        0,
      ]);
      expect(initial.lastSevenDays[3].date, const CalendarDate(2026, 12, 19));
      expect(initial.lastSevenDays[3].complete, isFalse);
      expect(initial.lastSevenDays[4].date, const CalendarDate(2026, 12, 20));
      expect(initial.lastSevenDays[4].complete, isTrue);
      expect(initial.lastSevenDays[5].complete, isTrue);
      expect(initial.lastSevenDays[6].isToday, isTrue);
      expect(initial.lastSevenDays[6].doneCount, 0);

      final controller = container.read(prayerTrackerProvider.notifier);
      for (final prayer in Prayer.salahPrayers) {
        controller.toggle(prayer);
      }
      await flush();
      expect(container.read(prayerTrackerProvider).streak, 3);
    });

    test('fasting tracker is inactive outside Ramadan and saves status inside', () async {
      final outside = await makeContainer();
      final noRamadan = outside.read(fastingTrackerProvider);
      expect(noRamadan.isRamadan, isFalse);
      expect(noRamadan.range, isNull);
      expect(noRamadan.elapsedDays, 0);
      // Setting a status outside Ramadan is a safe no-op.
      outside.read(fastingTrackerProvider.notifier).setToday(FastingStatus.kept);
      expect(outside.read(fastingTrackerProvider).todayStatus, isNull);
      expect(prefs.getKeys().where((k) => k.startsWith('salat.fast.')), isEmpty);

      // 5 March 2026, 09:00 in Nairobi — inside Ramadan 1447.
      final inside = await makeContainer(now: DateTime.utc(2026, 3, 5, 6, 0));
      var state = inside.read(fastingTrackerProvider);
      expect(state.isRamadan, isTrue);
      expect(state.range, isNotNull);
      final elapsed = state.elapsedDays;
      expect(elapsed, inInclusiveRange(10, 20));
      expect(state.keptCount, 0);
      expect(state.todayStatus, isNull);
      expect(state.isKeptToday, isFalse);

      final controller = inside.read(fastingTrackerProvider.notifier);
      controller.setToday(FastingStatus.kept);
      await flush();
      state = inside.read(fastingTrackerProvider);
      expect(state.todayStatus, FastingStatus.kept);
      expect(state.isKeptToday, isTrue);
      expect(state.keptCount, 1);
      expect(prefs.getString('salat.fast.2026-03-05'), 'kept');

      // Switching to missed replaces the status without changing kept count.
      controller.setToday(FastingStatus.missed);
      await flush();
      state = inside.read(fastingTrackerProvider);
      expect(state.todayStatus, FastingStatus.missed);
      expect(state.isMissedToday, isTrue);
      expect(state.keptCount, 0);
      expect(prefs.getString('salat.fast.2026-03-05'), 'missed');

      // Tapping the selected status again clears it.
      controller.setToday(FastingStatus.missed);
      await flush();
      state = inside.read(fastingTrackerProvider);
      expect(state.todayStatus, isNull);
      expect(prefs.getString('salat.fast.2026-03-05'), isNull);

      // Kept days before today count toward the total.
      await prefs.setString('salat.fast.2026-03-04', 'kept');
      final restarted = await makeContainer(
        now: DateTime.utc(2026, 3, 5, 6, 0),
        existingPrefs: prefs,
      );
      state = restarted.read(fastingTrackerProvider);
      expect(state.keptCount, 1);
      expect(state.elapsedDays, elapsed);
    });

    test('dhikr counter increments, chimes at the target, and persists', () async {
      final container = await makeContainer(
        initialPrefs: {'salat.dhikr.count.subhan': 32, 'salat.dhikr.total.2026-12-22': 40},
      );
      var state = container.read(dhikrProvider);
      expect(state.selected.id, 'subhan');
      expect(state.count, 32);
      expect(state.target, 33);
      expect(state.todayTotal, 40);
      expect(state.isComplete, isFalse);
      expect(state.progress, closeTo(32 / 33, 1e-9));
      expect(state.extra, 0);

      final controller = container.read(dhikrProvider.notifier);
      controller.increment();
      await flush();
      state = container.read(dhikrProvider);
      expect(state.count, 33);
      expect(state.isComplete, isTrue);
      expect(state.progress, 1.0);
      expect(state.todayTotal, 41);
      // Target reached exactly now: one chime + one stronger haptic.
      expect(sound.chimeCalls, 1);
      expect(haptics.dhikrTargetCalls, 1);
      expect(haptics.selectionCalls, 0);
      expect(prefs.getInt('salat.dhikr.count.subhan'), 33);
      expect(prefs.getInt('salat.dhikr.total.2026-12-22'), 41);

      // Going beyond the target counts extra but does not chime again.
      controller.increment();
      await flush();
      state = container.read(dhikrProvider);
      expect(state.count, 34);
      expect(state.extra, 1);
      expect(state.todayTotal, 42);
      expect(sound.chimeCalls, 1);
      expect(haptics.selectionCalls, 1);

      // Decrement corrects the count without touching today's total.
      controller.decrement();
      await flush();
      state = container.read(dhikrProvider);
      expect(state.count, 33);
      expect(state.todayTotal, 42);
      expect(state.isComplete, isTrue);

      // Reset zeroes the counter and removes the "complete" state.
      controller.reset();
      await flush();
      state = container.read(dhikrProvider);
      expect(state.count, 0);
      expect(state.isComplete, isFalse);
      expect(state.todayTotal, 42);
      expect(prefs.getInt('salat.dhikr.count.subhan'), 0);

      // Decrement at zero is a no-op.
      controller.decrement();
      expect(container.read(dhikrProvider).count, 0);

      // Switching phrase loads its own count/target, keeps today's total.
      controller.select(kDhikrItems[1]);
      state = container.read(dhikrProvider);
      expect(state.selected.id, 'hamd');
      expect(state.count, 0);
      expect(state.target, 33);
      expect(state.todayTotal, 42);
      controller.increment();
      await flush();
      state = container.read(dhikrProvider);
      expect(state.count, 1);
      expect(state.todayTotal, 43);
      // Original phrase's count is untouched by the other phrase.
      expect(prefs.getInt('salat.dhikr.count.subhan'), 0);
      expect(prefs.getInt('salat.dhikr.count.hamd'), 1);

      // Targets: presets, custom, clamping; invalid values are clamped.
      controller.setTarget(5000);
      await flush();
      expect(container.read(dhikrProvider).target, 5000);
      expect(prefs.getInt('salat.dhikr.target.hamd'), 5000);
      controller.increment();
      await flush();
      state = container.read(dhikrProvider);
      expect(state.count, 2);
      expect(state.target, 5000);
      expect(state.progress, closeTo(2 / 5000, 1e-9));

      controller.setTarget(0);
      expect(container.read(dhikrProvider).target, kDhikrMinTarget);
      controller.setTarget(999999);
      expect(container.read(dhikrProvider).target, kDhikrMaxTarget);
      expect(prefs.getInt('salat.dhikr.target.hamd'), kDhikrMaxTarget);

      // Restart: counts, targets and today's total are restored.
      controller.setTarget(5000);
      await flush();
      final restarted = await makeContainer(existingPrefs: prefs);
      final restored = restarted.read(dhikrProvider);
      expect(restored.selected.id, 'subhan');
      expect(restored.count, 0);
      expect(restored.todayTotal, 44);
      restarted
          .read(dhikrProvider.notifier)
          .select(kDhikrItems[1]);
      expect(restarted.read(dhikrProvider).count, 2);
      expect(restarted.read(dhikrProvider).target, 5000);
    });

    test('lowering the target below the current count does not replay the chime', () async {
      final container = await makeContainer(
        initialPrefs: {'salat.dhikr.count.subhan': 10},
      );
      final controller = container.read(dhikrProvider.notifier);
      expect(container.read(dhikrProvider).isComplete, isFalse);
      controller.setTarget(5);
      await flush();
      final state = container.read(dhikrProvider);
      expect(state.isComplete, isTrue);
      expect(state.extra, 5);
      expect(sound.calls, isEmpty);
      expect(haptics.dhikrTargetCalls, 0);
    });
  });

  group('formatNumber', () {
    test('groups thousands with commas', () {
      expect(formatNumber(0), '0');
      expect(formatNumber(33), '33');
      expect(formatNumber(999), '999');
      expect(formatNumber(1000), '1,000');
      expect(formatNumber(7000), '7,000');
      expect(formatNumber(12345), '12,345');
      expect(formatNumber(100000), '100,000');
      expect(formatNumber(1234567), '1,234,567');
      expect(formatNumber(-1234), '-1,234');
    });
  });
}
