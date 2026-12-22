import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/app_settings.dart';

/// Persists [AppSettings] as a single JSON value in SharedPreferences.
class SettingsRepository {
  SettingsRepository(this._preferences);

  static const String storageKey = 'salat.settings.v1';

  final SharedPreferences _preferences;

  /// Loads stored settings, falling back to defaults when nothing is stored
  /// or the stored payload cannot be read.
  AppSettings load() {
    final raw = _preferences.getString(storageKey);
    if (raw == null || raw.isEmpty) return const AppSettings();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return AppSettings.fromJson(decoded.cast<String, dynamic>());
      }
    } catch (_) {
      // Corrupt settings are ignored; defaults are safe.
    }
    return const AppSettings();
  }

  Future<void> save(AppSettings settings) async {
    await _preferences.setString(storageKey, jsonEncode(settings.toJson()));
  }

  Future<void> clear() async {
    await _preferences.remove(storageKey);
  }
}
