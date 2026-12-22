import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/providers/core_providers.dart';
import '../../../core/utils/calendar_date.dart';
import '../../../core/utils/time_zone_utils.dart';
import '../../../shared/models/saved_location.dart';
import '../../settings/application/settings_providers.dart';
import '../data/prayer_cache_store.dart';
import '../data/prayer_times_service.dart';
import '../domain/next_prayer.dart';
import '../domain/prayer_calculator.dart';
import '../domain/prayer_calculation.dart';
import '../domain/prayer_day.dart';

/// Replaceable calculation engine. Swap this override to use another provider.
final prayerCalculatorProvider = Provider<PrayerCalculator>((ref) {
  return const PrayerTimePlusCalculator();
});

/// Persistent prayer-time cache. Tests override this with an in-memory store.
final prayerCacheStoreProvider = Provider<PrayerCacheStore>((ref) {
  final store = SqlitePrayerCacheStore();
  ref.onDispose(() {
    // Best-effort close; the OS reclaims the handle anyway.
    store.close();
  });
  return store;
});

final prayerTimesServiceProvider = Provider<PrayerTimesService>((ref) {
  return PrayerTimesService(
    cache: ref.watch(prayerCacheStoreProvider),
    calculator: ref.watch(prayerCalculatorProvider),
  );
});

/// Emits the current time immediately and then once per second, aligned to
/// the second boundary. Auto-disposed when no widget listens.
final nowTickStreamProvider = StreamProvider<DateTime>((ref) {
  return _tick(ref.watch(clockProvider));
}, isAutoDispose: true);

Stream<DateTime> _tick(DateTime Function() clock) async* {
  while (true) {
    final now = clock();
    yield now;
    final wait = 1000 - now.millisecond;
    await Future<void>.delayed(Duration(milliseconds: wait));
  }
}

/// Current time that updates every second while watched. Widget tests
/// override this with a fixed instant to avoid pending timers.
final nowProvider = Provider<DateTime>((ref) {
  final tick = ref.watch(nowTickStreamProvider);
  final value = tick.asData?.value;
  return value ?? ref.watch(clockProvider)();
});

/// Today's date in the active location's time zone. Changes at local
/// midnight, which automatically refreshes the timetable.
final todayInLocationProvider = Provider<CalendarDate>((ref) {
  final location = ref.watch(activeLocationProvider);
  final now = ref.watch(nowProvider);
  return localDateIn(now, location.timeZoneId);
});

Future<PrayerDay> _dayFor(
  Ref ref,
  SavedLocation location,
  CalendarDate date,
  PrayerCalculationConfig config,
) {
  final now = ref.read(clockProvider)();
  return ref.read(prayerTimesServiceProvider).getDay(
    location: location,
    date: date,
    config: config,
    now: now,
  );
}

final todayPrayerDayProvider = FutureProvider<PrayerDay>((ref) {
  final location = ref.watch(activeLocationProvider);
  final config = ref.watch(calculationConfigProvider);
  final date = ref.watch(todayInLocationProvider);
  return _dayFor(ref, location, date, config);
});

final tomorrowPrayerDayProvider = FutureProvider<PrayerDay>((ref) {
  final location = ref.watch(activeLocationProvider);
  final config = ref.watch(calculationConfigProvider);
  final date = ref.watch(todayInLocationProvider).addDays(1);
  return _dayFor(ref, location, date, config);
});

final yesterdayPrayerDayProvider = FutureProvider<PrayerDay>((ref) {
  final location = ref.watch(activeLocationProvider);
  final config = ref.watch(calculationConfigProvider);
  final date = ref.watch(todayInLocationProvider).addDays(-1);
  return _dayFor(ref, location, date, config);
});

/// The next prayer and countdown window. Recomputes every second (cheap),
/// while the underlying timetable stays cached in the day providers.
final nextPrayerProvider = Provider<NextPrayerInfo?>((ref) {
  final today = ref.watch(todayPrayerDayProvider).asData?.value;
  final tomorrow = ref.watch(tomorrowPrayerDayProvider).asData?.value;
  final yesterday = ref.watch(yesterdayPrayerDayProvider).asData?.value;
  final now = ref.watch(nowProvider);
  if (today == null) return null;
  return resolveNextPrayer(
    today: today,
    tomorrow: tomorrow,
    yesterday: yesterday,
    now: now,
  );
});

/// A Gregorian month used as the key for monthly timetable requests.
@immutable
class MonthKey {
  const MonthKey(this.year, this.month);

  final int year;
  final int month;

  @override
  bool operator ==(Object other) =>
      other is MonthKey && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);

  @override
  String toString() => 'MonthKey($year-$month)';
}

/// All prayer days for a Gregorian month at the active location using the
/// current calculation settings.
final monthPrayerDaysProvider =
    FutureProvider.family<List<PrayerDay>, MonthKey>((ref, key) async {
      final location = ref.watch(activeLocationProvider);
      final config = ref.watch(calculationConfigProvider);
      final service = ref.watch(prayerTimesServiceProvider);
      final now = ref.read(clockProvider)();
      final dayCount = DateTime.utc(key.year, key.month + 1, 0).day;
      return service.getRange(
        location: location,
        start: CalendarDate(key.year, key.month, 1),
        dayCount: dayCount,
        config: config,
        now: now,
      );
    });

/// Formats an instant in the active location's time zone (wall clock fields
/// belong to the zone, regardless of the device zone).
tz.TZDateTime zonedInLocation(DateTime instant, SavedLocation location) =>
    localTimeIn(instant, location.timeZoneId);
