# Salat — offline prayer companion

Salat is a Flutter app for Android and iOS that helps Muslims keep up with
their prayers **without needing an internet connection or an account**:
prayer times calculated on-device, a Qibla compass, an Islamic (Hijri)
calendar and local prayer reminders.

It implements the brief in [`plan.md`](plan.md) plus selected V1.1 features:
monthly timetable, saved locations, per-prayer minute adjustments, share
timetable and richer Hijri occasions.

## Highlights

- **Works fully offline** — on-device astronomical calculation, bundled city
  list (31,823 cities, 252 countries), 15 bundled font families, bundled
  timezone data and offline Qibla declination. No backend, analytics, ads or
  accounts.
- **Themes (9 colour palettes from the reference site)** — Teal Night
  (default dark look), Light, Midnight Blue, Desert Sand, Royal Purple,
  Emerald Dawn, Ocean Blue, Rose Gold and Frost, plus System (follows your
  device: Light in light mode, Teal Night in dark mode). Settings → Themes
  shows a live preview and swatch cards rendered in each theme's own colours;
  tapping one re-themes the whole app instantly and persists the choice.
- **Fonts** — one uniform list under Settings → Fonts: keep the default
  **Salat Signature** pairing (Space Grotesk + Plus Jakarta Sans) or pick a
  single font for the whole app — Inter, Poppins, Montserrat, Oswald, Playfair
  Display, Lato, Raleway, Nunito, Rubik, Bebas Neue, Playpen Sans or Patrick
  Hand. The chosen font applies everywhere (titles, times, body and labels);
  Arabic always stays in Amiri. Everything is bundled — no font downloads.
- **Language — English and العربية** — Settings → Language offers English and
  Arabic with a live preview. Choosing Arabic switches the whole interface
  instantly to right-to-left Arabic, set in bundled Amiri; prayer times,
  Qibla, calendar, reminders and Worship all work the same in both
  languages. Both catalogues are compiled into the app — nothing is
  downloaded and no network is used.
- **Prayer times** — 17 calculation conventions, Standard/Hanafi Asr,
  high-latitude rules, ±30 min per-prayer adjustments, 12/24-hour clock,
  Sunrise shown separately as "not a salah".
- **Home** — the location chip at the top (shown with a **Default** pill
  while the provisional Nairobi default is active — no extra info banner),
  Gregorian + Hijri date, the next-prayer hero card with live countdown and
  progress, **today's prayer timetable** (all five prayers plus Sunrise,
  next/passed highlighting, adjustment hints) with a **Monthly view**
  button, and a calculation-method shortcut. The Qibla compass lives only
  in the Qibla tab.
- **Prayer Times page** — opened from Home's **Monthly view** (pushed above
  the tabs, no bottom bar, back button) or `/times`: daily and monthly
  segments, monthly table (offline, month navigation, Hijri month range),
  full calculation summary with Change/Edit shortcuts, and native sharing
  of daily or monthly timetables as text.
- **Five-tab bottom bar** — Home · Qibla · Worship · Calendar · Settings.
  There is no separate Times tab: prayer times live on Home. On any tab
  other than Home, the Android back button / back gesture returns to Home
  instead of exiting the app; pushed pages pop to their parent first, and
  only back on Home exits.
- **Qibla** — great-circle bearing and distance to the Kaaba, live true-north
  compass with heading/turn instructions, calibration guidance, and a
  compass-free north-up fallback when no sensor is available or permitted.
  When the compass is live and you turn to face the Qibla, the phone
  **vibrates once and plays a soft ping** (it re-arms after turning away).
- **Worship tab** — mirroring the reference site's extra tabs: **Prayer
  Tracker** (tap the five daily prayers, see progress, streak and the last 7
  days; a **Ramadan Fasting Tracker** appears automatically during Ramadan),
  **Dhikr Counter** (six phrases, preset/custom targets, persistent counts,
  today's total and a chime at target), **Daily Duas** (15 duas with occasion
  filters and search) and **99 Names of Allah** (name of the day, search, show
  all 99). Everything is bundled offline and stored only on the device.
- **Islamic calendar** — Umm al-Qura month grid with Hijri day numbers,
  adjustable Hijri date (−2..+2 days), 10 curated occasions with Arabic
  titles and descriptions, "coming up next", and a day-detail sheet.
- **Prayer reminders** — local notifications per prayer, at prayer time or
  5/10/15/30/60 minutes before, sound/vibrate/silent styles, **alert sound
  choice: Ping, Short adhan ("Allahu akbar, Allahu akbar" only) or Full
  adhan** with previews, test notification, 10-day rolling horizon (≤ 50
  pending), deterministic IDs and cancel-all-then-reschedule so refreshes never
  duplicate reminders.
- **Location — manual city or GPS** — tapping the location on Home asks
  whether to use a one-time GPS fix or choose a city from the offline list
  (onboarding and Location settings offer the same two choices); saved
  locations for quick switching; the provisional default (Nairobi, Kenya) is
  marked with a **Default** pill on the Home location chip, never presented
  as detected position.
- **Settings** — themes (System + 9 colour themes), fonts, language (English /
  العربية), time format, week start, calculation method/Asr/high-latitude rule, adjustments,
  Sunrise visibility, Hijri offset, reminders, saved locations, plus About,
  Methodology and Privacy pages explaining how everything works and which data
  is used.

Technical decisions are recorded in [`docs/decisions/`](docs/decisions/README.md).

## Requirements

- Flutter 3.44+ (Dart 3.12+)
- Android SDK with platform 37 and a JDK 17+ for Android builds
- macOS with Xcode + CocoaPods for iOS builds (not possible on Windows/Linux)
- Node.js only if you want to regenerate the bundled city dataset

## Getting started

```powershell
flutter pub get
flutter run                 # on a connected device/emulator
```

Other useful commands:

```powershell
flutter analyze             # static analysis (lib + test)
flutter test                # 483 unit + widget tests
flutter test --reporter expanded
flutter build apk --debug   # debug APK
flutter build apk --release # release APK (see signing note below)
flutter build appbundle --release
```

### Android notes

- `android/settings.gradle.kts` uses Android Gradle Plugin **9.1.1** and
  `gradle-wrapper.properties` uses Gradle **9.3.1** — required by
  `flutter_local_notifications` 23.x / AndroidX Core 1.19.
- Core library desugaring (`desugar_jdk_libs:2.1.4`) and `compileSdk = 37`
  are configured in `android/app/build.gradle.kts`.
- If a Gradle/Kotlin build cache error appears after upgrading plugins, run
  `flutter clean` and rebuild.
- Release builds currently use the template's debug signing config; add your
  own keystore in `android/app/build.gradle.kts` before distributing.

### iOS notes

- `ios/Runner/Info.plist` declares the location usage description and
  `ITSAppUsesNonExemptEncryption=false`. The Podfile is generated on the first
  `pod install` / `flutter build ios` on macOS.
- iOS was not buildable in the Windows development environment; run
  `flutter build ios --no-codesign` and device QA on a Mac before release.

## Offline behaviour

| Data | Where it lives | How it is updated |
| --- | --- | --- |
| Prayer times | Computed on-device with `prayer_time_plus`, cached in memory + SQLite (`salat_cache_v1.db`) | Recomputed automatically; cache key includes date, coordinates, time zone, method, Asr, high-latitude rule, adjustments, country and engine version |
| Cities | `assets/data/cities.json.gz` (GeoNames, CC BY 4.0) | Rebuilt only during development with `tool/build_cities.mjs` |
| Time zones | `timezone` IANA database + `timezone_finder` boundary polygons | Shipped in the app |
| Fonts | 14 bundled Latin families + Amiri (OFL 1.1) as static TTFs in `assets/fonts/` | Shipped in the app; chosen in Settings → Fonts (one uniform font, or the default Salat Signature pairing); the Arabic interface is always set in Amiri |
| Language | English + Arabic catalogue in `lib/core/l10n/arabic_strings.dart` (830 exact entries, templates and token rules); `flutter_localizations` from the Flutter SDK | Shipped with the app; switched in Settings → Language (English / العربية) |
| Qibla | Great-circle math in `lib/core/utils/qibla.dart`; declination from `true_compass`'s bundled WMM | No update needed |
| Settings, saved locations | `SharedPreferences` JSON (`salat.settings.v1`) | Written on every change |
| Reminders | OS local notifications scheduled for the next 10 days; state recorded in SharedPreferences | Refreshed on startup, on settings/day change, on resume, and by the Android boot receiver |
| Alert sounds | `assets/sounds/{ping.wav,chime.wav,adhan_short.mp3,adhan_full.mp3,adhan_beautiful_*.mp3,adhan_sabah_*.mp3}` (in-app playback); copies in `android/app/src/main/res/raw/` and `ios/Runner/*.caf|*.wav` for notifications. Three adhan voices (Settings → Prayer reminders → Adhan voice): Classic (default), Beautiful Adhan (CC0), Sabah Fakhry (public domain) — each with its own short (opening takbir) and full clip | Shipped with the app (generated by `tool/build_sounds.py`); see `assets/sounds/SOURCES.txt` |
| Worship data | 6 dhikr phrases, 15 duas, 99 Names bundled in Dart; tracker, fasting and dhikr progress in `SharedPreferences` (`salat.track.*`, `salat.fast.*`, `salat.dhikr.*`) | Written as you tap; only on this device |

Connectivity is used **only** to show an informational offline banner on Home
and in Settings. Turning off the network never disables a feature.

### Rebuilding the city dataset (optional)

```powershell
# download cities15000.txt, admin1CodesASCII.txt and countryInfo.txt from
# https://download.geonames.org/export/dump/ into a folder, then:
node tool/build_cities.mjs <path-to-geonames-directory>
```

This rewrites `assets/data/cities.json.gz`. GeoNames data is licensed under
CC BY 4.0; the attribution is shown in the city picker, Location settings,
About and Privacy screens (`kGeoNamesAttribution`).

## Project structure

```
lib/
  main.dart                 bootstrap (timezone DB, preferences, notifications)
  app/                      SalatApp, router, bottom-nav shell, theme
  core/                     constants, providers, services, formatters, Qibla/angle math,
                            l10n/ (AppLanguage, Arabic catalogue), typography/app_fonts.dart
                            (bundled font catalog + Fonts picker)
  features/
    splash/ onboarding/ home/
    location/               device location, offline CityRepository, city picker UI
    prayer_times/           domain/ (pure calculation), data/ (service + cache), application/, presentation/
    notifications/          reminder plan (pure), NotificationService, NotificationScheduler
    qibla/                  CompassService, providers, screen + CustomPainter dial (ping + vibration on alignment)
    worship/                Prayer Tracker (+ Ramadan fasting), Dhikr counter, Duas, 99 Names
    islamic_calendar/       HijriCalendarService + calendar UI
    settings/               AppSettings, repository, controller, settings screens (incl. Themes, Fonts, Language)
  shared/                   SavedLocation, City, shared widgets (incl. localized_text.dart — Arabic-aware Text)
assets/
  data/cities.json.gz       bundled GeoNames dataset
  fonts/                    bundled TTFs (15 families) + OFL-*.txt licence texts
  icon/                     app-icon masters (1024px) used to build platform icons
  sounds/                   ping.wav, chime.wav, adhan_short.mp3, adhan_full.mp3
ios/Runner/                 ping.wav, adhan_short.caf, adhan_full.caf (notification sounds)
test/
  unit/                     calculation, dates, cache, reminders, settings, languages, cities, themes, fonts, icons, sounds, worship
  widget/                   full-app widget tests per feature
  support/app_harness.dart  shared test harness (fakes for time, services, sounds, haptics, storage)
tool/build_cities.mjs       offline city dataset generator
tool/build_app_icon.py      launcher icon generator (Android adaptive/legacy/round/monochrome + iOS)
tool/build_sounds.py        alert-sound generator (ping/chime synthesis, short adhan trim, CAF export)
docs/decisions/             architecture & product decision records
docs/manual-qa-checklist.md device QA checklist
```

### Rebuilding icons or sounds (optional)

```powershell
python tool/build_app_icon.py                                   # needs Pillow
python tool/build_sounds.py <path-to-reference-adhan.mp3>       # needs Pillow-free stdlib + ffmpeg (imageio_ffmpeg)
```

### Extending or replacing parts

- **Calculation engine** — implement `PrayerCalculator` and override
  `prayerCalculatorProvider`. `engineVersion` is part of every cache key.
- **Platform integrations** — notifications, location, compass, sharing,
  connectivity, sound playback and haptics sit behind interfaces
  (`NotificationService`, `LocationService`, `CompassService`,
  `ShareService`, `ConnectivityService`, `SoundService`, `HapticsService`)
  and provider overrides; tests replace all of them.
- **Settings** — add a field to `AppSettings` (with JSON fallback handling),
  a setter on `SettingsController`, and a control on the Settings screen.

## Testing

- `flutter analyze` → no issues (lib + tests).
- `flutter test` → **483 passing tests**:
  - unit tests for the calculation engine against Aladhan reference fixtures
    (±2 min, ±3 min Dhuhr), Qibla/angle math, Hijri offsets/events, next-prayer
    logic, cache keys/LRU/SQLite (via `sqflite_common_ffi`), reminder plans
    and IDs, scheduler behaviour with a fake notification service, settings
    persistence/corruption handling, city search/nearest, device-location
    controller, share text, core utilities, bundled font catalog and uniform
    font picker settings, the nine colour palettes with WCAG contrast
    checks, theme preference migration, launcher-icon assets and project
    references, sound assets (short vs full adhan, Android raw copies, iOS CAF
    bundle), worship data/store/controllers (streaks, Ramadan range, dhikr
    target chime), alert-sound settings, Android notification-resource keep
    rules (`keep.xml` regression guard) and the language layer
    (`AppLanguage`, Arabic exact/template/token translation, fallback and
    collector, language persistence);
  - widget tests that boot the real app with a harness
    (`test/support/app_harness.dart`) covering Home (next-prayer hero,
    today's timetable, Monthly view pushing the Prayer Times page, no Qibla
    card, no default-location banner, five-tab bar, GPS / manual location
    chooser), onboarding/splash, Prayer Times daily+monthly+share, Qibla
    states (including vibration + ping alignment
    feedback), Calendar, Settings hub and sub-pages, Location settings,
    Notification settings (including alert sound previews and automatic
    permission re-check on app resume), Themes (live
    preview, System + nine swatch cards, app-wide propagation), Fonts (live
    preview, one uniform list, default Salat Signature pairing, app-wide
    propagation), system back navigation (tab → Home, pushed page → parent,
    Arabic RTL), Language (live preview, English/العربية switch, RTL, Amiri,
    persistence and Arabic small-screen passes over every tab and settings
    sub-page) and the Worship tab (Tracker, Fasting Tracker, Dhikr, Duas,
    99 Names).
- Not covered by automation (needs hardware/OS/macOS): real notification
  delivery, permission dialogs, reboot rescheduling, physical compass
  behaviour, GPS, iOS builds. See
  [`docs/manual-qa-checklist.md`](docs/manual-qa-checklist.md).

## Current defaults (provisional)

| Setting | Default |
| --- | --- |
| Location | Nairobi, Kenya — labelled as starting default |
| Calculation method | Muslim World League (Fajr 18°, Isha 17°) — provisional for Kenya launch |
| Asr | Standard (Shafi'i, Maliki, Hanbali) |
| High-latitude rule | Automatic (recommended) |
| Adjustments | All 0 |
| Hijri calendar | Umm al-Qura, 0 adjustment (±2 available) |
| Themes | System — follows the device (Light in light mode, Teal Night in dark mode). Named themes: Teal Night, Light, Midnight Blue, Desert Sand, Royal Purple, Emerald Dawn, Ocean Blue, Rose Gold, Frost |
| Fonts | Salat Signature — Space Grotesk (display) + Plus Jakarta Sans (body), or any one bundled font for the whole app; Arabic always Amiri |
| Time format | 12-hour |
| Week start | Monday |
| Show Sunrise | On |
| Notifications | Off until the user grants permission and enables |
| Per-prayer reminders | All 5 enabled, at prayer time, sound (once globally enabled) |
| Alert sound | Ping (options: Short adhan – "Allahu akbar, Allahu akbar" only; Full adhan) |
| Qibla alignment feedback | Vibrate + soft ping once when facing the Qibla (live compass only) |
| Language | English (Settings → Language switches to العربية, right-to-left, set in Amiri) |

## Open product decisions

These were resolved provisionally for this release and should be confirmed
before a public launch:

1. **Kenya default calculation method** — Muslim World League is used and
   clearly labelled provisional in-app; confirm with local scholars/community.
   (ADR 0004)
2. **Hijri convention** — Umm al-Qura with ±2 day user adjustment; local
   moon-sighting may differ and is disclosed in-app. (ADR 0006)
3. **Alert sound** — reminders use a chosen sound: Ping, Short adhan (opening
   takbir only) or Full adhan, all bundled offline; no separate in-app adhan
   player. (ADR 0017; supersedes the earlier reminders-only note in ADR 0007)
4. **Language** — English and Arabic are both available and fully offline;
   Arabic is a complete right-to-left interface in bundled Amiri. (ADR 0020,
   supersedes the English-only note in ADR 0010)
5. **Saved locations** — included as quick-switch list (max 8); reminders
   always follow the active location. (ADR 0010)
6. **Prayer tracking** — included as a private, optional Worship tab (Prayer
   Tracker + Ramadan Fasting Tracker, Dhikr, Duas, 99 Names). (ADR 0018;
   supersedes the earlier out-of-scope note in ADR 0010)

## Attribution & licences

- Prayer times engine: `prayer_time_plus` (open source, bundled).
- City data: GeoNames, CC BY 4.0.
- Worship content (dhikr phrases, duas, 99 Names) and the Classic adhan
  recording follow the Salat reference site (`salat-web-three.vercel.app`) and
  are bundled for offline use; dua references are as provided there. The
  alternative adhan voices are "Beautiful adhan.ogg" by Adam-synagda (CC0,
  Wikimedia Commons) and "Call to prayer by Sabah Fakhry" (public domain,
  Wikimedia Commons), trimmed/loudness-matched by `tool/build_sounds.py`
  (see `assets/sounds/SOURCES.txt`).
- Fonts: Plus Jakarta Sans, Space Grotesk, Inter, Poppins, Montserrat,
  Oswald, Playfair Display, Lato, Raleway, Nunito, Rubik, Bebas Neue, Playpen
  Sans, Patrick Hand and Amiri — SIL Open Font License 1.1 (licence texts in
  `assets/fonts/OFL-*.txt`, also reachable via Settings → About →
  Third-party licences).
- Flutter packages and their licences are listed in
  `docs/decisions/0011-third-party-packages.md` and the in-app licence page.

## Status & known gaps

- Android builds verified in this environment: debug APK and release APK
  (**82.9 MB** single universal APK including all 15 font families, adhan
  recordings and `audioplayers`; `--split-per-abi` will be smaller). iOS requires
  macOS/Xcode and has not been built here — the iOS icons, launch colour and
  notification sounds (`ping.wav`, `adhan_short.caf`, `adhan_full.caf`) are in
  place but still need a Mac build and device test.
- Launcher icon: branded gold crescent + star on deep teal, generated by
  `tool/build_app_icon.py` — Android legacy/round, adaptive (gradient
  background + foreground + Android 13 monochrome layer) and the full iOS
  AppIcon set. Launch windows use the dark teal brand colour on Android 12+
  and iOS.
- Release builds use the template debug signing config until a keystore is
  added. The release resource shrinker strips resources referenced only by
  name at runtime, so `android/app/src/main/res/raw/keep.xml` explicitly
  keeps the notification status icon and the three alert sounds; without it
  notification initialization fails in release APKs (ADR 0022).
- Device-dependent behaviour (notification delivery and custom sounds, exact
  alarms, compass alignment feedback, GPS, OEM battery policies) still needs
  the manual QA pass in
  [`docs/manual-qa-checklist.md`](docs/manual-qa-checklist.md) before store
  submission.
