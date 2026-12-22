import 'package:flutter/foundation.dart';

import 'saved_location.dart';

/// A populated place from the bundled offline GeoNames dataset.
@immutable
class City {
  const City({
    required this.name,
    required this.asciiName,
    required this.countryCode,
    required this.countryName,
    required this.region,
    required this.latitude,
    required this.longitude,
    required this.timeZoneId,
    required this.population,
    required this.alternateNames,
  });

  final String name;
  final String asciiName;
  final String countryCode;
  final String countryName;
  final String region;
  final double latitude;
  final double longitude;
  final String timeZoneId;
  final int population;
  final List<String> alternateNames;

  String get id =>
      'city:${asciiName.toLowerCase()}|$countryCode|'
      '${latitude.toStringAsFixed(3)}|${longitude.toStringAsFixed(3)}';

  String get fullName => '$name, $countryName';

  String get subtitle {
    final parts = <String>[
      if (region.isNotEmpty && region != asciiName) region,
      countryName,
    ];
    return parts.join(', ');
  }

  SavedLocation toSavedLocation({DateTime? now}) => SavedLocation(
    id: id,
    displayName: asciiName,
    region: region.isEmpty ? null : region,
    country: countryName,
    countryCode: countryCode,
    latitude: latitude,
    longitude: longitude,
    timeZoneId: timeZoneId,
    source: LocationSource.manual,
    updatedAt: now,
  );

  @override
  String toString() => 'City($fullName, $timeZoneId, pop $population)';
}
