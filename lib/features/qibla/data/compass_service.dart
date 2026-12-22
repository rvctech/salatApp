import 'package:flutter/foundation.dart';
import 'package:true_compass/true_compass.dart' as tc;

/// Normalised compass availability across platforms.
enum CompassAvailabilityStatus {
  available,
  noSensor,
  permissionRequired,
  permissionDenied,
  unsupported,
  unknown,
}

/// Normalised sensor accuracy.
enum CompassAccuracyLevel {
  unknown,
  unreliable,
  low,
  medium,
  high;

  bool get needsCalibration =>
      this == CompassAccuracyLevel.unreliable || this == CompassAccuracyLevel.low;

  String get label => switch (this) {
    CompassAccuracyLevel.unknown => 'Unknown accuracy',
    CompassAccuracyLevel.unreliable => 'Unreliable',
    CompassAccuracyLevel.low => 'Low accuracy',
    CompassAccuracyLevel.medium => 'Moderate accuracy',
    CompassAccuracyLevel.high => 'High accuracy',
  };
}

/// One compass sample.
@immutable
class CompassReading {
  const CompassReading({
    required this.magneticHeading,
    this.trueHeading,
    this.declination,
    this.accuracy = CompassAccuracyLevel.unknown,
  });

  final double magneticHeading;
  final double? trueHeading;
  final double? declination;
  final CompassAccuracyLevel accuracy;

  /// True heading when known, otherwise magnetic heading.
  double get bestHeading => trueHeading ?? magneticHeading;

  bool get needsCalibration => accuracy.needsCalibration;

  bool get hasTrueNorth => trueHeading != null;
}

/// Compass sensor boundary; faked in tests and on unsupported devices.
abstract interface class CompassService {
  Future<CompassAvailabilityStatus> checkAvailability();
  Future<CompassAvailabilityStatus> requestPermission();

  /// Heading samples. Sensors only run while this stream has a listener.
  Stream<CompassReading> headings();

  /// Supplies the user's position so headings can be corrected to true north.
  void setLocation({required double latitude, required double longitude});

  Future<void> dispose();
}

/// [CompassService] backed by `true_compass` (offline WMM magnetic
/// declination, platform rotation-vector / Core Location sensors).
class TrueCompassService implements CompassService {
  TrueCompassService();

  tc.TrueCompass? _compass;
  double? _latitude;
  double? _longitude;

  tc.TrueCompass _ensureCompass() {
    final existing = _compass;
    if (existing != null) return existing;
    final lat = _latitude;
    final lon = _longitude;
    return _compass = tc.TrueCompass(
      options: tc.CompassOptions(
        location: lat != null && lon != null
            ? tc.CompassLocation(latitude: lat, longitude: lon)
            : null,
        smoothing: const tc.CompassSmoothing.lowPass(alpha: 0.25),
      ),
    );
  }

  static CompassAvailabilityStatus _mapAvailability(
    tc.CompassAvailability availability,
  ) {
    return switch (availability) {
      tc.CompassAvailability.available => CompassAvailabilityStatus.available,
      tc.CompassAvailability.noSensor => CompassAvailabilityStatus.noSensor,
      tc.CompassAvailability.permissionRequired =>
        CompassAvailabilityStatus.permissionRequired,
      tc.CompassAvailability.permissionDenied =>
        CompassAvailabilityStatus.permissionDenied,
      tc.CompassAvailability.unsupported => CompassAvailabilityStatus.unsupported,
      tc.CompassAvailability.insecureContext =>
        CompassAvailabilityStatus.unsupported,
    };
  }

  static CompassAccuracyLevel _mapAccuracy(tc.CompassAccuracy accuracy) {
    return switch (accuracy) {
      tc.CompassAccuracy.unknown => CompassAccuracyLevel.unknown,
      tc.CompassAccuracy.unreliable => CompassAccuracyLevel.unreliable,
      tc.CompassAccuracy.low => CompassAccuracyLevel.low,
      tc.CompassAccuracy.medium => CompassAccuracyLevel.medium,
      tc.CompassAccuracy.high => CompassAccuracyLevel.high,
    };
  }

  @override
  Future<CompassAvailabilityStatus> checkAvailability() async {
    try {
      return _mapAvailability(await _ensureCompass().checkAvailability());
    } catch (_) {
      return CompassAvailabilityStatus.unknown;
    }
  }

  @override
  Future<CompassAvailabilityStatus> requestPermission() async {
    try {
      return _mapAvailability(await _ensureCompass().requestPermission());
    } catch (_) {
      return CompassAvailabilityStatus.unknown;
    }
  }

  @override
  Stream<CompassReading> headings() {
    return _ensureCompass().headings.map(
      (heading) => CompassReading(
        magneticHeading: heading.magneticHeading,
        trueHeading: heading.trueHeading,
        declination: heading.declination,
        accuracy: _mapAccuracy(heading.accuracy),
      ),
    );
  }

  @override
  void setLocation({required double latitude, required double longitude}) {
    _latitude = latitude;
    _longitude = longitude;
    _compass?.setLocation(
      tc.CompassLocation(latitude: latitude, longitude: longitude),
    );
  }

  @override
  Future<void> dispose() async {
    await _compass?.dispose();
    _compass = null;
  }
}
