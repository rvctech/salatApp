import 'package:salat/shared/widgets/localized_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salat/core/utils/calendar_date.dart';
import 'package:salat/features/islamic_calendar/domain/hijri_calendar_service.dart';
import 'package:salat/features/settings/domain/app_settings.dart';

import '../support/app_harness.dart';

void main() {
  const hijri = HijriCalendarService();

  group('Islamic calendar screen', () {
    testWidgets('shows the Gregorian month grid with Hijri day numbers', (tester) async {
      final app = AppHarnessController(initialRoute: '/calendar');
      await app.pump(tester);

      expect(find.text('Islamic Calendar'), findsOneWidget);
      expect(find.text('Today · 13 Rajab 1448 AH'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('calendar-month-label'))).data,
        'December 2026',
      );
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('calendar-hijri-range'))).data,
        'Jumada al-Akhirah – Rajab 1448 AH',
      );

      // The grid contains every day of December (and no spill-over days).
      for (var day = 1; day <= 31; day++) {
        expect(
          find.byKey(ValueKey('calendar-day-2026-12-${day.toString().padLeft(2, '0')}')),
          findsOneWidget,
          reason: 'December $day',
        );
      }
      expect(find.byKey(const ValueKey('calendar-day-2026-12-32')), findsNothing);
      expect(find.byKey(const ValueKey('calendar-day-2027-01-01')), findsNothing);

      // Default week starts on Monday.
      expect(find.text('Mon'), findsOneWidget);
      expect(find.text('Sun'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Mon')).dx,
        lessThan(tester.getTopLeft(find.text('Sun')).dx),
      );

      // The Hijri day number for 22 December 2026 (13 Rajab) is rendered in
      // the same cell as the Gregorian day.
      final cell = find.byKey(const ValueKey('calendar-day-2026-12-22'));
      expect(
        find.descendant(of: cell, matching: find.text('22')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: cell, matching: find.text('13')),
        findsOneWidget,
      );

      // The current month has no jump-to-today button.
      expect(find.byKey(const ValueKey('calendar-today')), findsNothing);
      await disposeApp(tester);
    });

    testWidgets('week start preference rotates the weekday header', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/calendar',
        settings: const AppSettings(weekStart: WeekStartPreference.sunday),
      );
      await app.pump(tester);

      expect(
        tester.getTopLeft(find.text('Sun')).dx,
        lessThan(tester.getTopLeft(find.text('Mon')).dx),
      );
      expect(
        tester.getTopLeft(find.text('Sat')).dx,
        greaterThan(tester.getTopLeft(find.text('Fri')).dx),
      );
      await disposeApp(tester);

      final app2 = AppHarnessController(
        initialRoute: '/calendar',
        settings: const AppSettings(weekStart: WeekStartPreference.saturday),
      );
      await app2.pump(tester);
      expect(
        tester.getTopLeft(find.text('Sat')).dx,
        lessThan(tester.getTopLeft(find.text('Sun')).dx),
      );
      await disposeApp(tester);
    });

    testWidgets('tapping a day opens the detail sheet with both dates', (tester) async {
      final app = AppHarnessController(initialRoute: '/calendar');
      await app.pump(tester);

      final cell = find.byKey(const ValueKey('calendar-day-2026-12-22'));
      await scrollTo(tester, cell);
      await tester.tap(cell);
      await settle(tester);

      expect(find.byKey(const ValueKey('calendar-day-sheet')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('calendar-day-sheet')),
          matching: find.text('Tuesday, 22 December 2026'),
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('day-sheet-hijri'))).data,
        '13 Rajab 1448 AH',
      );
      expect(find.text('No highlighted Islamic occasion falls on this date.'), findsOneWidget);
      expect(find.textContaining('Umm al-Qura'), findsWidgets);

      // Dismiss the sheet by tapping the barrier.
      await tester.tapAt(const Offset(10, 10));
      await settle(tester);
      expect(find.byKey(const ValueKey('calendar-day-sheet')), findsNothing);
      await disposeApp(tester);
    });

    testWidgets('tapping an Eid day shows the occasion in the sheet', (tester) async {
      final app = AppHarnessController(initialRoute: '/calendar');
      await app.pump(tester);

      // Navigate to March 2027, which contains Eid al-Fitr 1448 (1 Shawwal).
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byKey(const ValueKey('calendar-next')));
        await settle(tester);
      }
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('calendar-month-label'))).data,
        'March 2027',
      );
      final occurrences = hijri.eventsInMonth(2027, 3);
      final eid = occurrences.firstWhere((o) => o.event.id == 'eid-al-fitr');
      expect(eid.gregorianDate, const CalendarDate(2027, 3, 9));

      final cell = find.byKey(const ValueKey('calendar-day-2027-03-09'));
      await scrollTo(tester, cell);
      await tester.tap(cell);
      await settle(tester);

      expect(find.byKey(const ValueKey('calendar-day-sheet')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('day-sheet-hijri'))).data,
        '1 Shawwal 1448 AH',
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('calendar-day-sheet')),
          matching: find.text('Eid al-Fitr'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('calendar-day-sheet')),
          matching: find.textContaining('festival marking the end of Ramadan'),
        ),
        findsOneWidget,
      );
      await tester.tapAt(const Offset(10, 10));
      await settle(tester);
      await disposeApp(tester);
    });

    testWidgets('month navigation crosses the year boundary and returns today', (tester) async {
      final app = AppHarnessController(initialRoute: '/calendar');
      await app.pump(tester);

      await tester.tap(find.byKey(const ValueKey('calendar-next')));
      await settle(tester);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('calendar-month-label'))).data,
        'January 2027',
      );
      expect(find.byKey(const ValueKey('calendar-today')), findsOneWidget);
      expect(find.byKey(const ValueKey('calendar-day-2027-01-01')), findsOneWidget);
      expect(find.byKey(const ValueKey('calendar-day-2027-01-31')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('calendar-today')));
      await settle(tester);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('calendar-month-label'))).data,
        'December 2026',
      );
      expect(find.byKey(const ValueKey('calendar-today')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('calendar-prev')));
      await settle(tester);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('calendar-month-label'))).data,
        'November 2026',
      );
      expect(find.byKey(const ValueKey('calendar-day-2026-11-30')), findsOneWidget);
      expect(find.byKey(const ValueKey('calendar-day-2026-11-31')), findsNothing);
      await disposeApp(tester);
    });

    testWidgets('Hijri offset stepper shifts dates, clamps at ±2 and resets', (tester) async {
      final app = AppHarnessController(initialRoute: '/calendar');
      final harness = await app.pump(tester);

      final plus = find.byKey(const ValueKey('hijri-offset-plus'));
      final minus = find.byKey(const ValueKey('hijri-offset-minus'));
      final value = find.byKey(const ValueKey('hijri-offset-value'));
      final reset = find.byKey(const ValueKey('hijri-offset-reset'));

      Finder hijriDay(int day) => find.descendant(
        of: find.byKey(const ValueKey('calendar-day-2026-12-22')),
        matching: find.text('$day'),
      );

      await scrollTo(tester, plus);
      expect(tester.widget<Text>(value).data, 'No adjustment (0 days)');
      expect(reset, findsNothing);

      // Taps a stepper button, then returns to the top to inspect the header
      // and grid (list items far off-screen are disposed).
      Future<void> step(Finder button) async {
        await scrollTo(tester, button);
        await tester.tap(button, warnIfMissed: false);
        await settle(tester);
        await scrollToTop(tester);
      }

      Future<String> stepperLabel() async {
        await scrollTo(tester, value);
        return tester.widget<Text>(value).data!;
      }

      await step(plus);
      expect(find.text('Today · 14 Rajab 1448 AH'), findsOneWidget);
      expect(hijriDay(14), findsOneWidget);
      expect(await stepperLabel(), '+1 day');
      expect(reset, findsOneWidget);
      await scrollToTop(tester);

      await step(plus);
      expect(find.text('Today · 15 Rajab 1448 AH'), findsOneWidget);
      expect(hijriDay(15), findsOneWidget);
      expect(await stepperLabel(), '+2 days');
      // At the upper bound the plus button is disabled.
      await step(plus);
      expect(await stepperLabel(), '+2 days');
      expect(app.preferences.getString('salat.settings.v1'), contains('"hijriOffset":2'));

      // Step all the way down to the lower bound.
      for (var i = 0; i < 4; i++) {
        await step(minus);
      }
      expect(find.text('Today · 11 Rajab 1448 AH'), findsOneWidget);
      expect(hijriDay(11), findsOneWidget);
      expect(await stepperLabel(), '-2 days');
      await step(minus);
      expect(app.preferences.getString('salat.settings.v1'), contains('"hijriOffset":-2'));

      // Reset restores the unadjusted Umm al-Qura date.
      await scrollTo(tester, reset);
      await tester.tap(reset);
      await settle(tester);
      expect(tester.widget<Text>(value).data, 'No adjustment (0 days)');
      expect(reset, findsNothing);
      await scrollToTop(tester);
      expect(find.text('Today · 13 Rajab 1448 AH'), findsOneWidget);
      expect(hijriDay(13), findsOneWidget);
      expect(harness.settings.hijriOffset, 0);
      await disposeApp(tester);
    });

    testWidgets('December 2026 has no highlighted dates; upcoming dates are listed', (tester) async {
      final app = AppHarnessController(initialRoute: '/calendar');
      await app.pump(tester);

      expect(find.text('Islamic dates in December'), findsOneWidget);
      await scrollTo(tester, find.textContaining('No highlighted Islamic dates fall'));
      expect(find.textContaining('No highlighted Islamic dates fall'), findsOneWidget);

      // Upcoming from 22 Dec 2026: Isra' and Mi'raj on 5 Jan 2027, 14 days away.
      final upcoming = find.byKey(
        const ValueKey('upcoming-event-isra-miraj-2027-01-05'),
      );
      await scrollTo(tester, upcoming);
      expect(upcoming, findsOneWidget);
      expect(
        find.descendant(of: upcoming, matching: find.text("Isra' and Mi'raj")),
        findsOneWidget,
      );
      expect(find.descendant(of: upcoming, matching: find.text('In 14 days')), findsOneWidget);
      expect(
        find.descendant(
          of: upcoming,
          matching: find.textContaining('5 Jan 2027 · 27 Rajab 1448 AH'),
        ),
        findsOneWidget,
      );

      // The disclaimer is shown at the bottom.
      await scrollTo(tester, find.byKey(const ValueKey('calendar-disclaimer')));
      expect(find.byKey(const ValueKey('calendar-disclaimer')), findsOneWidget);
      expect(find.textContaining('not a declaration of moon sighting'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('January 2027 lists its occasions as event cards', (tester) async {
      final app = AppHarnessController(initialRoute: '/calendar');
      await app.pump(tester);

      await tester.tap(find.byKey(const ValueKey('calendar-next')));
      await settle(tester);

      final events = hijri.eventsInMonth(2027, 1);
      expect(events.map((e) => e.event.id), contains('isra-miraj'));
      for (final occurrence in events) {
        final card = find.byKey(
          ValueKey('event-card-${occurrence.event.id}-${occurrence.gregorianDate.iso}'),
        );
        await scrollTo(tester, card);
        expect(card, findsOneWidget, reason: occurrence.event.id);
        expect(
          find.descendant(of: card, matching: find.text(occurrence.event.title)),
          findsOneWidget,
        );
      }

      // Tapping an event card opens the day sheet for that date.
      final isra = events.firstWhere((e) => e.event.id == 'isra-miraj');
      final israCard = find.byKey(
        ValueKey('event-card-isra-miraj-${isra.gregorianDate.iso}'),
      );
      await scrollTo(tester, israCard);
      await tester.tap(israCard);
      await settle(tester);
      expect(find.byKey(const ValueKey('calendar-day-sheet')), findsOneWidget);
      expect(find.text("Isra' and Mi'raj"), findsWidgets);
      expect(find.textContaining('night journey'), findsWidgets);
      await tester.tapAt(const Offset(10, 10));
      await settle(tester);
      await disposeApp(tester);
    });

    testWidgets('an offset moves occasions on the calendar', (tester) async {
      // A negative adjustment displays an earlier Hijri date, so each
      // occasion lands one Gregorian day later: Isra' and Mi'raj (27 Rajab)
      // moves from 5 to 6 January 2027.
      final shifted = hijri.eventsInMonth(2027, 1, offsetDays: -1);
      final isra = shifted.firstWhere((e) => e.event.id == 'isra-miraj');
      expect(isra.gregorianDate, const CalendarDate(2027, 1, 6));

      final app = AppHarnessController(
        initialRoute: '/calendar',
        settings: const AppSettings(hijriOffset: -1),
      );
      await app.pump(tester);
      await tester.tap(find.byKey(const ValueKey('calendar-next')));
      await settle(tester);

      final card = find.byKey(
        const ValueKey('event-card-isra-miraj-2027-01-06'),
      );
      await scrollTo(tester, card);
      expect(card, findsOneWidget);
      expect(find.byKey(const ValueKey('event-card-isra-miraj-2027-01-05')), findsNothing);
      await disposeApp(tester);
    });

    testWidgets('calendar settings shortcut opens the calendar settings page', (tester) async {
      final app = AppHarnessController(initialRoute: '/calendar');
      await app.pump(tester);
      await tester.tap(find.byKey(const ValueKey('calendar-settings-button')));
      await settle(tester);
      expect(find.byKey(const ValueKey('calendar-settings-scroll')), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('renders in light theme and small screens without overflow', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/calendar',
        surfaceSize: const Size(360, 740),
        settings: const AppSettings(themePreference: AppThemePreference.light),
      );
      await app.pump(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Islamic Calendar'), findsOneWidget);
      await disposeApp(tester);
    });
  });
}
