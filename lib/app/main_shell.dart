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
    NavigationDestination(
      icon: const Icon(Icons.schedule_outlined),
      selectedIcon: const Icon(Icons.schedule_rounded),
      label: translateText('Times', language),
    ),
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
    return Scaffold(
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
    );
  }
}
