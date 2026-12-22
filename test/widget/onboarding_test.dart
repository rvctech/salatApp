import 'dart:convert';

import 'package:salat/shared/widgets/localized_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salat/core/constants/app_constants.dart';
import 'package:salat/features/location/data/location_service.dart';
import 'package:salat/features/prayer_times/domain/prayer.dart';

import '../support/app_harness.dart';

void main() {
  Map<String, dynamic> storedSettings(AppHarness harness) =>
      jsonDecode(harness.preferences.getString('salat.settings.v1')!)
          as Map<String, dynamic>;

  group('Splash', () {
    testWidgets('shows branding briefly then routes first-time users to onboarding', (tester) async {
      final app = AppHarnessController(initialRoute: '/splash', ready: false);
      await app.pump(tester, frames: 2);

      expect(find.byKey(const ValueKey('splash-screen')), findsOneWidget);
      expect(find.text('Salat'), findsWidgets);
      expect(find.text('مواقيت الصلاة'), findsOneWidget);
      expect(find.text(kAppTagline), findsOneWidget);
      expect(find.text('Works offline · No account needed'), findsOneWidget);

      // The splash timer routes after ~850 ms.
      await tester.pump(const Duration(milliseconds: 900));
      await settle(tester);
      expect(find.byKey(const ValueKey('onboarding-screen')), findsOneWidget);
      expect(find.byKey(const ValueKey('splash-screen')), findsNothing);
      await disposeApp(tester);
    });

    testWidgets('routes returning users straight to Home', (tester) async {
      final app = AppHarnessController(initialRoute: '/splash', ready: true);
      await app.pump(tester, frames: 2);
      expect(find.byKey(const ValueKey('splash-screen')), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 900));
      await settle(tester);
      expect(find.byKey(const ValueKey('home-scroll')), findsOneWidget);
      expect(find.byKey(const ValueKey('onboarding-screen')), findsNothing);
      await disposeApp(tester);
    });
  });

  group('Onboarding', () {
    testWidgets('walks through welcome, location and reminders to Home', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/onboarding',
        ready: false,
        notifications: FakeNotificationService(permissionGranted: true),
      );
      final harness = await app.pump(tester);

      // Step 1: welcome.
      expect(find.byKey(const ValueKey('onboarding-screen')), findsOneWidget);
      expect(find.text('Salat'), findsOneWidget);
      expect(find.textContaining('Accurate prayer times, offline'), findsOneWidget);
      expect(find.byKey(const ValueKey('onboarding-skip')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('onboarding-get-started')));
      await settle(tester);

      // Step 2: location — shows the starting default honestly.
      expect(find.text('Where are you praying?'), findsOneWidget);
      expect(find.byKey(const ValueKey('onboarding-location-card')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('onboarding-active-location'))).data,
        'Nairobi, Kenya',
      );
      expect(find.textContaining('Starting default'), findsOneWidget);
      expect(find.textContaining('Continuing will use Nairobi, Kenya'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('onboarding-continue')));
      await settle(tester);

      // Step 3: reminders — never requested until the user asks.
      expect(find.text('Never miss a prayer'), findsOneWidget);
      expect(harness.notifications.permissionRequests, 0);
      expect(find.byKey(const ValueKey('onboarding-enable-reminders')), findsOneWidget);
      expect(find.byKey(const ValueKey('onboarding-without-reminders')), findsOneWidget);
      expect(
        find.textContaining('a gentle ping, the short adhan or the full adhan'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('onboarding-enable-reminders')));
      await settle(tester);

      // Permission granted → confirmation and the start button.
      expect(harness.notifications.permissionRequests, 1);
      expect(find.byKey(const ValueKey('onboarding-reminders-granted')), findsOneWidget);
      expect(find.byKey(const ValueKey('onboarding-start')), findsOneWidget);
      expect(find.byKey(const ValueKey('onboarding-enable-reminders')), findsNothing);

      // Reminders were scheduled only after permission was granted.
      expect(harness.notifications.lastPlan, hasLength(kNotificationHorizonDays * 5 - 1));
      expect(harness.notifications.lastPlan.first.prayer, Prayer.dhuhr);

      await tester.tap(find.byKey(const ValueKey('onboarding-start')));
      await settle(tester);

      // Home is now shown and onboarding is complete + persisted.
      expect(find.byKey(const ValueKey('home-scroll')), findsOneWidget);
      final stored = storedSettings(harness);
      expect(stored['onboardingComplete'], isTrue);
      expect(stored['notificationsEnabled'], isTrue);
      expect((stored['activeLocation'] as Map)['id'], 'default-nairobi-ke');

      // Home marks the starting default with a "Default" pill on the
      // location chip; there is no extra "viewing … as the default" banner.
      expect(find.byKey(const ValueKey('default-location-notice')), findsNothing);
      expect(find.text('Default'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('declining notification permission is handled gracefully', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/onboarding',
        ready: false,
        notifications: FakeNotificationService(permissionGranted: false),
      );
      final harness = await app.pump(tester);

      await tester.tap(find.byKey(const ValueKey('onboarding-get-started')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('onboarding-continue')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('onboarding-enable-reminders')));
      await settle(tester);

      expect(harness.notifications.permissionRequests, 1);
      expect(find.byKey(const ValueKey('onboarding-reminders-denied')), findsOneWidget);
      expect(find.textContaining('Reminders stay off'), findsOneWidget);
      // Nothing was scheduled and the setting stays off.
      expect(harness.notifications.lastPlan, isEmpty);
      expect(harness.notifications.lastTestStyle, isNull);
      expect(find.byKey(const ValueKey('onboarding-start')), findsNothing);

      // The user can still finish.
      await tester.tap(find.byKey(const ValueKey('onboarding-without-reminders')));
      await settle(tester);
      expect(find.byKey(const ValueKey('home-scroll')), findsOneWidget);
      final stored = storedSettings(harness);
      expect(stored['onboardingComplete'], isTrue);
      expect(stored['notificationsEnabled'], isFalse);
      await disposeApp(tester);
    });

    testWidgets('continue without reminders leaves notifications off and unscheduled', (tester) async {
      final app = AppHarnessController(initialRoute: '/onboarding', ready: false);
      final harness = await app.pump(tester);

      await tester.tap(find.byKey(const ValueKey('onboarding-get-started')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('onboarding-continue')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('onboarding-without-reminders')));
      await settle(tester);

      expect(find.byKey(const ValueKey('home-scroll')), findsOneWidget);
      expect(harness.notifications.permissionRequests, 0);
      expect(storedSettings(harness)['notificationsEnabled'], isFalse);
      await disposeApp(tester);
    });

    testWidgets('skip jumps straight to Home', (tester) async {
      final app = AppHarnessController(initialRoute: '/onboarding', ready: false);
      final harness = await app.pump(tester);

      await tester.tap(find.byKey(const ValueKey('onboarding-skip')));
      await settle(tester);
      expect(find.byKey(const ValueKey('home-scroll')), findsOneWidget);
      expect(storedSettings(harness)['onboardingComplete'], isTrue);
      await disposeApp(tester);
    });

    testWidgets('use my location asks for a fix and sets a device location', (tester) async {
      final locationService = FakeLocationService(
        fix: const DeviceLocationFix(
          latitude: -1.2921,
          longitude: 36.8219,
          timeZoneId: 'Africa/Nairobi',
        ),
      );
      final app = AppHarnessController(
        initialRoute: '/onboarding',
        ready: false,
        locationService: locationService,
      );
      await app.pump(tester);

      await tester.tap(find.byKey(const ValueKey('onboarding-get-started')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('onboarding-use-location')));
      await settle(tester);

      expect(locationService.fixCalls, 1);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('onboarding-active-location'))).data,
        'Nairobi, Kenya',
      );
      expect(find.textContaining('Location set to Nairobi, Kenya'), findsOneWidget);
      expect(find.textContaining('Device location'), findsOneWidget);
      // Let the confirmation snack bar clear before tapping the bottom bar.
      await tester.pump(const Duration(seconds: 5));
      await settle(tester);
      // Using device location is optional; the flow continues normally.
      await tester.tap(find.byKey(const ValueKey('onboarding-continue')));
      await settle(tester);
      expect(find.text('Never miss a prayer'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('location errors keep the user unblocked with manual fallback', (tester) async {
      final locationService = FakeLocationService(
        error: const LocationServiceException(LocationFailureReason.permissionDenied),
      );
      final app = AppHarnessController(
        initialRoute: '/onboarding',
        ready: false,
        locationService: locationService,
      );
      await app.pump(tester);

      await tester.tap(find.byKey(const ValueKey('onboarding-get-started')));
      await settle(tester);
      await tapAt(
        tester,
        find.byKey(const ValueKey('onboarding-use-location')),
        scrollable: verticalScrollable(),
      );

      expect(find.byKey(const ValueKey('onboarding-location-error')), findsOneWidget);
      expect(find.text('Location not available'), findsOneWidget);
      expect(find.textContaining("Location permission wasn't granted"), findsOneWidget);
      expect(find.textContaining('You can pick your city instead'), findsOneWidget);
      // Still on the starting default and able to continue.
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('onboarding-active-location'))).data,
        'Nairobi, Kenya',
      );
      await tester.tap(find.byKey(const ValueKey('onboarding-continue')));
      await settle(tester);
      expect(find.text('Never miss a prayer'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('blocked permission offers a shortcut to app settings', (tester) async {
      final locationService = FakeLocationService(
        error: const LocationServiceException(LocationFailureReason.permissionDeniedForever),
      );
      final app = AppHarnessController(
        initialRoute: '/onboarding',
        ready: false,
        locationService: locationService,
      );
      await app.pump(tester);
      await tester.tap(find.byKey(const ValueKey('onboarding-get-started')));
      await settle(tester);
      await tapAt(
        tester,
        find.byKey(const ValueKey('onboarding-use-location')),
        scrollable: verticalScrollable(),
      );
      expect(find.textContaining('blocked for Salat'), findsOneWidget);
      expect(find.text('Open app settings'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('choose a city instead opens the offline picker and sets the city', (tester) async {
      final app = AppHarnessController(initialRoute: '/onboarding', ready: false);
      final harness = await app.pump(tester);

      await tester.tap(find.byKey(const ValueKey('onboarding-get-started')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('onboarding-choose-city')));
      await settle(tester);

      expect(find.text('Choose a city'), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('city-search-field')), 'kisumu');
      await settle(tester);
      final tile = find.byKey(ValueKey('city-tile-city:kisumu|KE|-0.092|34.768'));
      await scrollTo(tester, tile);
      await tester.tap(tile);
      await settle(tester);

      expect(
        tester.widget<Text>(find.byKey(const ValueKey('onboarding-active-location'))).data,
        'Kisumu, Kenya',
      );
      expect(find.textContaining('Selected city'), findsOneWidget);
      expect(
        (storedSettings(harness)['activeLocation'] as Map)['displayName'],
        'Kisumu',
      );
      await disposeApp(tester);
    });

    testWidgets('location page scrolls on small screens without overflow', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/onboarding',
        ready: false,
        surfaceSize: const Size(320, 568),
      );
      await app.pump(tester);
      await tester.tap(find.byKey(const ValueKey('onboarding-get-started')));
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Where are you praying?'), findsOneWidget);
      await disposeApp(tester);
    });
  });
}
