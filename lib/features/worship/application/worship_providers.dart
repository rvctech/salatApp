import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/haptics_service.dart';
import '../../../core/services/sound_service.dart';
import '../../../core/utils/calendar_date.dart';
import '../../prayer_times/application/prayer_providers.dart';
import '../../prayer_times/domain/prayer.dart';
import '../../settings/application/settings_providers.dart';
import '../data/worship_store.dart';
import '../domain/dhikr.dart';
import '../domain/tracker.dart';

/// Persistent store for tracker, fasting and dhikr data.
final worshipStoreProvider = Provider<WorshipStore>((ref) {
  return WorshipStore(ref.watch(sharedPreferencesProvider));
});

// ---------------------------------------------------------------- Prayer tracker

final prayerTrackerProvider =
    NotifierProvider<PrayerTrackerController, PrayerTrackerState>(
      PrayerTrackerController.new,
    );

/// Owns today's prayer checklist, the trailing 7-day history and the streak.
class PrayerTrackerController extends Notifier<PrayerTrackerState> {
  @override
  PrayerTrackerState build() {
    // Rebuilds at local midnight (todayInLocationProvider only changes then).
    final today = ref.watch(todayInLocationProvider);
    final store = ref.read(worshipStoreProvider);
    final stored = store.loadTracker(today);
    final done = {
      for (final prayer in Prayer.salahPrayers) prayer: stored.contains(prayer),
    };
    return _stateFor(today, done);
  }

  PrayerTrackerState _stateFor(
    CalendarDate date,
    Map<Prayer, bool> todayDone,
  ) {
    final store = ref.read(worshipStoreProvider);
    int doneCountFor(CalendarDate day) => day == date
        ? todayDone.values.where((value) => value).length
        : store.loadTracker(day).length;
    return PrayerTrackerState(
      date: date,
      done: Map.unmodifiable(todayDone),
      lastSevenDays: lastSevenTrackerDays(
        today: date,
        doneCountFor: doneCountFor,
      ),
      streak: prayerStreak(
        today: date,
        isComplete: (day) => doneCountFor(day) == Prayer.salahPrayers.length,
      ),
    );
  }

  /// Marks [prayer] as done / not done for today and saves it on device.
  void toggle(Prayer prayer) {
    if (!Prayer.salahPrayers.contains(prayer)) return;
    final wasComplete = state.isComplete;
    final next = <Prayer, bool>{
      ...state.done,
      prayer: !(state.done[prayer] ?? false),
    };
    final store = ref.read(worshipStoreProvider);
    unawaited(
      store.saveTracker(state.date, {
        for (final entry in next.entries)
          if (entry.value) entry.key,
      }),
    );
    state = _stateFor(state.date, next);
    if (!wasComplete && state.isComplete) {
      unawaited(ref.read(hapticsServiceProvider).dhikrTarget());
      unawaited(ref.read(soundServiceProvider).playChime());
    } else {
      unawaited(ref.read(hapticsServiceProvider).selection());
    }
  }
}

// --------------------------------------------------------------- Fasting tracker

/// Ramadan fasting tracker state. [range] is null outside Ramadan.
@immutable
class FastingTrackerState {
  const FastingTrackerState({
    this.range,
    this.todayStatus,
    this.keptCount = 0,
    this.elapsedDays = 0,
  });

  final RamadanRange? range;
  final FastingStatus? todayStatus;

  /// Fasts marked kept among the days elapsed so far (including today).
  final int keptCount;
  final int elapsedDays;

  bool get isRamadan => range != null;
  bool get isKeptToday => todayStatus == FastingStatus.kept;
  bool get isMissedToday => todayStatus == FastingStatus.missed;
}

final fastingTrackerProvider =
    NotifierProvider<FastingTrackerController, FastingTrackerState>(
      FastingTrackerController.new,
    );

class FastingTrackerController extends Notifier<FastingTrackerState> {
  @override
  FastingTrackerState build() {
    final today = ref.watch(todayInLocationProvider);
    final offset = ref.watch(hijriOffsetProvider);
    final store = ref.read(worshipStoreProvider);
    final range = ramadanRangeFor(today, offsetDays: offset);
    if (range == null) return const FastingTrackerState();
    final elapsed = range.dates.where((day) => !day.isAfter(today)).toList();
    final kept = elapsed
        .where((day) => store.loadFasting(day) == FastingStatus.kept)
        .length;
    return FastingTrackerState(
      range: range,
      todayStatus: store.loadFasting(today),
      keptCount: kept,
      elapsedDays: elapsed.length,
    );
  }

  /// Sets today's fast to [status]; selecting the current status again
  /// clears it.
  void setToday(FastingStatus status) {
    final range = state.range;
    if (range == null) return;
    final today = ref.read(todayInLocationProvider);
    final next = state.todayStatus == status ? null : status;
    final store = ref.read(worshipStoreProvider);
    unawaited(store.saveFasting(today, next));
    final elapsed = range.dates.where((day) => !day.isAfter(today)).toList();
    final kept = elapsed.where((day) {
      if (day == today) return next == FastingStatus.kept;
      return store.loadFasting(day) == FastingStatus.kept;
    }).length;
    state = FastingTrackerState(
      range: range,
      todayStatus: next,
      keptCount: kept,
      elapsedDays: elapsed.length,
    );
    unawaited(ref.read(hapticsServiceProvider).selection());
  }
}

// ----------------------------------------------------------------- Dhikr counter

@immutable
class DhikrState {
  const DhikrState({
    required this.selected,
    required this.count,
    required this.target,
    required this.todayTotal,
    required this.today,
  });

  final DhikrItem selected;
  final int count;
  final int target;

  /// Total dhikr taps counted today across all phrases.
  final int todayTotal;
  final CalendarDate today;

  bool get isComplete => count >= target;
  int get extra => count > target ? count - target : 0;
  double get progress =>
      target <= 0 ? 0 : (count / target).clamp(0.0, 1.0).toDouble();
}

final dhikrProvider = NotifierProvider<DhikrController, DhikrState>(
  DhikrController.new,
);

/// Owns the selected dhikr, its persistent count and target, and today's total.
class DhikrController extends Notifier<DhikrState> {
  @override
  DhikrState build() {
    final today = ref.watch(todayInLocationProvider);
    final store = ref.read(worshipStoreProvider);
    final item = kDhikrItems.first;
    return DhikrState(
      selected: item,
      count: store.loadDhikrCount(item.id),
      target: _targetFor(item),
      todayTotal: store.loadDhikrTotal(today),
      today: today,
    );
  }

  int _targetFor(DhikrItem item) {
    final stored = ref.read(worshipStoreProvider).loadDhikrTarget(item.id);
    if (stored == null) return item.target;
    return stored.clamp(kDhikrMinTarget, kDhikrMaxTarget).toInt();
  }

  void select(DhikrItem item) {
    final store = ref.read(worshipStoreProvider);
    state = DhikrState(
      selected: item,
      count: store.loadDhikrCount(item.id),
      target: _targetFor(item),
      todayTotal: state.todayTotal,
      today: state.today,
    );
  }

  /// Adds one count. Reaching the target plays a chime and gives a stronger
  /// haptic pulse once, when the target is first crossed.
  void increment() {
    final store = ref.read(worshipStoreProvider);
    final today = ref.read(todayInLocationProvider);
    final baseTotal = today == state.today
        ? state.todayTotal
        : store.loadDhikrTotal(today);
    final count = state.count + 1;
    final total = baseTotal + 1;
    final wasComplete = state.isComplete;
    unawaited(store.saveDhikrCount(state.selected.id, count));
    unawaited(store.saveDhikrTotal(today, total));
    state = DhikrState(
      selected: state.selected,
      count: count,
      target: state.target,
      todayTotal: total,
      today: today,
    );
    if (!wasComplete && state.isComplete) {
      unawaited(ref.read(hapticsServiceProvider).dhikrTarget());
      unawaited(ref.read(soundServiceProvider).playChime());
    } else {
      unawaited(ref.read(hapticsServiceProvider).selection());
    }
  }

  /// Corrects an accidental tap without touching today's total.
  void decrement() {
    if (state.count <= 0) return;
    final store = ref.read(worshipStoreProvider);
    final count = state.count - 1;
    unawaited(store.saveDhikrCount(state.selected.id, count));
    state = DhikrState(
      selected: state.selected,
      count: count,
      target: state.target,
      todayTotal: state.todayTotal,
      today: state.today,
    );
  }

  void reset() {
    final store = ref.read(worshipStoreProvider);
    unawaited(store.saveDhikrCount(state.selected.id, 0));
    state = DhikrState(
      selected: state.selected,
      count: 0,
      target: state.target,
      todayTotal: state.todayTotal,
      today: state.today,
    );
  }

  /// Sets the target for the selected dhikr (clamped to 1..100,000).
  void setTarget(int value) {
    final target = value.clamp(kDhikrMinTarget, kDhikrMaxTarget).toInt();
    final store = ref.read(worshipStoreProvider);
    unawaited(store.saveDhikrTarget(state.selected.id, target));
    state = DhikrState(
      selected: state.selected,
      count: state.count,
      target: target,
      todayTotal: state.todayTotal,
      today: state.today,
    );
  }
}
