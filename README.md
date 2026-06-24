# Salat Times

A beautiful, fully-featured prayer times Android app built with Flutter.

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
| Background tasks | workmanager |
| Home Widget | home_widget |
| Icons | Material Icons + custom painter (Kaaba) |
| Platform | **Android** (first target) |

## Project Structure

```
lib/
├── main.dart
├── core/
│   ├── constants/        — Colors, strings, endpoints, methods, prayer order
│   ├── providers/        — dio provider
│   ├── theme/            — App theme + fonts
│   └── utils/            — Time, qibla, prayer status, storage
├── data/
│   ├── models/           — PrayerData, LocationInfo, AppSettings, etc.
│   ├── repositories/     — Prayer, Location, Settings repositories
│   └── datasources/      — Aladhan API, Nominatim API
├── features/
│   ├── home/             — Providers, screen, views, widgets
│   ├── search/           — Search provider + screen (full-screen push)
│   ├── settings/         — Settings provider + screen (full-screen push)
│   └── notifications/    — Notification provider + service
└── widgets/
    ├── icons/            — AppIcons + PrayerIcons (Material Icons)
    ├── info_tile.dart
    ├── app_icon_button.dart
    ├── segmented_control.dart
    └── loading_indicator.dart
```

## Visual Design

- **Dark theme**: night (#04211f), gold (#e9c97f), gold-soft (#f3e2b6), cream (#f4eddd)
- **Glassmorphism**: translucent backgrounds + backdrop blur
- **Islamic pattern**: CustomPainter for khatim (8-pointed star) lattice overlay
- **Animations**: fadeUp, floaty, pulseRing, shimmer, popIn (via flutter_animate)
- **Icons**: Material Icons + rectangle-drawn Kaaba via CustomPainter

## APIs

- **Aladhan Prayer Times**: `GET /v1/timings?latitude=&longitude=&method=&school=`
- **Nominatim Search**: `GET /search?format=jsonv2&addressdetails=1&limit=6&q=`
- **Nominatim Reverse**: `GET /reverse?format=jsonv2&zoom=10&lat=&lon=`

## Build

```sh
flutter pub get
flutter build apk --debug
flutter build apk --release
```
