import 'dart:convert';

import 'package:salat/shared/widgets/localized_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salat/app/theme/app_colors.dart';
import 'package:salat/features/prayer_times/domain/prayer_calculation.dart';
import 'package:salat/features/settings/domain/app_settings.dart';
import 'package:salat/shared/models/saved_location.dart';

import '../support/app_harness.dart';

Map<String, dynamic> storedJson(AppHarness harness) =>
    jsonDecode(harness.preferences.getString('salat.settings.v1')!)
        as Map<String, dynamic>;

const _mombasa = SavedLocation(
  id: 'city:mombasa|KE|-4.044|39.668',
  displayName: 'Mombasa',
  region: 'Mombasa County',
  country: 'Kenya',
  countryCode: 'KE',
  latitude: -4.0435,
  longitude: 39.6682,
  timeZoneId: 'Africa/Nairobi',
  source: LocationSource.manual,
);

void main() {
  group('Settings hub', () {
    testWidgets('shows every section with current values', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings');
      await app.pump(tester);

      expect(find.text('Settings'), findsWidgets);
      expect(find.text('Everything is stored on this device'), findsOneWidget);
      expect(find.byKey(const ValueKey('settings-offline-notice')), findsNothing);

      // Location.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('settings-location-tile')),
          matching: find.text('Nairobi, Kenya'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Default location · Africa/Nairobi (UTC+03:00)'), findsOneWidget);
      expect(
        find.textContaining('No saved locations yet'),
        findsOneWidget,
      );

      // Calculation.
      await scrollTo(tester, find.byKey(const ValueKey('settings-method-tile')));
      expect(find.textContaining('Muslim World League · Fajr 18° · Isha 17°'), findsOneWidget);
      expect(find.text('Standard (Shafi\'i, Maliki, Hanbali)'), findsOneWidget);
      expect(find.text('Automatic (recommended)'), findsOneWidget);
      expect(find.text('None'), findsOneWidget);

      // Show sunrise switch reflects the setting.
      await scrollTo(tester, find.byKey(const ValueKey('settings-sunrise-switch')));
      expect(
        tester.widget<Switch>(find.byKey(const ValueKey('settings-sunrise-switch'))).value,
        isTrue,
      );

      // Notifications off by default.
      await scrollTo(tester, find.byKey(const ValueKey('settings-reminders-switch')));
      expect(
        tester.widget<Switch>(find.byKey(const ValueKey('settings-reminders-switch'))).value,
        isFalse,
      );
      expect(find.text('Off'), findsOneWidget);
      expect(
        find.textContaining('Per-prayer timing, sound / vibrate / silent, test notification'),
        findsOneWidget,
      );

      // Themes & fonts: colour theme first, then the Fonts picker.
      await scrollTo(tester, find.byKey(const ValueKey('settings-fonts-tile')));
      expect(find.text('THEMES & FONTS'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('settings-theme-tile')),
          matching: find.text('Themes'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('settings-fonts-tile')),
          matching: find.text('Fonts'),
        ),
        findsOneWidget,
      );
      expect(find.text('System'), findsOneWidget);
      expect(find.text('Salat Signature'), findsOneWidget);

      // Format: time format and language.
      await scrollTo(tester, find.byKey(const ValueKey('settings-language-tile')));
      expect(find.text('FORMAT'), findsOneWidget);
      expect(find.text('12-hour'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);

      // Calendar.
      await scrollTo(tester, find.byKey(const ValueKey('settings-calendar-tile')));
      expect(find.text('Umm al-Qura · no adjustment'), findsOneWidget);
      expect(find.text('Week starts on Monday'), findsOneWidget);

      // About.
      await scrollTo(tester, find.byKey(const ValueKey('settings-privacy-tile')));
      expect(find.text('Version 1.0.0 (1)'), findsOneWidget);
      expect(find.text('About Salat'), findsOneWidget);
      expect(find.text('Calculation methodology'), findsOneWidget);
      expect(find.text('Privacy'), findsOneWidget);
      await scrollTo(tester, find.textContaining('Salat 1.0.0 (1) · offline-first'));
      expect(find.textContaining('Salat 1.0.0 (1) · offline-first'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('saved locations summary reflects quick-switch cities', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/settings',
        settings: const AppSettings(
          activeLocation: _mombasa,
          savedLocations: [
            SavedLocation(
              id: 'city:kisumu|KE|-0.092|34.768',
              displayName: 'Kisumu',
              country: 'Kenya',
              countryCode: 'KE',
              latitude: -0.0917,
              longitude: 34.7680,
              timeZoneId: 'Africa/Nairobi',
              source: LocationSource.manual,
            ),
            SavedLocation(
              id: 'city:london|GB|51.507|-0.128',
              displayName: 'London',
              country: 'United Kingdom',
              countryCode: 'GB',
              latitude: 51.5074,
              longitude: -0.1278,
              timeZoneId: 'Europe/London',
              source: LocationSource.manual,
            ),
          ],
        ),
      );
      await app.pump(tester);
      expect(find.text('Mombasa, Kenya'), findsOneWidget);
      expect(
        find.textContaining('Selected city · Africa/Nairobi (UTC+03:00)'),
        findsOneWidget,
      );
      expect(find.textContaining('2 saved · Kisumu, London'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('offline banner is shown in Settings when offline', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings', online: false);
      await app.pump(tester);
      expect(find.byKey(const ValueKey('settings-offline-notice')), findsOneWidget);
      expect(find.textContaining('Salat works fully without internet'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('Themes tile opens the Themes screen and applies the choice app-wide', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings');
      final harness = await app.pump(tester);

      final tile = find.byKey(const ValueKey('settings-theme-tile'));
      await scrollTo(tester, tile);
      await tester.tap(tile);
      await settle(tester);
      expect(find.byKey(const ValueKey('themes-screen-scroll')), findsOneWidget);
      expect(find.text('Themes'), findsWidgets);

      // All 10 options are offered: System + the 9 reference colour themes.
      expect(find.byKey(const ValueKey('theme-option-system')), findsOneWidget);
      for (final option in AppThemePreference.values) {
        final card = find.byKey(ValueKey('theme-option-${option.name}'));
        await scrollTo(tester, card);
        expect(card, findsOneWidget, reason: option.name);
      }

      // Light: light brightness and the Light palette.
      final light = find.byKey(const ValueKey('theme-option-light'));
      await scrollToTop(tester);
      await scrollTo(tester, light);
      await tester.tap(light);
      await settle(tester);
      expect(storedJson(harness)['themePreference'], 'light');
      var ctx = tester.element(find.byKey(const ValueKey('themes-screen-scroll')));
      expect(Theme.of(ctx).brightness, Brightness.light);
      expect(ctx.palette.background, const Color(0xFFF8F6F0));
      expect(ctx.palette.accent, const Color(0xFF2563EB));

      // Midnight Blue: dark brightness and the Midnight palette.
      final midnight = find.byKey(const ValueKey('theme-option-midnight'));
      await scrollTo(tester, midnight);
      await tester.tap(midnight);
      await settle(tester);
      expect(storedJson(harness)['themePreference'], 'midnight');
      ctx = tester.element(find.byKey(const ValueKey('themes-screen-scroll')));
      expect(Theme.of(ctx).brightness, Brightness.dark);
      expect(ctx.palette.background, const Color(0xFF111640));
      expect(ctx.palette.backgroundAlt, const Color(0xFF0A0E27));
      expect(ctx.palette.accent, const Color(0xFF60A5FA));
      expect(Theme.of(ctx).colorScheme.primary, ctx.palette.primary);

      // Back to System and return to the hub: the tile shows System.
      final system = find.byKey(const ValueKey('theme-option-system'));
      await scrollToTop(tester);
      await scrollTo(tester, system);
      await tester.tap(system);
      await settle(tester);
      expect(storedJson(harness)['themePreference'], 'system');
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(find.byKey(const ValueKey('settings-scroll')), findsOneWidget);
      await scrollTo(tester, tile);
      expect(
        find.descendant(of: tile, matching: find.text('System')),
        findsOneWidget,
      );
      await disposeApp(tester);
    });

    testWidgets('time format sheet updates to 24-hour', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings');
      final harness = await app.pump(tester);

      await scrollTo(tester, find.byKey(const ValueKey('settings-timeformat-tile')));
      await tester.tap(find.byKey(const ValueKey('settings-timeformat-tile')));
      await settle(tester);
      expect(find.text('Example: 5:12 AM'), findsOneWidget);
      expect(find.text('Example: 05:12'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('option-timeformat-24')));
      await settle(tester);
      expect(find.text('24-hour'), findsOneWidget);
      expect(storedJson(harness)['timeFormat'], 'twentyFourHour');
      await disposeApp(tester);
    });

    testWidgets('Asr and high-latitude sheets update the calculation settings', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings');
      final harness = await app.pump(tester);

      await scrollTo(tester, find.byKey(const ValueKey('settings-asr-tile')));
      await tester.tap(find.byKey(const ValueKey('settings-asr-tile')));
      await settle(tester);
      expect(find.text('Asr juristic method'), findsWidgets);
      await tester.tap(find.byKey(const ValueKey('option-asr-hanafi')));
      await settle(tester);
      expect(find.text('Hanafi'), findsOneWidget);
      expect((storedJson(harness)['calculation'] as Map)['asrMethod'], 'hanafi');

      await scrollTo(tester, find.byKey(const ValueKey('settings-highlat-tile')));
      await tester.tap(find.byKey(const ValueKey('settings-highlat-tile')));
      await settle(tester);
      // Every rule is offered with an explanation.
      expect(find.byKey(const ValueKey('option-highlat-automatic')), findsOneWidget);
      expect(find.byKey(const ValueKey('option-highlat-middleOfTheNight')), findsOneWidget);
      expect(find.byKey(const ValueKey('option-highlat-seventhOfTheNight')), findsOneWidget);
      expect(find.byKey(const ValueKey('option-highlat-twilightAngle')), findsOneWidget);
      await scrollTo(
        tester,
        find.byKey(const ValueKey('option-highlat-middleOfTheNight')),
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.byKey(const ValueKey('option-highlat-middleOfTheNight')));
      await settle(tester);
      expect(find.text('Middle of the night'), findsOneWidget);
      expect(
        (storedJson(harness)['calculation'] as Map)['highLatitudeRule'],
        'middleOfTheNight',
      );
      await disposeApp(tester);
    });

    testWidgets('Hijri adjustment sheet offers -2 to +2 days', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings');
      final harness = await app.pump(tester);

      await scrollTo(tester, find.byKey(const ValueKey('settings-hijri-tile')));
      await tester.tap(find.byKey(const ValueKey('settings-hijri-tile')));
      await settle(tester);
      for (final key in ['hijri--2', 'hijri--1', 'hijri-0', 'hijri-1', 'hijri-2']) {
        expect(find.byKey(ValueKey('option-$key')), findsOneWidget);
      }
      await tester.tap(find.byKey(const ValueKey('option-hijri-2')));
      await settle(tester);
      expect(find.text('Umm al-Qura · +2 days'), findsOneWidget);
      expect(storedJson(harness)['hijriOffset'], 2);
      await disposeApp(tester);
    });

    testWidgets('Show Sunrise switch and tile both toggle the setting', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings');
      final harness = await app.pump(tester);

      await scrollTo(tester, find.byKey(const ValueKey('settings-sunrise-switch')));
      await tester.tap(find.byKey(const ValueKey('settings-sunrise-switch')));
      await settle(tester);
      expect(storedJson(harness)['showSunrise'], isFalse);
      expect(
        tester.widget<Switch>(find.byKey(const ValueKey('settings-sunrise-switch'))).value,
        isFalse,
      );

      // Tapping the row itself toggles back on.
      await tester.tap(find.byKey(const ValueKey('settings-sunrise-tile')));
      await settle(tester);
      expect(storedJson(harness)['showSunrise'], isTrue);
      await disposeApp(tester);
    });

    testWidgets('language tile opens the English / Arabic language screen', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings');
      await app.pump(tester);

      await scrollTo(tester, find.byKey(const ValueKey('settings-language-tile')));
      await tester.tap(find.byKey(const ValueKey('settings-language-tile')));
      await settle(tester);
      expect(find.byKey(const ValueKey('language-screen-scroll')), findsOneWidget);
      expect(find.byKey(const ValueKey('language-option-en')), findsOneWidget);
      expect(find.byKey(const ValueKey('language-option-ar')), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(find.byKey(const ValueKey('settings-scroll')), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('reminders switch requests permission and turns on when granted', (tester) async {
      final notifications = FakeNotificationService(permissionGranted: true);
      final app = AppHarnessController(
        initialRoute: '/settings',
        notifications: notifications,
      );
      final harness = await app.pump(tester);

      await scrollTo(tester, find.byKey(const ValueKey('settings-reminders-switch')));
      await tester.tap(find.byKey(const ValueKey('settings-reminders-switch')));
      await settle(tester);

      expect(notifications.permissionRequests, 1);
      expect(storedJson(harness)['notificationsEnabled'], isTrue);
      expect(find.text('On · 5 of 5 prayers'), findsOneWidget);
      // A full horizon was scheduled (today's Fajr already passed).
      expect(notifications.lastPlan, hasLength(49));

      // Turning it off again cancels pending reminders locally.
      await tester.tap(find.byKey(const ValueKey('settings-reminders-switch')));
      await settle(tester);
      expect(storedJson(harness)['notificationsEnabled'], isFalse);
      expect(notifications.lastPlan, isEmpty);
      expect(find.text('Off'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('reminders stay off with a settings shortcut when permission is denied', (tester) async {
      final notifications = FakeNotificationService(permissionGranted: false);
      final app = AppHarnessController(
        initialRoute: '/settings',
        notifications: notifications,
      );
      final harness = await app.pump(tester);

      await scrollTo(tester, find.byKey(const ValueKey('settings-reminders-switch')));
      await tester.tap(find.byKey(const ValueKey('settings-reminders-switch')));
      await settle(tester);

      expect(notifications.permissionRequests, 1);
      expect(
        tester.widget<Switch>(find.byKey(const ValueKey('settings-reminders-switch'))).value,
        isFalse,
      );
      expect(harness.settings.notificationsEnabled, isFalse);
      // Nothing was persisted as enabled.
      expect(
        harness.preferences.getString('salat.settings.v1') ?? '',
        isNot(contains('"notificationsEnabled":true')),
      );
      expect(find.textContaining('Notifications are blocked. Allow them for Salat'), findsOneWidget);
      expect(find.text('Settings'), findsWidgets);
      // Tapping the snackbar action opens system notification settings.
      await tester.tap(find.widgetWithText(SnackBarAction, 'Settings'));
      await settle(tester);
      expect(notifications.openSettingsCalls, 1);
      await disposeApp(tester);
    });

    testWidgets('each settings tile opens its page and Back returns to the hub', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings');
      await app.pump(tester);

      Future<void> openAndReturn(String tileKey, String pageKey) async {
        final tile = find.byKey(ValueKey(tileKey));
        await scrollTo(tester, tile);
        await tester.tap(tile);
        await settle(tester);
        expect(find.byKey(ValueKey(pageKey)), findsOneWidget, reason: tileKey);
        await tester.tap(find.byTooltip('Back'));
        await settle(tester);
        expect(find.byKey(const ValueKey('settings-scroll')), findsOneWidget, reason: tileKey);
      }

      await openAndReturn('settings-location-tile', 'location-screen-scroll');
      await openAndReturn('settings-method-tile', 'calculation-screen-scroll');
      await openAndReturn('settings-adjustments-tile', 'adjustments-scroll');
      await openAndReturn('settings-reminder-details-tile', 'notifications-screen-scroll');
      await openAndReturn('settings-calendar-tile', 'calendar-settings-scroll');
      await openAndReturn('settings-about-tile', 'about-scroll');
      await openAndReturn('settings-methodology-tile', 'methodology-scroll');
      await openAndReturn('settings-privacy-tile', 'privacy-scroll');
      await disposeApp(tester);
    });
  });

  group('Calculation settings', () {
    testWidgets('lists every method, marks the default and applies a selection', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings/calculation');
      final harness = await app.pump(tester);

      expect(find.text('Calculation method'), findsOneWidget);
      expect(find.byKey(const ValueKey('calculation-location-note')), findsOneWidget);
      expect(find.textContaining('Times are calculated for Nairobi, Kenya'), findsOneWidget);
      expect(find.byKey(const ValueKey('calculation-kenya-note')), findsOneWidget);
      expect(find.text('Provisional default for Kenya'), findsOneWidget);
      expect(find.textContaining('Muslim World League (18° / 17°) is the starting default'), findsOneWidget);

      // Default method card is selected and carries the Default pill.
      final mwl = find.byKey(const ValueKey('method-mwl'));
      await scrollTo(tester, mwl);
      expect(mwl, findsOneWidget);
      expect(find.descendant(of: mwl, matching: find.text('Default')), findsOneWidget);
      expect(find.descendant(of: mwl, matching: find.text('Fajr 18° · Isha 17°')), findsOneWidget);
      expect(
        find.descendant(of: mwl, matching: find.byIcon(Icons.check_circle_rounded)),
        findsOneWidget,
      );

      // Pick ISNA.
      final isna = find.byKey(const ValueKey('method-isna'));
      await scrollTo(tester, isna);
      await tester.tap(isna);
      await settle(tester);
      expect(storedJson(harness)['calculation']['methodId'], 'isna');
      expect(
        find.descendant(of: isna, matching: find.byIcon(Icons.check_circle_rounded)),
        findsOneWidget,
      );

      // The selection check moved; the default pill stays on MWL.
      await scrollToTop(tester);
      await scrollTo(tester, mwl);
      expect(
        find.descendant(of: mwl, matching: find.byIcon(Icons.check_circle_rounded)),
        findsNothing,
      );
      expect(find.descendant(of: mwl, matching: find.text('Default')), findsOneWidget);

      // The last method in the list is reachable.
      final uoif = find.byKey(const ValueKey('method-uoif'));
      await scrollTo(tester, uoif);
      expect(uoif, findsOneWidget);
      await tester.tap(uoif);
      await settle(tester);
      expect(storedJson(harness)['calculation']['methodId'], 'uoif');
      expect(find.textContaining('UOIF'), findsWidgets);
      await disposeApp(tester);
    });

    testWidgets('related Asr and high-latitude pickers work from this page', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings/calculation');
      final harness = await app.pump(tester);

      final asrTile = find.text('Asr juristic method');
      await scrollTo(tester, asrTile);
      await tester.tap(asrTile);
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('calc-asr-hanafi')));
      await settle(tester);
      expect((storedJson(harness)['calculation'] as Map)['asrMethod'], 'hanafi');
      expect(find.text('Hanafi'), findsWidgets);

      final highLat = find.text('High-latitude rule');
      await scrollTo(tester, highLat);
      await tester.tap(highLat);
      await settle(tester);
      final noneOption = find.byKey(const ValueKey('calc-highlat-none'));
      await scrollTo(tester, noneOption, scrollable: find.byType(Scrollable).last);
      await tester.tap(noneOption);
      await settle(tester);
      expect((storedJson(harness)['calculation'] as Map)['highLatitudeRule'], 'none');
      expect(find.text('None'), findsWidgets);
      await disposeApp(tester);
    });
  });

  group('Prayer adjustments', () {
    testWidgets('steppers change values, show a summary, and reset all', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings/adjustments');
      final harness = await app.pump(tester);

      expect(find.text('Prayer adjustments'), findsOneWidget);
      expect(find.byKey(const ValueKey('adjustments-reset-all')), findsNothing);

      final fajrPlus = find.byKey(const ValueKey('adjustment-plus-fajr'));
      final fajrMinus = find.byKey(const ValueKey('adjustment-minus-fajr'));
      final fajrValue = find.byKey(const ValueKey('adjustment-value-fajr'));
      await scrollTo(tester, fajrPlus);
      expect(tester.widget<Text>(fajrValue).data, '0');

      for (var i = 0; i < 3; i++) {
        await tester.tap(fajrPlus);
        await settle(tester);
      }
      expect(tester.widget<Text>(fajrValue).data, '+3');
      await tester.tap(fajrMinus);
      await settle(tester);
      expect(tester.widget<Text>(fajrValue).data, '+2');
      expect(
        (storedJson(harness)['calculation'] as Map)['adjustments']['fajr'],
        2,
      );

      // A negative adjustment on Isha.
      final ishaMinus = find.byKey(const ValueKey('adjustment-minus-isha'));
      await scrollTo(tester, ishaMinus);
      await tester.tap(ishaMinus);
      await settle(tester);
      expect(tester.widget<Text>(find.byKey(const ValueKey('adjustment-value-isha'))).data, '-1');

      // Summary card lists the modified prayers.
      await scrollTo(tester, find.text('Current adjustments'));
      expect(find.text('Current adjustments'), findsOneWidget);
      expect(find.text('Fajr +2 min'), findsOneWidget);
      expect(find.text('Isha -1 min'), findsOneWidget);
      // Sunrise is adjustable too.
      final sunrisePlus = find.byKey(const ValueKey('adjustment-plus-sunrise'));
      await scrollTo(tester, sunrisePlus);
      await tester.tap(sunrisePlus);
      await settle(tester);
      expect(storedJson(harness)['calculation']['adjustments']['sunrise'], 1);

      // Reset all lives in the app bar and clears every adjustment.
      await tester.tap(find.byKey(const ValueKey('adjustments-reset-all')));
      await settle(tester);
      expect(
        harness.preferences.getString('salat.settings.v1'),
        contains('"adjustments":{"fajr":0,"sunrise":0,"dhuhr":0,"asr":0,"maghrib":0,"isha":0}'),
      );
      expect(find.byKey(const ValueKey('adjustments-reset-all')), findsNothing);
      await scrollTo(tester, fajrValue);
      expect(tester.widget<Text>(fajrValue).data, '0');
      await disposeApp(tester);
    });

    testWidgets('steppers stop at the ±30 minute limits', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/settings/adjustments',
        settings: const AppSettings(
          calculation: PrayerCalculationConfig(
            adjustments: PrayerAdjustments(fajr: 29, isha: -29),
          ),
        ),
      );
      await app.pump(tester);

      final fajrPlus = find.byKey(const ValueKey('adjustment-plus-fajr'));
      await scrollTo(tester, fajrPlus);
      await tester.tap(fajrPlus);
      await settle(tester);
      expect(tester.widget<Text>(find.byKey(const ValueKey('adjustment-value-fajr'))).data, '+30');
      // Further taps do nothing once the limit is reached.
      await tester.tap(fajrPlus, warnIfMissed: false);
      await settle(tester);
      expect(tester.widget<Text>(find.byKey(const ValueKey('adjustment-value-fajr'))).data, '+30');

      final ishaMinus = find.byKey(const ValueKey('adjustment-minus-isha'));
      await scrollTo(tester, ishaMinus);
      await tester.tap(ishaMinus);
      await settle(tester);
      expect(tester.widget<Text>(find.byKey(const ValueKey('adjustment-value-isha'))).data, '-30');
      await tester.tap(ishaMinus, warnIfMissed: false);
      await settle(tester);
      expect(tester.widget<Text>(find.byKey(const ValueKey('adjustment-value-isha'))).data, '-30');
      await disposeApp(tester);
    });
  });

  group('Calendar settings', () {
    testWidgets('previews today, adjusts the Hijri date and resets it', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings/calendar');
      final harness = await app.pump(tester);

      expect(find.text('Calendar settings'), findsOneWidget);
      expect(find.byKey(const ValueKey('calendar-settings-preview')), findsOneWidget);
      expect(find.text('Tuesday, 22 December 2026'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('calendar-settings-hijri-preview'))).data,
        '13 Rajab 1448 AH',
      );

      final plus = find.byKey(const ValueKey('calendar-offset-plus'));
      final minus = find.byKey(const ValueKey('calendar-offset-minus'));
      final value = find.byKey(const ValueKey('calendar-offset-value'));

      await scrollTo(tester, plus);
      expect(tester.widget<Text>(value).data, 'No adjustment (0 days)');
      expect(find.byKey(const ValueKey('calendar-offset-reset')), findsNothing);

      await tester.tap(plus);
      await settle(tester);
      expect(tester.widget<Text>(value).data, '+1 day');
      expect(find.byKey(const ValueKey('calendar-offset-reset')), findsOneWidget);
      await scrollToTop(tester);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('calendar-settings-hijri-preview'))).data,
        '14 Rajab 1448 AH',
      );
      expect(
        find.text('Without adjustment this date would be 13 Rajab 1448 AH.'),
        findsOneWidget,
      );

      // Step to the +2 bound.
      await scrollTo(tester, plus);
      await tester.tap(plus);
      await settle(tester);
      expect(tester.widget<Text>(value).data, '+2 days');
      await tester.tap(plus, warnIfMissed: false);
      await settle(tester);
      expect(tester.widget<Text>(value).data, '+2 days');

      // Reset to the Umm al-Qura default.
      final reset = find.byKey(const ValueKey('calendar-offset-reset'));
      await scrollTo(tester, reset);
      await tester.tap(reset);
      await settle(tester);
      expect(tester.widget<Text>(value).data, 'No adjustment (0 days)');
      expect(storedJson(harness)['hijriOffset'], 0);
      await scrollToTop(tester);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('calendar-settings-hijri-preview'))).data,
        '13 Rajab 1448 AH',
      );
      expect(find.textContaining('Without adjustment'), findsNothing);

      // Minus steps into negative territory.
      await scrollTo(tester, minus);
      await tester.tap(minus);
      await settle(tester);
      expect(tester.widget<Text>(value).data, '-1 day');
      await disposeApp(tester);
    });

    testWidgets('week start selection updates the preference and persistence', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings/calendar');
      final harness = await app.pump(tester);

      final sunday = find.byKey(const ValueKey('weekstart-sunday'));
      await scrollTo(tester, sunday);
      await tester.tap(sunday);
      await settle(tester);
      expect(storedJson(harness)['weekStart'], 'sunday');
      expect(
        find.descendant(of: sunday, matching: find.byIcon(Icons.check_circle_rounded)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('weekstart-monday')),
          matching: find.byIcon(Icons.check_circle_rounded),
        ),
        findsNothing,
      );

      final saturday = find.byKey(const ValueKey('weekstart-saturday'));
      await scrollTo(tester, saturday);
      await tester.tap(saturday);
      await settle(tester);
      expect(storedJson(harness)['weekStart'], 'saturday');

      // The Umm al-Qura disclaimer is present.
      await scrollTo(tester, find.byKey(const ValueKey('calendar-umm-al-qura-disclaimer')));
      expect(find.textContaining('not a religious ruling'), findsOneWidget);
      await disposeApp(tester);
    });
  });

  group('About, methodology and privacy', () {
    testWidgets('About shows version, attributions and opens the licence page', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings/about');
      await app.pump(tester);

      expect(find.text('About Salat'), findsWidgets);
      expect(find.text('Version 1.0.0 (1)'), findsWidgets);
      expect(find.textContaining('Prayer times, Qibla'), findsWidgets);

      await scrollTo(tester, find.text('City data - GeoNames'));
      expect(find.textContaining('GeoNames'), findsWidgets);
      expect(find.textContaining('CC BY 4.0'), findsWidgets);

      await scrollTo(tester, find.byKey(const ValueKey('about-licenses-tile')));
      await tester.tap(find.byKey(const ValueKey('about-licenses-tile')));
      await settle(tester);
      expect(find.byType(LicensePage), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('Privacy explains on-device storage and offline operation', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings/privacy');
      await app.pump(tester);

      expect(find.text('Privacy'), findsWidgets);
      expect(find.byKey(const ValueKey('privacy-scroll')), findsOneWidget);
      expect(find.text('The short version'), findsOneWidget);
      await scrollTo(tester, find.text('Network connections'));
      expect(find.text('Network connections'), findsOneWidget);
      await scrollTo(tester, find.text('Data we never collect'));
      expect(find.text('Data we never collect'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('Methodology explains how every feature is derived offline', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings/methodology');
      await app.pump(tester);

      expect(find.text('Calculation methodology'), findsWidgets);
      expect(find.byKey(const ValueKey('methodology-scroll')), findsOneWidget);
      expect(find.text('Everything is computed on your device'), findsOneWidget);
      await scrollTo(tester, find.text('Qibla direction'));
      expect(find.text('Qibla direction'), findsOneWidget);
      await scrollTo(tester, find.text('Hijri calendar'));
      expect(find.text('Hijri calendar'), findsOneWidget);
      await scrollTo(tester, find.text('Validation & limitations'));
      expect(find.text('Validation & limitations'), findsOneWidget);
      await disposeApp(tester);
    });
  });
}
