import '../shared/widgets/localized_text.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n/app_language.dart';
import 'theme/app_colors.dart';

/// Bottom-navigation shell for the five main sections.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  List<NavigationDestination> _destinations(AppLanguage language) => [
    NavigationDestination(
      icon: const Icon(Icons.home_outlined),
      selectedIcon: const Icon(Icons.home_rounded),
      label: translateText('Home', language),
    ),
    // Prayer times live on Home (today's timetable + Monthly view); there is
    // no separate Times tab, keeping the bottom bar to five destinations.
    NavigationDestination(
      icon: const Icon(Icons.explore_outlined),
      selectedIcon: const Icon(Icons.explore_rounded),
      label: translateText('Qibla', language),
    ),
    NavigationDestination(
      icon: const Icon(Icons.mosque_outlined),
      selectedIcon: const Icon(Icons.mosque_rounded),
      label: translateText('Worship', language),
    ),
    NavigationDestination(
      icon: const Icon(Icons.calendar_month_outlined),
      selectedIcon: const Icon(Icons.calendar_month_rounded),
      label: translateText('Calendar', language),
    ),
    NavigationDestination(
      icon: const Icon(Icons.settings_outlined),
      selectedIcon: const Icon(Icons.settings_rounded),
      label: translateText('Settings', language),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final language = SalatLanguageScope.of(context);
    final isHome = navigationShell.currentIndex == 0;
    return PopScope(
      key: const ValueKey('main-shell-pop-scope'),
      // System back / back gesture (Android) and the browser back button:
      // - on any tab other than Home it returns to Home instead of closing
      //   the app;
      // - on Home it is not intercepted, so back exits normally.
      // Pushed sub-pages (/times, settings sub-pages, sheets) sit above this
      // shell and pop back to their parent first.
      canPop: isHome,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (navigationShell.currentIndex != 0) {
          navigationShell.goBranch(0);
        }
      },
      child: Scaffold(
        body: navigationShell,
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: p.navBar,
            border: Border(top: BorderSide(color: p.border)),
          ),
          child: NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            destinations: _destinations(language),
            onDestinationSelected: (index) {
              navigationShell.goBranch(
                index,
                initialLocation: index == navigationShell.currentIndex,
              );
            },
          ),
        ),
      ),
    );
  }
}
