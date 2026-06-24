enum LocationSource { geo, search }

class LocationInfo {
  final double lat;
  final double lon;
  final String label;
  final String? sublabel;
  final LocationSource source;

  const LocationInfo({
    required this.lat,
    required this.lon,
    required this.label,
    this.sublabel,
    required this.source,
  });

  factory LocationInfo.fromJson(Map<String, dynamic> json) => LocationInfo(
        lat: (json['lat'] as num).toDouble(),
        lon: (json['lon'] as num).toDouble(),
        label: json['label'] as String,
        sublabel: json['sublabel'] as String?,
        source: json['source'] == 'geo'
            ? LocationSource.geo
            : LocationSource.search,
      );

  Map<String, dynamic> toJson() => {
        'lat': lat,
        'lon': lon,
        'label': label,
        'sublabel': sublabel,
        'source': source == LocationSource.geo ? 'geo' : 'search',
      };
}
