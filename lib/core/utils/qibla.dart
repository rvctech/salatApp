import 'dart:math' as math;

import '../constants/app_constants.dart';
import 'angle_math.dart';

/// Great-circle Qibla helpers.
///
/// The Qibla is the direction of the shortest path on the Earth's surface
/// from [latitude], [longitude] to the Kaaba. The bearing is the initial
/// heading of that path, measured clockwise from **true north**.

/// Initial great-circle bearing to the Kaaba, in `[0, 360)` degrees clockwise
/// from true north.
///
/// `0°` is north, `90°` is east, `180°` is south, `270°` is west.
double qiblaBearing({required double latitude, required double longitude}) {
  final phi1 = degreesToRadians(latitude);
  final phi2 = degreesToRadians(kKaabaLatitude);
  final deltaLambda = degreesToRadians(kKaabaLongitude - longitude);

  final y = math.sin(deltaLambda) * math.cos(phi2);
  final x = math.cos(phi1) * math.sin(phi2) -
      math.sin(phi1) * math.cos(phi2) * math.cos(deltaLambda);
  final bearing = radiansToDegrees(math.atan2(y, x));
  return normalizeDegrees(bearing);
}

/// Great-circle distance to the Kaaba in kilometres (haversine formula).
double qiblaDistanceKm({
  required double latitude,
  required double longitude,
}) {
  final phi1 = degreesToRadians(latitude);
  final phi2 = degreesToRadians(kKaabaLatitude);
  final deltaPhi = degreesToRadians(kKaabaLatitude - latitude);
  final deltaLambda = degreesToRadians(kKaabaLongitude - longitude);

  final a = math.pow(math.sin(deltaPhi / 2), 2) +
      math.cos(phi1) *
          math.cos(phi2) *
          math.pow(math.sin(deltaLambda / 2), 2);
  final c = 2 * math.asin(math.sqrt(a.clamp(0.0, 1.0)));
  return (kEarthRadiusMeters * c) / 1000.0;
}

/// Short human description of where the Qibla lies, e.g. `almost due north,
/// slightly east` — used in the compass-free fallback and accessibility text.
String qiblaDirectionWords(double bearing) {
  final normalized = normalizeDegrees(bearing);
  const names = [
    'north',
    'north-east',
    'east',
    'south-east',
    'south',
    'south-west',
    'west',
    'north-west',
  ];
  final index = ((normalized + 22.5) ~/ 45) % 8;
  final label = names[index];
  if (index == 0) {
    if (normalized < 1) return 'almost due north';
    if (normalized <= 22.5) return 'north, slightly east';
    return 'north, slightly west';
  }
  if (index == 2) return normalized < 90 ? 'east, slightly north' : 'east, slightly south';
  if (index == 4) return normalized < 180 ? 'south, slightly east' : 'south, slightly west';
  if (index == 6) return normalized < 270 ? 'west, slightly south' : 'west, slightly north';
  return label;
}

/// Formats a bearing for display, e.g. `7.2°`.
String formatBearing(double bearing) =>
    '${normalizeDegrees(bearing).toStringAsFixed(1)}°';
