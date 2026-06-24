import '../../core/utils/storage.dart';
import '../datasources/aladhan_api.dart';
import '../models/prayer_data.dart';

class PrayerRepository {
  final AladhanApi _api;

  PrayerRepository(this._api);

  Future<PrayerData> fetchTimings({
    required double lat,
    required double lon,
    required int method,
    required int school,
  }) async {
    final data = await _api.fetchTimings(
      lat: lat,
      lon: lon,
      method: method,
      school: school,
    );
    // Cache the result
    await Storage.saveCache(data.toJson());
    return data;
  }

  Future<PrayerData?> loadCached() async {
    final cached = await Storage.loadCache();
    if (cached == null) return null;
    try {
      return PrayerData.fromJson({'data': cached});
    } catch (_) {
      return null;
    }
  }
}
