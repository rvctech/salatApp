import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:workmanager/workmanager.dart';
import '../../../core/utils/time_utils.dart';
import '../../../core/utils/storage.dart';

const _prayerNotifyTask = 'prayerNotificationCheck';

@pragma('vm:entry-point')
void prayerNotificationCallback() {
  Workmanager().executeTask((task, inputData) async {
    if (task == _prayerNotifyTask) {
      await _checkAndNotify();
    }
    return Future.value(true);
  });
}

Future<void> _checkAndNotify() async {
  final cached = await Storage.loadCache();
  if (cached == null) return;

  final timings = Map<String, String>.from(cached['timings'] as Map);
  final tz = cached['timezone'] as String? ?? 'UTC';

  final prayers = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];
  final now = DateTime.now();
  final nowUtcMs = now.toUtc().millisecondsSinceEpoch;

  for (final name in prayers) {
    final timeStr = timings[name];
    if (timeStr == null) continue;
    final hm = parseHM(timeStr);
    final p = getZonedParts(tz);
    final prayerUtc = DateTime.utc(p.year, p.month, p.day, hm.h, hm.m);
    final diff = prayerUtc.millisecondsSinceEpoch - nowUtcMs;

    // If prayer time is within the next 60 seconds, show notification
    if (diff >= 0 && diff < 60000) {
      await NotificationService._showNotification(name, timeStr);
    }
  }
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );
    await _plugin.initialize(settings);
    _initialized = true;
  }

  static Future<void> _showNotification(String prayerName, String time) async {
    const androidDetails = AndroidNotificationDetails(
      'prayer_times',
      'Prayer Times',
      channelDescription: 'Notifications for daily prayer times',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );
    await _plugin.show(
      prayerName.hashCode,
      'Time for $prayerName',
      'It is now $time — time for $prayerName prayer.',
      details,
    );
  }

  static Future<void> scheduleBackgroundCheck() async {
    await Workmanager().registerPeriodicTask(
      _prayerNotifyTask,
      _prayerNotifyTask,
      frequency: const Duration(minutes: 15),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
    );
  }

  static Future<void> cancelBackgroundCheck() async {
    await Workmanager().cancelByUniqueName(_prayerNotifyTask);
  }

  static Future<bool> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      final granted = await android.requestNotificationsPermission();
      return granted ?? false;
    }
    return true;
  }
}
