import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../../shared/models/city.dart';
import '../../../shared/models/saved_location.dart';
import '../../settings/application/settings_providers.dart';
import '../data/city_repository.dart';
import '../data/location_service.dart';

final locationServiceProvider = Provider<LocationService>((ref) {
  return const GeolocatorLocationService();
});

final cityRepositoryProvider = Provider<CityRepository>((ref) {
  return CityRepository();
});

/// Loads the bundled city dataset. Watch this before calling search methods.
final cityDataProvider = FutureProvider<void>((ref) async {
  await ref.watch(cityRepositoryProvider).ensureLoaded();
});

final locationControllerProvider =
    NotifierProvider<LocationController, AsyncValue<void>>(
      LocationController.new,
    );

/// Handles one-time device location requests and stores the result as the
/// active location. Errors are exposed as [AsyncError] so the UI can explain
/// what happened and fall back to manual city selection.
class LocationController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  bool get isBusy => state.isLoading;

  Future<bool> useDeviceLocation() async {
    if (state.isLoading) return false;
    state = const AsyncLoading();
    try {
      final fix = await ref.read(locationServiceProvider).getCurrentFix();
      final repository = ref.read(cityRepositoryProvider);
      City? nearest;
      try {
        await repository.ensureLoaded();
        nearest = repository.nearest(fix.latitude, fix.longitude);
      } catch (_) {
        // The label is optional; coordinates still work without the dataset.
      }

      var timeZoneId = fix.timeZoneId;
      if ((timeZoneId == 'UTC' || timeZoneId.isEmpty) && nearest != null) {
        timeZoneId = nearest.timeZoneId;
      }

      final location = SavedLocation(
        id: 'device-current',
        displayName: nearest?.asciiName ?? 'Current location',
        region: nearest?.region.isEmpty == false ? nearest!.region : null,
        country: nearest?.countryName ?? '',
        countryCode: nearest?.countryCode ?? '',
        latitude: fix.latitude,
        longitude: fix.longitude,
        timeZoneId: timeZoneId,
        source: LocationSource.device,
        updatedAt: ref.read(clockProvider)().toUtc(),
      );

      // Persist first so the active location is swapped atomically for the UI.
      ref.read(settingsControllerProvider.notifier).setActiveLocation(location);
      state = const AsyncData(null);
      return true;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      return false;
    }
  }

  /// Explicit permission request used by onboarding before the first fix.
  Future<AppLocationPermission> requestPermission() {
    return ref.read(locationServiceProvider).requestPermission();
  }

  Future<void> clearError() async {
    if (state.hasError) state = const AsyncData(null);
  }
}

/// Human-friendly explanation for a device-location error.
String locationErrorMessage(Object error) {
  if (error is LocationServiceException) {
    return switch (error.reason) {
      LocationFailureReason.serviceDisabled =>
        'Location services are turned off on this device. Turn them on in '
            'system settings, or choose a city manually.',
      LocationFailureReason.permissionDenied =>
        "Location permission wasn't granted. You can still choose a city "
            'manually.',
      LocationFailureReason.permissionDeniedForever =>
        'Location permission is blocked for Salat. You can enable it in system '
            'settings, or choose a city manually.',
      LocationFailureReason.timeout =>
        "We couldn't get a location fix in time. Try again, or choose a city "
            'manually.',
      LocationFailureReason.unavailable =>
        "Your location isn't available right now. Choose a city manually to "
            'continue.',
    };
  }
  return "We couldn't determine your location. Please choose a city manually.";
}
