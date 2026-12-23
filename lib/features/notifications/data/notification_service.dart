import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../core/constants/app_constants.dart';
import '../../settings/domain/app_settings.dart';
import '../domain/reminder_plan.dart';

/// Platform notification boundary. Everything that touches the notification
/// plugin goes through this single service.
abstract interface class NotificationService {
  bool get isInitialized;

  Future<void> initialize();

  /// Requests OS permission to show notifications. Returns whether granted.
  Future<bool> requestPermission();

  Future<bool> areNotificationsEnabled();

  /// Android 12+: whether exact alarms are permitted. Always true elsewhere.
  Future<bool> canScheduleExactAlarms();

  /// Opens the OS screen where the user can allow exact alarms.
  Future<bool> requestExactAlarmsPermission();

  /// Replaces every pending reminder with [reminders] (never duplicates).
  ///
  /// [sound] selects the alert sound (ping, short adhan or full adhan) used
  /// for reminders whose style is [ReminderStyle.sound].
  Future<void> replaceSchedule(
    List<PlannedReminder> reminders, {
    required AlertSound sound,
    AdhanVoice adhanVoice = AdhanVoice.classic,
  });

  Future<void> cancelAllPending();

  /// Shows an immediate test notification. Returns whether it was posted.
  Future<bool> showTestNotification({
    required ReminderStyle style,
    required AlertSound sound,
    AdhanVoice adhanVoice = AdhanVoice.classic,
  });

  /// Opens the system notification settings for this app.
  Future<bool> openSystemSettings();
}

/// [NotificationService] backed by `flutter_local_notifications`.
class LocalNotificationService implements NotificationService {
  LocalNotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  @override
  bool get isInitialized => _initialized;

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    try {
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_salat'),
        iOS: DarwinInitializationSettings(
          // Permission is requested explicitly later, when the user opts in.
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
          defaultPresentAlert: true,
          defaultPresentSound: true,
          defaultPresentBadge: false,
          defaultPresentBanner: true,
          defaultPresentList: true,
        ),
      );
      await _plugin.initialize(settings: settings);
      await _createChannels();
      _initialized = true;
    } catch (error, stackTrace) {
      // Never crash startup if notifications are unavailable.
      _initialized = false;
      debugPrint('Notification initialization failed: $error\n$stackTrace');
    }
  }

  Future<void> _createChannels() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return;
    await android.createNotificationChannel(
      const AndroidNotificationChannel(
        kChannelPing,
        'Prayer reminders — ping',
        description: 'Prayer reminders that play a soft two-note ping.',
        importance: Importance.max,
        playSound: true,
        sound: RawResourceAndroidNotificationSound(kRawSoundPing),
        enableVibration: true,
      ),
    );
    // One channel per adhan voice and length: Android channel sound
    // settings are immutable once created, so switching voice or length
    // needs its own channel to take effect.
    for (final voice in AdhanVoice.values) {
      for (final full in [false, true]) {
        await android.createNotificationChannel(
          AndroidNotificationChannel(
            voice.channelId(full: full),
            'Prayer reminders — adhan',
            description:
                'Prayer reminders that play the ${voice.label} adhan recording.',
            importance: Importance.max,
            playSound: true,
            sound: RawResourceAndroidNotificationSound(
              full ? voice.rawFull : voice.rawShort,
            ),
            enableVibration: true,
            audioAttributesUsage: AudioAttributesUsage.alarm,
          ),
        );
      }
    }
    await android.createNotificationChannel(
      const AndroidNotificationChannel(
        kChannelVibrate,
        'Prayer reminders — vibrate',
        description: 'Prayer reminders that vibrate without sound.',
        importance: Importance.high,
        playSound: false,
        enableVibration: true,
      ),
    );
    await android.createNotificationChannel(
      const AndroidNotificationChannel(
        kChannelSilent,
        'Prayer reminders — silent',
        description: 'Quiet prayer reminders without sound or vibration.',
        importance: Importance.low,
        playSound: false,
        enableVibration: false,
      ),
    );
  }

  @override
  Future<bool> requestPermission() async {
    if (!_initialized) return false;
    try {
      if (Platform.isAndroid) {
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final granted = await android?.requestNotificationsPermission();
        return granted ?? false;
      }
      if (Platform.isIOS) {
        final ios = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        final granted = await ios?.requestPermissions(
          alert: true,
          sound: true,
          badge: false,
        );
        return granted ?? false;
      }
    } catch (error) {
      debugPrint('Notification permission request failed: $error');
    }
    return false;
  }

  @override
  Future<bool> areNotificationsEnabled() async {
    if (!_initialized) return false;
    try {
      if (Platform.isAndroid) {
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        return await android?.areNotificationsEnabled() ?? false;
      }
      if (Platform.isIOS) {
        final ios = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        final options = await ios?.checkPermissions();
        return options?.isEnabled ?? false;
      }
    } catch (error) {
      debugPrint('Notification permission check failed: $error');
    }
    return false;
  }

  @override
  Future<bool> canScheduleExactAlarms() async {
    if (!Platform.isAndroid) return true;
    if (!_initialized) return false;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.canScheduleExactNotifications() ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> requestExactAlarmsPermission() async {
    if (!Platform.isAndroid || !_initialized) return false;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final granted = await android?.requestExactAlarmsPermission();
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  NotificationDetails _detailsFor(
    ReminderStyle style,
    AlertSound sound,
    AdhanVoice voice,
  ) {
    switch (style) {
      case ReminderStyle.sound:
        // Separate channels per sound because Android channel settings are
        // immutable after creation. iOS notification sounds must be files
        // bundled with the app (CAF/WAV), referenced by file name.
        final bool isAdhan = sound != AlertSound.ping;
        final String rawName = switch (sound) {
          AlertSound.ping => kRawSoundPing,
          AlertSound.adhanShort => voice.rawShort,
          AlertSound.adhanFull => voice.rawFull,
        };
        final String iosName = switch (sound) {
          AlertSound.ping => kIosSoundPing,
          AlertSound.adhanShort => voice.iosShort,
          // iOS caps custom notification sounds at 30 seconds, so the full
          // adhan notifies with the selected voice's short clip instead of
          // falling back to the generic system sound.
          AlertSound.adhanFull => voice.iosShort,
        };
        final String channelId = switch (sound) {
          AlertSound.ping => kChannelPing,
          AlertSound.adhanShort => voice.channelId(full: false),
          AlertSound.adhanFull => voice.channelId(full: true),
        };
        return NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            isAdhan ? 'Prayer reminders — adhan' : 'Prayer reminders — ping',
            channelDescription: isAdhan
                ? 'Prayer reminders that play the short or full adhan recording.'
                : 'Prayer reminders that play a soft two-note ping.',
            icon: 'ic_stat_salat',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            sound: RawResourceAndroidNotificationSound(rawName),
            enableVibration: true,
            audioAttributesUsage: isAdhan
                ? AudioAttributesUsage.alarm
                : AudioAttributesUsage.notification,
            category: AndroidNotificationCategory.reminder,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBanner: true,
            presentList: true,
            presentSound: true,
            sound: iosName,
            presentBadge: false,
          ),
        );
      case ReminderStyle.vibrate:
        return const NotificationDetails(
          android: AndroidNotificationDetails(
            kChannelVibrate,
            'Prayer reminders — vibrate',
            channelDescription: 'Prayer reminders that vibrate without sound.',
            icon: 'ic_stat_salat',
            importance: Importance.high,
            priority: Priority.high,
            playSound: false,
            enableVibration: true,
            category: AndroidNotificationCategory.reminder,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBanner: true,
            presentList: true,
            presentSound: false,
            presentBadge: false,
          ),
        );
      case ReminderStyle.silent:
        return const NotificationDetails(
          android: AndroidNotificationDetails(
            kChannelSilent,
            'Prayer reminders — silent',
            channelDescription:
                'Quiet prayer reminders without sound or vibration.',
            icon: 'ic_stat_salat',
            importance: Importance.low,
            priority: Priority.low,
            playSound: false,
            enableVibration: false,
            silent: true,
            category: AndroidNotificationCategory.reminder,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBanner: true,
            presentList: true,
            presentSound: false,
            presentBadge: false,
          ),
        );
    }
  }

  @override
  Future<void> replaceSchedule(
    List<PlannedReminder> reminders, {
    required AlertSound sound,
    AdhanVoice adhanVoice = AdhanVoice.classic,
  }) async {
    if (!_initialized) return;
    // Cancel every pending reminder first so a refresh can never duplicate.
    await _plugin.cancelAllPendingNotifications();
    final exact = await canScheduleExactAlarms();
    final mode = exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    for (final reminder in reminders) {
      await _plugin.zonedSchedule(
        id: reminder.id,
        title: reminder.title,
        body: reminder.body,
        scheduledDate: reminder.scheduledAt,
        notificationDetails: _detailsFor(reminder.style, sound, adhanVoice),
        androidScheduleMode: mode,
        payload: reminder.payload,
      );
    }
  }

  @override
  Future<void> cancelAllPending() async {
    if (!_initialized) return;
    try {
      await _plugin.cancelAllPendingNotifications();
    } catch (error) {
      debugPrint('Cancelling notifications failed: $error');
    }
  }

  @override
  Future<bool> showTestNotification({
    required ReminderStyle style,
    required AlertSound sound,
    AdhanVoice adhanVoice = AdhanVoice.classic,
  }) async {
    if (!_initialized) return false;
    try {
      await _plugin.show(
        id: kTestNotificationId,
        title: 'Salat test reminder',
        body:
            'Reminders are working. You will be notified at prayer times '
            'according to your settings.',
        notificationDetails: _detailsFor(style, sound, adhanVoice),
      );
      return true;
    } catch (error) {
      debugPrint('Test notification failed: $error');
      return false;
    }
  }

  @override
  Future<bool> openSystemSettings() async {
    if (!Platform.isAndroid && !Platform.isIOS) return false;
    try {
      if (Platform.isAndroid) {
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        return await android?.openAppNotificationSettings() ?? false;
      }
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      return await ios?.openAppNotificationSettings() ?? false;
    } catch (_) {
      return false;
    }
  }
}
