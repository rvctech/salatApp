import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/qibla.dart';
import '../../settings/application/settings_providers.dart';
import '../data/compass_service.dart';

/// Compass sensor access. Overridden with a fake in widget tests.
final compassServiceProvider = Provider<CompassService>((ref) {
  final service = TrueCompassService();
  ref.onDispose(service.dispose);
  return service;
});

/// Qibla bearing for the active location in degrees clockwise from true north.
final qiblaBearingProvider = Provider<double>((ref) {
  final location = ref.watch(activeLocationProvider);
  return qiblaBearing(
    latitude: location.latitude,
    longitude: location.longitude,
  );
});

/// Great-circle distance from the active location to the Kaaba, in km.
final qiblaDistanceProvider = Provider<double>((ref) {
  final location = ref.watch(activeLocationProvider);
  return qiblaDistanceKm(
    latitude: location.latitude,
    longitude: location.longitude,
  );
});
