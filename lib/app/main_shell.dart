import '../shared/widgets/localized_text.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n/app_language.dart';
import 'theme/app_colors.dart';

/// Exposes the active bottom-bar branch index to the tab screens.
///
/// `StatefulShellRoute.indexedStack` keeps hidden branches alive, so a
/// screen cannot tell from its lifecycle alone that it is off-screen.
/// Screens that run sensors/audio (the Qibla compass) use this to pause
/// when their branch is not the visible one. Defaults to the Qibla branch
/// (1) when absent, so a standalone Qibla screen behaves as visible.
class ShellBranchScope extends InheritedWidget {
  const ShellBranchScope({
    super.key,
    required this.currentIndex,
    required super.child,
  });

  /// Branch index of the Qibla tab (see the route table in `router.dart`).
  static const int qiblaBranchIndex = 1;

  final int currentIndex;

  static int of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellBranchScope>()?.currentIndex ??
      qiblaBranchIndex;

  @override
  bool updateShouldNotify(ShellBranchScope oldWidget) =>
      oldWidget.currentIndex != currentIndex;
}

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
      child: LayoutBuilder(
        builder: (context, constraints) {
          final destinations = _destinations(language);
          void select(int index) => navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
          final scopedShell = ShellBranchScope(
            currentIndex: navigationShell.currentIndex,
            child: navigationShell,
          );
          if (constraints.maxWidth >= 900) {
            return Scaffold(
              body: Row(
                children: [
                  NavigationRail(
                    selectedIndex: navigationShell.currentIndex,
                    onDestinationSelected: select,
                    labelType: NavigationRailLabelType.all,
                    destinations: [
                      for (final d in destinations)
                        NavigationRailDestination(
                          icon: d.icon,
                          selectedIcon: d.selectedIcon,
                          label: Text(d.label),
                        ),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: scopedShell),
                ],
              ),
            );
          }
          return Scaffold(
            body: scopedShell,
            bottomNavigationBar: DecoratedBox(
              decoration: BoxDecoration(
                color: p.navBar,
                border: Border(top: BorderSide(color: p.border)),
              ),
              child: NavigationBar(
                selectedIndex: navigationShell.currentIndex,
                destinations: destinations,
                // On very narrow screens (e.g. long Arabic labels) only the
                // selected label is shown to avoid truncation/crowding.
                labelBehavior: constraints.maxWidth < 360
                    ? NavigationDestinationLabelBehavior.onlyShowSelected
                    : NavigationDestinationLabelBehavior.alwaysShow,
                onDestinationSelected: select,
              ),
            ),
          );
        },
      ),
    );
  }
}
