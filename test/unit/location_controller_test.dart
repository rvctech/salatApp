import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salat/core/providers/core_providers.dart';
import 'package:salat/features/location/application/location_controller.dart';
import 'package:salat/features/location/data/city_repository.dart';
import 'package:salat/features/location/data/location_service.dart';
import 'package:salat/features/settings/application/settings_providers.dart';
import 'package:salat/shared/models/saved_location.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeLocationService implements LocationService {
  DeviceLocationFix? fix;
  Object? error;
  int fixCalls = 0;
  AppLocationPermission permission = AppLocationPermission.granted;
  Completer<DeviceLocationFix>? pending;

  @override
  Future<AppLocationPermission> checkPermission() async => permission;

  @override
  Future<AppLocationPermission> requestPermission() async => permission;

  @override
  Future<bool> isServiceEnabled() async => true;

  @override
  Future<DeviceLocationFix> getCurrentFix() async {
    fixCalls++;
    final pendingFix = pending;
    if (pendingFix != null) return pendingFix.future;
    final failure = error;
    if (failure != null) throw failure;
    return fix!;
  }

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;
}

Uint8List _citiesFixture() {
  final payload = jsonEncode({
    'countries': {
      'KE': 'Kenya',
      'MU': 'Mauritius',
    },
    'cities': [
      ['Nairobi', 'Nairobi', 'KE', 'Nairobi County', -1.2921, 36.8219, 'Africa/Nairobi', 4397073, <String>[]],
      ['Mombasa', 'Mombasa', 'KE', 'Mombasa County', -4.0435, 39.6682, 'Africa/Nairobi', 1208333, <String>[]],
      ['Port Louis', 'Port Louis', 'MU', 'Port Louis District', -20.1619, 57.5012, 'Indian/Mauritius', 155226, <String>[]],
    ],
  });
  return Uint8List.fromList(gzip.encode(utf8.encode(payload)));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final fixedNow = DateTime.utc(2026, 12, 22, 9, 15);

  Future<({ProviderContainer container, _FakeLocationService service, SharedPreferences prefs})>
  makeHarness({_FakeLocationService? service}) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final fake = service ?? _FakeLocationService();
    final bytes = _citiesFixture();
    final repository = CityRepository(
      assetLoader: (key) async => ByteData.sublistView(bytes),
    );
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        locationServiceProvider.overrideWithValue(fake),
        cityRepositoryProvider.overrideWithValue(repository),
        clockProvider.overrideWithValue(() => fixedNow),
      ],
    );
    addTearDown(container.dispose);
    return (container: container, service: fake, prefs: prefs);
  }

  group('LocationController.useDeviceLocation', () {
    test('resolves the nearest city name and stores a device location', () async {
      final harness = await makeHarness();
      harness.service.fix = const DeviceLocationFix(
        latitude: -4.05,
        longitude: 39.67,
        timeZoneId: 'Africa/Nairobi',
        accuracyMeters: 25,
      );

      final ok = await harness.container
          .read(locationControllerProvider.notifier)
          .useDeviceLocation();
      expect(ok, isTrue);
      expect(harness.service.fixCalls, 1);
      expect(harness.container.read(locationControllerProvider).hasError, isFalse);

      final settings = harness.container.read(settingsControllerProvider);
      final active = settings.activeLocation;
      expect(active.id, 'device-current');
      expect(active.displayName, 'Mombasa');
      expect(active.region, 'Mombasa County');
      expect(active.country, 'Kenya');
      expect(active.countryCode, 'KE');
      expect(active.latitude, -4.05);
      expect(active.longitude, 39.67);
      expect(active.timeZoneId, 'Africa/Nairobi');
      expect(active.source, LocationSource.device);
      expect(active.isDeviceLocation, isTrue);
      expect(active.updatedAt, fixedNow);
      // Leaving the starting default does not add it to the saved list.
      expect(settings.savedLocations, isEmpty);
    });

    test('uses a generic label when no bundled city is nearby', () async {
      final harness = await makeHarness();
      harness.service.fix = const DeviceLocationFix(
        latitude: 0,
        longitude: -140,
        timeZoneId: 'Pacific/Galapagos',
      );
      final ok = await harness.container
          .read(locationControllerProvider.notifier)
          .useDeviceLocation();
      expect(ok, isTrue);
      final active = harness.container.read(activeLocationProvider);
      expect(active.id, 'device-current');
      expect(active.displayName, 'Current location');
      expect(active.region, isNull);
      expect(active.country, '');
      expect(active.countryCode, '');
      expect(active.timeZoneId, 'Pacific/Galapagos');
      expect(active.source, LocationSource.device);
    });

    test('adopts the nearest city time zone when the fix has none', () async {
      final harness = await makeHarness();
      harness.service.fix = const DeviceLocationFix(
        latitude: -20.2,
        longitude: 57.55,
        timeZoneId: 'UTC',
      );
      await harness.container
          .read(locationControllerProvider.notifier)
          .useDeviceLocation();
      final active = harness.container.read(activeLocationProvider);
      expect(active.displayName, 'Port Louis');
      expect(active.timeZoneId, 'Indian/Mauritius');
      expect(active.countryCode, 'MU');

      // An empty time zone id is handled the same way.
      harness.service.fix = const DeviceLocationFix(
        latitude: -20.2,
        longitude: 57.55,
        timeZoneId: '',
      );
      await harness.container
          .read(locationControllerProvider.notifier)
          .useDeviceLocation();
      expect(harness.container.read(activeLocationProvider).timeZoneId, 'Indian/Mauritius');
    });

    test('keeps an explicit IANA time zone from the fix', () async {
      final harness = await makeHarness();
      // Near the Mombasa fixture, but the platform reports a different zone.
      harness.service.fix = const DeviceLocationFix(
        latitude: -4.05,
        longitude: 39.67,
        timeZoneId: 'Africa/Kampala',
      );
      await harness.container
          .read(locationControllerProvider.notifier)
          .useDeviceLocation();
      expect(harness.container.read(activeLocationProvider).timeZoneId, 'Africa/Kampala');
    });

    test('errors are captured as AsyncError and leave the location unchanged', () async {
      final harness = await makeHarness();
      harness.service.error = const LocationServiceException(
        LocationFailureReason.permissionDenied,
      );
      final ok = await harness.container
          .read(locationControllerProvider.notifier)
          .useDeviceLocation();
      expect(ok, isFalse);
      final state = harness.container.read(locationControllerProvider);
      expect(state.hasError, isTrue);
      expect(state.error, isA<LocationServiceException>());
      expect(harness.container.read(activeLocationProvider), SavedLocation.nairobiDefault);

      // Clearing the error returns to the idle state.
      await harness.container.read(locationControllerProvider.notifier).clearError();
      expect(harness.container.read(locationControllerProvider).hasError, isFalse);
    });

    test('a second request while busy is ignored', () async {
      final harness = await makeHarness();
      final completer = Completer<DeviceLocationFix>();
      harness.service.pending = completer;
      final notifier = harness.container.read(locationControllerProvider.notifier);

      final first = notifier.useDeviceLocation();
      expect(harness.container.read(locationControllerProvider).isLoading, isTrue);
      expect(notifier.isBusy, isTrue);
      final second = await notifier.useDeviceLocation();
      expect(second, isFalse);
      expect(harness.service.fixCalls, 1);

      completer.complete(
        const DeviceLocationFix(
          latitude: -1.29,
          longitude: 36.82,
          timeZoneId: 'Africa/Nairobi',
        ),
      );
      expect(await first, isTrue);
      expect(harness.container.read(locationControllerProvider).isLoading, isFalse);
      expect(harness.container.read(activeLocationProvider).displayName, 'Nairobi');
    });

    test('works even if the city dataset fails to load', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fake = _FakeLocationService()
        ..fix = const DeviceLocationFix(
          latitude: -1.29,
          longitude: 36.82,
          timeZoneId: 'Africa/Nairobi',
        );
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          locationServiceProvider.overrideWithValue(fake),
          cityRepositoryProvider.overrideWithValue(
            CityRepository(
              assetLoader: (key) async => throw StateError('asset missing'),
            ),
          ),
          clockProvider.overrideWithValue(() => fixedNow),
        ],
      );
      addTearDown(container.dispose);
      final ok = await container.read(locationControllerProvider.notifier).useDeviceLocation();
      expect(ok, isTrue);
      final active = container.read(activeLocationProvider);
      expect(active.displayName, 'Current location');
      expect(active.timeZoneId, 'Africa/Nairobi');
    });
  });

  group('LocationController.requestPermission', () {
    test('delegates to the location service', () async {
      final service = _FakeLocationService()..permission = AppLocationPermission.deniedForever;
      final harness = await makeHarness(service: service);
      final result = await harness.container
          .read(locationControllerProvider.notifier)
          .requestPermission();
      expect(result, AppLocationPermission.deniedForever);
    });
  });

  group('locationErrorMessage', () {
    test('explains every failure reason with a manual-city fallback', () {
      const cases = {
        LocationFailureReason.serviceDisabled: 'turned off',
        LocationFailureReason.permissionDenied: "permission wasn't granted",
        LocationFailureReason.permissionDeniedForever: 'blocked for Salat',
        LocationFailureReason.timeout: "couldn't get a location fix in time",
        LocationFailureReason.unavailable: "isn't available right now",
      };
      cases.forEach((reason, fragment) {
        final message = locationErrorMessage(LocationServiceException(reason));
        expect(message, contains(fragment), reason: reason.name);
        expect(message.toLowerCase(), contains('city'));
      });
    });

    test('handles arbitrary errors', () {
      expect(
        locationErrorMessage(StateError('boom')),
        "We couldn't determine your location. Please choose a city manually.",
      );
    });
  });
}
