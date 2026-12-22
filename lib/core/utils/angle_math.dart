import 'dart:math' as math;

/// Circular angle helpers. All angles are in degrees unless noted otherwise.
///
/// Compass headings and Qibla bearings wrap around at 360°, so every operation
/// here is careful to work on the circle instead of on the number line.

/// Normalizes any angle to `[0, 360)`.
double normalizeDegrees(double degrees) {
  if (!degrees.isFinite) return 0;
  final result = degrees % 360;
  if (result == 0) return 0; // Avoid returning -0.0.
  return result < 0 ? result + 360 : result;
}

/// Shortest signed rotation from [from] to [to], in `(-180, 180]`.
///
/// Positive values mean clockwise (turning right), negative values mean
/// counter-clockwise (turning left).
double shortestAngleDelta(double from, double to) {
  var delta = normalizeDegrees(to) - normalizeDegrees(from);
  if (delta > 180) delta -= 360;
  if (delta <= -180) delta += 360;
  return delta == 0 ? 0 : delta;
}

/// Absolute angular distance between two headings, in `[0, 180]`.
double angularDistance(double a, double b) => shortestAngleDelta(a, b).abs();

/// Converts a degree value to radians.
double degreesToRadians(double degrees) => degrees * math.pi / 180.0;

/// Converts a radian value to degrees.
double radiansToDegrees(double radians) => radians * 180.0 / math.pi;

/// Interpolates along the shortest arc between [a] and [b].
double circularLerp(double a, double b, double t) =>
  normalizeDegrees(a + shortestAngleDelta(a, b) * t);

/// 8-point compass label (N, NE, E, ...).
String cardinalDirection8(double bearing) {
  const labels = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
  final index = ((normalizeDegrees(bearing) + 22.5) ~/ 45) % 8;
  return labels[index];
}

/// 16-point compass label (N, NNE, NE, ...).
String cardinalDirection16(double bearing) {
  const labels = [
    'N',
    'NNE',
    'NE',
    'ENE',
    'E',
    'ESE',
    'SE',
    'SSE',
    'S',
    'SSW',
    'SW',
    'WSW',
    'W',
    'WNW',
    'NW',
    'NNW',
  ];
  final index = ((normalizeDegrees(bearing) + 11.25) ~/ 22.5) % 16;
  return labels[index];
}

/// Human readable turn instruction to face [target] when currently facing
/// [heading]. Returns a phrase such as "Turn 42° right" or "Facing Qibla".
String turnInstruction({
  required double heading,
  required double target,
  double tolerance = 5,
  String targetName = 'Qibla',
}) {
  final delta = shortestAngleDelta(heading, target);
  final distance = delta.abs();
  if (distance <= tolerance) return 'Facing $targetName';
  final direction = delta > 0 ? 'right' : 'left';
  return 'Turn ${distance.round()}° $direction';
}
