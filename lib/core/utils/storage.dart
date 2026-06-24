import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

const _locKey = 'salat.location';
const _setKey = 'salat.settings';
const _cacheKey = 'salat.cache';

class Storage {
  static Future<Map<String, dynamic>?> readMap(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null) return null;
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  static Future<void> writeMap(String key, Map<String, dynamic> value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, jsonEncode(value));
    } catch (_) {}
  }

  static Future<void> remove(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
    } catch (_) {}
  }

  // Convenience for location / settings / cache
  static Future<Map<String, dynamic>?> loadLocation() => readMap(_locKey);
  static Future<void> saveLocation(Map<String, dynamic> loc) =>
      writeMap(_locKey, loc);

  static Future<Map<String, dynamic>?> loadSettings() => readMap(_setKey);
  static Future<void> saveSettings(Map<String, dynamic> s) =>
      writeMap(_setKey, s);

  static Future<Map<String, dynamic>?> loadCache() => readMap(_cacheKey);
  static Future<void> saveCache(Map<String, dynamic> cache) =>
      writeMap(_cacheKey, cache);
}
