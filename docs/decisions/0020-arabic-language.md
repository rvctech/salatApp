# 0020 — Language: English and Arabic (right-to-left)

## Status

Accepted. Supersedes the "English only at launch" decision in ADR 0010.

## Context

The Settings hub listed **Language** with a dialog saying Salat launched in
English and that the interface was "ready for additional languages in a future
release". The user asked for the language setting to actually offer **English
and Arabic**. Both must work fully offline, and Arabic needs a right-to-left
layout and bundled Arabic typography.

## Decision

### Language setting

- `AppLanguage` (`lib/core/l10n/app_language.dart`):
  - `english('en', 'English', 'English')` — left-to-right;
  - `arabic('ar', 'العربية', 'Arabic')` — right-to-left.
- `AppSettings.languageCode` (persisted in `salat.settings.v1` under
  `languageCode`) now only accepts `en` or `ar`; unknown/missing/non-string
  values fall back to `en`. `AppSettings.language` resolves the enum.
- `SettingsController.setLanguage(AppLanguage)` saves immediately.
- Settings hub **Language** tile shows the current language's own name
  (`English` / `العربية`) and opens `/settings/language`.
- `LanguageScreen` (`lib/features/settings/presentation/language_screen.dart`)
  has a live preview card (`language-preview-card`, samples in the chosen
  script/direction), a two-card list — English (`language-option-en`) and
  العربية (`language-option-ar`) — and an offline/Amiri note. Choosing a
  language switches the whole app instantly.

### Applying the language

- `SalatApp` watches `languageCode`, calls `setCurrentAppLanguage(language)`
  for non-widget code (painters, domain helpers) and wraps `MaterialApp.router`
  in `SalatLanguageScope` (an `InheritedWidget`).
- `MaterialApp.locale` is `Locale(language.code)` with `supportedLocales`
  `en`/`ar` and the Flutter SDK's bundled `GlobalMaterialLocalizations`,
  `GlobalWidgetsLocalizations` and `GlobalCupertinoLocalizations` delegates
  (`flutter_localizations`). These ship inside the Flutter SDK, so no network
  is involved. Material widgets (date pickers, tooltips, text selection
  menus) follow the locale, and `Directionality` flips to RTL in Arabic.
- Arabic interface text is set in bundled **Amiri** through
  `AppFontPair(displayId: kArabicFontId, bodyId: kArabicFontId)` (Amiri is
  accepted by `AppFontPair.validated` but is not listed in the Fonts picker);
  English keeps the user's chosen font pairing. `kArabicFontId = 'amiri'`.
- Bottom-navigation labels use `translateText(..., language)` directly because
  `NavigationDestination` renders its label inside Material internals.
- Tooltips, `InputDecoration` hints and custom painter text (Qibla dial
  cardinal letters) call `tr(...)`/`translateText(...)` explicitly, since they
  are not rendered by the app's `Text`.

### Translation layer

- `lib/shared/widgets/localized_text.dart` exports Material (hiding its
  `Text`) and defines a drop-in `Text` widget that translates its string via
  `translateText` while keeping every Material `Text` parameter. All
  presentation/shared/app UI files import this instead of
  `package:flutter/material.dart`, so existing `Text('English label')` calls
  (including `const Text`) render Arabic automatically and rebuild on language
  change through `SalatLanguageScope`. English renders unchanged, which keeps
  every existing English test and layout identical.
- `lib/core/l10n/arabic_strings.dart` holds the bundled Arabic catalogue:
  - `kArabicStrings`: **830** exact English → Arabic UI strings (labels,
    onboarding, settings, long-form About/Privacy/Methodology prose, prayer
    names, 17 calculation-method names/descriptions, 99 Names' meanings, 15
    dua translations, references, theme/font descriptions, validation and
    sensor messages);
  - `kArabicTemplates`: English patterns with `{0}`, `{1}`, … for strings
    carrying runtime values (city names, counts, streak lengths, clock-time
    prefixes, Qibla bearing sentences, “In N days”, name-of-the-day, etc.).
    Captured values are themselves translated before insertion, so
    `until Dhuhr` → `حتى الظهر` and `Fajr 5:10 AM` → `الفجر 5:10 ص`;
  - `kArabicTokens`: standalone-token replacements applied to otherwise
    untranslated strings — weekdays, Gregorian and Hijri months, prayer names,
    dhikr transliterations, compass letters, AM/PM, `AH`, `km`, `min`, alert
    sounds/styles, direction phrases.
  - Resolution order: exact → template → token replacement → English fallback
    (never breaks the UI). A template that changes nothing counts as a miss.
- `untranslatedCollector` is an optional debug hook used by the test harness
  (`SALAT_COLLECT=1` writes every string the UI asks to translate to
  `build/collected/`; `SALAT_LANG=ar` forces Arabic for the whole widget suite)
  to audit coverage and RTL/small-screen overflow.
- Proper nouns that have no Arabic entry (arbitrary city names, font names,
  Latin transliterations of dhikr/duas/Names) stay as-is; the common Kenya
  launch cities and Makkah/London have exact entries.
- Domain-side text that does not pass through the `Text` widget is handled
  explicitly: `TrackerDay.weekdayInitial` returns Arabic initials in Arabic;
  the Qibla dial painter translates its cardinal letters.

## Consequences

- Both languages are fully offline; no downloads, no intl `.arb` codegen step,
  no new runtime dependency (only the SDK's `flutter_localizations`).
- Arabic RTL layout is verified by widget tests on the six main tabs and all
  settings sub-pages at 320×568 with no overflows; Arabic UI text is set in
  Amiri and English keeps the user's font choice.
- New UI strings should be added to `kArabicStrings` (or a template) with
  their Arabic translation; until then they fall back to English and show up
  through the collector audit (`SALAT_COLLECT=1`).
- English behaviour, English tests and saved settings are unchanged; the
  stored JSON gains no new keys (`languageCode` already existed).
- Legacy app builds or third-party widgets rendering their own Material
  `Text` inside imported app files are not translated; in this codebase only
  Flutter's own Material internals do that, and their visible copy (tooltips,
  hints, nav labels, painter labels) is translated at the call site.
- Tests: 13 unit tests (`app_language_test.dart`) and 7 widget tests
  (`language_screen_test.dart`), raising the suite to **473** passing tests.
