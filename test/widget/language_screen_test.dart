import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salat/features/settings/data/settings_repository.dart';
import 'package:salat/features/settings/domain/app_settings.dart';

import '../support/app_harness.dart';

Finder key(String value) => find.byKey(ValueKey(value));

Map<String, dynamic> storedJson(AppHarness harness) =>
    jsonDecode(harness.preferences.getString('salat.settings.v1')!)
        as Map<String, dynamic>;

void main() {
  group('Language screen', () {
    testWidgets('offers English and Arabic with a live preview', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings/language');
      await app.pump(tester);

      expect(key('language-screen-scroll'), findsOneWidget);
      expect(find.text('Language'), findsWidgets);
      expect(find.text('English and Arabic · both work fully offline'), findsOneWidget);
      expect(key('language-preview-card'), findsOneWidget);
      expect(key('language-option-en'), findsOneWidget);
      expect(key('language-option-ar'), findsOneWidget);

      // English selected by default; Arabic option is labelled in Arabic.
      expect(
        find.descendant(of: key('language-option-en'), matching: find.text('English')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: key('language-option-en'), matching: find.byIcon(Icons.check_circle_rounded)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: key('language-option-ar'), matching: find.text('العربية')),
        findsOneWidget,
      );
      expect(find.text('Arabic · Right to left'), findsOneWidget);
      expect(
        find.descendant(of: key('language-option-ar'), matching: find.byIcon(Icons.check_circle_rounded)),
        findsNothing,
      );
      expect(find.text('Prayer times, Qibla & Hijri calendar'), findsOneWidget);

      // The app is left-to-right in English.
      expect(
        Directionality.of(tester.element(key('language-preview-card'))),
        TextDirection.ltr,
      );
      await disposeApp(tester);
    });

    testWidgets('choosing Arabic switches the whole app to RTL Arabic and persists', (tester) async {
      final app = AppHarnessController(initialRoute: '/settings/language');
      final harness = await app.pump(tester);

      await tester.tap(key('language-option-ar'));
      await settle(tester);

      // Persisted.
      expect(storedJson(harness)['languageCode'], 'ar');
      final reloaded = SettingsRepository(harness.preferences).load();
      expect(reloaded.languageCode, 'ar');
      expect(reloaded.language, isNotNull);

      // Whole interface switches immediately to right-to-left Arabic.
      final ctx = tester.element(key('language-preview-card'));
      expect(Directionality.of(ctx), TextDirection.rtl);
      expect(find.text('اللغة'), findsWidgets);
      expect(find.text('لغة الواجهة'), findsOneWidget);
      expect(find.text('العربية · Right to left'), findsNothing);
      expect(find.text('العربية · من اليمين إلى اليسار'), findsOneWidget);
      expect(find.text('الإنجليزية · من اليسار إلى اليمين'), findsOneWidget);

      // Arabic is shown in bundled Amiri, whatever Latin font is selected.
      final theme = Theme.of(ctx);
      expect(theme.textTheme.bodyMedium!.fontFamily, 'Amiri');
      expect(theme.textTheme.headlineMedium!.fontFamily, 'Amiri');
      expect(find.text('معاينة مباشرة'), findsOneWidget);
      expect(find.text('مواقيت الصلاة والقبلة والتقويم الهجري'), findsOneWidget);
      expect(
        find.descendant(of: key('language-option-ar'), matching: find.byIcon(Icons.check_circle_rounded)),
        findsOneWidget,
      );

      // Back to English restores left-to-right and the default font.
      await tester.tap(key('language-option-en'));
      await settle(tester);
      expect(storedJson(harness)['languageCode'], 'en');
      final ctx2 = tester.element(key('language-preview-card'));
      expect(Directionality.of(ctx2), TextDirection.ltr);
      expect(find.text('Interface language'), findsOneWidget);
      expect(Theme.of(ctx2).textTheme.bodyMedium!.fontFamily, 'PlusJakartaSans');
      await disposeApp(tester);
    });

    testWidgets('Settings hub reflects the chosen language', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/settings',
        settings: const AppSettings(languageCode: 'ar'),
      );
      await app.pump(tester);

      final tile = key('settings-language-tile');
      await scrollTo(tester, tile);
      expect(tile, findsOneWidget);
      expect(find.text('اللغة'), findsOneWidget);
      expect(find.descendant(of: tile, matching: find.text('العربية')), findsOneWidget);
      expect(Directionality.of(tester.element(tile)), TextDirection.rtl);
      await disposeApp(tester);
    });
  });

  group('Arabic interface', () {
    testWidgets('main tabs are Arabic, right-to-left and use Amiri', (tester) async {
      final app = AppHarnessController(
        initialRoute: '/home',
        settings: const AppSettings(languageCode: 'ar'),
      );
      await app.pump(tester);

      // Bottom navigation: five destinations, no separate Times tab.
      for (final label in ['الرئيسية', 'القبلة', 'العبادة', 'التقويم', 'الإعدادات']) {
        expect(find.text(label), findsWidgets, reason: label);
      }
      expect(find.text('المواقيت'), findsNothing);
      expect(find.text('Home'), findsNothing);

      // Home content: next prayer, dates and today's timetable in Arabic,
      // without repeating the Qibla card.
      expect(find.text('الظهر'), findsWidgets);
      expect(find.text('الصلاة التالية'), findsWidgets);
      expect(find.text('اليوم'), findsWidgets);
      expect(find.textContaining('الثلاثاء'), findsWidgets);
      expect(find.textContaining('ديسمبر'), findsWidgets);
      await scrollTo(tester, find.byKey(const ValueKey('prayer-time-dhuhr')));
      expect(find.byKey(const ValueKey('prayer-time-dhuhr')), findsOneWidget);
      expect(find.text('العرض الشهري'), findsOneWidget);
      expect(find.byKey(const ValueKey('qibla-quick-card')), findsNothing);

      final ctx = tester.element(key('home-scroll'));
      expect(Directionality.of(ctx), TextDirection.rtl);
      expect(Theme.of(ctx).textTheme.bodyMedium!.fontFamily, 'Amiri');
      await disposeApp(tester);
    });

    testWidgets('tapping Arabic on the language screen changes the Settings hub', (tester) async {
      final app = AppHarnessController(initialRoute: '/home');
      final harness = await app.pump(tester);

      // Go to Settings → Language → العربية.
      await tester.tap(find.text('Settings'));
      await settle(tester);
      final langTile = key('settings-language-tile');
      await scrollTo(tester, langTile);
      await tester.tap(langTile);
      await settle(tester);
      await tester.tap(key('language-option-ar'));
      await settle(tester);
      expect(storedJson(harness)['languageCode'], 'ar');

      expect(find.text('اللغة'), findsWidgets);
      expect(find.text('العربية · من اليمين إلى اليسار'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('all main tabs render on a small screen in Arabic without overflow', (tester) async {
      Future<void> scrollThrough(String reason) async {
        final vs = verticalScrollable();
        if (vs.evaluate().isEmpty) return;
        for (var i = 0; i < 6; i++) {
          await tester.drag(vs.first, const Offset(0, -300), warnIfMissed: false);
          await tester.pump(const Duration(milliseconds: 40));
          expect(tester.takeException(), isNull, reason: '$reason scroll $i');
        }
      }

      final app = AppHarnessController(
        initialRoute: '/home',
        settings: const AppSettings(languageCode: 'ar'),
        surfaceSize: const Size(320, 568),
      );
      await app.pump(tester);
      expect(tester.takeException(), isNull, reason: 'home');
      await scrollThrough('home');

      for (final label in ['القبلة', 'العبادة', 'التقويم', 'الإعدادات']) {
        await tester.tap(find.text(label).last);
        await settle(tester);
        expect(tester.takeException(), isNull, reason: label);
        await scrollThrough(label);
      }

      // Worship sections in Arabic.
      await tester.tap(find.text('العبادة').last);
      await settle(tester);
      for (final section in ['dhikr', 'duas', 'names']) {
        await tester.tap(key('worship-tab-$section'));
        await settle(tester);
        expect(tester.takeException(), isNull, reason: section);
        await scrollThrough(section);
      }
      await disposeApp(tester);
    });

    testWidgets('settings sub-pages render in Arabic on a small screen without overflow', (tester) async {
      final routes = [
        '/settings/location',
        '/settings/calculation',
        '/settings/adjustments',
        '/settings/notifications',
        '/settings/themes',
        '/settings/fonts',
        '/settings/language',
        '/settings/calendar',
        '/settings/about',
        '/settings/privacy',
        '/settings/methodology',
      ];
      for (final route in routes) {
        final app = AppHarnessController(
          initialRoute: route,
          settings: const AppSettings(languageCode: 'ar'),
          surfaceSize: const Size(320, 568),
        );
        await app.pump(tester);
        expect(tester.takeException(), isNull, reason: route);
        final vs = verticalScrollable();
        if (vs.evaluate().isNotEmpty) {
          for (var i = 0; i < 6; i++) {
            await tester.drag(vs.first, const Offset(0, -300), warnIfMissed: false);
            await tester.pump(const Duration(milliseconds: 40));
            expect(tester.takeException(), isNull, reason: '$route scroll $i');
          }
        }
        await disposeApp(tester);
      }
    });
  });
}
