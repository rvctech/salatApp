import 'package:salat/shared/widgets/localized_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salat/features/qibla/data/compass_service.dart';
import 'package:salat/features/settings/domain/app_settings.dart';
import 'package:salat/shared/models/saved_location.dart';

import '../support/app_harness.dart';

void main() {
  group('Qibla screen', () {
    testWidgets('shows the bearing and the fallback guidance while waiting for a reading', (tester) async {
      final compass = FakeCompassService(availability: CompassAvailabilityStatus.available);
      final app = AppHarnessController(initialRoute: '/qibla', compass: compass);
      await app.pump(tester);

      expect(find.byKey(const ValueKey('qibla-scroll')), findsOneWidget);
      expect(compass.checkCalls, 1);
      expect(compass.setLocationCalls, greaterThanOrEqualTo(1));
      expect(compass.lastLatitude, closeTo(-1.2921, 1e-6));
      expect(compass.lastLongitude, closeTo(36.8219, 1e-6));

      // Bearing readout for Nairobi: 7.2° from true north.
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('qibla-bearing-text'))).data,
        '7.2°',
      );
      expect(find.text('N · N'), findsOneWidget);
      expect(find.textContaining('2,547 km to the Kaaba'), findsOneWidget);

      // Before the first sample: north-up fallback copy + waiting hint.
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('qibla-fallback-direction'))).data,
        'The Qibla is north, slightly east from true north.',
      );
      expect(find.byKey(const ValueKey('qibla-waiting')), findsOneWidget);
      expect(find.byKey(const ValueKey('qibla-calibration-banner')), findsNothing);
      expect(find.byKey(const ValueKey('qibla-sensor-error')), findsNothing);
      expect(find.text('For best accuracy'), findsOneWidget);

      await disposeApp(tester);
    });

    testWidgets('a live sensor reading drives the heading and turn instruction', (tester) async {
      final compass = FakeCompassService();
      final app = AppHarnessController(initialRoute: '/qibla', compass: compass);
      await app.pump(tester);

      // Facing 100°: the Qibla at 7.2° is a ~93° turn to the left.
      compass.emit(
        const CompassReading(
          magneticHeading: 100,
          trueHeading: 100,
          declination: 0.3,
          accuracy: CompassAccuracyLevel.high,
        ),
      );
      await settle(tester);

      expect(tester.widget<Text>(find.byKey(const ValueKey('qibla-heading-text'))).data, '100° E');
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('qibla-turn-instruction'))).data,
        'Turn 93° left',
      );
      expect(find.text('High accuracy'), findsOneWidget);
      expect(find.byKey(const ValueKey('qibla-waiting')), findsNothing);
      expect(find.byKey(const ValueKey('qibla-fallback-direction')), findsNothing);
      expect(find.byKey(const ValueKey('qibla-calibration-banner')), findsNothing);
      expect(find.byKey(const ValueKey('qibla-magnetic-notice')), findsNothing);

      // Now face the Qibla: heading 5° is within the 5° tolerance of 7.2°.
      compass.emit(
        const CompassReading(
          magneticHeading: 5,
          trueHeading: 5,
          accuracy: CompassAccuracyLevel.high,
        ),
      );
      await settle(tester);
      expect(tester.widget<Text>(find.byKey(const ValueKey('qibla-heading-text'))).data, '5° N');
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('qibla-turn-instruction'))).data,
        'Facing the Qibla',
      );
      await disposeApp(tester);
    });

    testWidgets('live headings update continuously across north (no jump)', (tester) async {
      final compass = FakeCompassService();
      final app = AppHarnessController(initialRoute: '/qibla', compass: compass);
      await app.pump(tester);

      // Start at 350°, then 10°: the shortest turn is +20° clockwise.
      compass.emit(
        const CompassReading(
          magneticHeading: 350,
          trueHeading: 350,
          accuracy: CompassAccuracyLevel.high,
        ),
      );
      await settle(tester);
      expect(find.text('Turn 17° right'), findsOneWidget);

      compass.emit(
        const CompassReading(
          magneticHeading: 10,
          trueHeading: 10,
          accuracy: CompassAccuracyLevel.high,
        ),
      );
      await settle(tester);
      expect(tester.widget<Text>(find.byKey(const ValueKey('qibla-heading-text'))).data, '10° N');
      expect(find.text('Facing the Qibla'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('low or unreliable accuracy shows calibration guidance', (tester) async {
      final compass = FakeCompassService();
      final app = AppHarnessController(initialRoute: '/qibla', compass: compass);
      await app.pump(tester);

      compass.emit(
        const CompassReading(
          magneticHeading: 90,
          trueHeading: 90,
          accuracy: CompassAccuracyLevel.low,
        ),
      );
      await settle(tester);

      expect(find.byKey(const ValueKey('qibla-calibration-banner')), findsOneWidget);
      expect(find.text('Compass needs calibration'), findsOneWidget);
      expect(find.textContaining('figure-eight'), findsWidgets);
      expect(find.textContaining('Sensor accuracy is low accuracy'), findsOneWidget);
      expect(find.text('Recalibrate for a dependable reading'), findsOneWidget);
      expect(find.byKey(const ValueKey('qibla-turn-instruction')), findsOneWidget);
      // The calibration banner appears above the dial.
      final bannerY = tester.getTopLeft(find.byKey(const ValueKey('qibla-calibration-banner'))).dy;
      final dialY = tester.getTopLeft(find.byKey(const ValueKey('qibla-dial'))).dy;
      expect(bannerY, lessThan(dialY));

      // Unreliable shows the same guidance.
      compass.emit(
        const CompassReading(
          magneticHeading: 90,
          trueHeading: 90,
          accuracy: CompassAccuracyLevel.unreliable,
        ),
      );
      await settle(tester);
      expect(find.byKey(const ValueKey('qibla-calibration-banner')), findsOneWidget);
      expect(find.textContaining('Sensor accuracy is unreliable'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('without true north the magnetic notice is shown', (tester) async {
      final compass = FakeCompassService();
      final app = AppHarnessController(initialRoute: '/qibla', compass: compass);
      await app.pump(tester);

      compass.emit(
        const CompassReading(
          magneticHeading: 50,
          accuracy: CompassAccuracyLevel.medium,
        ),
      );
      await settle(tester);

      expect(find.byKey(const ValueKey('qibla-magnetic-notice')), findsOneWidget);
      expect(find.textContaining('Showing magnetic north'), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const ValueKey('qibla-heading-text'))).data, '50° NE');
      expect(find.text('Turn 43° left'), findsOneWidget);
      expect(find.text('Moderate accuracy'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('devices without a sensor get the compass-free fallback', (tester) async {
      final compass = FakeCompassService(availability: CompassAvailabilityStatus.noSensor);
      final app = AppHarnessController(initialRoute: '/qibla', compass: compass);
      await app.pump(tester);

      expect(find.byKey(const ValueKey('qibla-fallback-card')), findsOneWidget);
      expect(find.text('No compass sensor on this device'), findsOneWidget);
      expect(find.byKey(const ValueKey('qibla-fallback-direction')), findsOneWidget);
      expect(find.byKey(const ValueKey('qibla-heading-text')), findsNothing);
      expect(find.byKey(const ValueKey('qibla-waiting')), findsNothing);
      // Guidance card (calibration tips and methodology note) is always
      // available further down the page.
      await scrollTo(tester, find.textContaining('World Magnetic Model'));
      expect(find.textContaining('World Magnetic Model'), findsOneWidget);
      expect(find.text('For best accuracy'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('retrying the sensor after a missing sensor can start live readings', (tester) async {
      final compass = FakeCompassService(availability: CompassAvailabilityStatus.noSensor);
      final app = AppHarnessController(initialRoute: '/qibla', compass: compass);
      await app.pump(tester);

      expect(find.byKey(const ValueKey('qibla-fallback-card')), findsOneWidget);
      compass.availability = CompassAvailabilityStatus.available;
      await tapAt(tester, find.byKey(const ValueKey('qibla-retry-sensor')));

      expect(compass.checkCalls, 2);
      expect(find.byKey(const ValueKey('qibla-fallback-card')), findsNothing);
      expect(find.byKey(const ValueKey('qibla-waiting')), findsOneWidget);

      compass.emit(
        const CompassReading(
          magneticHeading: 7,
          trueHeading: 7,
          accuracy: CompassAccuracyLevel.high,
        ),
      );
      await settle(tester);
      expect(find.text('Facing the Qibla'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('sensor permission can be granted from the inline prompt', (tester) async {
      final compass = FakeCompassService(
        availability: CompassAvailabilityStatus.permissionRequired,
        permissionResult: CompassAvailabilityStatus.available,
      );
      final app = AppHarnessController(initialRoute: '/qibla', compass: compass);
      await app.pump(tester);

      expect(find.text('Allow compass access'), findsOneWidget);
      expect(find.textContaining('works without it'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('qibla-fallback-direction'))).data,
        'The Qibla is north, slightly east from true north.',
      );

      final enable = find.byKey(const ValueKey('qibla-enable-sensor'));
      await scrollTo(tester, enable);
      await tester.tap(enable);
      await settle(tester);

      expect(compass.permissionCalls, 1);
      expect(find.text('Allow compass access'), findsNothing);
      expect(find.byKey(const ValueKey('qibla-waiting')), findsOneWidget);

      compass.emit(
        const CompassReading(
          magneticHeading: 0,
          trueHeading: 0,
          accuracy: CompassAccuracyLevel.high,
        ),
      );
      await settle(tester);
      expect(find.text('Turn 7° right'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('denied sensor permission falls back with settings shortcuts', (tester) async {
      final locationService = FakeLocationService();
      final compass = FakeCompassService(
        availability: CompassAvailabilityStatus.permissionDenied,
      );
      final app = AppHarnessController(
        initialRoute: '/qibla',
        compass: compass,
        locationService: locationService,
      );
      await app.pump(tester);

      expect(find.byKey(const ValueKey('qibla-fallback-card')), findsOneWidget);
      expect(find.text('Compass permission is blocked'), findsOneWidget);
      expect(find.text('Check again'), findsOneWidget);
      expect(find.text('Open settings'), findsOneWidget);
      // Bearing still available.
      expect(find.text('7.2°'), findsOneWidget);

      await scrollTo(tester, find.text('Open settings'));
      await tester.tap(find.text('Open settings'));
      await settle(tester);
      expect(locationService.openAppSettingsCalls, 1);

      // Granting access in settings and checking again starts the live compass.
      compass.availability = CompassAvailabilityStatus.available;
      await tapAt(tester, find.text('Check again'));
      expect(find.text('Compass permission is blocked'), findsNothing);
      expect(find.byKey(const ValueKey('qibla-waiting')), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('a sensor that fails to start shows an error notice', (tester) async {
      final compass = FakeCompassService()..throwOnHeadings = true;
      final app = AppHarnessController(initialRoute: '/qibla', compass: compass);
      await app.pump(tester);

      expect(find.byKey(const ValueKey('qibla-sensor-error')), findsOneWidget);
      expect(find.text('Compass interrupted'), findsOneWidget);
      expect(find.textContaining('could not be started'), findsOneWidget);
      // Still usable: bearing and fallback card appear.
      expect(find.text('7.2°'), findsOneWidget);
      expect(find.byKey(const ValueKey('qibla-fallback-direction')), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('a stream error mid-session shows the interrupted notice', (tester) async {
      final compass = FakeCompassService();
      final app = AppHarnessController(initialRoute: '/qibla', compass: compass);
      await app.pump(tester);

      compass.emit(
        const CompassReading(
          magneticHeading: 90,
          trueHeading: 90,
          accuracy: CompassAccuracyLevel.high,
        ),
      );
      await settle(tester);
      expect(find.byKey(const ValueKey('qibla-sensor-error')), findsNothing);

      compass.emitError(StateError('sensor stopped'));
      await settle(tester);
      expect(find.byKey(const ValueKey('qibla-sensor-error')), findsOneWidget);
      expect(find.textContaining('stopped sending readings'), findsOneWidget);
      // Falls back to the bearing guidance.
      expect(find.byKey(const ValueKey('qibla-fallback-direction')), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('bearing follows the active location across the world', (tester) async {
      final compass = FakeCompassService(availability: CompassAvailabilityStatus.noSensor);
      final app = AppHarnessController(
        initialRoute: '/qibla',
        compass: compass,
        settings: const AppSettings(
          activeLocation: SavedLocation(
            id: 'city:london|GB|51.507|-0.128',
            displayName: 'London',
            country: 'United Kingdom',
            countryCode: 'GB',
            latitude: 51.5074,
            longitude: -0.1278,
            timeZoneId: 'Europe/London',
            source: LocationSource.manual,
          ),
        ),
      );
      await app.pump(tester);

      expect(
        tester.widget<Text>(find.byKey(const ValueKey('qibla-bearing-text'))).data,
        '119.0°',
      );
      expect(find.textContaining('4,794 km to the Kaaba'), findsOneWidget);
      expect(find.textContaining('London, United Kingdom'), findsOneWidget);
      // 119° is south-east on the 8-point rose.
      expect(find.text('SE · ESE'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('qibla-fallback-direction'))).data,
        'The Qibla is south-east from true north.',
      );
      await disposeApp(tester);
    });

    testWidgets('turning to face the Qibla vibrates once and plays a ping', (tester) async {
      final compass = FakeCompassService();
      final app = AppHarnessController(initialRoute: '/qibla', compass: compass);
      final harness = await app.pump(tester);
      expect(harness.sound.pingCalls, 0);
      expect(harness.haptics.qiblaAlignedCalls, 0);

      // Nairobi's Qibla bearing is 7.2°. Facing 7° is within the 5° tolerance.
      compass.emit(
        const CompassReading(
          magneticHeading: 7,
          trueHeading: 7,
          accuracy: CompassAccuracyLevel.high,
        ),
      );
      await settle(tester);
      expect(harness.sound.pingCalls, 1);
      expect(harness.haptics.qiblaAlignedCalls, 1);
      expect(find.text('Facing the Qibla'), findsOneWidget);

      // Staying aligned does not ping again on every sensor sample.
      compass.emit(
        const CompassReading(
          magneticHeading: 4,
          trueHeading: 4,
          accuracy: CompassAccuracyLevel.high,
        ),
      );
      await settle(tester);
      compass.emit(
        const CompassReading(
          magneticHeading: 10,
          trueHeading: 10,
          accuracy: CompassAccuracyLevel.high,
        ),
      );
      await settle(tester);
      expect(harness.sound.pingCalls, 1);
      expect(harness.haptics.qiblaAlignedCalls, 1);

      // Small drift outside the tolerance (within the hysteresis band) does
      // not re-arm the feedback.
      compass.emit(
        const CompassReading(
          magneticHeading: 14, // 6.8° away: outside 5° but inside 8°
          trueHeading: 14,
          accuracy: CompassAccuracyLevel.high,
        ),
      );
      await settle(tester);
      compass.emit(
        const CompassReading(
          magneticHeading: 7,
          trueHeading: 7,
          accuracy: CompassAccuracyLevel.high,
        ),
      );
      await settle(tester);
      expect(harness.sound.pingCalls, 1);

      // Turning clearly away (more than 8°) re-arms it: the next alignment
      // pings again.
      compass.emit(
        const CompassReading(
          magneticHeading: 200,
          trueHeading: 200,
          accuracy: CompassAccuracyLevel.high,
        ),
      );
      await settle(tester);
      expect(find.text('Facing the Qibla'), findsNothing);
      compass.emit(
        const CompassReading(
          magneticHeading: 8,
          trueHeading: 8,
          accuracy: CompassAccuracyLevel.high,
        ),
      );
      await settle(tester);
      expect(harness.sound.pingCalls, 2);
      expect(harness.haptics.qiblaAlignedCalls, 2);
      await disposeApp(tester);
    });

    testWidgets('no ping or vibration while another tab is showing', (tester) async {
      final compass = FakeCompassService();
      final app = AppHarnessController(initialRoute: '/qibla', compass: compass);
      final harness = await app.pump(tester);

      CompassReading reading(double heading) => CompassReading(
        magneticHeading: heading,
        trueHeading: heading,
        accuracy: CompassAccuracyLevel.high,
      );

      // Aligned on the Qibla tab: one ping + vibration, as before.
      compass.emit(reading(7));
      await settle(tester);
      expect(harness.sound.pingCalls, 1);
      expect(harness.haptics.qiblaAlignedCalls, 1);

      // Switch to Home. The shell keeps the Qibla branch alive, but the
      // compass must go silent: turning away and back to the Qibla while
      // Home is visible must not ping or vibrate.
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Home'),
        ),
      );
      await settle(tester);
      compass.emit(reading(200));
      await settle(tester);
      compass.emit(reading(7));
      await settle(tester);
      expect(harness.sound.pingCalls, 1);
      expect(harness.haptics.qiblaAlignedCalls, 1);

      // Back on Qibla: the first aligned reading does not ping immediately
      // (it was paused, not freshly turned into alignment)...
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Qibla'),
        ),
      );
      await settle(tester);
      compass.emit(reading(7));
      await settle(tester);
      expect(harness.sound.pingCalls, 1);

      // ...but turning clearly away and back while watching pings again.
      compass.emit(reading(200));
      await settle(tester);
      compass.emit(reading(7));
      await settle(tester);
      expect(harness.sound.pingCalls, 2);
      expect(harness.haptics.qiblaAlignedCalls, 2);
      await disposeApp(tester);
    });

    testWidgets('a low-accuracy compass does not trigger alignment feedback', (tester) async {
      final compass = FakeCompassService();
      final app = AppHarnessController(initialRoute: '/qibla', compass: compass);
      final harness = await app.pump(tester);

      // Aligned by numbers, but the sensor needs calibration: no ping.
      compass.emit(
        const CompassReading(
          magneticHeading: 7,
          trueHeading: 7,
          accuracy: CompassAccuracyLevel.low,
        ),
      );
      await settle(tester);
      expect(harness.sound.pingCalls, 0);
      expect(harness.haptics.qiblaAlignedCalls, 0);
      expect(find.byKey(const ValueKey('qibla-calibration-banner')), findsOneWidget);

      // Unreliable readings are also ignored.
      compass.emit(
        const CompassReading(
          magneticHeading: 7,
          trueHeading: 7,
          accuracy: CompassAccuracyLevel.unreliable,
        ),
      );
      await settle(tester);
      expect(harness.sound.pingCalls, 0);

      // Once the accuracy recovers while still facing the Qibla, it pings.
      compass.emit(
        const CompassReading(
          magneticHeading: 7,
          trueHeading: 7,
          accuracy: CompassAccuracyLevel.high,
        ),
      );
      await settle(tester);
      expect(harness.sound.pingCalls, 1);
      expect(harness.haptics.qiblaAlignedCalls, 1);
      await disposeApp(tester);
    });

    testWidgets('guidance explains the alignment ping and vibration', (tester) async {
      final compass = FakeCompassService(availability: CompassAvailabilityStatus.noSensor);
      final app = AppHarnessController(initialRoute: '/qibla', compass: compass);
      await app.pump(tester);
      await scrollTo(tester, find.byKey(const ValueKey('qibla-feedback-tip')));
      expect(find.byKey(const ValueKey('qibla-feedback-tip')), findsOneWidget);
      expect(
        find.textContaining('vibrates once and plays a soft ping'),
        findsOneWidget,
      );
      await disposeApp(tester);
    });

    testWidgets('Home does not repeat the Qibla card; the Qibla tab is the single compass entry', (tester) async {
      final compass = FakeCompassService(availability: CompassAvailabilityStatus.noSensor);
      final app = AppHarnessController(initialRoute: '/home', compass: compass);
      await app.pump(tester);

      expect(find.byKey(const ValueKey('qibla-quick-card')), findsNothing);
      expect(find.text('Qibla direction'), findsNothing);
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Qibla'),
        ),
      );
      await settle(tester);
      expect(find.byKey(const ValueKey('qibla-scroll')), findsOneWidget);
      await disposeApp(tester);
    });
  });
}
