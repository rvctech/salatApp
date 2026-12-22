import 'dart:convert';

import 'package:salat/shared/widgets/localized_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salat/core/constants/app_constants.dart';
import 'package:salat/core/utils/calendar_date.dart';
import 'package:salat/features/location/data/location_service.dart';
import 'package:salat/features/prayer_times/domain/prayer.dart';
import 'package:salat/features/prayer_times/domain/prayer_calculator.dart';
import 'package:salat/features/prayer_times/domain/prayer_calculation.dart';
import 'package:salat/features/settings/domain/app_settings.dart';
import 'package:salat/shared/models/saved_location.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../support/app_harness.dart';

void main() {
  tzdata.initializeTimeZones();
  const calculator = PrayerTimePlusCalculator();

  String clockFor(int hour, int minute, {bool use24 = false}) {
    final h = hour % 12 == 0 ? 12 : hour % 12;
    final m = minute.toString().padLeft(2, '0');
    if (use24) {
      return '${hour.toString().padLeft(2, '0')}:$m';
    }
    return '$h:$m ${hour >= 12 ? 'PM' : 'AM'}';
  }

  final today = calculator.calculate(
    const CalculationRequest(
      latitude: -1.2921,
      longitude: 36.8219,
      date: CalendarDate(2026, 12, 22),
      timeZoneId: 'Africa/Nairobi',
      config: PrayerCalculationConfig(),
    ),
  );

  group('Home dashboard', () {
    testWidgets('shows the next prayer, live countdown and today\'s timetable', (tester) async {
      final app = AppHarnessController(initialRoute: '/home');
      await app.pump(tester);

      expect(find.byKey(const ValueKey('home-scroll')), findsOneWidget);
      expect(find.text('Salat'), findsOneWidget);
      expect(find.byKey(const ValueKey('next-prayer-card')), findsOneWidget);

      // 09:00 in Nairobi → next prayer is Dhuhr.
      final nextTime = tester.widget<Text>(find.byKey(const ValueKey('next-prayer-time')));
      expect(nextTime.data, clockFor(today.dhuhr!.hour, today.dhuhr!.minute));
      final countdown = tester.widget<Text>(find.byKey(const ValueKey('countdown-text')));
      expect(countdown.data, matches(RegExp(r'^\d{2}:\d{2}:\d{2}$')));
      expect(find.text('Dhuhr'), findsWidgets);

      // Dates block.
      final gregorian = tester.widget<Text>(find.byKey(const ValueKey('home-gregorian-date')));
      expect(gregorian.data, 'Tuesday, 22 December 2026');
      final hijri = tester.widget<Text>(find.byKey(const ValueKey('home-hijri-date')));
      expect(hijri.data, '13 Rajab 1448 AH');

      // The location chip already names the city and marks it with a
      // "Default" pill — there is no separate info banner repeating it.
      expect(find.text('Default'), findsOneWidget);
      expect(find.byKey(const ValueKey('default-location-notice')), findsNothing);
      expect(find.textContaining('as the default location'), findsNothing);
      expect(find.byKey(const ValueKey('offline-notice')), findsNothing);

      // Today's timetable lives on Home (there is no separate Times tab):
      // all five prayers plus sunrise.
      await scrollTo(tester, find.text("Today's prayer times"));
      expect(find.text("Today's prayer times"), findsOneWidget);
      await scrollTo(tester, find.text('Monthly view'));
      expect(find.text('Monthly view'), findsOneWidget);
      for (final prayer in Prayer.timetableOrder) {
        final key = prayer == Prayer.sunrise ? 'sunrise-time' : 'prayer-time-${prayer.key}';
        await scrollTo(tester, find.byKey(ValueKey(key)));
        final text = tester.widget<Text>(find.byKey(ValueKey(key)));
        final time = today.timeFor(prayer)!;
        expect(text.data, clockFor(time.hour, time.minute), reason: prayer.key);
      }

      // Calculation card shows the default method.
      await scrollTo(tester, find.byKey(const ValueKey('home-calculation-card')));
      expect(find.text('Muslim World League'), findsOneWidget);
      expect(find.textContaining('Standard Asr'), findsOneWidget);

      // Home does not repeat the Qibla compass card; the Qibla tab owns it.
      expect(find.byKey(const ValueKey('qibla-quick-card')), findsNothing);
      expect(find.text('Qibla direction'), findsNothing);
      expect(find.textContaining('to Makkah'), findsNothing);
      expect(find.byKey(const ValueKey('home-settings-button')), findsNothing);

      await disposeApp(tester);
    });

    testWidgets('Monthly view opens the full Prayer Times page and back returns Home', (tester) async {
      final app = AppHarnessController(initialRoute: '/home');
      await app.pump(tester);

      final monthly = find.text('Monthly view');
      await scrollTo(tester, monthly);
      await tester.tap(monthly);
      await settle(tester);

      // The Prayer Times page sits above the tabs (no bottom bar), opens on
      // the monthly table and keeps the Daily/Monthly toggle and share button.
      expect(find.text('Prayer Times'), findsOneWidget);
      expect(find.byKey(const ValueKey('times-view-toggle')), findsOneWidget);
      expect(find.byKey(const ValueKey('monthly-month-label')), findsOneWidget);
      expect(find.text('December 2026'), findsOneWidget);
      expect(find.byKey(const ValueKey('share-timetable-button')), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      // Switching to Daily shows today's rows and calculation summary here too.
      await tester.tap(find.text('Daily'));
      await settle(tester);
      await scrollTo(tester, find.byKey(const ValueKey('daily-calculation-summary')));
      expect(find.text('Calculation & time'), findsOneWidget);

      // Back returns to Home with the bottom bar restored.
      await tester.tap(find.byKey(const ValueKey('times-back-button')));
      await settle(tester);
      expect(find.byKey(const ValueKey('home-scroll')), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('offline banner appears when connectivity is gone and data still renders', (tester) async {
      final app = AppHarnessController(initialRoute: '/home', online: false);
      await app.pump(tester);

      await scrollTo(tester, find.byKey(const ValueKey('offline-notice')));
      expect(find.byKey(const ValueKey('offline-notice')), findsOneWidget);
      expect(find.textContaining("You're offline"), findsOneWidget);
      // Prayer times are still shown.
      expect(find.byKey(const ValueKey('next-prayer-card')), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('switching to a real city removes the Default pill and shows no banner', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/home',
        settings: const AppSettings(
          activeLocation: SavedLocation(
            id: 'city:mombasa|KE|-4.044|39.668',
            displayName: 'Mombasa',
            region: 'Mombasa County',
            country: 'Kenya',
            countryCode: 'KE',
            latitude: -4.0435,
            longitude: 39.6682,
            timeZoneId: 'Africa/Nairobi',
            source: LocationSource.manual,
          ),
        ),
      );
      await app.pump(tester);

      expect(find.byKey(const ValueKey('default-location-notice')), findsNothing);
      expect(find.text('Default'), findsNothing);
      expect(find.text('Mombasa, Kenya'), findsWidgets);
      await disposeApp(tester);
    });

    testWidgets('24-hour preference and Hijri offset are applied', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/home',
        settings: const AppSettings(
          timeFormat: TimeFormatPreference.twentyFourHour,
          hijriOffset: 1,
          showSunrise: false,
        ),
      );
      await app.pump(tester);

      final nextTime = tester.widget<Text>(find.byKey(const ValueKey('next-prayer-time')));
      expect(
        nextTime.data,
        '${today.dhuhr!.hour.toString().padLeft(2, '0')}:'
        '${today.dhuhr!.minute.toString().padLeft(2, '0')}',
      );
      final hijri = tester.widget<Text>(find.byKey(const ValueKey('home-hijri-date')));
      expect(hijri.data, '14 Rajab 1448 AH');

      // Sunrise is hidden from today's timetable on Home.
      await scrollTo(tester, find.byKey(const ValueKey('prayer-time-isha')));
      expect(find.byKey(const ValueKey('sunrise-info-row')), findsNothing);
      await disposeApp(tester);
    });

    testWidgets('adjustments and Asr madhab update the next prayer and the timetable', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/home',
        settings: const AppSettings(
          calculation: PrayerCalculationConfig(
            asrMethod: AsrMethod.hanafi,
            adjustments: PrayerAdjustments(fajr: 5, dhuhr: -3),
          ),
        ),
      );
      await app.pump(tester);

      // Home's next prayer already reflects the Dhuhr adjustment.
      final expectedDhuhr = today.dhuhr!.subtract(const Duration(minutes: 3));
      final nextTime = tester.widget<Text>(find.byKey(const ValueKey('next-prayer-time')));
      expect(nextTime.data, clockFor(expectedDhuhr.hour, expectedDhuhr.minute));

      // The timetable on Home lists the adjusted Fajr and Dhuhr rows.
      await scrollTo(tester, find.byKey(const ValueKey('prayer-time-fajr')));
      final fajr = tester.widget<Text>(find.byKey(const ValueKey('prayer-time-fajr')));
      final expectedFajr = today.fajr!.add(const Duration(minutes: 5));
      expect(fajr.data, clockFor(expectedFajr.hour, expectedFajr.minute));
      expect(find.textContaining('+5'), findsWidgets);

      await scrollTo(tester, find.byKey(const ValueKey('prayer-time-dhuhr')));
      final dhuhr = tester.widget<Text>(find.byKey(const ValueKey('prayer-time-dhuhr')));
      expect(dhuhr.data, clockFor(expectedDhuhr.hour, expectedDhuhr.minute));

      // Calculation card picks up the Hanafi Asr choice.
      await scrollTo(tester, find.byKey(const ValueKey('home-calculation-card')));
      expect(find.textContaining('Hanafi Asr'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('default location shows only the Default pill, not an info banner', (tester) async {
      final app = AppHarnessController(initialRoute: '/home');
      await app.pump(tester);
      expect(find.text('Nairobi, Kenya'), findsWidgets);
      expect(find.text('Default'), findsOneWidget);
      expect(find.byKey(const ValueKey('default-location-notice')), findsNothing);
      expect(find.textContaining('You are viewing Nairobi, Kenya as the default location'), findsNothing);
      expect(find.byIcon(Icons.info_outline_rounded), findsNothing);
      await disposeApp(tester);
    });

    testWidgets('bottom navigation switches between the five sections (no Times tab)', (tester) async {
      final app = AppHarnessController(initialRoute: '/home');
      await app.pump(tester);

      Finder nav(String label) => find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      );

      // Five destinations: Home, Qibla, Worship, Calendar, Settings. Prayer
      // times live on Home now, so there is no Times destination.
      expect(find.byType(NavigationDestination), findsNWidgets(5));
      for (final label in ['Home', 'Qibla', 'Worship', 'Calendar', 'Settings']) {
        expect(nav(label), findsOneWidget, reason: label);
      }
      expect(nav('Times'), findsNothing);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).destinations,
        hasLength(5),
      );

      await tester.tap(nav('Qibla'));
      await settle(tester);
      expect(find.byKey(const ValueKey('qibla-scroll')), findsOneWidget);

      await tester.tap(nav('Worship'));
      await settle(tester);
      expect(find.byKey(const ValueKey('worship-screen')), findsOneWidget);

      await tester.tap(nav('Calendar'));
      await settle(tester);
      expect(find.byKey(const ValueKey('calendar-scroll')), findsOneWidget);

      await tester.tap(nav('Settings'));
      await settle(tester);
      expect(find.byKey(const ValueKey('settings-scroll')), findsOneWidget);

      await tester.tap(nav('Home'));
      await settle(tester);
      expect(find.byKey(const ValueKey('home-scroll')), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('Home has exactly one Settings entry: the bottom-bar tab', (tester) async {
      final app = AppHarnessController(initialRoute: '/home');
      await app.pump(tester);

      // The old header shortcut (a second "Settings" entry in the app bar) is
      // gone; only the bottom navigation destination remains.
      expect(find.byKey(const ValueKey('home-settings-button')), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('home-scroll')),
          matching: find.byTooltip('Settings'),
        ),
        findsNothing,
      );
      expect(find.text('Settings'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Settings'),
        ),
        findsOneWidget,
      );
      // The header still keeps the brand and location chip.
      expect(find.text('Salat'), findsOneWidget);
      expect(find.byKey(const ValueKey('home-location-button')), findsOneWidget);

      // And that single entry opens Settings.
      await tester.tap(find.text('Settings'));
      await settle(tester);
      expect(find.byKey(const ValueKey('settings-scroll')), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('location chip opens the offline city picker and switches city', (tester) async {
      final app = AppHarnessController(initialRoute: '/home');
      await app.pump(tester);

      await tester.tap(find.byKey(const ValueKey('home-location-button')));
      await settle(tester);

      // First, choose between GPS and manual selection.
      expect(find.byKey(const ValueKey('location-source-sheet')), findsOneWidget);
      expect(find.text('Location'), findsWidgets);
      expect(find.byKey(const ValueKey('location-use-gps')), findsOneWidget);
      expect(find.byKey(const ValueKey('location-choose-manual')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('location-choose-manual')));
      await settle(tester);

      // Manual sheet content.
      expect(find.text('Choose a city'), findsOneWidget);
      expect(find.text('Works offline · no internet needed'), findsOneWidget);
      expect(find.textContaining('GeoNames'), findsOneWidget);
      expect(find.textContaining('Popular cities (Kenya first)'), findsOneWidget);

      // Search for a city that is not in the featured list.
      await tester.enterText(find.byKey(const ValueKey('city-search-field')), 'lond');
      await settle(tester);
      expect(find.text('1 matching cities'), findsOneWidget);
      final londonTile = find.byKey(
        ValueKey('city-tile-city:london|GB|51.507|-0.128'),
      );
      await scrollTo(tester, londonTile);
      expect(londonTile, findsOneWidget);
      await tester.tap(londonTile);
      await settle(tester);

      // Active location switched and the previous default was not saved.
      expect(find.text('London, United Kingdom'), findsWidgets);
      expect(find.byKey(const ValueKey('default-location-notice')), findsNothing);
      expect(find.textContaining('Location set to London, United Kingdom'), findsOneWidget);

      // Persisted in settings.
      final stored = jsonDecode(
        app.preferences.getString('salat.settings.v1')!,
      ) as Map<String, dynamic>;
      expect((stored['activeLocation'] as Map)['displayName'], 'London');
      await disposeApp(tester);
    });

    testWidgets('city search with no match explains what to try', (tester) async {
      final app = AppHarnessController(initialRoute: '/home');
      await app.pump(tester);
      await tester.tap(find.byKey(const ValueKey('home-location-button')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('location-choose-manual')));
      await settle(tester);
      await tester.enterText(find.byKey(const ValueKey('city-search-field')), 'zzzzz');
      await settle(tester);
      expect(find.text('No cities match "zzzzz"'), findsOneWidget);
      expect(find.textContaining('Try a different spelling'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('location sheet can use GPS for a one-time fix', (tester) async {
      final locationService = FakeLocationService(
        fix: const DeviceLocationFix(
          latitude: -4.0435,
          longitude: 39.6682,
          timeZoneId: 'Africa/Nairobi',
        ),
      );
      final app = AppHarnessController(
        initialRoute: '/home',
        locationService: locationService,
      );
      await app.pump(tester);

      await tester.tap(find.byKey(const ValueKey('home-location-button')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('location-use-gps')));
      await settle(tester);

      expect(locationService.fixCalls, 1);
      expect(find.text('Mombasa, Kenya'), findsWidgets);
      expect(find.textContaining('Location set to Mombasa, Kenya'), findsOneWidget);
      expect(find.byKey(const ValueKey('default-location-notice')), findsNothing);

      final stored = jsonDecode(
        app.preferences.getString('salat.settings.v1')!,
      ) as Map<String, dynamic>;
      final active = stored['activeLocation'] as Map;
      expect(active['id'], 'device-current');
      expect(active['source'], 'device');
      await disposeApp(tester);
    });

    testWidgets('GPS refusal explains the problem and points to manual city selection', (tester) async {
      final locationService = FakeLocationService(
        error: const LocationServiceException(LocationFailureReason.permissionDenied),
      );
      final app = AppHarnessController(
        initialRoute: '/home',
        locationService: locationService,
      );
      await app.pump(tester);

      await tester.tap(find.byKey(const ValueKey('home-location-button')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('location-use-gps')));
      await settle(tester);

      expect(locationService.fixCalls, 1);
      expect(find.textContaining("Location permission wasn't granted"), findsOneWidget);
      expect(find.textContaining('Choose a city manually instead'), findsOneWidget);
      // Still on the default location, nothing broken — the chip keeps its
      // Default pill and no extra banner is shown.
      expect(find.text('Nairobi, Kenya'), findsWidgets);
      expect(find.text('Default'), findsOneWidget);
      expect(find.byKey(const ValueKey('default-location-notice')), findsNothing);
      await disposeApp(tester);
    });

    testWidgets('renders in light theme without overflow', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/home',
        settings: const AppSettings(themePreference: AppThemePreference.light),
      );
      await app.pump(tester);
      expect(tester.takeException(), isNull);
      final theme = Theme.of(tester.element(find.byKey(const ValueKey('home-scroll'))));
      expect(theme.brightness, Brightness.light);
      await disposeApp(tester);
    });

    testWidgets('renders in dark theme without overflow', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/home',
        settings: const AppSettings(themePreference: AppThemePreference.tealNight),
      );
      await app.pump(tester);
      expect(tester.takeException(), isNull);
      final theme = Theme.of(tester.element(find.byKey(const ValueKey('home-scroll'))));
      expect(theme.brightness, Brightness.dark);
      await disposeApp(tester);
    });

    testWidgets('app startup with reminders enabled schedules locally and never duplicates', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/home',
        settings: const AppSettings(notificationsEnabled: true),
      );
      final harness = await app.pump(tester);

      // The scheduler ran on startup with all five prayers enabled. Today's
      // Fajr (05:07) has already passed at 09:00, leaving 49 upcoming reminders.
      expect(harness.notifications.replaceCalls, greaterThanOrEqualTo(1));
      expect(harness.notifications.lastPlan, hasLength(kNotificationHorizonDays * 5 - 1));
      expect(harness.notifications.lastPlan.first.prayer, Prayer.dhuhr);
      expect(
        harness.notifications.lastPlan.map((r) => r.id).toSet(),
        hasLength(harness.notifications.lastPlan.length),
      );
      await disposeApp(tester);
    });

    testWidgets('app startup with reminders off clears the pending schedule', (tester) async {
      final app = AppHarnessController(initialRoute: '/home');
      final harness = await app.pump(tester);
      expect(harness.notifications.replaceCalls, 1);
      expect(harness.notifications.lastPlan, isEmpty);
      expect(harness.notifications.permissionRequests, 0);
      await disposeApp(tester);
    });

    testWidgets('unknown routes show a friendly error with a way home', (tester) async {
      final app = AppHarnessController(initialRoute: '/does-not-exist');
      await app.pump(tester);
      expect(find.text('This page could not be found'), findsOneWidget);
      await tester.tap(find.text('Go to Home'));
      await settle(tester);
      expect(find.byKey(const ValueKey('home-scroll')), findsOneWidget);
      await disposeApp(tester);
    });
  });

  group('Home calculations sanity', () {
    test('Nairobi Dhuhr on 22 Dec 2026 is around midday local time', () {
      final nairobi = tz.getLocation('Africa/Nairobi');
      final dhuhr = today.dhuhr!;
      expect(dhuhr.location.name, nairobi.name);
      expect(dhuhr.hour, 12);
      expect(dhuhr.minute, inInclusiveRange(25, 35));
      expect(today.fajr!.hour, 5);
      expect(today.maghrib!.hour, 18);
      expect(today.isha!.hour, 19);
    });
  });
}
