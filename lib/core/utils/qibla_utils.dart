import 'dart:math';

const kaaba = (lat: 21.4225, lon: 39.8262);

double _toRad(double d) => d * pi / 180;
double _toDeg(double r) => r * 180 / pi;

double qiblaBearing(double lat, double lon) {
  final dLon = _toRad(kaaba.lon - lon);
  final lat1 = _toRad(lat);
  final lat2 = _toRad(kaaba.lat);
  final y = sin(dLon) * cos(lat2);
  final x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon);
  return (_toDeg(atan2(y, x)) + 360) % 360;
}

int haversineKm(double lat1, double lon1, double lat2, double lon2) {
  const R = 6371;
  final dLat = _toRad(lat2 - lat1);
  final dLon = _toRad(lon2 - lon1);
  final a = pow(sin(dLat / 2), 2) +
      cos(_toRad(lat1)) * cos(_toRad(lat2)) * pow(sin(dLon / 2), 2);
  return (2 * R * asin(sqrt(a))).round();
}
