import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/dio_provider.dart';
import '../../../data/datasources/nominatim_api.dart';
import '../../../data/models/location_info.dart';
import '../../../data/models/place_suggestion.dart';
import '../../../data/repositories/location_repository.dart';

final searchProvider =
    StateNotifierProvider<SearchNotifier, AsyncValue<List<PlaceSuggestion>>>(
        (ref) {
  final dio = ref.read(dioProvider);
  return SearchNotifier(LocationRepository(NominatimApi(dio)));
});

class SearchNotifier extends StateNotifier<AsyncValue<List<PlaceSuggestion>>> {
  final LocationRepository _repo;
  Timer? _debounce;
  int _reqId = 0;

  SearchNotifier(this._repo) : super(const AsyncData([]));

  void search(String query) {
    _debounce?.cancel();
    if (query.trim().length < 3) {
      state = const AsyncData([]);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      state = const AsyncLoading();
      final id = ++_reqId;
      try {
        final items = await _repo.searchPlaces(query);
        if (id == _reqId) {
          state = AsyncData(items);
        }
      } catch (e, st) {
        if (id == _reqId) {
          state = AsyncError(e, st);
        }
      }
    });
  }

  LocationInfo buildLocation(PlaceSuggestion p) => LocationInfo(
        lat: p.lat,
        lon: p.lon,
        label: p.label,
        sublabel: p.sublabel,
        source: LocationSource.search,
      );

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
