import 'package:salat/shared/widgets/localized_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salat/features/prayer_times/domain/prayer.dart';
import 'package:salat/features/worship/domain/dhikr.dart';
import 'package:salat/features/worship/domain/divine_name.dart';
import 'package:salat/features/worship/domain/dua.dart';

import '../support/app_harness.dart';

void main() {
  Finder key(String value) => find.byKey(ValueKey(value));

  Future<void> openTab(WidgetTester tester, String tab) async {
    await tester.tap(key('worship-tab-$tab'));
    await settle(tester);
  }

  group('Worship — Prayer Tracker', () {
    testWidgets('prayer checklist updates progress, streak, last-7-days and persists', (tester) async {
      final app = AppHarnessController(initialRoute: '/worship');
      final harness = await app.pump(tester);

      expect(key('worship-screen'), findsOneWidget);
      expect(find.text('Worship'), findsWidgets);
      for (final tab in ['tracker', 'dhikr', 'duas', 'names']) {
        expect(key('worship-tab-$tab'), findsOneWidget, reason: tab);
      }

      // Tracker opens first.
      expect(key('prayer-tracker-card'), findsOneWidget);
      expect(find.text('Prayer Tracker'), findsOneWidget);
      expect(tester.widget<Text>(key('tracker-summary')).data, '0/5 today');
      expect(
        tester.widget<LinearProgressIndicator>(key('tracker-progress')).value,
        0,
      );
      expect(key('tracker-complete-pill'), findsNothing);
      for (final prayer in Prayer.salahPrayers) {
        await scrollTo(tester, key('tracker-toggle-${prayer.key}'));
        expect(key('tracker-toggle-${prayer.key}'), findsOneWidget, reason: prayer.key);
      }
      // Prayer times are shown next to each prayer.
      expect(find.textContaining('AM'), findsWidgets);
      // Not Ramadan → no fasting card.
      expect(key('fasting-tracker-card'), findsNothing);

      // Mark four prayers.
      for (final prayer in ['fajr', 'dhuhr', 'asr', 'maghrib']) {
        final toggle = key('tracker-toggle-$prayer');
        await scrollTo(tester, toggle);
        await tester.tap(toggle);
        await settle(tester);
      }
      await scrollToTop(tester);
      expect(tester.widget<Text>(key('tracker-summary')).data, '4/5 today');
      expect(
        tester.widget<LinearProgressIndicator>(key('tracker-progress')).value,
        closeTo(0.8, 1e-9),
      );
      expect(key('tracker-complete-pill'), findsNothing);
      expect(harness.sound.chimeCalls, 0);
      expect(harness.haptics.selectionCalls, greaterThanOrEqualTo(4));

      // Fifth completes the day: streak 1, chime + stronger haptic once.
      final isha = key('tracker-toggle-isha');
      await scrollTo(tester, isha);
      await tester.tap(isha);
      await settle(tester);
      await scrollToTop(tester);
      expect(
        tester.widget<Text>(key('tracker-summary')).data,
        '5/5 today · 1-day streak',
      );
      expect(key('tracker-complete-pill'), findsOneWidget);
      expect(
        tester.widget<LinearProgressIndicator>(key('tracker-progress')).value,
        1,
      );
      expect(harness.sound.chimeCalls, 1);
      expect(harness.haptics.dhikrTargetCalls, 1);
      expect(
        app.preferences.getStringList('salat.track.2026-12-22'),
        ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'],
      );
      expect(find.text('Done'), findsNWidgets(5));

      // The last-7-days grid is oldest → newest ending today, showing 5 today.
      await scrollTo(tester, key('tracker-day-2026-12-16'));
      for (var day = 16; day <= 22; day++) {
        expect(key('tracker-day-2026-12-$day'), findsOneWidget, reason: '$day');
      }
      expect(
        find.descendant(of: key('tracker-day-2026-12-22'), matching: find.text('5')),
        findsOneWidget,
      );
      await scrollTo(tester, find.textContaining('Saved on this device only'));
      expect(
        find.textContaining('streak counts days when all 5 prayers are marked done'),
        findsOneWidget,
      );

      // Unchecking Fajr breaks completion; streak falls back to 0 (yesterday
      // was not complete).
      await scrollToTop(tester);
      final fajr = key('tracker-toggle-fajr');
      await scrollTo(tester, fajr);
      await tester.tap(fajr);
      await settle(tester);
      await scrollToTop(tester);
      expect(tester.widget<Text>(key('tracker-summary')).data, '4/5 today');
      expect(key('tracker-complete-pill'), findsNothing);
      expect(
        app.preferences.getStringList('salat.track.2026-12-22'),
        ['dhuhr', 'asr', 'maghrib', 'isha'],
      );
      await disposeApp(tester);
    });

    testWidgets('a returning user sees saved prayers, streak and 7-day history', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/worship',
        initialPreferences: {
          'salat.track.2026-12-21': ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'],
          'salat.track.2026-12-20': ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'],
          'salat.track.2026-12-19': ['fajr', 'isha'],
          'salat.track.2026-12-22': ['fajr', 'dhuhr', 'asr'],
        },
      );
      await app.pump(tester);
      expect(
        tester.widget<Text>(key('tracker-summary')).data,
        '3/5 today · 2-day streak',
      );
      expect(
        tester.widget<LinearProgressIndicator>(key('tracker-progress')).value,
        closeTo(0.6, 1e-9),
      );
      await scrollTo(tester, key('tracker-day-2026-12-19'));
      expect(
        find.descendant(of: key('tracker-day-2026-12-20'), matching: find.text('5')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: key('tracker-day-2026-12-21'), matching: find.text('5')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: key('tracker-day-2026-12-19'), matching: find.text('2')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: key('tracker-day-2026-12-22'), matching: find.text('3')),
        findsOneWidget,
      );
      await disposeApp(tester);
    });

    testWidgets('Fasting Tracker appears only during Ramadan and saves kept/missed', (tester) async {
      // 5 March 2026, 09:00 in Nairobi — Ramadan 1447.
      final app = AppHarnessController(
        initialRoute: '/worship',
        now: DateTime.utc(2026, 3, 5, 6, 0),
      );
      final harness = await app.pump(tester);

      final card = key('fasting-tracker-card');
      await scrollTo(tester, card);
      expect(card, findsOneWidget);
      expect(find.text('Fasting Tracker'), findsOneWidget);
      expect(find.text('Ramadan'), findsWidgets);
      final summary = tester.widget<Text>(key('fasting-summary')).data!;
      final match = RegExp(r'^0/(\d+) fasts kept$').firstMatch(summary);
      expect(match, isNotNull, reason: summary);
      final elapsed = int.parse(match!.group(1)!);
      expect(elapsed, inInclusiveRange(10, 20));

      final kept = key('fasting-option-kept');
      final missed = key('fasting-option-missed');
      await scrollTo(tester, kept);
      await tester.tap(kept);
      await settle(tester);
      expect(
        tester.widget<Text>(key('fasting-summary')).data,
        '1/$elapsed fasts kept',
      );
      expect(harness.haptics.selectionCalls, greaterThanOrEqualTo(1));
      final fastKeys = app.preferences
          .getKeys()
          .where((k) => k.startsWith('salat.fast.'))
          .toList();
      expect(fastKeys, hasLength(1));
      expect(app.preferences.getString(fastKeys.single), 'kept');

      // Switching to missed replaces today's status.
      await scrollTo(tester, missed);
      await tester.tap(missed);
      await settle(tester);
      expect(
        tester.widget<Text>(key('fasting-summary')).data,
        '0/$elapsed fasts kept',
      );
      expect(app.preferences.getString(fastKeys.single), 'missed');

      // Tapping the selected status again clears it.
      await tester.tap(missed);
      await settle(tester);
      expect(app.preferences.getString(fastKeys.single), isNull);
      expect(
        tester.widget<Text>(key('fasting-summary')).data,
        '0/$elapsed fasts kept',
      );

      await scrollTo(tester, find.textContaining('Shown during Ramadan only'));
      expect(find.textContaining('Shown during Ramadan only'), findsOneWidget);
      await disposeApp(tester);
    });
  });

  group('Worship — Dhikr', () {
    testWidgets('counter increments, reaches the target with a chime, and keeps today\'s total', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/worship',
        initialPreferences: {
          'salat.dhikr.count.subhan': 32,
          'salat.dhikr.total.2026-12-22': 40,
        },
      );
      final harness = await app.pump(tester);
      await openTab(tester, 'dhikr');

      expect(key('dhikr-tab-scroll'), findsOneWidget);
      expect(find.text('Dhikr Counter'), findsOneWidget);
      expect(tester.widget<Text>(key('dhikr-arabic')).data, 'سُبْحَانَ ٱللَّٰهِ');
      expect(
        tester.widget<Text>(key('dhikr-subtitle')).data,
        'SubhanAllah · target 33',
      );
      expect(
        find.descendant(of: key('dhikr-today-total'), matching: find.text('40 today')),
        findsOneWidget,
      );
      // All six dhikr phrases are offered.
      await scrollTo(tester, key('dhikr-chip-hawla'));
      for (final item in kDhikrItems) {
        expect(key('dhikr-chip-${item.id}'), findsOneWidget, reason: item.id);
      }

      await scrollTo(tester, key('dhikr-count-button'));
      expect(tester.widget<Text>(key('dhikr-count')).data, '32');
      expect(key('dhikr-complete-message'), findsNothing);

      // Tap once: 33 → target reached → chime + stronger haptic.
      await tester.tap(key('dhikr-count-button'));
      await settle(tester);
      expect(tester.widget<Text>(key('dhikr-count')).data, '33');
      expect(key('dhikr-complete-message'), findsOneWidget);
      expect(find.text('Target reached — may it be accepted.'), findsOneWidget);
      expect(harness.sound.chimeCalls, 1);
      expect(harness.haptics.dhikrTargetCalls, 1);
      expect(app.preferences.getInt('salat.dhikr.count.subhan'), 33);
      expect(app.preferences.getInt('salat.dhikr.total.2026-12-22'), 41);
      await scrollToTop(tester);
      expect(
        find.descendant(of: key('dhikr-today-total'), matching: find.text('41 today')),
        findsOneWidget,
      );

      // Extra taps count beyond the target but do not chime again.
      await scrollTo(tester, key('dhikr-count-button'));
      await tester.tap(key('dhikr-count-button'));
      await settle(tester);
      expect(tester.widget<Text>(key('dhikr-count')).data, '34');
      expect(find.textContaining('+1 extra'), findsOneWidget);
      await scrollTo(tester, key('dhikr-complete-message'));
      expect(find.textContaining('+1 beyond target'), findsOneWidget);
      expect(harness.sound.chimeCalls, 1);
      expect(harness.haptics.selectionCalls, 1);
      expect(app.preferences.getInt('salat.dhikr.count.subhan'), 34);

      // −1 corrects the count.
      final decrement = key('dhikr-decrement');
      await scrollTo(tester, decrement);
      await tester.tap(decrement);
      await settle(tester);
      await scrollTo(tester, key('dhikr-count-button'));
      expect(tester.widget<Text>(key('dhikr-count')).data, '33');

      // Reset zeroes the counter but keeps today's total (taps were real).
      final reset = key('dhikr-reset');
      await scrollTo(tester, reset);
      await tester.tap(reset);
      await settle(tester);
      await scrollTo(tester, key('dhikr-count-button'));
      expect(tester.widget<Text>(key('dhikr-count')).data, '0');
      expect(key('dhikr-complete-message'), findsNothing);
      expect(app.preferences.getInt('salat.dhikr.count.subhan'), 0);
      await scrollToTop(tester);
      expect(
        find.descendant(of: key('dhikr-today-total'), matching: find.text('42 today')),
        findsOneWidget,
      );
      await disposeApp(tester);
    });

    testWidgets('switching dhikr loads its own count; presets and custom targets work', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/worship',
        initialPreferences: {
          'salat.dhikr.count.hamd': 7,
          'salat.dhikr.total.2026-12-22': 9,
        },
      );
      final harness = await app.pump(tester);
      await openTab(tester, 'dhikr');

      // Switch to Alhamdulillah: its saved count (7) and default target (33).
      final hamd = key('dhikr-chip-hamd');
      await scrollTo(tester, hamd);
      await tester.tap(hamd);
      await settle(tester);
      await scrollToTop(tester);
      expect(tester.widget<Text>(key('dhikr-arabic')).data, 'ٱلْحَمْدُ لِلَّٰهِ');
      expect(
        tester.widget<Text>(key('dhikr-subtitle')).data,
        'Alhamdulillah · target 33',
      );
      expect(
        find.descendant(of: key('dhikr-today-total'), matching: find.text('9 today')),
        findsOneWidget,
      );
      await scrollTo(tester, key('dhikr-count-button'));
      expect(tester.widget<Text>(key('dhikr-count')).data, '7');

      // Preset targets.
      await scrollToTop(tester);
      final thousand = key('dhikr-target-1000');
      await scrollTo(tester, thousand);
      await tester.tap(thousand);
      await settle(tester);
      await scrollToTop(tester);
      expect(
        tester.widget<Text>(key('dhikr-subtitle')).data,
        'Alhamdulillah · target 1,000',
      );
      expect(app.preferences.getInt('salat.dhikr.target.hamd'), 1000);

      // Custom target.
      final customField = key('dhikr-custom-target');
      await scrollTo(tester, customField);
      await tester.enterText(customField, '7000');
      await tester.pump();
      await tester.tap(key('dhikr-set-target'));
      await settle(tester);
      expect(app.preferences.getInt('salat.dhikr.target.hamd'), 7000);
      await scrollToTop(tester);
      expect(
        tester.widget<Text>(key('dhikr-subtitle')).data,
        'Alhamdulillah · target 7,000',
      );

      // Invalid custom target shows an inline error and changes nothing.
      await scrollTo(tester, customField);
      await tester.enterText(customField, '0');
      await tester.pump();
      await tester.tap(key('dhikr-set-target'));
      await settle(tester);
      expect(key('dhikr-target-error'), findsOneWidget);
      expect(find.text('Enter a number from 1 to 100,000'), findsOneWidget);
      expect(app.preferences.getInt('salat.dhikr.target.hamd'), 7000);

      // With target 7,000 one tap gives 8 and adds to today's total.
      await scrollTo(tester, key('dhikr-count-button'));
      await tester.tap(key('dhikr-count-button'));
      await settle(tester);
      expect(tester.widget<Text>(key('dhikr-count')).data, '8');
      expect(harness.sound.chimeCalls, 0);
      expect(app.preferences.getInt('salat.dhikr.count.hamd'), 8);
      expect(app.preferences.getInt('salat.dhikr.total.2026-12-22'), 10);
      await disposeApp(tester);
    });

    testWidgets('saved target and count are restored without replaying the chime', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/worship',
        initialPreferences: {
          'salat.dhikr.count.subhan': 120,
          'salat.dhikr.target.subhan': 100,
          'salat.dhikr.total.2026-12-22': 130,
        },
      );
      await app.pump(tester);
      await openTab(tester, 'dhikr');
      expect(
        tester.widget<Text>(key('dhikr-subtitle')).data,
        'SubhanAllah · target 100',
      );
      expect(
        find.descendant(of: key('dhikr-today-total'), matching: find.text('130 today')),
        findsOneWidget,
      );
      await scrollTo(tester, key('dhikr-count-button'));
      expect(tester.widget<Text>(key('dhikr-count')).data, '120');
      expect(key('dhikr-complete-message'), findsOneWidget);
      await scrollTo(tester, key('dhikr-complete-message'));
      expect(find.textContaining('+20 beyond target'), findsOneWidget);
      expect(app.harness.sound.chimeCalls, 0);
      await disposeApp(tester);
    });
  });

  group('Worship — Duas', () {
    testWidgets('lists all 15 duas with occasion filters and search', (tester) async {
      final app = AppHarnessController(initialRoute: '/worship');
      await app.pump(tester);
      await openTab(tester, 'duas');

      expect(find.text('Daily Duas'), findsOneWidget);
      expect(
        find.descendant(of: key('duas-count'), matching: find.text('15 duas')),
        findsOneWidget,
      );
      // Filters: All + 4 occasions.
      for (final slug in ['all', 'morning', 'evening', 'after-prayer', 'daily-life']) {
        await scrollToTop(tester);
        await scrollTo(tester, key('dua-filter-$slug'));
        expect(key('dua-filter-$slug'), findsOneWidget, reason: slug);
      }
      await scrollToTop(tester);

      // First card with Arabic, transliteration, translation, reference.
      expect(key('dua-card-morning-sovereignty'), findsOneWidget);
      expect(
        tester.widget<Text>(key('dua-arabic-morning-sovereignty')).data,
        startsWith('أَصْبَحْنَا'),
      );
      expect(find.text('Sahih Muslim'), findsWidgets);

      // Filter: Evening.
      final evening = key('dua-filter-evening');
      await scrollTo(tester, evening);
      await tester.tap(evening);
      await settle(tester);
      final eveningCount =
          kDuas.where((d) => d.categories.contains('Evening')).length;
      expect(
        find.descendant(of: key('duas-count'), matching: find.text('$eveningCount duas')),
        findsOneWidget,
      );
      expect(key('dua-card-morning-sovereignty'), findsNothing);
      expect(key('dua-card-evening-bika'), findsOneWidget);
      // Repeat badge renders for 7x.
      final sufficient = key('dua-card-sufficient');
      await scrollTo(tester, sufficient);
      expect(
        find.descendant(of: sufficient, matching: find.text('7X')),
        findsOneWidget,
      );

      // Search within the Evening filter.
      await scrollToTop(tester);
      final search = key('dua-search-field');
      await tester.enterText(search, 'final return');
      await settle(tester);
      expect(
        find.descendant(of: key('duas-count'), matching: find.text('1 duas')),
        findsOneWidget,
      );
      expect(key('dua-card-evening-bika'), findsOneWidget);
      expect(key('dua-card-sufficient'), findsNothing);

      // No results → friendly empty state with the query.
      await tester.enterText(search, 'zzzz');
      await settle(tester);
      expect(key('duas-empty'), findsOneWidget);
      expect(find.text('No duas match “zzzz”.'), findsOneWidget);
      expect(
        find.descendant(of: key('duas-count'), matching: find.text('0 duas')),
        findsOneWidget,
      );

      // Clear search via the clear button; back to the Evening list.
      await tester.tap(find.byTooltip('Clear search'));
      await settle(tester);
      expect(key('dua-card-evening-bika'), findsOneWidget);
      expect(
        find.descendant(of: key('duas-count'), matching: find.text('$eveningCount duas')),
        findsOneWidget,
      );

      // Back to All, then search by reference (case-insensitive).
      await scrollToTop(tester);
      final all = key('dua-filter-all');
      await scrollTo(tester, all);
      await tester.tap(all);
      await settle(tester);
      await scrollToTop(tester);
      await tester.enterText(search, 'tirmidhi');
      await settle(tester);
      final tirmidhiCount =
          kDuas.where((d) => d.reference.toLowerCase().contains('tirmidhi')).length;
      expect(
        find.descendant(
          of: key('duas-count'),
          matching: find.text('$tirmidhiCount duas'),
        ),
        findsOneWidget,
      );
      await disposeApp(tester);
    });
  });

  group('Worship — 99 Names', () {
    testWidgets('shows name of the day, preview list, show-all toggle and search', (tester) async {
      final app = AppHarnessController(initialRoute: '/worship');
      await app.pump(tester);
      await openTab(tester, 'names');

      // Name of the day is deterministic from the date.
      expect(key('names-name-of-day'), findsOneWidget);
      final label = tester.widget<Text>(key('names-name-of-day-label')).data!;
      expect(label, matches(RegExp(r'^NAME OF THE DAY · \d+/99$')));
      final id = int.parse(RegExp(r'(\d+)/99').firstMatch(label)!.group(1)!);
      expect(id, inInclusiveRange(1, 99));
      expect(tester.widget<Text>(key('names-name-of-day-arabic')).data, isNotEmpty);
      expect(tester.widget<Text>(key('names-name-of-day-meaning')).data, contains(' · '));
      expect(
        find.descendant(of: key('names-count'), matching: find.text('99 names')),
        findsOneWidget,
      );

      // Only the first 9 names are shown before "Show all".
      expect(key('name-card-1'), findsOneWidget);
      expect(key('name-card-3'), findsOneWidget);
      expect(key('name-card-10'), findsNothing);
      expect(find.text('Ar-Rahman'), findsWidgets);
      expect(find.text('The Most Merciful'), findsWidgets);

      // Show all 99.
      final showAll = key('names-show-all');
      await scrollTo(tester, showAll);
      await tester.tap(showAll);
      await settle(tester);
      expect(find.text('Show less'), findsOneWidget);
      await scrollTo(tester, key('name-card-99'));
      expect(key('name-card-99'), findsOneWidget);

      // Collapse again.
      await scrollTo(tester, key('names-show-all'));
      await tester.tap(key('names-show-all'));
      await settle(tester);
      expect(find.text('Show all 99 names'), findsOneWidget);
      await scrollToTop(tester);
      expect(key('name-card-10'), findsNothing);

      // Search by meaning.
      final search = key('names-search-field');
      await scrollTo(tester, search);
      await tester.enterText(search, 'Most Merciful');
      await settle(tester);
      final mercifulCount =
          kDivineNames.where((n) => n.matches('Most Merciful')).length;
      expect(
        find.descendant(
          of: key('names-count'),
          matching: find.text('$mercifulCount names'),
        ),
        findsOneWidget,
      );
      expect(key('name-card-1'), findsOneWidget);
      expect(key('name-card-9'), findsNothing);
      expect(key('names-show-all'), findsNothing);

      // Search by number.
      await tester.enterText(search, '99');
      await settle(tester);
      expect(key('name-card-99'), findsOneWidget);
      expect(key('name-card-1'), findsNothing);

      // Search by transliteration, case-insensitive.
      await tester.enterText(search, 'al-malik');
      await settle(tester);
      expect(key('name-card-3'), findsOneWidget);

      // Search by Arabic text.
      await tester.enterText(search, 'ٱلرَّحْمَٰنُ');
      await settle(tester);
      expect(key('name-card-1'), findsOneWidget);

      // No match.
      await tester.enterText(search, 'zzzz');
      await settle(tester);
      expect(key('names-empty'), findsOneWidget);
      expect(find.text('No names match “zzzz”.'), findsOneWidget);
      expect(
        find.descendant(of: key('names-count'), matching: find.text('0 names')),
        findsOneWidget,
      );

      // Clear restores the preview list.
      await tester.tap(find.byTooltip('Clear search'));
      await settle(tester);
      expect(key('name-card-1'), findsOneWidget);
      expect(key('name-card-10'), findsNothing);
      expect(
        find.descendant(of: key('names-count'), matching: find.text('99 names')),
        findsOneWidget,
      );
      await disposeApp(tester);
    });
  });

  group('Worship — navigation & layout', () {
    testWidgets('bottom bar Worship tab opens on Tracker and remembers the selected section', (tester) async {
      final app = AppHarnessController(initialRoute: '/home');
      await app.pump(tester);
      await tester.tap(find.text('Worship'));
      await settle(tester);
      expect(key('worship-screen'), findsOneWidget);
      expect(key('prayer-tracker-card'), findsOneWidget);

      await openTab(tester, 'names');
      expect(key('names-tab-scroll'), findsOneWidget);

      // Leaving and coming back keeps the last section.
      await tester.tap(find.text('Home'));
      await settle(tester);
      expect(key('home-scroll'), findsOneWidget);
      await tester.tap(find.text('Worship'));
      await settle(tester);
      expect(key('names-tab-scroll'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('all four sections render on a small screen without overflow', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/worship',
        surfaceSize: const Size(320, 568),
      );
      await app.pump(tester);
      expect(tester.takeException(), isNull);
      await scrollTo(tester, find.textContaining('Saved on this device only'));
      expect(tester.takeException(), isNull);

      await openTab(tester, 'dhikr');
      await scrollTo(tester, key('dhikr-reset'));
      expect(tester.takeException(), isNull);

      await openTab(tester, 'duas');
      await scrollTo(tester, key('dua-card-morning-sovereignty'));
      expect(tester.takeException(), isNull);

      await openTab(tester, 'names');
      await scrollTo(tester, key('names-show-all'));
      expect(tester.takeException(), isNull);
      await disposeApp(tester);
    });
  });
}
