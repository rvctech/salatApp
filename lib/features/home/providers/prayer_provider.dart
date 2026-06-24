import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/dio_provider.dart';
import '../../../data/datasources/aladhan_api.dart';
import '../../../data/models/app_settings.dart';
import '../../../data/models/location_info.dart';
import '../../../data/models/prayer_data.dart';
import '../../../data/repositories/prayer_repository.dart';

final _prayerRepoProvider = Provider<PrayerRepository>((ref) {
  return PrayerRepository(AladhanApi(ref.read(dioProvider)));
});

final prayerProvider =
    StateNotifierProvider<PrayerNotifier, AsyncValue<PrayerData?>>((ref) {
  return PrayerNotifier(ref.read(_prayerRepoProvider));
});

class PrayerNotifier extends StateNotifier<AsyncValue<PrayerData?>> {
  final PrayerRepository _repo;

  PrayerNotifier(this._repo) : super(const AsyncData(null)) {
    _init();
  }

  Future<void> _init() async {
    final cached = await _repo.loadCached();
    if (cached != null) {
      state = AsyncData(cached);
    }
  }

  Future<void> fetch({
    required LocationInfo location,
    required AppSettings settings,
  }) async {
    state = const AsyncLoading();
    try {
      final data = await _repo.fetchTimings(
        lat: location.lat,
        lon: location.lon,
        method: settings.method,
        school: settings.school,
      );
      state = AsyncData(data);
    } catch (e, st) {
      // If we have cached data, keep showing it instead of error
      final current = state.valueOrNull;
      if (current == null) {
        state = AsyncError(e, st);
      } else {
        state = AsyncData(current);
      }
    }
  }
}
