import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../../../core/providers/dio_provider.dart';
import '../../../data/datasources/nominatim_api.dart';
import '../../../data/models/location_info.dart';
import '../../../data/repositories/location_repository.dart';

final _locationRepoProvider = Provider<LocationRepository>((ref) {
  final dio = ref.read(dioProvider);
  return LocationRepository(NominatimApi(dio));
});

final locationProvider =
    StateNotifierProvider<LocationNotifier, AsyncValue<LocationInfo?>>((ref) {
  return LocationNotifier(ref.read(_locationRepoProvider));
});

class LocationNotifier extends StateNotifier<AsyncValue<LocationInfo?>> {
  final LocationRepository _repo;

  LocationNotifier(this._repo) : super(const AsyncLoading()) {
    _init();
  }

  Future<void> _init() async {
    final saved = await _repo.loadSaved();
    if (saved != null) {
      state = AsyncData(saved);
    } else {
      state = const AsyncData(null);
    }
  }

  Future<void> detect() async {
    state = const AsyncLoading();
    try {
      final permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.deniedForever) {
        state = AsyncError(
          Exception('PERMISSION_DENIED_FOREVER'),
          StackTrace.empty,
        );
        return;
      }
      if (permission == LocationPermission.denied) {
        state = AsyncError(
          Exception('PERMISSION_DENIED'),
          StackTrace.empty,
        );
        return;
      }

      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        state = AsyncError(
          Exception('LOCATION_SERVICE_DISABLED'),
          StackTrace.empty,
        );
        return;
      }

      // Try cached position first for instant result
      Position? pos;
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) {
        pos = last;
        // Show immediately
        final rev = await _repo.reverseGeocode(pos.latitude, pos.longitude);
        final loc = LocationInfo(
          lat: pos.latitude,
          lon: pos.longitude,
          label: rev.label,
          sublabel: rev.sublabel,
          source: LocationSource.geo,
        );
        await _repo.save(loc);
        state = AsyncData(loc);
      }

      // Get fresh position in background (shorter timeout)
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(seconds: 15),
          ),
        );
      } catch (_) {
        // Keep using last known if fresh fix fails
        if (state.valueOrNull != null) return;
        rethrow;
      }

      final rev = await _repo.reverseGeocode(pos.latitude, pos.longitude);
      final loc = LocationInfo(
        lat: pos.latitude,
        lon: pos.longitude,
        label: rev.label,
        sublabel: rev.sublabel,
        source: LocationSource.geo,
      );
      await _repo.save(loc);
      state = AsyncData(loc);
    } catch (e, st) {
      // If we already showed a result from last known, don't show error
      if (state.valueOrNull != null) return;
      state = AsyncError(e, st);
    }
  }

  Future<void> selectPlace(LocationInfo loc) async {
    await _repo.save(loc);
    state = AsyncData(loc);
  }

  Future<void> clear() async {
    await _repo.clear();
    state = const AsyncData(null);
  }
}
