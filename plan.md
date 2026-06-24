# Salat Times — Flutter App Plan

A beautiful, fully-featured prayer times Android app inspired by the `salat-times-web-application` React project.

## Tech Stack

| Layer | Choice |
|-------|--------|
| Framework | Flutter 3.x (Dart 3.x) |
| State | Riverpod 2.x |
| Network | dio |
| Persistence | shared_preferences |
| Location | geolocator |
| Compass | flutter_compass |
| Animations | flutter_animate |
| Fonts | google_fonts (Space Grotesk, Plus Jakarta Sans, Amiri) |
| Notifications | flutter_local_notifications |
| Home Widget | home_widget |
| Platform | **Android** (first target) |

## Features

- **📍 Location** — GPS auto-detect or city search with Nominatim autocomplete + popular cities
- **⏱ Live countdown** — timezone-aware next-prayer countdown with progress bar
- **🃏 Prayer grid** — Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha with English + Arabic names, custom icons, NEXT/NOW/SOON status
- **🌙 Hijri & Gregorian dates** + live local clock
- **🧭 Qibla compass** — bearing in °, distance to Makkah, optional live device orientation compass
- **⚙️ Settings** — 11 calculation methods, Asr school (Shafi/Hanafi), 12/24-hour format; persisted
- **💾 Offline cache** — last prayer times available without internet
- **🔔 Prayer notifications** — local notifications at each prayer time
- **🏠 Home widget** — Android home screen widget showing next prayer
- **🔒 Privacy** — all data stays on-device

## Project Structure

```
salat_app/
├── lib/
│   ├── main.dart
│   ├── core/
│   │   ├── constants/
│   │   │   ├── api_endpoints.dart
│   │   │   ├── calculation_methods.dart
│   │   │   ├── prayer_order.dart
│   │   │   ├── app_colors.dart
│   │   │   └── app_strings.dart
│   │   ├── providers/
│   │   │   └── dio_provider.dart
│   │   ├── theme/
│   │   │   └── app_theme.dart
│   │   └── utils/
│   │       ├── time_utils.dart
│   │       ├── qibla_utils.dart
│   │       ├── prayer_status.dart
│   │       └── storage.dart
│   ├── data/
│   │   ├── models/
│   │   │   ├── prayer_data.dart
│   │   │   ├── location_info.dart
│   │   │   ├── place_suggestion.dart
│   │   │   ├── app_settings.dart
│   │   │   └── calculation_method.dart
│   │   ├── repositories/
│   │   │   ├── prayer_repository.dart
│   │   │   ├── location_repository.dart
│   │   │   └── settings_repository.dart
│   │   └── datasources/
│   │       ├── aladhan_api.dart
│   │       └── nominatim_api.dart
│   ├── features/
│   │   ├── home/
│   │   │   ├── providers/
│   │   │   │   ├── clock_provider.dart
│   │   │   │   ├── location_provider.dart
│   │   │   │   └── prayer_provider.dart
│   │   │   ├── screens/
│   │   │   │   └── home_screen.dart
│   │   │   ├── views/
│   │   │   │   ├── welcome_view.dart
│   │   │   │   ├── results_view.dart
│   │   │   │   └── error_view.dart
│   │   │   └── widgets/
│   │   │       ├── location_bar.dart
│   │   │       ├── next_prayer_card.dart
│   │   │       ├── prayer_grid.dart
│   │   │       ├── prayer_card.dart
│   │   │       ├── qibla_compass.dart
│   │   │       └── islamic_background.dart
│   │   ├── search/
│   │   │   ├── providers/
│   │   │   │   └── search_provider.dart
│   │   │   ├── screens/
│   │   │   │   └── search_screen.dart
│   │   │   └── widgets/
│   │   │       (inline in search_screen)
│   │   ├── settings/
│   │   │   ├── providers/
│   │   │   │   └── settings_provider.dart
│   │   │   ├── screens/
│   │   │   │   └── settings_screen.dart
│   │   │   └── widgets/
│   │   │       (inline in settings_screen)
│   │   └── notifications/
│   │       ├── providers/
│   │       │   └── notification_provider.dart
│   │       └── service/
│   │           └── notification_service.dart
│   ├── widgets/
│   │   ├── icons/
│   │   │   ├── app_icons.dart
│   │   │   └── prayer_icons.dart
│   │   ├── app_icon_button.dart
│   │   ├── info_tile.dart
│   │   ├── segmented_control.dart
│   │   └── loading_indicator.dart
│   └── l10n/                  (future — intl translations)
├── test/
│   └── widget_test.dart
├── pubspec.yaml
├── analysis_options.yaml
└── plan.md
```

## Visual Design

- **Dark theme**: night (#04211f), gold (#e9c97f), gold-soft (#f3e2b6), cream (#f4eddd), teal (#1d8a82)
- **Glassmorphism**: translucent backgrounds + backdrop blur
- **Islamic pattern**: CustomPainter for khatim (8-pointed star) lattice overlay
- **Animations**: fadeUp, floaty, pulseRing, shimmer, popIn (via flutter_animate)
- **Icons**: Material Icons (replaced custom SVG path parser after rendering issues; Kaaba drawn via direct CustomPainter)
- **Layout**: Single scrollable home screen → full-screen Search and Settings

## Completed Work

### Phase 1 — Foundation ✅
- `flutter create salat_app`
- All dependencies in pubspec.yaml
- analysis_options.yaml configured
- Theme, color constants, app strings, font setup
- All data models

### Phase 2 — Core Logic + API ✅
- Time utilities (parseHM, formatHM, zonedNowMs, countdown, getStatus)
- Qibla math (qiblaBearing, haversineKm)
- Aladhan API client (fetchTimings)
- Nominatim API client (searchPlaces, reverseGeocode)
- SharedPreferences wrapper (storage)

### Phase 3 — State + Caching + Notifications ✅
- Riverpod providers: ClockProvider, LocationProvider, PrayerProvider, SettingsProvider, SearchProvider
- Offline caching (cache last prayer data, load on startup)
- NotificationService (local notifications scaffold)
- Wire up providers to auto-fetch on location/settings change

### Phase 4 — UI Widgets ✅
- Custom icons (all SVG prayers + UI icons as Flutter widgets)
- IslamicBackground (CustomPainter pattern + gradient + twinkling stars)
- LocationBar, NextPrayerCard, PrayerCard, PrayerGrid
- QiblaCompass (dial, needle, cardinal markings, live compass)
- Shared widgets: AppIconButton, InfoTile, SegmentedControl, LoadingIndicator

### Phase 5 — Screens ✅
- HomeScreen with WelcomeView / ResultsView / ErrorView
- SearchScreen (full-screen, debounced input, suggestions, quick cities)
- SettingsScreen (calculation method dropdown, school/format segmented controls)
- Navigation: Home → Search (push), Home → Settings (push)

### Phase 6 — Home Widget + Notifications ✅
- Android home widget (`SalatWidgetProvider.kt`, layout, info XML)
- Dart-side `HomeWidgetService` to push prayer data (name, time, countdown) to native widget
- Widget registered in `AndroidManifest.xml` with `APPWIDGET_UPDATE` / `APPWIDGET_UPDATE_OPTIONS` intents
- `RECEIVE_BOOT_COMPLETED` permission + `HomeWidgetBackgroundService` for after-reboot updates
- Notification scheduling via `workmanager` periodic task (15-min interval)
- `@pragma('vm:entry-point')` callback checks cached timings vs current time and fires local notifications
- Auto-schedule on app startup, permission request on first data load

### Phase 7 — Polish ✅
- Runtime location permission request (`Geolocator.requestPermission`) with `denied` / `deniedForever` handling
- "Open Settings" button (opens app settings via `Geolocator.openAppSettings`) when permission permanently denied
- Notification permission request on first successful prayer fetch
- RTL `textDirection` on all Arabic text (Bismillah, app Arabic name, prayer Arabic names)
- Native splash screen via `flutter_native_splash` (dark teal background)
- App launcher icons via `flutter_launcher_icons` (Android adaptive icons)
- Performance: consolidated 34 individual `AnimationController`s into one shared controller for star twinkle
- Error fallback: cached prayer data persists when API call fails
- Specific user-facing error messages for permission, timeout, unavailable cases

## API Reference

- **Aladhan Prayer Times**: `GET https://api.aladhan.com/v1/timings?latitude={lat}&longitude={lon}&method={id}&school={0|1}`
- **Nominatim Search**: `GET https://nominatim.openstreetmap.org/search?format=jsonv2&addressdetails=1&limit=6&q={query}`
- **Nominatim Reverse**: `GET https://nominatim.openstreetmap.org/reverse?format=jsonv2&zoom=10&lat={lat}&lon={lon}`
