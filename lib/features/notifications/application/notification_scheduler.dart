// ignore_for_file: prefer_initializing_formals
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/utils/calendar_date.dart';
import '../../../core/utils/time_zone_utils.dart';
import '../../prayer_times/application/prayer_providers.dart';
import '../../prayer_times/data/prayer_times_service.dart';
import '../../prayer_times/domain/prayer.dart';
import '../../settings/application/settings_providers.dart';
import '../../settings/domain/app_settings.dart';
import '../data/notification_service.dart';
import '../domain/reminder_plan.dart';

/// Coordinates reminder scheduling. This is the only place that writes to the
/// notification plugin for scheduled reminders, so refreshes are serialized
/// and can never duplicate each other.
class NotificationScheduler {
  NotificationScheduler({
    required NotificationService service,
    required PrayerTimesService prayerService,
    required SharedPreferences preferences,
    required DateTime Function() clock,
    required AppSettings Function() readSettings,
    this.horizonDays = kNotificationHorizonDays,
  }) : _service = service,
       _prayerService = prayerService,
       _preferences = preferences,
       _clock = clock,
       _readSettings = readSettings;

  static const String signatureKey = 'salat.notifications.signature.v1';
  static const String countKey = 'salat.notifications.count.v1';
  static const String scheduledAtKey = 'salat.notifications.scheduledAt.v1';

  final NotificationService _service;
  final PrayerTimesService _prayerService;
  final SharedPreferences _preferences;
  final DateTime Function() _clock;
  final AppSettings Function() _readSettings;
  final int horizonDays;

  Future<void> _tail = Future<void>.value();

  NotificationService get service => _service;

  /// Serializes sync operations so overlapping calls run one after another.
  Future<void> _enqueue(Future<void> Function() action) {
    final next = _tail.then((_) => action()).catchError((
      Object error,
      StackTrace stackTrace,
    ) {
      debugPrint('Notification scheduling failed: $error');
    });
    _tail = next;
    return next;
  }

  Future<void> _ensureInitialized() async {
    if (!_service.isInitialized) {
      await _service.initialize();
    }
  }

  /// Reconciles the pending OS schedule with the current settings.
  ///
  /// When [force] is false and the schedule fingerprint is unchanged since the
  /// last successful sync, no platform calls are made.
  Future<void> sync({bool force = false}) {
    return _enqueue(() => _sync(force: force));
  }

  Future<void> _sync({required bool force}) async {
    await _ensureInitialized();
    if (!_service.isInitialized) return;

    final settings = _readSettings();
    final now = _clock();
    final location = settings.activeLocation;
    final nowLocal = localTimeIn(now, location.timeZoneId);
    final fromDate = CalendarDate.fromDateTime(nowLocal);
    final enabled = settings.hasEnabledReminders;

    final signature = reminderPlanSignature(
      location: location,
      config: settings.calculation,
      reminders: settings.reminders,
      notificationsEnabled: enabled,
      alertSound: settings.alertSound,
      adhanVoice: settings.adhanVoice,
      use24Hour: settings.use24Hour,
      fromDate: fromDate,
      engineVersion: _prayerService.calculator.engineVersion,
      horizonDays: horizonDays,
    );

    if (!force && _preferences.getString(signatureKey) == signature) {
      return;
    }

    List<PlannedReminder> plan = const [];
    if (enabled) {
      final days = await _prayerService.getRange(
        location: location,
        start: fromDate,
        dayCount: horizonDays,
        config: settings.calculation,
        now: now,
      );
      plan = buildReminderPlan(
        locationName: location.displayName,
        days: days,
        reminders: settings.reminders,
        notificationsEnabled: enabled,
        now: now,
        use24Hour: settings.use24Hour,
      );
    }

    // replaceSchedule cancels all pending reminders first, so refreshing can
    // never leave duplicates behind.
    await _service.replaceSchedule(
      plan,
      sound: settings.alertSound,
      adhanVoice: settings.adhanVoice,
    );
    await _preferences.setString(signatureKey, signature);
    await _preferences.setInt(countKey, plan.length);
    await _preferences.setInt(
      scheduledAtKey,
      now.millisecondsSinceEpoch,
    );
  }

  /// Number of reminders in the last successfully applied schedule.
  int get scheduledCount => _preferences.getInt(countKey) ?? 0;

  DateTime? get lastScheduledAt {
    final millis = _preferences.getInt(scheduledAtKey);
    if (millis == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(millis);
  }

  /// Requests OS notification permission and enables reminders if granted.
  Future<bool> requestPermissionAndEnable() async {
    var granted = false;
    await _enqueue(() async {
      await _ensureInitialized();
      granted = await _service.requestPermission();
      if (!granted) return;
      onSetNotificationsEnabled?.call(true);
      await _sync(force: true);
    });
    return granted;
  }

  /// Wired up in the provider below; lets the scheduler toggle the setting
  /// without depending on Riverpod types directly.
  void Function(bool enabled)? onSetNotificationsEnabled;

  /// Turns reminders off and cancels every pending notification.
  Future<void> disable() {
    return _enqueue(() async {
      onSetNotificationsEnabled?.call(false);
      await _ensureInitialized();
      await _sync(force: true);
    });
  }

  /// Checks the OS notification permission without prompting.
  Future<bool> hasSystemPermission() async {
    await _ensureInitialized();
    if (!_service.isInitialized) return false;
    return _service.areNotificationsEnabled();
  }

  /// Checks whether Android exact alarms are allowed (true elsewhere).
  Future<bool> hasExactAlarmAccess() async {
    await _ensureInitialized();
    if (!_service.isInitialized) return false;
    return _service.canScheduleExactAlarms();
  }

  /// Opens the Android screen for allowing exact alarms and reschedules.
  Future<bool> requestExactAlarmAccess() async {
    await _ensureInitialized();
    if (!_service.isInitialized) return false;
    final granted = await _service.requestExactAlarmsPermission();
    if (granted) await sync(force: true);
    return granted;
  }

  /// Shows an immediate test notification using the user's preferred style.
  Future<bool> sendTestNotification() async {
    await _ensureInitialized();
    if (!_service.isInitialized) return false;
    if (!await _service.areNotificationsEnabled()) {
      final granted = await _service.requestPermission();
      if (!granted) return false;
    }
    final settings = _readSettings();
    final style = _preferredStyle(settings);
    return _service.showTestNotification(
      style: style,
      sound: settings.alertSound,
      adhanVoice: settings.adhanVoice,
    );
  }

  ReminderStyle _preferredStyle(AppSettings settings) {
    for (final prayer in Prayer.salahPrayers) {
      final reminder = settings.reminderFor(prayer);
      if (reminder.enabled) return reminder.style;
    }
    return ReminderStyle.sound;
  }

  Future<bool> openSystemSettings() async {
    await _ensureInitialized();
    if (!_service.isInitialized) return false;
    return _service.openSystemSettings();
  }
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return LocalNotificationService();
});

final notificationSchedulerProvider = Provider<NotificationScheduler>((ref) {
  final scheduler = NotificationScheduler(
    service: ref.watch(notificationServiceProvider),
    prayerService: ref.watch(prayerTimesServiceProvider),
    preferences: ref.watch(sharedPreferencesProvider),
    clock: ref.watch(clockProvider),
    readSettings: () => ref.read(settingsControllerProvider),
  );
  scheduler.onSetNotificationsEnabled = (enabled) {
    ref
        .read(settingsControllerProvider.notifier)
        .setNotificationsEnabled(enabled);
  };
  return scheduler;
});

/// Everything the reminder schedule depends on: the full settings snapshot
/// and the current local date at the active location.
typedef NotificationInputs = ({AppSettings settings, CalendarDate date});

final notificationInputsProvider = Provider<NotificationInputs>((ref) {
  final settings = ref.watch(settingsControllerProvider);
  // Only the local date matters for scheduling, so select it out of the
  // once-per-second clock: this provider rebuilds at local midnight (or when
  // settings change), not every second.
  final date = ref.watch(
    nowProvider.select(
      (now) => localDateIn(now, settings.activeLocation.timeZoneId),
    ),
  );
  return (settings: settings, date: date);
});

/// True when at least one reminder is enabled and notifications are on.
final remindersActiveProvider = Provider<bool>((ref) {
  return ref.watch(
    settingsControllerProvider.select((settings) => settings.hasEnabledReminders),
  );
});
