class PlaceSuggestion {
  final double lat;
  final double lon;
  final String label;
  final String? sublabel;
  final String raw;

  const PlaceSuggestion({
    required this.lat,
    required this.lon,
    required this.label,
    this.sublabel,
    required this.raw,
  });
}
