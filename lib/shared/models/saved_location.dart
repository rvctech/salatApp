import 'package:flutter/foundation.dart';

/// Where the active location came from.
enum LocationSource {
  /// Resolved from the device GPS.
  device,

  /// Picked manually from the bundled offline city list.
  manual,

  /// Provisional first-launch location (Nairobi, Kenya).
  defaultLocation;

  String get label => switch (this) {
    LocationSource.device => 'Device location',
    LocationSource.manual => 'Selected city',
    LocationSource.defaultLocation => 'Default location',
  };
}

/// A location the app can calculate prayer times for.
@immutable
class SavedLocation {
  const SavedLocation({
    required this.id,
    required this.displayName,
    required this.country,
    required this.latitude,
    required this.longitude,
    required this.timeZoneId,
    required this.source,
    this.region,
    this.countryCode = '',
    this.updatedAt,
  });

  /// Nairobi, Kenya — the provisional first-launch example location.
  ///
  /// It is only used until the user picks a location; it is never presented
  /// as the user's detected position.
  static const SavedLocation nairobiDefault = SavedLocation(
    id: 'default-nairobi-ke',
    displayName: 'Nairobi',
    region: 'Nairobi County',
    country: 'Kenya',
    countryCode: 'KE',
    latitude: -1.2921,
    longitude: 36.8219,
    timeZoneId: 'Africa/Nairobi',
    source: LocationSource.defaultLocation,
  );

  final String id;
  final String displayName;
  final String? region;
  final String country;

  /// ISO-3166 alpha-2 country code (may be empty, e.g. for raw GPS fixes
  /// far from any known city).
  final String countryCode;
  final double latitude;
  final double longitude;
  final String timeZoneId;
  final LocationSource source;
  final DateTime? updatedAt;

  bool get isDeviceLocation => source == LocationSource.device;

  /// "Nairobi, Kenya"
  String get fullName =>
      [displayName, country].where((part) => part.isNotEmpty).join(', ');

  /// "Nairobi, Nairobi County, Kenya" (used on detail surfaces).
  String get detailedName => [
    displayName,
    if (region != null && region!.isNotEmpty && region != displayName) region,
    country,
  ].where((part) => part != null && part.isNotEmpty).join(', ');

  String get coordinatesLabel =>
      '${latitude.toStringAsFixed(4)}°, ${longitude.toStringAsFixed(4)}°';

  SavedLocation copyWith({
    String? id,
    String? displayName,
    String? region,
    String? country,
    String? countryCode,
    double? latitude,
    double? longitude,
    String? timeZoneId,
    LocationSource? source,
    DateTime? updatedAt,
  }) {
    return SavedLocation(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      region: region ?? this.region,
      country: country ?? this.country,
      countryCode: countryCode ?? this.countryCode,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      timeZoneId: timeZoneId ?? this.timeZoneId,
      source: source ?? this.source,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'displayName': displayName,
    'region': region,
    'country': country,
    'countryCode': countryCode,
    'latitude': latitude,
    'longitude': longitude,
    'timeZoneId': timeZoneId,
    'source': source.name,
    'updatedAt': updatedAt?.toUtc().toIso8601String(),
  };

  factory SavedLocation.fromJson(Map<String, dynamic> json) {
    final sourceName = json['source'] as String?;
    final source = LocationSource.values.firstWhere(
      (value) => value.name == sourceName,
      orElse: () => LocationSource.manual,
    );
    final updated = json['updatedAt'] as String?;
    return SavedLocation(
      id: json['id'] as String,
      displayName: json['displayName'] as String,
      region: json['region'] as String?,
      country: json['country'] as String? ?? '',
      countryCode: json['countryCode'] as String? ?? '',
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      timeZoneId: json['timeZoneId'] as String? ?? 'UTC',
      source: source,
      updatedAt: updated == null ? null : DateTime.tryParse(updated),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SavedLocation &&
      other.id == id &&
      other.displayName == displayName &&
      other.region == region &&
      other.country == country &&
      other.countryCode == countryCode &&
      other.latitude == latitude &&
      other.longitude == longitude &&
      other.timeZoneId == timeZoneId &&
      other.source == source &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    displayName,
    region,
    country,
    countryCode,
    latitude,
    longitude,
    timeZoneId,
    source,
    updatedAt,
  );

  @override
  String toString() => 'SavedLocation($fullName, $timeZoneId, ${source.name})';
}
