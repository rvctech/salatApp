import 'dart:async';

import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:geolocator/geolocator.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone_finder/timezone_finder.dart' as tzf;

/// Permission state for device location, normalised across platforms.
enum AppLocationPermission {
  granted,
  denied,
  deniedForever,
  unableToDetermine,
}

/// Why a device location request failed.
enum LocationFailureReason {
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  timeout,
  unavailable,
}

class LocationServiceException implements Exception {
  const LocationServiceException(this.reason, [this.details]);

  final LocationFailureReason reason;
  final String? details;

  @override
  String toString() => 'LocationServiceException(${reason.name})';
}

/// A single one-time position fix with its resolved time zone.
class DeviceLocationFix {
  const DeviceLocationFix({
    required this.latitude,
    required this.longitude,
    required this.timeZoneId,
    this.accuracyMeters = 0,
  });

  final double latitude;
  final double longitude;

  /// IANA time zone identifier resolved offline from the coordinates.
  final String timeZoneId;
  final double accuracyMeters;
}

/// Platform location access, isolated behind an interface so it can be faked
/// in tests and so the app only ever requests a single fix when needed.
abstract interface class LocationService {
  Future<AppLocationPermission> checkPermission();
  Future<AppLocationPermission> requestPermission();
  Future<bool> isServiceEnabled();

  /// Obtains one position fix. Throws [LocationServiceException] on failure.
  Future<DeviceLocationFix> getCurrentFix();

  Future<bool> openAppSettings();
  Future<bool> openLocationSettings();
}

/// Default implementation backed by `geolocator`, `timezone_finder` and
/// `flutter_timezone` (all offline).
class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  static AppLocationPermission _map(LocationPermission permission) {
    return switch (permission) {
      LocationPermission.always ||
      LocationPermission.whileInUse => AppLocationPermission.granted,
      LocationPermission.denied => AppLocationPermission.denied,
      LocationPermission.deniedForever => AppLocationPermission.deniedForever,
      LocationPermission.unableToDetermine =>
        AppLocationPermission.unableToDetermine,
    };
  }

  @override
  Future<AppLocationPermission> checkPermission() async {
    try {
      return _map(await Geolocator.checkPermission());
    } catch (_) {
      return AppLocationPermission.unableToDetermine;
    }
  }

  @override
  Future<AppLocationPermission> requestPermission() async {
    try {
      final current = await Geolocator.checkPermission();
      if (current == LocationPermission.whileInUse ||
          current == LocationPermission.always) {
        return AppLocationPermission.granted;
      }
      if (current == LocationPermission.deniedForever) {
        return AppLocationPermission.deniedForever;
      }
      return _map(await Geolocator.requestPermission());
    } catch (_) {
      return AppLocationPermission.unableToDetermine;
    }
  }

  @override
  Future<bool> isServiceEnabled() async {
    try {
      return await Geolocator.isLocationServiceEnabled();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<DeviceLocationFix> getCurrentFix() async {
    if (!await isServiceEnabled()) {
      throw const LocationServiceException(LocationFailureReason.serviceDisabled);
    }

    var permission = await checkPermission();
    if (permission != AppLocationPermission.granted) {
      permission = await requestPermission();
    }
    if (permission == AppLocationPermission.deniedForever) {
      throw const LocationServiceException(
        LocationFailureReason.permissionDeniedForever,
      );
    }
    if (permission != AppLocationPermission.granted) {
      throw const LocationServiceException(
        LocationFailureReason.permissionDenied,
      );
    }

    Position? position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 20),
        ),
      );
    } on TimeoutException {
      position = await _lastKnown();
      if (position == null) {
        throw const LocationServiceException(LocationFailureReason.timeout);
      }
    } on LocationServiceDisabledException {
      throw const LocationServiceException(LocationFailureReason.serviceDisabled);
    } on PermissionDeniedException {
      throw const LocationServiceException(
        LocationFailureReason.permissionDenied,
      );
    } catch (_) {
      position = await _lastKnown();
      if (position == null) {
        throw const LocationServiceException(LocationFailureReason.unavailable);
      }
    }

    final timeZoneId = await resolveTimeZoneId(
      latitude: position.latitude,
      longitude: position.longitude,
    );

    return DeviceLocationFix(
      latitude: position.latitude,
      longitude: position.longitude,
      timeZoneId: timeZoneId,
      accuracyMeters: position.accuracy,
    );
  }

  Future<Position?> _lastKnown() async {
    try {
      return await Geolocator.getLastKnownPosition();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> openAppSettings() async {
    try {
      return await Geolocator.openAppSettings();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> openLocationSettings() async {
    try {
      return await Geolocator.openLocationSettings();
    } catch (_) {
      return false;
    }
  }
}

/// Resolves the IANA time zone for a coordinate entirely offline.
///
/// Uses the embedded timezone boundary polygons first, then falls back to the
/// device's own time zone, and finally UTC.
Future<String> resolveTimeZoneId({
  required double latitude,
  required double longitude,
}) async {
  try {
    final location = tzf.findLocation(longitude, latitude);
    if (location != null &&
        tz.timeZoneDatabase.locations.containsKey(location.name)) {
      return location.name;
    }
  } catch (_) {
    // Boundaries unavailable; fall through to the device time zone.
  }
  try {
    final info = await FlutterTimezone.getLocalTimezone();
    if (tz.timeZoneDatabase.locations.containsKey(info.identifier)) {
      return info.identifier;
    }
  } catch (_) {
    // Platform channel unavailable (e.g. tests); fall through.
  }
  return 'UTC';
}
