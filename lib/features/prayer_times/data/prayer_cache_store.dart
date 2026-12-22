// ignore_for_file: prefer_initializing_formals
import 'dart:convert';

import 'package:sqflite/sqflite.dart' as sqflite;

import '../domain/prayer_day.dart';

/// Storage for calculated prayer days keyed by [PrayerCacheKey].
abstract interface class PrayerCacheStore {
  Future<PrayerDay?> get(String cacheKey);

  Future<void> put(String cacheKey, PrayerDay day, {DateTime? now});

  Future<void> deleteOlderThan(DateTime cutoff);

  Future<void> clear();
}

/// SQLite-backed cache used on device.
///
/// The database opens lazily on first use. Any failure here is non-fatal:
/// [PrayerTimesService] always falls back to local calculation, so the app
/// never depends on the cache being available.
class SqlitePrayerCacheStore implements PrayerCacheStore {
  SqlitePrayerCacheStore({
    String? databasePath,
    sqflite.DatabaseFactory? databaseFactory,
  }) : _databasePath = databasePath,
       _databaseFactory = databaseFactory;

  static const String _table = 'prayer_cache';
  static const int _schemaVersion = 1;

  final String? _databasePath;
  final sqflite.DatabaseFactory? _databaseFactory;

  sqflite.Database? _database;
  Future<sqflite.Database>? _opening;
  int _putsSincePrune = 0;

  Future<sqflite.Database> _db() async {
    final existing = _database;
    if (existing != null) return existing;
    return _opening ??= _open();
  }

  Future<sqflite.Database> _open() async {
    try {
      final factory = _databaseFactory ?? sqflite.databaseFactory;
      final path =
          _databasePath ??
          '${await factory.getDatabasesPath()}/salat_cache_v1.db';
      final database = await factory.openDatabase(
        path,
        options: sqflite.OpenDatabaseOptions(
          version: _schemaVersion,
          onCreate: (db, version) async {
            await db.execute('''
              CREATE TABLE $_table (
                cache_key TEXT PRIMARY KEY,
                payload TEXT NOT NULL,
                created_at INTEGER NOT NULL
              )
            ''');
          },
        ),
      );
      _database = database;
      return database;
    } finally {
      _opening = null;
    }
  }

  @override
  Future<PrayerDay?> get(String cacheKey) async {
    final db = await _db();
    final rows = await db.query(
      _table,
      columns: ['payload'],
      where: 'cache_key = ?',
      whereArgs: [cacheKey],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    try {
      final payload = rows.first['payload'];
      if (payload is! String) return null;
      final decoded = jsonDecode(payload);
      if (decoded is! Map) return null;
      return PrayerDay.fromJson(decoded.cast<String, dynamic>());
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> put(String cacheKey, PrayerDay day, {DateTime? now}) async {
    final db = await _db();
    await db.insert(
      _table,
      {
        'cache_key': cacheKey,
        'payload': jsonEncode(day.toJson()),
        'created_at': (now ?? DateTime.now()).toUtc().millisecondsSinceEpoch,
      },
      conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
    );
    _putsSincePrune++;
    if (_putsSincePrune >= 300) {
      _putsSincePrune = 0;
      final cutoff = (now ?? DateTime.now())
          .toUtc()
          .subtract(const Duration(days: 400));
      try {
        await deleteOlderThan(cutoff);
      } catch (_) {
        // Pruning is best-effort housekeeping.
      }
    }
  }

  @override
  Future<void> deleteOlderThan(DateTime cutoff) async {
    final db = await _db();
    await db.delete(
      _table,
      where: 'created_at < ?',
      whereArgs: [cutoff.toUtc().millisecondsSinceEpoch],
    );
  }

  @override
  Future<void> clear() async {
    final db = await _db();
    await db.delete(_table);
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}

/// Simple in-memory cache for tests and previews.
class InMemoryPrayerCacheStore implements PrayerCacheStore {
  final Map<String, ({String payload, int createdAt})> _rows = {};

  int get length => _rows.length;

  @override
  Future<PrayerDay?> get(String cacheKey) async {
    final row = _rows[cacheKey];
    if (row == null) return null;
    try {
      final decoded = jsonDecode(row.payload);
      if (decoded is! Map) return null;
      return PrayerDay.fromJson(decoded.cast<String, dynamic>());
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> put(String cacheKey, PrayerDay day, {DateTime? now}) async {
    _rows[cacheKey] = (
      payload: jsonEncode(day.toJson()),
      createdAt: (now ?? DateTime.now()).toUtc().millisecondsSinceEpoch,
    );
  }

  @override
  Future<void> deleteOlderThan(DateTime cutoff) async {
    final limit = cutoff.toUtc().millisecondsSinceEpoch;
    _rows.removeWhere((_, row) => row.createdAt < limit);
  }

  @override
  Future<void> clear() async {
    _rows.clear();
  }
}
