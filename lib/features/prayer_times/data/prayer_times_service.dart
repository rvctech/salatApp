// ignore_for_file: prefer_initializing_formals
import '../../../core/utils/calendar_date.dart';
import '../../../shared/models/saved_location.dart';
import '../domain/prayer_cache_key.dart';
import '../domain/prayer_calculator.dart';
import '../domain/prayer_calculation.dart';
import '../domain/prayer_day.dart';
import 'prayer_cache_store.dart';

/// Resolves prayer times for a location/date/config, using a small in-memory
/// LRU plus the persistent [PrayerCacheStore] before invoking the calculator.
///
/// Cache failures are swallowed: the calculator is deterministic and local,
/// so a broken cache only costs a few milliseconds, never a wrong time.
class PrayerTimesService {
  PrayerTimesService({
    required PrayerCacheStore cache,
    required PrayerCalculator calculator,
    this.maxMemoryEntries = 400,
  }) : _cache = cache,
       _calculator = calculator;

  final PrayerCacheStore _cache;
  final PrayerCalculator _calculator;
  final int maxMemoryEntries;

  final Map<String, PrayerDay> _memory = <String, PrayerDay>{};
  int _cacheWrites = 0;

  PrayerCalculator get calculator => _calculator;

  String cacheKeyFor({
    required SavedLocation location,
    required CalendarDate date,
    required PrayerCalculationConfig config,
  }) {
    return PrayerCacheKey.build(
      date: date,
      latitude: location.latitude,
      longitude: location.longitude,
      timeZoneId: location.timeZoneId,
      config: config,
      engineVersion: _calculator.engineVersion,
      countryCode: location.countryCode,
    );
  }

  Future<PrayerDay> getDay({
    required SavedLocation location,
    required CalendarDate date,
    required PrayerCalculationConfig config,
    DateTime? now,
  }) async {
    final key = cacheKeyFor(location: location, date: date, config: config);

    final remembered = _memory.remove(key);
    if (remembered != null) {
      _memory[key] = remembered; // Refresh LRU position.
      return remembered;
    }

    try {
      final stored = await _cache.get(key);
      if (stored != null) {
        _remember(key, stored);
        return stored;
      }
    } catch (_) {
      // Ignore cache read failures.
    }

    final day = _calculator.calculate(
      CalculationRequest(
        latitude: location.latitude,
        longitude: location.longitude,
        date: date,
        timeZoneId: location.timeZoneId,
        config: config,
        countryCode: location.countryCode.isEmpty ? null : location.countryCode,
      ),
    );
    _remember(key, day);

    try {
      await _cache.put(key, day, now: now);
      _cacheWrites++;
    } catch (_) {
      // Ignore cache write failures.
    }
    return day;
  }

  /// Returns prayer days for consecutive dates starting at [start], inclusive.
  Future<List<PrayerDay>> getRange({
    required SavedLocation location,
    required CalendarDate start,
    required int dayCount,
    required PrayerCalculationConfig config,
    DateTime? now,
  }) async {
    final result = <PrayerDay>[];
    for (var i = 0; i < dayCount; i++) {
      result.add(
        await getDay(
          location: location,
          date: start.addDays(i),
          config: config,
          now: now,
        ),
      );
    }
    return result;
  }

  void _remember(String key, PrayerDay day) {
    _memory[key] = day;
    while (_memory.length > maxMemoryEntries) {
      _memory.remove(_memory.keys.first);
    }
  }

  /// Number of days written to the persistent cache since the service started
  /// (used by tests to verify caching).
  int get cacheWrites => _cacheWrites;
}
