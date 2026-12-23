import 'package:flutter_test/flutter_test.dart';
import 'package:salat/core/constants/app_constants.dart';
import 'package:salat/features/notifications/application/notification_scheduler.dart';
import 'package:salat/features/notifications/data/notification_service.dart';
import 'package:salat/features/notifications/domain/reminder_plan.dart';
import 'package:salat/features/prayer_times/data/prayer_cache_store.dart';
import 'package:salat/features/prayer_times/data/prayer_times_service.dart';
import 'package:salat/features/prayer_times/domain/prayer.dart';
import 'package:salat/features/prayer_times/domain/prayer_calculator.dart';
import 'package:salat/features/settings/domain/app_settings.dart';
import 'package:salat/shared/models/saved_location.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

class _FakeNotificationService implements NotificationService {
  _FakeNotificationService({this.permissionGranted = true});

  bool permissionGranted;
  bool systemEnabled = true;
  bool exactAlarms = true;
  bool initializeWorks = true;
  bool openSettingsResult = true;
  Object? replaceError;

  bool _initialized = false;
  int initializeCalls = 0;
  int permissionRequests = 0;
  int exactAlarmRequests = 0;
  int replaceCalls = 0;
  int cancelAllCalls = 0;
  int openSettingsCalls = 0;
  int activeReplaces = 0;
  int maxConcurrentReplaces = 0;
  List<PlannedReminder> lastPlan = const [];
  final List<List<PlannedReminder>> appliedPlans = [];
  ReminderStyle? lastTestStyle;
  AlertSound? lastAlertSound;
  AlertSound? lastTestSound;

  @override
  bool get isInitialized => _initialized;

  @override
  Future<void> initialize() async {
    initializeCalls++;
    if (initializeWorks) _initialized = true;
  }

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    if (permissionGranted) _initialized = true;
    return permissionGranted;
  }

  @override
  Future<bool> areNotificationsEnabled() async => systemEnabled;

  @override
  Future<bool> canScheduleExactAlarms() async => exactAlarms;

  @override
  Future<bool> requestExactAlarmsPermission() async {
    exactAlarmRequests++;
    if (permissionGranted) exactAlarms = true;
    return exactAlarms;
  }

  @override
  Future<void> replaceSchedule(
    List<PlannedReminder> reminders, {
    required AlertSound sound,
    AdhanVoice adhanVoice = AdhanVoice.classic,
  }) async {
    replaceCalls++;
    lastAlertSound = sound;
    activeReplaces++;
    if (activeReplaces > maxConcurrentReplaces) {
      maxConcurrentReplaces = activeReplaces;
    }
    try {
      await Future<void>.delayed(const Duration(milliseconds: 2));
      final error = replaceError;
      if (error != null) throw error;
      lastPlan = List.of(reminders);
      appliedPlans.add(List.of(reminders));
    } finally {
      activeReplaces--;
    }
  }

  @override
  Future<void> cancelAllPending() async {
    cancelAllCalls++;
    lastPlan = const [];
  }

  @override
  Future<bool> showTestNotification({
    required ReminderStyle style,
    required AlertSound sound,
    AdhanVoice adhanVoice = AdhanVoice.classic,
  }) async {
    lastTestStyle = style;
    lastTestSound = sound;
    return true;
  }

  @override
  Future<bool> openSystemSettings() async {
    openSettingsCalls++;
    return openSettingsResult;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(tzdata.initializeTimeZones);

  // 2026-12-22 04:30 in Nairobi (UTC+3).
  final fixedNow = DateTime.utc(2026, 12, 22, 1, 30);
  const location = SavedLocation.nairobiDefault;

  late SharedPreferences prefs;
  late _FakeNotificationService service;
  late PrayerTimesService prayerService;
  late AppSettings settings;
  late NotificationScheduler scheduler;
  late List<bool> enabledCallbacks;

  Future<void> setUpScheduler({AppSettings? initial}) async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    service = _FakeNotificationService();
    prayerService = PrayerTimesService(
      cache: InMemoryPrayerCacheStore(),
      calculator: const PrayerTimePlusCalculator(),
    );
    settings = initial ?? const AppSettings();
    enabledCallbacks = [];
    scheduler = NotificationScheduler(
      service: service,
      prayerService: prayerService,
      preferences: prefs,
      clock: () => fixedNow,
      readSettings: () => settings,
    );
    scheduler.onSetNotificationsEnabled = (enabled) {
      enabledCallbacks.add(enabled);
      settings = settings.copyWith(notificationsEnabled: enabled);
    };
  }

  final enabledSettings = const AppSettings(
    notificationsEnabled: true,
    onboardingComplete: true,
    activeLocation: location,
  );

  group('NotificationScheduler.sync', () {
    test('disabled reminders clear the schedule and record the signature', () async {
      await setUpScheduler();
      await scheduler.sync(force: true);

      expect(service.initializeCalls, 1);
      expect(service.replaceCalls, 1);
      expect(service.lastPlan, isEmpty);
      expect(scheduler.scheduledCount, 0);
      // Stored as an epoch-millisecond int, so it reads back in the device zone.
      expect(scheduler.lastScheduledAt?.millisecondsSinceEpoch, fixedNow.millisecondsSinceEpoch);
      expect(prefs.getString(NotificationScheduler.signatureKey), isNotNull);
    });

    test('enabled reminders schedule the full horizon with no duplicates', () async {
      await setUpScheduler(initial: enabledSettings);
      await scheduler.sync();

      expect(service.lastPlan, hasLength(kNotificationHorizonDays * 5));
      final ids = service.lastPlan.map((r) => r.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
      // Ordered in time and all in the future.
      for (var i = 0; i < service.lastPlan.length; i++) {
        final reminder = service.lastPlan[i];
        expect(reminder.scheduledAt.isAfter(fixedNow), isTrue);
        if (i > 0) {
          expect(
            reminder.scheduledAt.isBefore(service.lastPlan[i - 1].scheduledAt),
            isFalse,
          );
        }
      }
      // Never exceeds the iOS pending-notification budget.
      expect(service.lastPlan.length, lessThan(60));
      expect(scheduler.scheduledCount, service.lastPlan.length);
      expect(scheduler.lastScheduledAt?.millisecondsSinceEpoch, fixedNow.millisecondsSinceEpoch);
    });

    test('an unchanged fingerprint skips platform work', () async {
      await setUpScheduler(initial: enabledSettings);
      await scheduler.sync();
      expect(service.replaceCalls, 1);

      await scheduler.sync();
      await scheduler.sync();
      expect(service.replaceCalls, 1);
      expect(service.initializeCalls, 1);
    });

    test('force reschedules even when nothing changed', () async {
      await setUpScheduler(initial: enabledSettings);
      await scheduler.sync();
      await scheduler.sync(force: true);
      expect(service.replaceCalls, 2);
      expect(service.lastPlan, hasLength(kNotificationHorizonDays * 5));
    });

    test('a settings change replaces the schedule instead of adding to it', () async {
      await setUpScheduler(initial: enabledSettings);
      await scheduler.sync();
      expect(service.lastPlan.first.prayer, Prayer.fajr);
      final originalCount = service.lastPlan.length;

      settings = settings.withReminder(
        Prayer.fajr,
        const PrayerReminder(minutesBefore: 10, style: ReminderStyle.silent),
      );
      await scheduler.sync();

      expect(service.replaceCalls, 2);
      expect(service.lastPlan, hasLength(originalCount));
      final fajr = service.lastPlan.where((r) => r.prayer == Prayer.fajr).toList();
      expect(fajr, hasLength(kNotificationHorizonDays));
      for (final reminder in fajr) {
        expect(reminder.minutesBefore, 10);
        expect(reminder.style, ReminderStyle.silent);
        expect(reminder.title, startsWith('Fajr in 10 min'));
      }
    });

    test('turning reminders off cancels everything', () async {
      await setUpScheduler(initial: enabledSettings);
      await scheduler.sync();
      expect(service.lastPlan, isNotEmpty);

      settings = settings.copyWith(notificationsEnabled: false);
      await scheduler.sync();
      expect(service.replaceCalls, 2);
      expect(service.lastPlan, isEmpty);
      expect(scheduler.scheduledCount, 0);
    });

    test('turning all prayers off clears the plan even if globally enabled', () async {
      await setUpScheduler(
        initial: enabledSettings.copyWith(
          reminders: {
            for (final prayer in Prayer.salahPrayers)
              prayer: const PrayerReminder(enabled: false),
          },
        ),
      );
      await scheduler.sync();
      expect(service.replaceCalls, 1);
      expect(service.lastPlan, isEmpty);
    });

    test('alert sound choice is passed to the service and reschedules', () async {
      await setUpScheduler(initial: enabledSettings);
      await scheduler.sync();
      expect(service.lastAlertSound, AlertSound.ping);
      expect(service.replaceCalls, 1);

      // Same plan, new sound → the signature changes and reminders are
      // replaced with the adhan sound.
      settings = settings.copyWith(alertSound: AlertSound.adhanFull);
      await scheduler.sync();
      expect(service.replaceCalls, 2);
      expect(service.lastAlertSound, AlertSound.adhanFull);
      expect(service.lastPlan, hasLength(kNotificationHorizonDays * 5));

      // Short adhan is a distinct choice from the full adhan.
      settings = settings.copyWith(alertSound: AlertSound.adhanShort);
      await scheduler.sync();
      expect(service.replaceCalls, 3);
      expect(service.lastAlertSound, AlertSound.adhanShort);

      // Unchanged again → skipped.
      await scheduler.sync();
      expect(service.replaceCalls, 3);
    });

    test('vibrate and silent reminders keep their style regardless of alert sound', () async {
      await setUpScheduler(
        initial: enabledSettings.copyWith(
          alertSound: AlertSound.adhanFull,
          reminders: {
            Prayer.fajr: const PrayerReminder(style: ReminderStyle.vibrate),
            Prayer.isha: const PrayerReminder(style: ReminderStyle.silent),
          },
        ),
      );
      await scheduler.sync();
      expect(service.lastAlertSound, AlertSound.adhanFull);
      final fajr = service.lastPlan.firstWhere((r) => r.prayer == Prayer.fajr);
      final isha = service.lastPlan.firstWhere((r) => r.prayer == Prayer.isha);
      final dhuhr = service.lastPlan.firstWhere((r) => r.prayer == Prayer.dhuhr);
      expect(fajr.style, ReminderStyle.vibrate);
      expect(isha.style, ReminderStyle.silent);
      expect(dhuhr.style, ReminderStyle.sound);
    });

    test('a new local day changes the fingerprint and reschedules', () async {
      await setUpScheduler(initial: enabledSettings);
      await scheduler.sync();
      expect(service.replaceCalls, 1);

      // Rebuild with a clock on the next local day.
      final nextDayNow = DateTime.utc(2026, 12, 23, 1, 30);
      scheduler = NotificationScheduler(
        service: service,
        prayerService: prayerService,
        preferences: prefs,
        clock: () => nextDayNow,
        readSettings: () => settings,
      );
      await scheduler.sync();
      expect(service.replaceCalls, 2);
      expect(service.lastPlan, hasLength(kNotificationHorizonDays * 5));
    });

    test('a custom shorter horizon limits the plan', () async {
      await setUpScheduler(initial: enabledSettings);
      scheduler = NotificationScheduler(
        service: service,
        prayerService: prayerService,
        preferences: prefs,
        clock: () => fixedNow,
        readSettings: () => settings,
        horizonDays: 3,
      );
      await scheduler.sync();
      expect(service.lastPlan, hasLength(15));
    });

    test('initialization failure is non-fatal and schedules nothing', () async {
      await setUpScheduler(initial: enabledSettings);
      service.initializeWorks = false;
      await scheduler.sync();
      expect(service.initializeCalls, 1);
      expect(service.replaceCalls, 0);
      expect(scheduler.scheduledCount, 0);
      expect(scheduler.lastScheduledAt, isNull);
    });

    test('scheduling errors are swallowed and do not poison later syncs', () async {
      await setUpScheduler(initial: enabledSettings);
      service.replaceError = StateError('platform error');
      await scheduler.sync(force: true);
      expect(service.replaceCalls, 1);
      expect(scheduler.lastScheduledAt, isNull);
      expect(prefs.getString(NotificationScheduler.signatureKey), isNull);

      service.replaceError = null;
      await scheduler.sync();
      expect(service.replaceCalls, 2);
      expect(scheduler.lastScheduledAt?.millisecondsSinceEpoch, fixedNow.millisecondsSinceEpoch);
    });

    test('overlapping calls are serialized and never duplicate schedules', () async {
      await setUpScheduler(initial: enabledSettings);
      final first = scheduler.sync();
      final second = scheduler.sync();
      final third = scheduler.sync(force: true);
      await Future.wait([first, second, third]);

      expect(service.maxConcurrentReplaces, 1);
      // Unforced duplicate skipped; the forced one runs again.
      expect(service.replaceCalls, 2);
      expect(service.lastPlan, hasLength(kNotificationHorizonDays * 5));
    });
  });

  group('permissions and notifications', () {
    test('requestPermissionAndEnable enables and schedules only when granted', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final denied = _FakeNotificationService(permissionGranted: false);
      var current = const AppSettings();
      final callbacks = <bool>[];
      final deniedScheduler = NotificationScheduler(
        service: denied,
        prayerService: PrayerTimesService(
          cache: InMemoryPrayerCacheStore(),
          calculator: const PrayerTimePlusCalculator(),
        ),
        preferences: prefs,
        clock: () => fixedNow,
        readSettings: () => current,
      )..onSetNotificationsEnabled = (value) {
          callbacks.add(value);
          current = current.copyWith(notificationsEnabled: value);
        };

      expect(await deniedScheduler.requestPermissionAndEnable(), isFalse);
      expect(denied.permissionRequests, 1);
      expect(callbacks, isEmpty);
      expect(denied.replaceCalls, 0);
      expect(current.notificationsEnabled, isFalse);

      denied.permissionGranted = true;
      expect(await deniedScheduler.requestPermissionAndEnable(), isTrue);
      expect(callbacks, [true]);
      expect(current.notificationsEnabled, isTrue);
      expect(denied.replaceCalls, 1);
      expect(denied.lastPlan, hasLength(kNotificationHorizonDays * 5));
    });

    test('disable turns the setting off and cancels pending reminders', () async {
      await setUpScheduler(initial: enabledSettings);
      await scheduler.sync();
      expect(service.lastPlan, isNotEmpty);

      await scheduler.disable();
      expect(enabledCallbacks, [false]);
      expect(settings.notificationsEnabled, isFalse);
      expect(service.lastPlan, isEmpty);
      expect(scheduler.scheduledCount, 0);
    });

    test('disable works even before initialization', () async {
      await setUpScheduler(initial: enabledSettings);
      await scheduler.disable();
      expect(service.isInitialized, isTrue);
      expect(service.replaceCalls, 1);
      expect(service.lastPlan, isEmpty);
    });

    test('hasSystemPermission and hasExactAlarmAccess initialize lazily', () async {
      await setUpScheduler();
      expect(await scheduler.hasSystemPermission(), isTrue);
      expect(await scheduler.hasExactAlarmAccess(), isTrue);
      expect(service.initializeCalls, 1);

      service.systemEnabled = false;
      service.exactAlarms = false;
      expect(await scheduler.hasSystemPermission(), isFalse);
      expect(await scheduler.hasExactAlarmAccess(), isFalse);
    });

    test('requestExactAlarmAccess reschedules when granted', () async {
      await setUpScheduler(initial: enabledSettings);
      service.exactAlarms = false;
      await scheduler.sync();
      expect(service.replaceCalls, 1);

      final granted = await scheduler.requestExactAlarmAccess();
      expect(granted, isTrue);
      expect(service.exactAlarmRequests, 1);
      expect(service.replaceCalls, 2);
    });

    test('requestExactAlarmAccess does not reschedule when denied', () async {
      await setUpScheduler(initial: enabledSettings);
      service.exactAlarms = false;
      service.permissionGranted = false;
      await scheduler.sync();

      expect(await scheduler.requestExactAlarmAccess(), isFalse);
      expect(service.replaceCalls, 1);
    });

    test('sendTestNotification requests permission if needed', () async {
      await setUpScheduler(initial: enabledSettings);
      service.systemEnabled = false;
      service.permissionGranted = false;
      expect(await scheduler.sendTestNotification(), isFalse);
      expect(service.permissionRequests, 1);
      expect(service.lastTestStyle, isNull);

      service.permissionGranted = true;
      expect(await scheduler.sendTestNotification(), isTrue);
      expect(service.permissionRequests, 2);
      expect(service.lastTestStyle, ReminderStyle.sound);
    });

    test('sendTestNotification uses the first enabled prayer style', () async {
      await setUpScheduler(
        initial: enabledSettings.copyWith(
          reminders: {
            Prayer.fajr: const PrayerReminder(enabled: false),
            Prayer.dhuhr: const PrayerReminder(style: ReminderStyle.vibrate),
          },
        ),
      );
      expect(await scheduler.sendTestNotification(), isTrue);
      expect(service.lastTestStyle, ReminderStyle.vibrate);
      expect(service.lastTestSound, AlertSound.ping);
      expect(service.permissionRequests, 0);
    });

    test('sendTestNotification passes the chosen alert sound', () async {
      await setUpScheduler(
        initial: enabledSettings.copyWith(alertSound: AlertSound.adhanShort),
      );
      expect(await scheduler.sendTestNotification(), isTrue);
      expect(service.lastTestStyle, ReminderStyle.sound);
      expect(service.lastTestSound, AlertSound.adhanShort);

      settings = settings.copyWith(alertSound: AlertSound.adhanFull);
      expect(await scheduler.sendTestNotification(), isTrue);
      expect(service.lastTestSound, AlertSound.adhanFull);
    });

    test('sendTestNotification falls back to sound when all prayers are off', () async {
      await setUpScheduler(
        initial: enabledSettings.copyWith(
          reminders: {
            for (final prayer in Prayer.salahPrayers)
              prayer: const PrayerReminder(enabled: false),
          },
        ),
      );
      expect(await scheduler.sendTestNotification(), isTrue);
      expect(service.lastTestStyle, ReminderStyle.sound);
    });

    test('openSystemSettings delegates to the service', () async {
      await setUpScheduler();
      expect(await scheduler.openSystemSettings(), isTrue);
      expect(service.openSettingsCalls, 1);
    });
  });
}
