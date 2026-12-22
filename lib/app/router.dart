import '../shared/widgets/localized_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/providers/core_providers.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/islamic_calendar/presentation/calendar_screen.dart';
import '../features/location/presentation/location_picker_screen.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/prayer_times/presentation/prayer_times_screen.dart';
import '../features/qibla/presentation/qibla_screen.dart';
import '../features/settings/presentation/about_screen.dart';
import '../features/settings/presentation/adjustments_screen.dart';
import '../features/settings/presentation/calculation_settings_screen.dart';
import '../features/settings/presentation/calendar_settings_screen.dart';
import '../features/settings/presentation/fonts_settings_screen.dart';
import '../features/settings/presentation/language_screen.dart';
import '../features/settings/presentation/methodology_screen.dart';
import '../features/settings/presentation/notification_settings_screen.dart';
import '../features/settings/presentation/privacy_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/settings/presentation/themes_screen.dart';
import '../features/splash/presentation/splash_screen.dart';
import '../features/worship/presentation/worship_screen.dart';
import 'main_shell.dart';

/// Root navigator key so secondary pages can be pushed above the tab shell.
final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// App routes: splash, onboarding, the five-tab shell and secondary settings
/// pages. The initial location comes from [initialRouteProvider] so tests can
/// jump straight to a screen.
final routerProvider = Provider<GoRouter>((ref) {
  final initialLocation = ref.watch(initialRouteProvider);
  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/splash',
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                name: 'home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/qibla',
                name: 'qibla',
                builder: (context, state) => const QiblaScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/worship',
                name: 'worship',
                builder: (context, state) => const WorshipScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/calendar',
                name: 'calendar',
                builder: (context, state) => const CalendarScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                name: 'settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      // Full Prayer Times page (daily/monthly table, share) pushed above the
      // tabs from Home's "Monthly view" button (or any deep link). It is not a
      // bottom-bar destination: today's timetable already lives on Home.
      GoRoute(
        path: '/times',
        name: 'times',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => PrayerTimesScreen(
          startMonthly: state.uri.queryParameters['view'] == 'monthly',
        ),
      ),
      GoRoute(
        path: '/settings/location',
        name: 'settings-location',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const LocationPickerScreen(),
      ),
      GoRoute(
        path: '/settings/calculation',
        name: 'settings-calculation',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const CalculationSettingsScreen(),
      ),
      GoRoute(
        path: '/settings/adjustments',
        name: 'settings-adjustments',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AdjustmentsScreen(),
      ),
      GoRoute(
        path: '/settings/notifications',
        name: 'settings-notifications',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const NotificationSettingsScreen(),
      ),
      GoRoute(
        path: '/settings/calendar',
        name: 'settings-calendar',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const CalendarSettingsScreen(),
      ),
      GoRoute(
        path: '/settings/fonts',
        name: 'settings-fonts',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const FontsSettingsScreen(),
      ),
      GoRoute(
        path: '/settings/themes',
        name: 'settings-themes',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ThemesScreen(),
      ),
      GoRoute(
        path: '/settings/language',
        name: 'settings-language',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const LanguageScreen(),
      ),
      GoRoute(
        path: '/settings/about',
        name: 'settings-about',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AboutScreen(),
      ),
      GoRoute(
        path: '/settings/privacy',
        name: 'settings-privacy',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const PrivacyScreen(),
      ),
      GoRoute(
        path: '/settings/methodology',
        name: 'settings-methodology',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const MethodologyScreen(),
      ),
    ],
    errorBuilder: (context, state) => _RouteErrorScreen(location: state.uri.toString()),
  );
  ref.onDispose(router.dispose);
  return router;
});

class _RouteErrorScreen extends StatelessWidget {
  const _RouteErrorScreen({required this.location});

  final String location;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.explore_off_outlined, size: 42),
              const SizedBox(height: 12),
              Text(
                'This page could not be found',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                location,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.go('/home'),
                child: const Text('Go to Home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
