import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:salat/core/utils/calendar_date.dart';
import 'package:salat/features/prayer_times/data/prayer_cache_store.dart';
import 'package:salat/features/prayer_times/domain/prayer.dart';
import 'package:salat/features/prayer_times/domain/prayer_calculator.dart';
import 'package:salat/features/prayer_times/domain/prayer_calculation.dart';
import 'package:salat/features/prayer_times/domain/prayer_day.dart';
import 'package:salat/shared/models/saved_location.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    tzdata.initializeTimeZones();
  });

  final location = SavedLocation.nairobiDefault;
  const calculator = PrayerTimePlusCalculator();

  PrayerDay dayFor(CalendarDate date) => calculator.calculate(
    CalculationRequest(
      latitude: location.latitude,
      longitude: location.longitude,
      date: date,
      timeZoneId: location.timeZoneId,
      config: const PrayerCalculationConfig(),
      countryCode: location.countryCode,
    ),
  );

  late Directory tempDir;
  late String dbPath;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('salat_cache_test_');
    dbPath = '${tempDir.path}${Platform.pathSeparator}salat_cache_test.db';
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  SqlitePrayerCacheStore openStore() =>
      SqlitePrayerCacheStore(databasePath: dbPath, databaseFactory: databaseFactoryFfi);

  test('opens lazily and returns null for missing keys', () async {
    final store = openStore();
    // No database file exists until the first operation.
    expect(File(dbPath).existsSync(), isFalse);
    expect(await store.get('missing'), isNull);
    expect(File(dbPath).existsSync(), isTrue);
    await store.close();
  });

  test('stores and retrieves prayer days with all fields intact', () async {
    final store = openStore();
    final date = const CalendarDate(2026, 12, 22);
    final day = dayFor(date);
    await store.put('key-a', day, now: DateTime.utc(2026, 12, 22, 10));
    final restored = await store.get('key-a');
    expect(restored, isNotNull);
    expect(restored!.date, day.date);
    expect(restored.timeZoneId, 'Africa/Nairobi');
    expect(restored.fajr, day.fajr);
    expect(restored.sunrise, day.sunrise);
    expect(restored.dhuhr, day.dhuhr);
    expect(restored.asr, day.asr);
    expect(restored.maghrib, day.maghrib);
    expect(restored.isha, day.isha);
    expect(restored.sunset, day.sunset);
    for (final prayer in Prayer.values) {
      expect(restored.timeFor(prayer), day.timeFor(prayer), reason: prayer.key);
      expect(restored.timeFor(prayer)!.location.name, 'Africa/Nairobi');
    }
    await store.close();
  });

  test('putting the same key overwrites the previous payload', () async {
    final store = openStore();
    final first = dayFor(const CalendarDate(2026, 12, 22));
    final second = dayFor(const CalendarDate(2026, 12, 23));
    await store.put('same-key', first, now: DateTime.utc(2026, 12, 1));
    await store.put('same-key', second, now: DateTime.utc(2026, 12, 2));
    final restored = await store.get('same-key');
    expect(restored!.date, const CalendarDate(2026, 12, 23));
    expect(restored.fajr, second.fajr);
    await store.close();
  });

  test('data persists across store instances', () async {
    final first = openStore();
    final day = dayFor(const CalendarDate(2026, 12, 22));
    await first.put('persisted', day);
    await first.close();

    final second = openStore();
    final restored = await second.get('persisted');
    expect(restored!.fajr, day.fajr);
    expect(restored.isha, day.isha);
    await second.close();
  });

  test('deleteOlderThan prunes only rows older than the cutoff', () async {
    final store = openStore();
    final day = dayFor(const CalendarDate(2026, 12, 22));
    await store.put('old', day, now: DateTime.utc(2025, 1, 1));
    await store.put('new', day, now: DateTime.utc(2026, 12, 1));
    await store.deleteOlderThan(DateTime.utc(2026, 1, 1));
    expect(await store.get('old'), isNull);
    expect(await store.get('new'), isNotNull);
    await store.close();
  });

  test('clear removes every row', () async {
    final store = openStore();
    final day = dayFor(const CalendarDate(2026, 12, 22));
    await store.put('a', day);
    await store.put('b', day);
    await store.clear();
    expect(await store.get('a'), isNull);
    expect(await store.get('b'), isNull);
    await store.close();
  });

  test('corrupt payloads are ignored instead of throwing', () async {
    final setup = openStore();
    await setup.put('seed', dayFor(const CalendarDate(2026, 12, 22)));
    await setup.close();

    // Insert a malformed payload directly.
    final db = await databaseFactoryFfi.openDatabase(dbPath);
    await db.insert('prayer_cache', {
      'cache_key': 'corrupt-json',
      'payload': '{not valid json',
      'created_at': 1,
    });
    await db.insert('prayer_cache', {
      'cache_key': 'corrupt-shape',
      'payload': '[1,2,3]',
      'created_at': 1,
    });
    await db.insert('prayer_cache', {
      'cache_key': 'unknown-zone',
      'payload': '{"date":"2026-12-22","timeZoneId":"Mars/Olympus","times":{}}',
      'created_at': 1,
    });
    await db.close();

    final store = openStore();
    expect(await store.get('corrupt-json'), isNull);
    expect(await store.get('corrupt-shape'), isNull);
    expect(await store.get('unknown-zone'), isNull);
    // Healthy rows remain readable.
    expect(await store.get('seed'), isNotNull);
    await store.close();
  });

  test('a database that cannot be opened throws to the caller', () async {
    // An invalid path (a directory) makes opening fail; the service layer
    // swallows such errors and falls back to local calculation.
    final store = SqlitePrayerCacheStore(
      databasePath: tempDir.path,
      databaseFactory: databaseFactoryFfi,
    );
    await expectLater(store.get('anything'), throwsA(isA<Object>()));
  });
}
