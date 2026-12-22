import 'dart:convert';

import 'package:salat/shared/widgets/localized_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salat/core/constants/app_constants.dart';
import 'package:salat/features/prayer_times/domain/prayer.dart';
import 'package:salat/features/settings/domain/app_settings.dart';

import '../support/app_harness.dart';

Map<String, dynamic> storedJson(AppHarness harness) =>
    jsonDecode(harness.preferences.getString('salat.settings.v1')!)
        as Map<String, dynamic>;

void main() {
  const enabled = AppSettings(notificationsEnabled: true);

  Finder key(String value) => find.byKey(ValueKey(value));

  String textOf(WidgetTester tester, String keyValue) =>
      tester.widget<Text>(key(keyValue)).data!;

  group('Prayer reminder settings', () {
    testWidgets('off state explains why and offers a single opt-in action', (tester) async {
      final notifications = FakeNotificationService();
      final app = AppHarnessController(
        initialRoute: '/settings/notifications',
        notifications: notifications,
      );
      final harness = await app.pump(tester);

      expect(find.text('Prayer reminders'), findsWidgets);
      expect(find.text('Local notifications · scheduled on this device'), findsOneWidget);
      expect(tester.widget<Switch>(key('notifications-master-switch')).value, isFalse);
      expect(find.text('Off · nothing is scheduled'), findsOneWidget);
      expect(key('reminders-off-notice'), findsOneWidget);
      expect(find.textContaining('Salat will ask for notification permission at that moment'), findsOneWidget);
      expect(key('reminders-enable-button'), findsOneWidget);
      expect(key('reminders-permission-blocked'), findsNothing);
      expect(key('reminders-none-selected-notice'), findsNothing);
      // No permission prompt is shown until the user opts in.
      expect(notifications.permissionRequests, 0);

      // Every prayer defaults to "at prayer time" with sound.
      await scrollTo(tester, key('reminder-card-fajr'));
      expect(textOf(tester, 'reminder-summary-fajr'), 'At prayer time · Sound');
      expect(key('reminder-switch-fajr'), findsOneWidget);
      await scrollTo(tester, key('reminder-card-isha'));
      expect(textOf(tester, 'reminder-summary-isha'), 'At prayer time · Sound');

      // Exact alarm status and help content further down.
      await scrollTo(tester, key('test-notification-button'));
      expect(find.text('Send a test notification'), findsOneWidget);
      await scrollTo(tester, key('exact-alarm-ok'));
      expect(find.textContaining('Exact alarms are allowed'), findsOneWidget);
      await scrollTo(tester, find.text('How reminders work'));
      expect(find.textContaining('scheduled locally for the next $kNotificationHorizonDays days'), findsOneWidget);
      await scrollTo(tester, find.textContaining('Choose Ping, Short adhan'));
      expect(find.textContaining('Choose Ping, Short adhan'), findsOneWidget);
      expect(find.textContaining('or Full adhan as the alert sound'), findsOneWidget);
      expect(harness.settings.notificationsEnabled, isFalse);
      await disposeApp(tester);
    });

    testWidgets('turning on requests permission once and schedules reminders', (tester) async {
      final notifications = FakeNotificationService(permissionGranted: true);
      final app = AppHarnessController(
        initialRoute: '/settings/notifications',
        notifications: notifications,
      );
      final harness = await app.pump(tester);

      await tester.tap(key('reminders-enable-button'));
      await settle(tester);

      expect(notifications.permissionRequests, 1);
      expect(storedJson(harness)['notificationsEnabled'], isTrue);
      expect(tester.widget<Switch>(key('notifications-master-switch')).value, isTrue);
      expect(find.text('On · 5 of 5 prayers enabled'), findsOneWidget);
      expect(key('reminders-off-notice'), findsNothing);
      expect(key('reminders-permission-blocked'), findsNothing);
      // Today's Fajr has passed at 09:00, so 9 full days plus the rest of today.
      expect(notifications.lastPlan, hasLength(49));
      await disposeApp(tester);
    });

    testWidgets('a denied permission prompt leaves reminders off without blocking', (tester) async {
      final notifications = FakeNotificationService(permissionGranted: false);
      final app = AppHarnessController(
        initialRoute: '/settings/notifications',
        notifications: notifications,
      );
      final harness = await app.pump(tester);

      await tester.tap(key('reminders-enable-button'));
      await settle(tester);

      expect(notifications.permissionRequests, 1);
      expect(tester.widget<Switch>(key('notifications-master-switch')).value, isFalse);
      expect(key('reminders-off-notice'), findsOneWidget);
      expect(key('reminders-enable-button'), findsOneWidget);
      expect(notifications.lastPlan, isEmpty);
      expect(
        harness.preferences.getString('salat.settings.v1') ?? '',
        isNot(contains('"notificationsEnabled":true')),
      );
      await disposeApp(tester);
    });

    testWidgets('master switch with denied permission explains and links to settings', (tester) async {
      final notifications = FakeNotificationService(permissionGranted: false);
      final app = AppHarnessController(
        initialRoute: '/settings/notifications',
        notifications: notifications,
      );
      await app.pump(tester);

      await tester.tap(key('notifications-master-switch'));
      await settle(tester);

      expect(notifications.permissionRequests, 1);
      expect(find.textContaining('Notification permission was not granted'), findsOneWidget);
      expect(tester.widget<Switch>(key('notifications-master-switch')).value, isFalse);

      await tester.tap(find.widgetWithText(SnackBarAction, 'Settings'));
      await settle(tester);
      expect(notifications.openSettingsCalls, 1);
      await disposeApp(tester);
    });

    testWidgets('master switch turns reminders off and on for an enabled schedule', (tester) async {
      final notifications = FakeNotificationService(permissionGranted: true);
      final app = AppHarnessController(
        initialRoute: '/settings/notifications',
        notifications: notifications,
        settings: enabled,
      );
      final harness = await app.pump(tester);

      expect(tester.widget<Switch>(key('notifications-master-switch')).value, isTrue);
      expect(notifications.lastPlan, hasLength(49));
      expect(notifications.permissionRequests, 0);

      // Off: pending reminders are cancelled.
      await tester.tap(key('notifications-master-switch'));
      await settle(tester);
      expect(storedJson(harness)['notificationsEnabled'], isFalse);
      expect(notifications.lastPlan, isEmpty);
      expect(key('reminders-off-notice'), findsOneWidget);
      expect(tester.widget<Switch>(key('notifications-master-switch')).value, isFalse);

      // On again: permission is requested (the OS may already have granted it).
      await tester.tap(key('notifications-master-switch'));
      await settle(tester);
      expect(notifications.permissionRequests, 1);
      expect(storedJson(harness)['notificationsEnabled'], isTrue);
      expect(notifications.lastPlan, hasLength(49));
      await disposeApp(tester);
    });

    testWidgets('system-level block is detected and can be rechecked', (tester) async {
      final notifications = FakeNotificationService(
        systemEnabled: false,
        permissionGranted: true,
      );
      final app = AppHarnessController(
        initialRoute: '/settings/notifications',
        notifications: notifications,
        settings: enabled,
      );
      await app.pump(tester);
      expect(key('reminders-permission-blocked'), findsOneWidget);
      expect(find.textContaining('blocked in system settings'), findsOneWidget);
      expect(key('reminders-enable-button'), findsNothing);

      // Open system settings from the notice.
      final open = key('reminders-open-settings-button');
      await scrollTo(tester, open);
      await tester.tap(open);
      await settle(tester);
      expect(notifications.openSettingsCalls, 1);
      // Still blocked until the user comes back and rechecks.
      expect(key('reminders-permission-blocked'), findsOneWidget);

      // The user allows notifications in system settings and returns.
      notifications.systemEnabled = true;
      final recheck = key('reminders-recheck-button');
      await scrollTo(tester, recheck);
      await tester.tap(recheck);
      await settle(tester);
      expect(key('reminders-permission-blocked'), findsNothing);
      await scrollToTop(tester);
      expect(tester.widget<Switch>(key('notifications-master-switch')).value, isTrue);
      await disposeApp(tester);
    });

    testWidgets('returning from system settings re-checks the permission automatically', (tester) async {
      final notifications = FakeNotificationService(
        systemEnabled: false,
        permissionGranted: true,
      );
      final app = AppHarnessController(
        initialRoute: '/settings/notifications',
        notifications: notifications,
        settings: enabled,
      );
      await app.pump(tester);
      expect(key('reminders-permission-blocked'), findsOneWidget);

      // The user allows notifications in system settings and returns to the
      // app; resuming refreshes the permission state without the user having
      // to find and tap "Check again".
      notifications.systemEnabled = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(key('reminders-permission-blocked'), findsNothing);
      expect(
        find.text('On · 5 of 5 prayers enabled'),
        findsOneWidget,
      );
      await disposeApp(tester);
    });

    testWidgets('per-prayer timing and style can be customised', (tester) async {
      final notifications = FakeNotificationService();
      final app = AppHarnessController(
        initialRoute: '/settings/notifications',
        notifications: notifications,
        settings: enabled,
      );
      final harness = await app.pump(tester);

      // Only Fajr is visible at first without scrolling.
      await scrollTo(tester, key('reminder-card-fajr'));
      expect(textOf(tester, 'reminder-summary-fajr'), 'At prayer time · Sound');
      expect(key('reminder-timing-fajr-0'), findsOneWidget);
      expect(key('reminder-timing-fajr-5'), findsOneWidget);
      expect(key('reminder-timing-fajr-10'), findsOneWidget);
      expect(key('reminder-timing-fajr-15'), findsOneWidget);
      expect(key('reminder-timing-fajr-30'), findsOneWidget);
      expect(key('reminder-timing-fajr-60'), findsOneWidget);
      expect(textOf(tester, 'reminder-style-description-fajr'), 'Plays a notification sound and vibrates.');

      // Choose 10 minutes before.
      final timing = key('reminder-timing-fajr-10');
      await scrollTo(tester, timing);
      await tester.tap(timing);
      await settle(tester);
      expect(textOf(tester, 'reminder-summary-fajr'), '10 min before · Sound');
      expect(
        (storedJson(harness)['reminders'] as Map)['fajr'],
        {'enabled': true, 'minutesBefore': 10, 'style': 'sound'},
      );
      // The scheduled plan picked up the new timing for every upcoming Fajr.
      // Today's Fajr has already passed at 09:00, leaving the next 9 days.
      final fajrReminders = notifications.lastPlan
          .where((r) => r.prayer == Prayer.fajr)
          .toList();
      expect(fajrReminders, hasLength(kNotificationHorizonDays - 1));
      expect(fajrReminders.every((r) => r.minutesBefore == 10), isTrue);
      expect(fajrReminders.first.date.toString(), '2026-12-23');
      expect(fajrReminders.first.title, startsWith('Fajr in 10 min'));

      // Choose the vibrate style.
      final vibrate = key('reminder-style-fajr-vibrate');
      await scrollTo(tester, vibrate);
      await tester.tap(vibrate);
      await settle(tester);
      expect(textOf(tester, 'reminder-summary-fajr'), '10 min before · Vibrate');
      expect(textOf(tester, 'reminder-style-description-fajr'), 'Vibrates without a sound.');
      expect(
        (storedJson(harness)['reminders'] as Map)['fajr'],
        {'enabled': true, 'minutesBefore': 10, 'style': 'vibrate'},
      );
      expect(
        notifications.lastPlan
            .where((r) => r.prayer == Prayer.fajr)
            .every((r) => r.style == ReminderStyle.vibrate),
        isTrue,
      );

      // And silent.
      final silent = key('reminder-style-fajr-silent');
      await scrollTo(tester, silent);
      await tester.tap(silent);
      await settle(tester);
      expect(textOf(tester, 'reminder-summary-fajr'), '10 min before · Silent');
      expect(
        notifications.lastPlan
            .where((r) => r.prayer == Prayer.fajr)
            .every((r) => r.style == ReminderStyle.silent),
        isTrue,
      );
      await disposeApp(tester);
    });

    testWidgets('disabling one prayer hides its options and updates the count', (tester) async {
      final notifications = FakeNotificationService();
      final app = AppHarnessController(
        initialRoute: '/settings/notifications',
        notifications: notifications,
        settings: enabled,
      );
      final harness = await app.pump(tester);

      final fajrSwitch = key('reminder-switch-fajr');
      await scrollTo(tester, fajrSwitch);
      await tester.tap(fajrSwitch);
      await settle(tester);

      expect(textOf(tester, 'reminder-summary-fajr'), 'Reminder off');
      expect(key('reminder-timing-fajr-10'), findsNothing);
      expect(key('reminder-style-fajr-sound'), findsNothing);
      expect(
        (storedJson(harness)['reminders'] as Map)['fajr'],
        {'enabled': false, 'minutesBefore': 0, 'style': 'sound'},
      );
      // The schedule no longer includes Fajr.
      expect(notifications.lastPlan.any((r) => r.prayer == Prayer.fajr), isFalse);
      expect(notifications.lastPlan.where((r) => r.prayer == Prayer.dhuhr), hasLength(kNotificationHorizonDays));

      await scrollToTop(tester);
      expect(find.text('On · 4 of 5 prayers enabled'), findsOneWidget);
      expect(key('reminders-none-selected-notice'), findsNothing);
      await disposeApp(tester);
    });

    testWidgets('turning every prayer off warns and schedules nothing', (tester) async {
      final notifications = FakeNotificationService();
      final app = AppHarnessController(
        initialRoute: '/settings/notifications',
        notifications: notifications,
        settings: enabled,
      );
      await app.pump(tester);

      for (final prayer in Prayer.salahPrayers) {
        final sw = key('reminder-switch-${prayer.key}');
        await scrollTo(tester, sw);
        await tester.tap(sw);
        await settle(tester);
      }

      expect(notifications.lastPlan, isEmpty);
      await scrollToTop(tester);
      expect(find.text('On · choose at least one prayer below'), findsOneWidget);
      expect(key('reminders-none-selected-notice'), findsOneWidget);
      expect(find.textContaining('Every prayer reminder is switched off below'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('test notification uses the first enabled prayer style', (tester) async {
      final notifications = FakeNotificationService();
      final app = AppHarnessController(
        initialRoute: '/settings/notifications',
        notifications: notifications,
        settings: enabled.copyWith(
          reminders: {
            Prayer.fajr: const PrayerReminder(enabled: false),
            Prayer.dhuhr: const PrayerReminder(style: ReminderStyle.silent),
          },
        ),
      );
      await app.pump(tester);

      final button = key('test-notification-button');
      await scrollTo(tester, button);
      await tester.tap(button);
      await settle(tester);

      expect(notifications.testNotifications, 1);
      expect(notifications.lastTestStyle, ReminderStyle.silent);
      expect(find.textContaining('Test reminder sent'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('exact alarm access is requested when Android withholds it', (tester) async {
      final notifications = FakeNotificationService(exactAlarms: false);
      final app = AppHarnessController(
        initialRoute: '/settings/notifications',
        notifications: notifications,
        settings: enabled,
      );
      await app.pump(tester);

      final notice = key('exact-alarm-notice');
      await scrollTo(tester, notice);
      expect(notice, findsOneWidget);
      expect(find.text('Exact alarms are not allowed'), findsOneWidget);
      expect(key('exact-alarm-ok'), findsNothing);

      final allow = key('exact-alarm-button');
      await scrollTo(tester, allow);
      await tester.tap(allow);
      await settle(tester);

      expect(notifications.exactAlarmRequests, 1);
      expect(key('exact-alarm-notice'), findsNothing);
      await scrollTo(tester, key('exact-alarm-ok'));
      expect(key('exact-alarm-ok'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('alert sound offers ping, short adhan and full adhan with previews', (tester) async {
      final notifications = FakeNotificationService();
      final sound = FakeSoundService();
      final app = AppHarnessController(
        initialRoute: '/settings/notifications',
        notifications: notifications,
        sound: sound,
        settings: enabled,
      );
      final harness = await app.pump(tester);

      final card = key('alert-sound-card');
      await scrollTo(tester, card);
      expect(card, findsOneWidget);
      for (final option in AlertSound.values) {
        expect(key('alert-sound-${option.id}'), findsOneWidget, reason: option.id);
        expect(key('preview-sound-${option.id}'), findsOneWidget, reason: option.id);
      }
      // Labels and descriptions.
      expect(find.text('Ping'), findsOneWidget);
      expect(find.text('Short adhan'), findsOneWidget);
      expect(find.text('Full adhan'), findsOneWidget);
      expect(find.textContaining('opening takbir only'), findsOneWidget);
      expect(find.textContaining('complete call to prayer'), findsOneWidget);
      // Ping is selected by default.
      expect(
        find.descendant(
          of: key('alert-sound-ping'),
          matching: find.byIcon(Icons.check_circle_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: key('alert-sound-adhanFull'),
          matching: find.byIcon(Icons.check_circle_rounded),
        ),
        findsNothing,
      );
      expect(sound.calls, isEmpty);
      expect(notifications.lastAlertSound, AlertSound.ping);

      // Preview buttons play each sound without changing the selection.
      await tester.tap(key('preview-sound-ping'));
      await settle(tester);
      expect(sound.pingCalls, 1);
      await scrollTo(tester, key('preview-sound-adhanShort'));
      await tester.tap(key('preview-sound-adhanShort'));
      await settle(tester);
      expect(sound.adhanShortCalls, 1);
      await scrollTo(tester, key('preview-sound-adhanFull'));
      await tester.tap(key('preview-sound-adhanFull'));
      await settle(tester);
      expect(sound.adhanFullCalls, 1);
      expect(sound.stopAdhanCalls, 3);
      expect(notifications.lastAlertSound, AlertSound.ping);

      // Choosing the short adhan persists it, previews it and reschedules.
      await scrollTo(tester, key('alert-sound-adhanShort'));
      await tester.tap(key('alert-sound-adhanShort'));
      await settle(tester);
      expect(storedJson(harness)['alertSound'], 'adhanShort');
      expect(sound.adhanShortCalls, 2);
      expect(notifications.lastAlertSound, AlertSound.adhanShort);
      expect(notifications.lastPlan, hasLength(49));
      expect(
        find.descendant(
          of: key('alert-sound-adhanShort'),
          matching: find.byIcon(Icons.check_circle_rounded),
        ),
        findsOneWidget,
      );

      // Choosing the full adhan does the same with the full recording.
      await scrollTo(tester, key('alert-sound-adhanFull'));
      await tester.tap(key('alert-sound-adhanFull'));
      await settle(tester);
      expect(storedJson(harness)['alertSound'], 'adhanFull');
      expect(sound.adhanFullCalls, 2);
      expect(notifications.lastAlertSound, AlertSound.adhanFull);

      // And back to ping.
      await scrollTo(tester, key('alert-sound-ping'));
      await tester.tap(key('alert-sound-ping'));
      await settle(tester);
      expect(storedJson(harness)['alertSound'], 'ping');
      expect(sound.pingCalls, 2);
      expect(notifications.lastAlertSound, AlertSound.ping);
      await disposeApp(tester);
    });

    testWidgets('stored alert sound is pre-selected when opening reminder settings', (tester) async {
      final sound = FakeSoundService();
      final app = AppHarnessController(
        initialRoute: '/settings/notifications',
        sound: sound,
        settings: enabled.copyWith(alertSound: AlertSound.adhanFull),
      );
      await app.pump(tester);

      await scrollTo(tester, key('alert-sound-card'));
      final full = key('alert-sound-adhanFull');
      await scrollTo(tester, full);
      expect(
        find.descendant(of: full, matching: find.byIcon(Icons.check_circle_rounded)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: key('alert-sound-ping'),
          matching: find.byIcon(Icons.check_circle_rounded),
        ),
        findsNothing,
      );
      // Opening the screen never auto-plays audio.
      expect(sound.calls, isEmpty);
      await disposeApp(tester);
    });

    testWidgets('test notification uses the selected alert sound', (tester) async {
      final notifications = FakeNotificationService();
      final app = AppHarnessController(
        initialRoute: '/settings/notifications',
        notifications: notifications,
        settings: enabled.copyWith(alertSound: AlertSound.adhanShort),
      );
      await app.pump(tester);

      final button = key('test-notification-button');
      await scrollTo(tester, button);
      await tester.tap(button);
      await settle(tester);

      expect(notifications.testNotifications, 1);
      expect(notifications.lastTestStyle, ReminderStyle.sound);
      expect(notifications.lastTestSound, AlertSound.adhanShort);
      await disposeApp(tester);
    });

    testWidgets('reminder settings renders on a small screen without overflow', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/settings/notifications',
        settings: enabled,
        surfaceSize: const Size(320, 568),
      );
      await app.pump(tester);
      expect(tester.takeException(), isNull);
      await scrollTo(tester, key('reminder-card-fajr'));
      expect(tester.takeException(), isNull);
      await scrollTo(tester, key('test-notification-button'));
      expect(tester.takeException(), isNull);
      await disposeApp(tester);
    });
  });
}
