import 'package:flutter_test/flutter_test.dart';
import 'package:salat/core/utils/calendar_date.dart';
import 'package:salat/features/prayer_times/data/prayer_cache_store.dart';
import 'package:salat/features/prayer_times/data/prayer_times_service.dart';
import 'package:salat/features/prayer_times/domain/prayer_calculator.dart';
import 'package:salat/features/prayer_times/domain/prayer_cache_key.dart';
import 'package:salat/features/prayer_times/domain/prayer_calculation.dart';
import 'package:salat/features/prayer_times/domain/prayer_day.dart';
import 'package:salat/shared/models/saved_location.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class _CountingCalculator implements PrayerCalculator {
  int calls = 0;

  @override
  String get engineVersion => 'fake-engine-1';

  @override
  PrayerDay calculate(CalculationRequest request) {
    calls++;
    final zone = tz.getLocation(request.timeZoneId);
    tz.TZDateTime t(int hour, int minute) => tz.TZDateTime(
      zone,
      request.date.year,
      request.date.month,
      request.date.day,
      hour,
      minute,
    );
    return PrayerDay(
      date: request.date,
      timeZoneId: request.timeZoneId,
      fajr: t(5, 0),
      sunrise: t(6, 10),
      dhuhr: t(12, 20),
      asr: t(15, 30),
      sunset: t(18, 30),
      maghrib: t(18, 30),
      isha: t(19, 40),
    );
  }
}

class _ThrowingStore implements PrayerCacheStore {
  int gets = 0;
  int puts = 0;

  @override
  Future<PrayerDay?> get(String cacheKey) async {
    gets++;
    throw StateError('cache unavailable');
  }

  @override
  Future<void> put(String cacheKey, PrayerDay day, {DateTime? now}) async {
    puts++;
    throw StateError('disk full');
  }

  @override
  Future<void> deleteOlderThan(DateTime cutoff) async => throw StateError('nope');

  @override
  Future<void> clear() async => throw StateError('nope');
}

class _NullStore implements PrayerCacheStore {
  @override
  Future<PrayerDay?> get(String cacheKey) async => null;

  @override
  Future<void> put(String cacheKey, PrayerDay day, {DateTime? now}) async {}

  @override
  Future<void> deleteOlderThan(DateTime cutoff) async {}

  @override
  Future<void> clear() async {}
}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  final nairobi = SavedLocation.nairobiDefault;
  const london = SavedLocation(
    id: 'city:london|GB',
    displayName: 'London',
    country: 'United Kingdom',
    countryCode: 'GB',
    latitude: 51.5074,
    longitude: -0.1278,
    timeZoneId: 'Europe/London',
    source: LocationSource.manual,
  );
  final date = CalendarDate(2026, 12, 22);
  const baseConfig = PrayerCalculationConfig();

  group('PrayerCacheKey', () {
    String build({
      CalendarDate? on,
      double latitude = -1.2921,
      double longitude = 36.8219,
      String timeZoneId = 'Africa/Nairobi',
      PrayerCalculationConfig config = baseConfig,
      String engineVersion = 'engine-1',
      String? countryCode = 'KE',
    }) {
      return PrayerCacheKey.build(
        date: on ?? date,
        latitude: latitude,
        longitude: longitude,
        timeZoneId: timeZoneId,
        config: config,
        engineVersion: engineVersion,
        countryCode: countryCode,
      );
    }

    test('is deterministic and contains every input', () {
      final key = build();
      expect(build(), key);
      expect(
        key,
        'v1|engine-1|2026-12-22|-1.29210|36.82190|Africa/Nairobi|mwl|'
        'standard|automatic|0,0,0,0,0,0|KE',
      );
    });

    test('changes with date, coordinates and time zone', () {
      final base = build();
      expect(build(on: date.addDays(1)), isNot(base));
      expect(build(latitude: -1.2922), isNot(base));
      expect(build(longitude: 36.8220), isNot(base));
      expect(build(timeZoneId: 'Africa/Kampala'), isNot(base));
    });

    test('rounds coordinates to five decimal places', () {
      expect(build(latitude: -1.29210, longitude: 36.82190), build(latitude: -1.292104, longitude: 36.821899));
      expect(build(latitude: -1.29210), isNot(build(latitude: -1.29220)));
    });

    test('changes with every calculation setting', () {
      final base = build();
      expect(build(config: baseConfig.copyWith(methodId: 'isna')), isNot(base));
      expect(build(config: baseConfig.copyWith(asrMethod: AsrMethod.hanafi)), isNot(base));
      expect(
        build(
          config: baseConfig.copyWith(
            highLatitudeRule: HighLatitudeRuleOption.middleOfTheNight,
          ),
        ),
        isNot(base),
      );
      expect(
        build(
          config: baseConfig.copyWith(
            adjustments: const PrayerAdjustments(fajr: 1),
          ),
        ),
        isNot(base),
      );
      expect(
        build(
          config: baseConfig.copyWith(
            adjustments: const PrayerAdjustments(isha: -2),
          ),
        ),
        isNot(base),
      );
    });

    test('changes with engine version and country code', () {
      final base = build();
      expect(build(engineVersion: 'engine-2'), isNot(base));
      expect(build(countryCode: 'SA'), isNot(base));
      expect(build(countryCode: null), build(countryCode: ''));
      expect(build(countryCode: 'ke'), build(countryCode: 'KE'));
    });
  });

  group('PrayerDay JSON', () {
    test('round-trips through JSON with time zone awareness', () {
      const calculator = PrayerTimePlusCalculator();
      final day = calculator.calculate(
        CalculationRequest(
          latitude: nairobi.latitude,
          longitude: nairobi.longitude,
          date: date,
          timeZoneId: nairobi.timeZoneId,
          config: baseConfig,
        ),
      );
      final restored = PrayerDay.fromJson(day.toJson());
      expect(restored, isNotNull);
      expect(restored!.date, day.date);
      expect(restored.timeZoneId, day.timeZoneId);
      expect(restored.fajr, day.fajr);
      expect(restored.sunrise, day.sunrise);
      expect(restored.dhuhr, day.dhuhr);
      expect(restored.asr, day.asr);
      expect(restored.maghrib, day.maghrib);
      expect(restored.isha, day.isha);
      expect(restored.sunset, day.sunset);
      expect(restored.fajr!.timeZoneName, 'EAT');
      // Same instant, same local wall clock.
      expect(restored.fajr!.hour, day.fajr!.hour);
      expect(restored.fajr!.millisecondsSinceEpoch, day.fajr!.millisecondsSinceEpoch);
    });

    test('malformed JSON returns null', () {
      expect(PrayerDay.fromJson({}), isNull);
      expect(PrayerDay.fromJson({'date': 'bad', 'timeZoneId': 'UTC'}), isNull);
      expect(
        PrayerDay.fromJson({'date': '2026-12-22', 'timeZoneId': 'No/Such_Zone', 'times': {}}),
        isNull,
      );
    });
  });

  group('InMemoryPrayerCacheStore', () {
    test('stores, retrieves, prunes and clears', () async {
      final store = InMemoryPrayerCacheStore();
      final day = const PrayerTimePlusCalculator().calculate(
        CalculationRequest(
          latitude: nairobi.latitude,
          longitude: nairobi.longitude,
          date: date,
          timeZoneId: nairobi.timeZoneId,
          config: baseConfig,
        ),
      );
      expect(await store.get('missing'), isNull);
      await store.put('a', day, now: DateTime.utc(2026, 1, 1));
      await store.put('b', day, now: DateTime.utc(2026, 12, 1));
      expect(store.length, 2);
      final restored = await store.get('a');
      expect(restored!.fajr, day.fajr);
      expect(restored.isha, day.isha);

      await store.deleteOlderThan(DateTime.utc(2026, 6, 1));
      expect(await store.get('a'), isNull);
      expect(await store.get('b'), isNotNull);

      await store.clear();
      expect(store.length, 0);
    });
  });

  group('PrayerTimesService', () {
    test('calculates once then serves from memory', () async {
      final calculator = _CountingCalculator();
      final store = InMemoryPrayerCacheStore();
      final service = PrayerTimesService(cache: store, calculator: calculator);

      final first = await service.getDay(location: nairobi, date: date, config: baseConfig);
      expect(calculator.calls, 1);
      expect(service.cacheWrites, 1);
      expect(store.length, 1);
      expect(first.fajr!.hour, 5);

      final second = await service.getDay(location: nairobi, date: date, config: baseConfig);
      expect(calculator.calls, 1);
      expect(identical(first, second), isTrue);
    });

    test('serves from persistent cache after the in-memory cache is gone', () async {
      final calculator = _CountingCalculator();
      final store = InMemoryPrayerCacheStore();
      final serviceA = PrayerTimesService(cache: store, calculator: calculator);
      await serviceA.getDay(location: nairobi, date: date, config: baseConfig);
      expect(calculator.calls, 1);

      final calculatorB = _CountingCalculator();
      final serviceB = PrayerTimesService(cache: store, calculator: calculatorB);
      final day = await serviceB.getDay(location: nairobi, date: date, config: baseConfig);
      expect(calculatorB.calls, 0);
      expect(day.fajr, isNotNull);
    });

    test('different settings or locations are cached separately', () async {
      final calculator = _CountingCalculator();
      final service = PrayerTimesService(
        cache: InMemoryPrayerCacheStore(),
        calculator: calculator,
      );
      await service.getDay(location: nairobi, date: date, config: baseConfig);
      await service.getDay(
        location: nairobi,
        date: date,
        config: baseConfig.copyWith(methodId: 'isna'),
      );
      await service.getDay(location: london, date: date, config: baseConfig);
      await service.getDay(location: nairobi, date: date.addDays(1), config: baseConfig);
      expect(calculator.calls, 4);
    });

    test('LRU keeps recently used entries and evicts the oldest', () async {
      final calculator = _CountingCalculator();
      final service = PrayerTimesService(
        cache: _NullStore(),
        calculator: calculator,
        maxMemoryEntries: 2,
      );
      Future<PrayerDay> get(int offset) => service.getDay(
        location: nairobi,
        date: date.addDays(offset),
        config: baseConfig,
      );

      await get(0); // A
      await get(1); // B
      await get(0); // A (refresh)
      await get(2); // C → evicts B
      await get(0); // still cached
      expect(calculator.calls, 3);
      await get(1); // B was evicted → recalculated
      expect(calculator.calls, 4);
    });

    test('getRange returns consecutive days', () async {
      final calculator = _CountingCalculator();
      final service = PrayerTimesService(
        cache: InMemoryPrayerCacheStore(),
        calculator: calculator,
      );
      final days = await service.getRange(
        location: nairobi,
        start: date,
        dayCount: 5,
        config: baseConfig,
      );
      expect(days, hasLength(5));
      expect(days.map((d) => d.date), [
        for (var i = 0; i < 5; i++) date.addDays(i),
      ]);
      expect(calculator.calls, 5);

      // Requesting an overlapping range reuses the cached days.
      final more = await service.getRange(
        location: nairobi,
        start: date.addDays(3),
        dayCount: 4,
        config: baseConfig,
      );
      expect(more, hasLength(4));
      expect(calculator.calls, 7);
    });

    test('cache read and write failures are swallowed', () async {
      final calculator = _CountingCalculator();
      final store = _ThrowingStore();
      final service = PrayerTimesService(cache: store, calculator: calculator);

      final day = await service.getDay(
        location: nairobi,
        date: date,
        config: baseConfig,
        now: DateTime.utc(2026, 12, 22),
      );
      expect(day.fajr!.hour, 5);
      expect(store.gets, 1);
      expect(store.puts, 1);
      expect(service.cacheWrites, 0);

      // Still usable on subsequent requests.
      await service.getDay(location: nairobi, date: date, config: baseConfig);
      expect(calculator.calls, 1);
    });
  });
}
