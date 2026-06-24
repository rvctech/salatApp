import '../../core/utils/storage.dart';
import '../datasources/nominatim_api.dart';
import '../models/location_info.dart';
import '../models/place_suggestion.dart';

class LocationRepository {
  final NominatimApi _api;

  LocationRepository(this._api);

  Future<List<PlaceSuggestion>> searchPlaces(String query) =>
      _api.searchPlaces(query);

  Future<({String label, String? sublabel})> reverseGeocode(
          double lat, double lon) =>
      _api.reverseGeocode(lat, lon);

  Future<LocationInfo?> loadSaved() async {
    final data = await Storage.loadLocation();
    if (data == null) return null;
    try {
      return LocationInfo.fromJson(data);
    } catch (_) {
      return null;
    }
  }

  Future<void> save(LocationInfo loc) => Storage.saveLocation(loc.toJson());

  Future<void> clear() => Storage.remove('salat.location');
}
