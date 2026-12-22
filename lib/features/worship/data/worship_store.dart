import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/utils/calendar_date.dart';
import '../../prayer_times/domain/prayer.dart';
import '../domain/tracker.dart';

/// Local persistence for the Worship features (prayer tracker, Ramadan fasting
/// tracker and dhikr counter). Everything lives in SharedPreferences on the
/// device; nothing is uploaded.
///
/// Keys mirror the reference site's names where practical:
///   `salat.track.<yyyy-mm-dd>`      prayer keys marked done (string list)
///   `salat.fast.<yyyy-mm-dd>`       `kept` or `missed`
///   `salat.dhikr.count.<id>`        current count per dhikr
///   `salat.dhikr.target.<id>`       custom target per dhikr
///   `salat.dhikr.total.<yyyy-mm-dd>` total counts tapped that day
class WorshipStore {
  WorshipStore(this._prefs);

  final SharedPreferences _prefs;

  static const String trackPrefix = 'salat.track.';
  static const String fastPrefix = 'salat.fast.';
  static const String dhikrCountPrefix = 'salat.dhikr.count.';
  static const String dhikrTargetPrefix = 'salat.dhikr.target.';
  static const String dhikrTotalPrefix = 'salat.dhikr.total.';

  // ----------------------------------------------------------- Prayer tracker
  Set<Prayer> loadTracker(CalendarDate date) {
    final raw = _prefs.getStringList('$trackPrefix${date.iso}');
    if (raw == null) return <Prayer>{};
    return {
      for (final key in raw)
        for (final prayer in Prayer.salahPrayers)
          if (prayer.key == key) prayer,
    };
  }

  Future<void> saveTracker(CalendarDate date, Set<Prayer> done) {
    final keys = [
      for (final prayer in Prayer.salahPrayers)
        if (done.contains(prayer)) prayer.key,
    ];
    if (keys.isEmpty) {
      return _prefs.remove('$trackPrefix${date.iso}');
    }
    return _prefs.setStringList('$trackPrefix${date.iso}', keys);
  }

  // ----------------------------------------------------------- Fasting tracker
  FastingStatus? loadFasting(CalendarDate date) =>
      FastingStatus.fromId(_prefs.getString('$fastPrefix${date.iso}'));

  Future<void> saveFasting(CalendarDate date, FastingStatus? status) {
    final key = '$fastPrefix${date.iso}';
    if (status == null) return _prefs.remove(key);
    return _prefs.setString(key, status.id);
  }

  // ---------------------------------------------------------------- Dhikr
  int loadDhikrCount(String id) => _prefs.getInt('$dhikrCountPrefix$id') ?? 0;

  Future<void> saveDhikrCount(String id, int count) =>
      _prefs.setInt('$dhikrCountPrefix$id', count < 0 ? 0 : count);

  int? loadDhikrTarget(String id) => _prefs.getInt('$dhikrTargetPrefix$id');

  Future<void> saveDhikrTarget(String id, int target) =>
      _prefs.setInt('$dhikrTargetPrefix$id', target);

  int loadDhikrTotal(CalendarDate date) =>
      _prefs.getInt('$dhikrTotalPrefix${date.iso}') ?? 0;

  Future<void> saveDhikrTotal(CalendarDate date, int total) =>
      _prefs.setInt('$dhikrTotalPrefix${date.iso}', total < 0 ? 0 : total);
}
