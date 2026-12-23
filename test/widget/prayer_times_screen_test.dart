import 'package:salat/shared/widgets/localized_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salat/core/utils/calendar_date.dart';
import 'package:salat/features/prayer_times/domain/prayer.dart';
import 'package:salat/features/prayer_times/domain/prayer_calculator.dart';
import 'package:salat/features/prayer_times/domain/prayer_calculation.dart';
import 'package:salat/features/settings/domain/app_settings.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../support/app_harness.dart';

void main() {
  tzdata.initializeTimeZones();
  const calculator = PrayerTimePlusCalculator();

  final today = calculator.calculate(
    const CalculationRequest(
      latitude: -1.2921,
      longitude: 36.8219,
      date: CalendarDate(2026, 12, 22),
      timeZoneId: 'Africa/Nairobi',
      config: PrayerCalculationConfig(),
    ),
  );

  String clock(DateTime time, {bool use24 = false}) {
    final m = time.minute.toString().padLeft(2, '0');
    if (use24) return '${time.hour.toString().padLeft(2, '0')}:$m';
    final h = time.hour % 12 == 0 ? 12 : time.hour % 12;
    return '$h:$m ${time.hour >= 12 ? 'PM' : 'AM'}';
  }

  group('Prayer Times screen — daily view', () {
    testWidgets('shows the date card, all prayer rows and calculation summary', (tester) async {
      final app = AppHarnessController(initialRoute: '/times');
      await app.pump(tester);

      expect(find.text('Prayer Times'), findsOneWidget);
      expect(find.textContaining('Nairobi, Kenya · calculated on this device'), findsOneWidget);
      expect(find.text('Daily'), findsOneWidget);
      expect(find.text('Monthly'), findsOneWidget);

      // Date card with Gregorian date, Hijri date and next prayer.
      expect(find.text('Tuesday, 22 December 2026'), findsOneWidget);
      expect(find.text('13 Rajab 1448 AH'), findsOneWidget);
      expect(find.text('UP NEXT'), findsOneWidget);
      expect(find.text('Dhuhr'), findsWidgets);

      for (final prayer in Prayer.timetableOrder) {
        final key = prayer == Prayer.sunrise ? 'sunrise-time' : 'prayer-time-${prayer.key}';
        await scrollTo(tester, find.byKey(ValueKey(key)));
        final text = tester.widget<Text>(find.byKey(ValueKey(key)));
        final time = today.timeFor(prayer)!;
        expect(text.data, clock(time), reason: prayer.key);
      }

      // Calculation summary card.
      await scrollTo(tester, find.byKey(const ValueKey('daily-calculation-summary')));
      expect(find.text('Calculation & time'), findsOneWidget);
      expect(find.text('Muslim World League'), findsOneWidget);
      expect(find.text('Fajr 18° · Isha 17°'), findsOneWidget);
      expect(find.text('Standard (Shafi’i, Maliki, Hanbali)'), findsOneWidget);
      expect(find.text('Automatic (recommended)'), findsOneWidget);
      expect(find.text('None'), findsOneWidget);
      expect(find.text('Africa/Nairobi (UTC+03:00)'), findsOneWidget);
      expect(find.text('Computed locally. No network connection is used.'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('the next prayer row is highlighted while passed prayers are dimmed', (tester) async {
      final app = AppHarnessController(initialRoute: '/times');
      await app.pump(tester);

      // At 09:00, Fajr and Sunrise have passed; Dhuhr is next.
      Finder inRow(String key, String text) => find.descendant(
        of: find.byKey(ValueKey('prayer-row-$key')),
        matching: find.text(text),
      );

      await scrollTo(tester, find.byKey(const ValueKey('prayer-row-fajr')));
      expect(inRow('fajr', 'Passed'), findsOneWidget);
      expect(inRow('dhuhr', 'Next prayer'), findsOneWidget);
      await scrollTo(tester, find.byKey(const ValueKey('prayer-row-asr')));
      expect(inRow('asr', 'Upcoming'), findsOneWidget);
      expect(find.byKey(const ValueKey('sunrise-info-row')), findsOneWidget);

      // The next-prayer row carries the highlighted decoration.
      final nextDecoration =
          tester.widget<Container>(find.byKey(const ValueKey('prayer-row-dhuhr'))).decoration
              as BoxDecoration;
      final passedDecoration =
          tester.widget<Container>(find.byKey(const ValueKey('prayer-row-fajr'))).decoration
              as BoxDecoration;
      expect(nextDecoration.boxShadow, isNotNull);
      expect(nextDecoration.border, isNot(passedDecoration.border));
      expect(passedDecoration.boxShadow, isNull);
      await disposeApp(tester);
    });

    testWidgets('a modified adjustment shows in the summary with a shortcut to edit', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/times',
        settings: const AppSettings(
          calculation: PrayerCalculationConfig(
            methodId: 'isna',
            asrMethod: AsrMethod.hanafi,
            highLatitudeRule: HighLatitudeRuleOption.middleOfTheNight,
            adjustments: PrayerAdjustments(fajr: 2, isha: -3),
          ),
        ),
      );
      await app.pump(tester);
      await scrollTo(tester, find.byKey(const ValueKey('daily-calculation-summary')));

      expect(find.text('ISNA (North America)'), findsOneWidget);
      expect(find.text('Hanafi (later shadow)'), findsOneWidget);
      expect(find.text('Middle of the night'), findsOneWidget);
      expect(find.text('Fajr +2, Isha -3'), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);

      await tester.tap(find.text('Edit'));
      await settle(tester);
      expect(find.byKey(const ValueKey('adjustments-scroll')), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('Change on the summary opens calculation settings', (tester) async {
      final app = AppHarnessController(initialRoute: '/times');
      await app.pump(tester);
      await scrollTo(tester, find.byKey(const ValueKey('daily-calculation-summary')));
      await tester.tap(find.text('Change'));
      await settle(tester);
      expect(find.byKey(const ValueKey('calculation-screen-scroll')), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('shares the daily timetable as formatted text', (tester) async {
      final share = FakeShareService();
      final app = AppHarnessController(initialRoute: '/times', share: share);
      await app.pump(tester);

      await tester.tap(find.byKey(const ValueKey('share-timetable-button')));
      await settle(tester);

      expect(share.calls, 1);
      expect(share.lastSubject, 'Prayer times — Nairobi, Kenya');
      final text = share.lastText!;
      expect(text, contains('Salat — Prayer Times'));
      expect(text, contains('Tuesday, 22 December 2026'));
      expect(text, contains('13 Rajab 1448 AH'));
      expect(text, contains('Fajr: ${clock(today.fajr!)}'));
      expect(text, contains('Sunrise (not a salah): ${clock(today.sunrise!)}'));
      expect(text, contains('Dhuhr: ${clock(today.dhuhr!)}'));
      expect(text, contains('Isha: ${clock(today.isha!)}'));
      expect(text, contains('Qibla from true north: 7.2° (North, slightly east)'));
      expect(text, endsWith('Calculated offline on-device with Salat.\n'));
      await disposeApp(tester);
    });

    testWidgets('explains when the platform cannot share', (tester) async {
      final share = FakeShareService(result: false);
      final app = AppHarnessController(initialRoute: '/times', share: share);
      await app.pump(tester);

      await tester.tap(find.byKey(const ValueKey('share-timetable-button')));
      await settle(tester);
      expect(share.calls, 1);
      expect(find.text('Sharing is not available on this device.'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('respects 24-hour format and hidden sunrise', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/times',
        settings: const AppSettings(
          timeFormat: TimeFormatPreference.twentyFourHour,
          showSunrise: false,
          hijriOffset: -1,
        ),
      );
      await app.pump(tester);

      expect(find.text('12 Rajab 1448 AH'), findsOneWidget);
      await scrollTo(tester, find.byKey(const ValueKey('prayer-time-isha')));
      expect(find.byKey(const ValueKey('sunrise-info-row')), findsNothing);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('prayer-time-dhuhr'))).data,
        clock(today.dhuhr!, use24: true),
      );
      await disposeApp(tester);
    });
  });

  group('Prayer Times screen — monthly view', () {
    Future<void> openMonthly(WidgetTester tester) async {
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('times-view-toggle')),
          matching: find.text('Monthly'),
        ),
      );
      await settle(tester);
    }

    testWidgets('builds the whole month offline with Hijri range', (tester) async {
      final app = AppHarnessController(initialRoute: '/times');
      await app.pump(tester);
      await openMonthly(tester);

      expect(
        tester.widget<Text>(find.byKey(const ValueKey('monthly-month-label'))).data,
        'December 2026',
      );
      expect(find.text('Jumada al-Akhirah – Rajab 1448 AH'), findsOneWidget);
      expect(
        find.textContaining('Nairobi, Kenya · Muslim World League · Standard Asr'),
        findsOneWidget,
      );
      // Current month: no "Today" jump button.
      expect(find.byKey(const ValueKey('month-today')), findsNothing);

      // Today's row is present with the same times as the daily view.
      final row = find.byKey(const ValueKey('monthly-row-2026-12-22'));
      await scrollTo(tester, row);
      expect(row, findsOneWidget);
      for (final prayer in Prayer.salahPrayers) {
        final cell = find.byKey(ValueKey('monthly-cell-2026-12-22-${prayer.key}'));
        final text = tester.widget<Text>(cell);
        expect(text.data, clock(today.timeFor(prayer)!), reason: prayer.key);
      }
      // Sunrise column is included when enabled.
      expect(find.byKey(const ValueKey('monthly-cell-2026-12-22-sunrise')), findsOneWidget);

      // The month runs to the 31st.
      final lastDay = find.byKey(const ValueKey('monthly-row-2026-12-31'));
      await scrollTo(tester, lastDay);
      expect(lastDay, findsOneWidget);
      expect(find.byKey(const ValueKey('monthly-row-2026-12-32')), findsNothing);
      await disposeApp(tester);
    });

    testWidgets('the frozen day stub column tracks the table when scrolling', (tester) async {
      final app = AppHarnessController(initialRoute: '/times');
      await app.pump(tester);
      await openMonthly(tester);

      // (The table auto-scrolls to today, so the stub starts around Dec 22.)
      // Scrolling the body to the last day scrolls the stub along with it.
      await scrollTo(tester, find.byKey(const ValueKey('monthly-row-2026-12-31')));
      expect(find.byKey(const ValueKey('monthly-day-2026-12-31')), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('month navigation moves across the year boundary and back', (tester) async {
      final app = AppHarnessController(initialRoute: '/times');
      await app.pump(tester);
      await openMonthly(tester);

      await tester.tap(find.byKey(const ValueKey('month-next')));
      await settle(tester);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('monthly-month-label'))).data,
        'January 2027',
      );
      expect(find.text('Rajab – Sha\'ban 1448 AH'), findsOneWidget);
      expect(find.byKey(const ValueKey('month-today')), findsOneWidget);
      await scrollTo(tester, find.byKey(const ValueKey('monthly-row-2027-01-31')));
      expect(find.byKey(const ValueKey('monthly-row-2027-01-31')), findsOneWidget);
      await scrollToTop(tester);

      await tester.tap(find.byKey(const ValueKey('month-today')));
      await settle(tester);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('monthly-month-label'))).data,
        'December 2026',
      );
      expect(find.byKey(const ValueKey('month-today')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('month-prev')));
      await settle(tester);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('monthly-month-label'))).data,
        'November 2026',
      );
      await scrollTo(tester, find.byKey(const ValueKey('monthly-row-2026-11-30')));
      expect(find.byKey(const ValueKey('monthly-row-2026-11-30')), findsOneWidget);
      expect(find.byKey(const ValueKey('monthly-row-2026-11-31')), findsNothing);
      await disposeApp(tester);
    });

    testWidgets('shares the monthly timetable for the displayed month', (tester) async {
      final share = FakeShareService();
      final app = AppHarnessController(initialRoute: '/times', share: share);
      await app.pump(tester);
      await openMonthly(tester);

      await tester.tap(find.byKey(const ValueKey('share-timetable-button')));
      await settle(tester);

      expect(share.calls, 1);
      expect(share.lastSubject, 'Prayer timetable — December 2026');
      final text = share.lastText!;
      expect(text, startsWith('Salat — Prayer Times\nNairobi, Kenya\nDecember 2026\n'));
      expect(text, contains('Muslim World League (Fajr 18° · Isha 17°) · Standard Asr'));
      // One line per day of December.
      expect(RegExp(r'^(Mon|Tue|Wed|Thu|Fri|Sat|Sun) \d+: ', multiLine: true).allMatches(text), hasLength(31));
      expect(text, contains('Tue 22: Fajr ${clock(today.fajr!)}'));
      expect(text, contains('Thu 31:'));

      // Moving to the next month and sharing uses that month.
      await tester.tap(find.byKey(const ValueKey('month-next')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('share-timetable-button')));
      await settle(tester);
      expect(share.lastSubject, 'Prayer timetable — January 2027');
      expect(share.lastText, contains('January 2027'));
      expect(RegExp(r'^(Mon|Tue|Wed|Thu|Fri|Sat|Sun) \d+: ', multiLine: true).allMatches(share.lastText!), hasLength(31));
      await disposeApp(tester);
    });

    testWidgets('monthly view hides sunrise and uses 24-hour times per settings', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/times',
        settings: const AppSettings(
          timeFormat: TimeFormatPreference.twentyFourHour,
          showSunrise: false,
        ),
      );
      await app.pump(tester);
      await openMonthly(tester);

      // The note is pinned below the table, so it is visible straight away.
      expect(find.textContaining('Hours use 24-hour format.'), findsOneWidget);
      await scrollTo(tester, find.textContaining('Hours use 24-hour format.'));
      expect(find.textContaining('Hours use 24-hour format.'), findsOneWidget);

      await scrollToTop(tester);
      await scrollTo(tester, find.byKey(const ValueKey('monthly-row-2026-12-22')));
      expect(find.byKey(const ValueKey('monthly-cell-2026-12-22-sunrise')), findsNothing);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('monthly-cell-2026-12-22-dhuhr'))).data,
        clock(today.dhuhr!, use24: true),
      );
      await disposeApp(tester);
    });
  });
}
