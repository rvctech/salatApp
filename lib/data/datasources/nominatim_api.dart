import 'package:dio/dio.dart';
import '../../core/constants/api_endpoints.dart';
import '../models/place_suggestion.dart';

class NominatimApi {
  final Dio _dio;

  NominatimApi(this._dio);

  Future<List<PlaceSuggestion>> searchPlaces(String query) async {
    final url = ApiEndpoints.search(query: query);
    final res = await _dio.get(url, options: Options(
      headers: {'Accept': 'application/json'},
    ));
    if (res.statusCode != 200) throw Exception('Search failed');
    final arr = res.data as List<dynamic>;
    return arr.map((r) {
      final addr = r['address'] as Map<String, dynamic>? ?? {};
      final label = _shortLabel(addr);
      final fallback = (r['display_name'] as String?)
              ?.split(',')
              .take(2)
              .join(',')
              .trim() ??
          (r['name'] as String? ?? '');
      return PlaceSuggestion(
        lat: (r['lat'] as num).toDouble(),
        lon: (r['lon'] as num).toDouble(),
        label: label.$1.isNotEmpty ? label.$1 : fallback,
        sublabel: label.$2,
        raw: r['display_name'] as String? ?? '',
      );
    }).toList();
  }

  Future<({String label, String? sublabel})> reverseGeocode(
    double lat,
    double lon,
  ) async {
    final url = ApiEndpoints.reverse(lat: lat, lon: lon);
    try {
      final res = await _dio.get(url);
      if (res.statusCode != 200) return (label: 'Current location', sublabel: null);
      final r = res.data as Map<String, dynamic>;
      final addr = r['address'] as Map<String, dynamic>? ?? {};
      final (label, sublabel) = _shortLabel(addr);
      final fallback = (r['display_name'] as String?)
          ?.split(',')
          .take(2)
          .join(',')
          .trim();
      return (
        label: label.isNotEmpty ? label : (fallback ?? 'Current location'),
        sublabel: sublabel,
      );
    } catch (_) {
      return (label: 'Current location', sublabel: null);
    }
  }

  (String, String?) _shortLabel(Map<String, dynamic> addr) {
    final city = addr['city'] ??
        addr['town'] ??
        addr['village'] ??
        addr['townland'] ??
        addr['hamlet'] ??
        addr['municipality'] ??
        addr['county'] ??
        addr['state_district'];
    final region = addr['state'] ?? addr['region'];
    final country = addr['country'];
    final label = [city, country].whereType<String>().join(', ');
    final sublabel = (region != null && region != city) ? region as String? : null;
    return (label, sublabel);
  }
}
