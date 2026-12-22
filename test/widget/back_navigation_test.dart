import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salat/features/settings/domain/app_settings.dart';

import '../support/app_harness.dart';

void main() {
  Finder key(String value) => find.byKey(ValueKey(value));

  Future<void> pressSystemBack(WidgetTester tester) async {
    // Same path as the Android back button / back gesture: the platform sends
    // a `popRoute` request which WidgetsBinding dispatches to the Router.
    await tester.binding.handlePopRoute();
    await settle(tester);
  }

  bool shellCanPop(WidgetTester tester) {
    final widget = tester.widget(key('main-shell-pop-scope'));
    return (widget as PopScope).canPop;
  }

  int selectedTab(WidgetTester tester) =>
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

  group('System back navigation', () {
    testWidgets('back from each bottom-bar tab returns Home instead of exiting', (tester) async {
      for (final route in ['/qibla', '/worship', '/calendar', '/settings']) {
        final app = AppHarnessController(initialRoute: route);
        await app.pump(tester);
        expect(key('home-scroll'), findsNothing, reason: route);

        // The shell intercepts back on every tab except Home.
        expect(shellCanPop(tester), isFalse, reason: route);

        await pressSystemBack(tester);
        expect(key('home-scroll'), findsOneWidget, reason: '$route → Home');
        expect(selectedTab(tester), 0, reason: route);
        // On Home, back is no longer intercepted, so it can exit normally.
        expect(shellCanPop(tester), isTrue, reason: route);
        await disposeApp(tester);
      }
    });

    testWidgets('back after switching tabs by tapping the nav bar goes Home', (tester) async {
      final app = AppHarnessController(initialRoute: '/home');
      await app.pump(tester);

      Finder nav(String label) => find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      );

      // Home → Settings tab → system back → Home.
      await tester.tap(nav('Settings'));
      await settle(tester);
      expect(key('settings-scroll'), findsOneWidget);
      expect(shellCanPop(tester), isFalse);

      await pressSystemBack(tester);
      expect(key('home-scroll'), findsOneWidget);
      expect(selectedTab(tester), 0);
      expect(shellCanPop(tester), isTrue);

      // Home → Calendar tab → system back → Home.
      await tester.tap(nav('Calendar'));
      await settle(tester);
      expect(key('calendar-scroll'), findsOneWidget);
      await pressSystemBack(tester);
      expect(key('home-scroll'), findsOneWidget);
      expect(selectedTab(tester), 0);
      await disposeApp(tester);
    });

    testWidgets('pushed sub-pages pop to their parent first, then Home', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings');
      await app.pump(tester);

      // Open Settings → Language (a pushed page above the shell).
      final tile = key('settings-language-tile');
      await scrollTo(tester, tile);
      await tester.tap(tile);
      await settle(tester);
      expect(key('language-screen-scroll'), findsOneWidget);

      // First back pops the sub-page and stays on the Settings tab.
      await pressSystemBack(tester);
      expect(key('settings-scroll'), findsOneWidget);
      expect(selectedTab(tester), 4);
      expect(shellCanPop(tester), isFalse);

      // The next back, now on the Settings tab, goes Home rather than exiting.
      await pressSystemBack(tester);
      expect(key('home-scroll'), findsOneWidget);
      expect(selectedTab(tester), 0);
      await disposeApp(tester);
    });

    testWidgets('the pushed Prayer Times page pops back to Home on system back', (tester) async {
      final app = AppHarnessController(initialRoute: '/home');
      await app.pump(tester);

      final monthly = find.text('Monthly view');
      await scrollTo(tester, monthly);
      await tester.tap(monthly);
      await settle(tester);
      expect(find.text('Prayer Times'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      await pressSystemBack(tester);
      expect(key('home-scroll'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(selectedTab(tester), 0);
      await disposeApp(tester);
    });

    testWidgets('Arabic RTL: back from an Arabic tab also returns Home', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/home',
        settings: const AppSettings(languageCode: 'ar'),
      );
      await app.pump(tester);

      // Switch to the Arabic Settings tab and press system back.
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('الإعدادات'),
        ),
      );
      await settle(tester);
      expect(key('settings-scroll'), findsOneWidget);
      expect(shellCanPop(tester), isFalse);

      await pressSystemBack(tester);
      expect(key('home-scroll'), findsOneWidget);
      expect(selectedTab(tester), 0);
      await disposeApp(tester);
    });
  });
}
