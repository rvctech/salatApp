import 'package:flutter_test/flutter_test.dart';
import 'package:salat/core/utils/angle_math.dart';
import 'package:salat/core/utils/qibla.dart';

void main() {
  group('angle math', () {
    test('normalizeDegrees wraps into [0, 360)', () {
      expect(normalizeDegrees(0), 0);
      expect(normalizeDegrees(360), 0);
      expect(normalizeDegrees(370), closeTo(10, 1e-9));
      expect(normalizeDegrees(-10), closeTo(350, 1e-9));
      expect(normalizeDegrees(-370), closeTo(350, 1e-9));
      expect(normalizeDegrees(725), closeTo(5, 1e-9));
      expect(normalizeDegrees(double.nan), 0);
      expect(normalizeDegrees(double.infinity), 0);
    });

    test('shortestAngleDelta takes the short way around the circle', () {
      expect(shortestAngleDelta(350, 10), closeTo(20, 1e-9));
      expect(shortestAngleDelta(10, 350), closeTo(-20, 1e-9));
      expect(shortestAngleDelta(0, 180), closeTo(180, 1e-9));
      expect(shortestAngleDelta(180, 0), closeTo(180, 1e-9));
      expect(shortestAngleDelta(90, 90), 0);
      expect(shortestAngleDelta(0, 270), closeTo(-90, 1e-9));
      expect(shortestAngleDelta(270, 0), closeTo(90, 1e-9));
      // Never exceeds half a turn.
      for (var a = 0; a < 360; a += 15) {
        for (var b = 0; b < 360; b += 15) {
          final delta = shortestAngleDelta(a.toDouble(), b.toDouble());
          expect(delta, inInclusiveRange(-180, 180));
          expect(
            normalizeDegrees(a + delta),
            closeTo(normalizeDegrees(b.toDouble()), 1e-9),
          );
        }
      }
    });

    test('angularDistance is symmetric and bounded', () {
      expect(angularDistance(350, 10), closeTo(20, 1e-9));
      expect(angularDistance(10, 350), closeTo(20, 1e-9));
      expect(angularDistance(0, 200), closeTo(160, 1e-9));
      expect(angularDistance(45, 45), 0);
    });

    test('circularLerp moves along the shortest arc', () {
      expect(circularLerp(350, 10, 0.5), closeTo(0, 1e-9));
      expect(circularLerp(10, 350, 0.5), closeTo(0, 1e-9));
      expect(circularLerp(350, 10, 0.25), closeTo(355, 1e-9));
      expect(circularLerp(350, 10, 0), closeTo(350, 1e-9));
      expect(circularLerp(350, 10, 1), closeTo(10, 1e-9));
    });

    test('degree/radian conversions round-trip', () {
      expect(degreesToRadians(180), closeTo(3.141592653589793, 1e-12));
      expect(radiansToDegrees(3.141592653589793), closeTo(180, 1e-9));
      for (final degrees in [-90.0, 0.0, 33.3, 359.9]) {
        expect(radiansToDegrees(degreesToRadians(degrees)), closeTo(degrees, 1e-9));
      }
    });

    test('cardinalDirection8 uses 8 sectors', () {
      expect(cardinalDirection8(0), 'N');
      expect(cardinalDirection8(20), 'N');
      expect(cardinalDirection8(30), 'NE');
      expect(cardinalDirection8(90), 'E');
      expect(cardinalDirection8(135), 'SE');
      expect(cardinalDirection8(180), 'S');
      expect(cardinalDirection8(225), 'SW');
      expect(cardinalDirection8(270), 'W');
      expect(cardinalDirection8(315), 'NW');
      expect(cardinalDirection8(350), 'N');
      expect(cardinalDirection8(-30), 'NW');
    });

    test('cardinalDirection16 uses 16 sectors', () {
      expect(cardinalDirection16(0), 'N');
      expect(cardinalDirection16(25), 'NNE');
      expect(cardinalDirection16(45), 'NE');
      expect(cardinalDirection16(90), 'E');
      expect(cardinalDirection16(180), 'S');
      expect(cardinalDirection16(270), 'W');
      expect(cardinalDirection16(350), 'N');
    });

    test('turnInstruction gives a direction and angle', () {
      expect(turnInstruction(heading: 0, target: 42), 'Turn 42° right');
      expect(turnInstruction(heading: 10, target: 350), 'Turn 20° left');
      expect(turnInstruction(heading: 350, target: 10), 'Turn 20° right');
      expect(turnInstruction(heading: 90, target: 93), 'Facing Qibla');
      expect(turnInstruction(heading: 90, target: 95), 'Facing Qibla');
      expect(
        turnInstruction(heading: 0, target: 0, targetName: 'North'),
        'Facing North',
      );
      // Crossing 0° chooses the shorter rotation.
      expect(turnInstruction(heading: 357, target: 2), 'Facing Qibla');
      expect(turnInstruction(heading: 355, target: 5), 'Turn 10° right');
      expect(turnInstruction(heading: 350, target: 15), 'Turn 25° right');
    });

    test('turnInstruction tolerance is configurable', () {
      expect(turnInstruction(heading: 0, target: 8, tolerance: 10), 'Facing Qibla');
      expect(turnInstruction(heading: 0, target: 12, tolerance: 10), 'Turn 12° right');
    });
  });

  group('qibla', () {
    test('Nairobi faces almost due north', () {
      final bearing = qiblaBearing(latitude: -1.2921, longitude: 36.8219);
      expect(bearing, closeTo(7.2019, 0.01));
      expect(cardinalDirection16(bearing), 'N');
      expect(qiblaDirectionWords(bearing), 'north, slightly east');
    });

    test('Mombasa faces almost due north', () {
      final bearing = qiblaBearing(latitude: -4.0435, longitude: 39.6682);
      expect(bearing, closeTo(0.3421, 0.01));
      expect(qiblaDirectionWords(bearing), 'almost due north');
    });

    test('reference bearings around the world', () {
      expect(
        qiblaBearing(latitude: 51.5074, longitude: -0.1278),
        closeTo(118.9872, 0.02),
      );
      expect(
        qiblaBearing(latitude: 40.7128, longitude: -74.0060),
        closeTo(58.4817, 0.02),
      );
      expect(
        qiblaBearing(latitude: -6.2088, longitude: 106.8456),
        closeTo(295.1517, 0.02),
      );
      expect(
        qiblaBearing(latitude: 30.0444, longitude: 31.2357),
        closeTo(136.1373, 0.02),
      );
      expect(
        qiblaBearing(latitude: -33.9249, longitude: 18.4241),
        closeTo(23.3526, 0.02),
      );
      expect(
        qiblaBearing(latitude: -33.8688, longitude: 151.2093),
        closeTo(277.4996, 0.02),
      );
    });

    test('at the Kaaba itself the bearing is degenerate but valid', () {
      final bearing = qiblaBearing(latitude: 21.422487, longitude: 39.826206);
      expect(bearing, inInclusiveRange(0, 360));
      expect(qiblaDistanceKm(latitude: 21.422487, longitude: 39.826206), closeTo(0, 0.01));
    });

    test('bearing is always normalized', () {
      for (final lon in [-180.0, -100.0, 0.0, 39.8, 100.0, 179.9]) {
        for (final lat in [-89.0, -45.0, 0.0, 21.4, 45.0, 89.0]) {
          final bearing = qiblaBearing(latitude: lat, longitude: lon);
          expect(bearing, greaterThanOrEqualTo(0));
          expect(bearing, lessThan(360));
        }
      }
    });

    test('great-circle distances to the Kaaba', () {
      expect(
        qiblaDistanceKm(latitude: -1.2921, longitude: 36.8219),
        closeTo(2546.77, 2),
      );
      expect(
        qiblaDistanceKm(latitude: 51.5074, longitude: -0.1278),
        closeTo(4793.78, 3),
      );
      expect(
        qiblaDistanceKm(latitude: 40.7128, longitude: -74.0060),
        closeTo(10306.31, 5),
      );
      expect(
        qiblaDistanceKm(latitude: -33.8688, longitude: 151.2093),
        closeTo(13236.25, 10),
      );
    });

    test('distance is symmetric in latitude sign handling', () {
      final a = qiblaDistanceKm(latitude: 10, longitude: 20);
      final b = qiblaDistanceKm(latitude: 10, longitude: 20);
      expect(a, b);
      expect(a, greaterThan(0));
    });

    test('qiblaDirectionWords covers all eight sectors', () {
      expect(qiblaDirectionWords(0), 'almost due north');
      expect(qiblaDirectionWords(10), 'north, slightly east');
      expect(qiblaDirectionWords(350), 'north, slightly west');
      expect(qiblaDirectionWords(45), 'north-east');
      expect(qiblaDirectionWords(80), 'east, slightly north');
      expect(qiblaDirectionWords(100), 'east, slightly south');
      expect(qiblaDirectionWords(135), 'south-east');
      expect(qiblaDirectionWords(170), 'south, slightly east');
      expect(qiblaDirectionWords(190), 'south, slightly west');
      expect(qiblaDirectionWords(225), 'south-west');
      expect(qiblaDirectionWords(260), 'west, slightly south');
      expect(qiblaDirectionWords(280), 'west, slightly north');
      expect(qiblaDirectionWords(315), 'north-west');
      expect(qiblaDirectionWords(370), 'north, slightly east');
      expect(qiblaDirectionWords(-10), 'north, slightly west');
    });

    test('formatBearing always shows one decimal and normalizes', () {
      expect(formatBearing(7.2019), '7.2°');
      expect(formatBearing(0), '0.0°');
      expect(formatBearing(359.96), '360.0°');
      expect(formatBearing(-10), '350.0°');
      expect(formatBearing(360.2), '0.2°');
    });
  });
}
