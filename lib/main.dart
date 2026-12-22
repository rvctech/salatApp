import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;

import 'app/app.dart';
import 'features/notifications/application/notification_scheduler.dart';
import 'features/notifications/data/notification_service.dart';
import 'features/settings/application/settings_providers.dart';

/// Bootstrap. Everything needed for the first frame is loaded synchronously
/// from on-device storage — no network requests are made at startup or later.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Bundle the full IANA time zone database so prayer times are computed for
  // any city on Earth without any online lookup.
  tz.initializeTimeZones();

  final preferences = await SharedPreferences.getInstance();

  // Prepare notification channels early. If the platform plugin is not
  // available (e.g. unsupported test hosts) the service fails soft and the
  // rest of the app still runs.
  final notificationService = LocalNotificationService();
  await notificationService.initialize();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        notificationServiceProvider.overrideWithValue(notificationService),
      ],
      child: const SalatApp(),
    ),
  );
}
