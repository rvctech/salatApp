import 'dart:convert';

import 'package:salat/shared/widgets/localized_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salat/features/location/data/location_service.dart';
import 'package:salat/features/settings/domain/app_settings.dart';
import 'package:salat/shared/models/saved_location.dart';

import '../support/app_harness.dart';

Map<String, dynamic> storedJson(AppHarness harness) =>
    jsonDecode(harness.preferences.getString('salat.settings.v1')!)
        as Map<String, dynamic>;

const _kisumuTile = ValueKey('city-tile-city:kisumu|KE|-0.092|34.768');
const _londonTile = ValueKey('city-tile-city:london|GB|51.507|-0.128');
const _kisumuSaved = ValueKey('saved-location-city:kisumu|KE|-0.092|34.768');
const _londonSaved = ValueKey('saved-location-city:london|GB|51.507|-0.128');

const _kisumu = SavedLocation(
  id: 'city:kisumu|KE|-0.092|34.768',
  displayName: 'Kisumu',
  region: 'Kisumu County',
  country: 'Kenya',
  countryCode: 'KE',
  latitude: -0.0917,
  longitude: 34.7680,
  timeZoneId: 'Africa/Nairobi',
  source: LocationSource.manual,
);

const _london = SavedLocation(
  id: 'city:london|GB|51.507|-0.128',
  displayName: 'London',
  region: 'England',
  country: 'United Kingdom',
  countryCode: 'GB',
  latitude: 51.5074,
  longitude: -0.1278,
  timeZoneId: 'Europe/London',
  source: LocationSource.manual,
);

void main() {
  group('Location settings', () {
    testWidgets('shows the active location with source, time zone and coordinates', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings/location');
      await app.pump(tester);

      expect(find.text('Location'), findsOneWidget);
      expect(find.text('Device location, saved cities and offline search'), findsOneWidget);
      expect(find.byKey(const ValueKey('location-active-card')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('location-active-name'))).data,
        'Nairobi, Kenya',
      );
      expect(find.text('Default location'), findsOneWidget);
      expect(find.text('Africa/Nairobi (UTC+03:00)'), findsOneWidget);
      expect(find.text('-1.2921°, 36.8219°'), findsOneWidget);
      expect(find.textContaining('provisional starting default for the Kenya launch'), findsOneWidget);
      expect(find.byKey(const ValueKey('location-use-device-button')), findsOneWidget);
      expect(find.textContaining('One-time position fix'), findsOneWidget);

      await scrollTo(tester, find.text('Choose a city'));
      expect(find.textContaining('Cities you switch away from are saved here'), findsOneWidget);
      expect(find.text('Search 31,000+ cities offline — no internet needed'), findsOneWidget);
      expect(find.byKey(const ValueKey('city-search-field')), findsOneWidget);
      // Featured cities load from the bundled offline dataset.
      await scrollTo(tester, find.byKey(_kisumuTile));
      expect(find.byKey(_kisumuTile), findsOneWidget);
      expect(find.text('Popular cities (Kenya first)'), findsOneWidget);
      // Attribution is shown with the offline city list.
      await scrollTo(tester, find.textContaining('City data from GeoNames'));
      expect(find.textContaining('CC BY 4.0'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('use my current location stores a device fix resolved offline', (tester) async {
      final locationService = FakeLocationService(
        fix: const DeviceLocationFix(
          latitude: -4.0435,
          longitude: 39.6682,
          timeZoneId: 'Africa/Nairobi',
        ),
      );
      final app = AppHarnessController(
        initialRoute: '/settings/location',
        locationService: locationService,
      );
      final harness = await app.pump(tester);

      await tester.tap(find.byKey(const ValueKey('location-use-device-button')));
      await settle(tester);

      expect(locationService.fixCalls, 1);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('location-active-name'))).data,
        'Mombasa, Kenya',
      );
      expect(find.text('Device location'), findsOneWidget);
      expect(find.textContaining('Location set to Mombasa, Kenya'), findsOneWidget);
      // The previous default is not added to the saved list.
      await scrollTo(tester, find.textContaining('Cities you switch away from are saved here'));
      expect(find.textContaining('Cities you switch away from are saved here'), findsOneWidget);

      final stored = storedJson(harness);
      final active = stored['activeLocation'] as Map;
      expect(active['id'], 'device-current');
      expect(active['source'], 'device');
      expect(active['displayName'], 'Mombasa');
      expect(active['updatedAt'], '2026-12-22T06:00:00.000Z');
      await disposeApp(tester);
    });

    testWidgets('device location errors explain the problem with settings shortcuts', (tester) async {
      final locationService = FakeLocationService(
        error: const LocationServiceException(LocationFailureReason.serviceDisabled),
      );
      final app = AppHarnessController(
        initialRoute: '/settings/location',
        locationService: locationService,
      );
      await app.pump(tester);

      await tester.tap(find.byKey(const ValueKey('location-use-device-button')));
      await settle(tester);

      expect(find.byKey(const ValueKey('location-error-card')), findsOneWidget);
      expect(find.text('Device location unavailable'), findsOneWidget);
      expect(find.textContaining('Location services are turned off'), findsOneWidget);
      expect(find.text('Open location settings'), findsOneWidget);
      // Active location is unchanged.
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('location-active-name'))).data,
        'Nairobi, Kenya',
      );

      await scrollTo(tester, find.text('Open location settings'));
      await tester.tap(find.text('Open location settings'));
      await settle(tester);
      expect(locationService.openLocationSettingsCalls, 1);

      // A different failure offers the app settings shortcut.
      locationService.error = const LocationServiceException(
        LocationFailureReason.permissionDeniedForever,
      );
      await scrollToTop(tester);
      await tester.tap(find.byKey(const ValueKey('location-use-device-button')));
      await settle(tester);
      expect(find.textContaining('blocked for Salat'), findsOneWidget);
      await scrollTo(tester, find.text('Open app settings'));
      await tester.tap(find.text('Open app settings'));
      await settle(tester);
      expect(locationService.openAppSettingsCalls, 1);
      await disposeApp(tester);
    });

    testWidgets('searching offline switches the active city and saves the previous one', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings/location');
      final harness = await app.pump(tester);

      // Choose Kisumu from the offline search.
      final field = find.byKey(const ValueKey('city-search-field'));
      await scrollTo(tester, field);
      await tester.enterText(field, 'kisumu');
      await settle(tester);
      expect(find.text('1 matching cities'), findsOneWidget);
      await scrollTo(tester, find.byKey(_kisumuTile));
      await tester.tap(find.byKey(_kisumuTile));
      await settle(tester);

      expect(find.textContaining('Location set to Kisumu, Kenya'), findsOneWidget);
      await scrollToTop(tester);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('location-active-name'))).data,
        'Kisumu, Kenya',
      );
      expect(find.text('Selected city'), findsOneWidget);
      expect(find.text('Africa/Nairobi (UTC+03:00)'), findsOneWidget);
      expect(find.text('-0.0917°, 34.7680°'), findsOneWidget);
      expect(find.textContaining('provisional starting default'), findsNothing);

      // Choose London: Kisumu moves into Saved locations.
      await tester.pump(const Duration(seconds: 5));
      await settle(tester);
      await scrollTo(tester, field);
      await tester.enterText(field, 'london');
      await settle(tester);
      await scrollTo(tester, find.byKey(_londonTile));
      await tester.tap(find.byKey(_londonTile));
      await settle(tester);

      expect(find.textContaining('Location set to London, United Kingdom'), findsOneWidget);
      await scrollToTop(tester);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('location-active-name'))).data,
        'London, United Kingdom',
      );
      // London is on GMT in December.
      expect(find.text('Europe/London (UTC)'), findsOneWidget);

      final savedKisumu = find.byKey(_kisumuSaved);
      await scrollTo(tester, savedKisumu);
      expect(find.text('1 of 8 saved · tap to switch'), findsOneWidget);
      expect(savedKisumu, findsOneWidget);
      expect(
        find.descendant(of: savedKisumu, matching: find.text('Kisumu, Kenya')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: savedKisumu,
          matching: find.text('Saved city · Africa/Nairobi (UTC+03:00)'),
        ),
        findsOneWidget,
      );

      final stored = jsonDecode(harness.preferences.getString('salat.settings.v1')!) as Map<String, dynamic>;
      expect((stored['activeLocation'] as Map)['displayName'], 'London');
      expect(((stored['savedLocations'] as List).single as Map)['displayName'], 'Kisumu');
      await disposeApp(tester);
    });

    testWidgets('saved locations can be switched back to and removed', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/settings/location',
        settings: const AppSettings(
          activeLocation: _london,
          savedLocations: [_kisumu],
        ),
      );
      await app.pump(tester);

      // Switch to the saved city.
      final savedKisumu = find.byKey(_kisumuSaved);
      await scrollTo(tester, savedKisumu);
      await tester.tap(savedKisumu);
      await settle(tester);
      expect(find.textContaining('Switched to Kisumu, Kenya'), findsOneWidget);
      await scrollToTop(tester);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('location-active-name'))).data,
        'Kisumu, Kenya',
      );
      // London is now the saved entry and the active city is not duplicated.
      expect(find.byKey(_londonSaved), findsOneWidget);
      expect(find.byKey(_kisumuSaved), findsNothing);

      // Remove the saved location.
      final remove = find.byKey(
        const ValueKey('remove-saved-city:london|GB|51.507|-0.128'),
      );
      await scrollTo(tester, remove);
      await tester.tap(remove);
      await settle(tester);
      expect(find.textContaining('Removed London'), findsOneWidget);
      expect(find.byKey(_londonSaved), findsNothing);
      expect(find.textContaining('Cities you switch away from are saved here'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('searching from the picker has an empty state and closes on selection', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings');
      final harness = await app.pump(tester);

      // Open Location from the Settings hub.
      await tester.tap(find.byKey(const ValueKey('settings-location-tile')));
      await settle(tester);
      expect(find.byKey(const ValueKey('location-screen-scroll')), findsOneWidget);

      final field = find.byKey(const ValueKey('city-search-field'));
      await scrollTo(tester, field);
      await tester.enterText(field, 'atlantis');
      await settle(tester);
      expect(find.text('No cities match "atlantis"'), findsOneWidget);
      expect(find.textContaining('Try a different spelling'), findsOneWidget);

      await tester.enterText(field, 'momb');
      await settle(tester);
      final mombasa = find.byKey(const ValueKey('city-tile-city:mombasa|KE|-4.043|39.668'));
      await scrollTo(tester, mombasa);
      await tester.tap(mombasa);
      await settle(tester);

      // Pops back to the Settings hub showing the new active city.
      expect(find.byKey(const ValueKey('settings-scroll')), findsOneWidget);
      expect(find.text('Mombasa, Kenya'), findsOneWidget);
      expect(find.textContaining('Location set to Mombasa, Kenya'), findsOneWidget);
      expect(
        (jsonDecode(harness.preferences.getString('salat.settings.v1')!) as Map)['activeLocation']['displayName'],
        'Mombasa',
      );
      await disposeApp(tester);
    });

    testWidgets('shows saved locations from settings and caps are honoured', (tester) async {
      final saved = [
        for (var i = 0; i < 8; i++)
          SavedLocation(
            id: 'city:city$i|x|0.000|0.000',
            displayName: 'City $i',
            country: 'Testland',
            latitude: 0,
            longitude: 0,
            timeZoneId: 'UTC',
            source: LocationSource.manual,
          ),
      ];
      final app = AppHarnessController(
        initialRoute: '/settings/location',
        settings: AppSettings(
          activeLocation: _kisumu,
          savedLocations: saved,
        ),
      );
      await app.pump(tester);

      await scrollTo(tester, find.text('8 of 8 saved · tap to switch'));
      expect(find.text('8 of 8 saved · tap to switch'), findsOneWidget);
      await scrollTo(tester, find.byKey(const ValueKey('saved-location-city:city7|x|0.000|0.000')));
      expect(find.byKey(const ValueKey('saved-location-city:city7|x|0.000|0.000')), findsOneWidget);
      await scrollTo(tester, find.textContaining('The active location is never listed twice'));
      expect(find.textContaining('The active location is never listed twice'), findsOneWidget);
      await disposeApp(tester);
    });
  });
}
