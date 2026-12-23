import 'dart:async';

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../core/l10n/app_language.dart';
import '../core/typography/app_fonts.dart';
import '../features/notifications/application/notification_scheduler.dart';
import '../features/settings/application/settings_providers.dart';
import '../shared/widgets/localized_text.dart';
import 'router.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

/// Root widget. Owns the router, themes and the single place where reminder
/// scheduling reacts to settings/date changes and app lifecycle events.
class SalatApp extends ConsumerStatefulWidget {
  const SalatApp({super.key});

  @override
  ConsumerState<SalatApp> createState() => _SalatAppState();
}

class _SalatAppState extends ConsumerState<SalatApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Reconcile the schedule once at startup (also covers days passing while
    // the app was closed and boot reschedules).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncReminders(force: true);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // The day may have rolled over or the user may have changed the system
      // notification permission while away.
      _syncReminders(force: true);
    }
  }

  void _syncReminders({bool force = false}) {
    // Scheduling failures are handled inside the scheduler and must never
    // break the UI.
    unawaited(ref.read(notificationSchedulerProvider).sync(force: force));
  }

  @override
  Widget build(BuildContext context) {
    // The scheduler reacts to new settings or a new local date. Because the
    // provider only exposes (settings, date), this listener does not fire
    // every second.
    ref.listen<NotificationInputs>(notificationInputsProvider, (
      previous,
      next,
    ) {
      if (previous != next) _syncReminders();
    });

    final themePreference = ref.watch(themePreferenceProvider);
    final fontPair = ref.watch(fontPairProvider);
    final language = AppLanguage.fromCode(
      ref.watch(settingsControllerProvider.select((s) => s.languageCode)),
    );
    final router = ref.watch(routerProvider);

    // Plain functions (prayer names, date formatting, painters) read the
    // active language from this global; widgets use [SalatLanguageScope].
    setCurrentAppLanguage(language);

    // Arabic interface text is set in bundled Amiri, whatever Latin font is
    // selected for English. English keeps the user's chosen font pairing.
    final effectiveFonts = language.isArabic
        ? const AppFontPair(displayId: kArabicFontId, bodyId: kArabicFontId)
        : fontPair;

    // System follows the device: Light in light mode, Teal Night in dark mode.
    // A named theme is used as-is and forces the matching Material brightness.
    ThemeData themeFor({required bool systemIsDark}) {
      final resolved = themePreference.resolve(systemIsDark: systemIsDark);
      return AppTheme.forPalette(
        SalatPalettes.resolve(resolved.name, fallbackDark: systemIsDark),
        fonts: effectiveFonts,
      );
    }

    final themeMode = themePreference.isSystem
        ? ThemeMode.system
        : (themePreference.isLight ? ThemeMode.light : ThemeMode.dark);

    return SalatLanguageScope(
      language: language,
      child: MaterialApp.router(
        title: kAppName,
        debugShowCheckedModeBanner: false,
        locale: Locale(language.code),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: themeFor(systemIsDark: false),
        darkTheme: themeFor(systemIsDark: true),
        themeMode: themeMode,
        routerConfig: router,
        builder: (context, child) {
          // Allow system accessibility text scaling up to 2x; layouts are
          // built to wrap/scroll rather than clip at large scales.
          final media = MediaQuery.of(context);
          return MediaQuery(
            data: media.copyWith(
              textScaler: media.textScaler.clamp(
                minScaleFactor: 0.9,
                maxScaleFactor: 2.0,
              ),
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}
