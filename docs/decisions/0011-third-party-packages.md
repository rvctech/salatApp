# 0011 — Third-party package review

## Status

Accepted.

## Context

`plan.md` requires checking that any added package is maintained and supports
the target Android/iOS versions, and keeping the MVP offline-first with no
paid APIs, ads, analytics or backend. Each dependency below was chosen for a
specific job and kept behind an interface where the platform is involved.

## Runtime dependencies (`pubspec.yaml`)

| Package | Version | Purpose | Offline? | Notes / licence |
| --- | --- | --- | --- | --- |
| `flutter_riverpod` | ^3.5.0 | State management / DI | yes | MIT. `NotifierProvider`, `Provider`, auto-dispose stream. |
| `go_router` | ^18.2.1 | Declarative routing, shell tabs, deep links | yes | BSD-3. `StatefulShellRoute.indexedStack`. |
| `shared_preferences` | ^2.5.6 | Settings + scheduler state | yes | BSD-3. Single JSON document. |
| `sqflite` | ^2.4.8 | Persistent prayer cache | yes | BSD-2. Lazy DB open, failures non-fatal. |
| `geolocator` | ^14.0.1 | One-time GPS fix | yes (GPS) | MIT. Only used on explicit user request. |
| `flutter_timezone` | ^5.1.1 | Device time-zone fallback | yes | BSD-3. |
| `timezone` | ^0.11.2 | IANA database, `TZDateTime` | yes | BSD-2. |
| `timezone_finder` | ^1.0.2 | IANA zone from coordinates using bundled polygons | yes | MIT. |
| `flutter_local_notifications` | ^23.2.0 | Local reminder scheduling, channels, permissions | yes | BSD-3. Requires desugaring + compileSdk 37 (see ADR 0013). |
| `share_plus` | ^13.3.1 | OS share sheet for timetables | yes | BSD-3. Behind `ShareService`. |
| `package_info_plus` | ^10.2.2 | App version for About | yes | BSD-3. Behind `appVersionProvider` with fallback. |
| `connectivity_plus` | ^7.3.2 | Offline info banner only | informational | BSD-3. Behind `ConnectivityService`; never gates features. |
| `true_compass` | ^0.0.3 | Compass headings + offline WMM declination | yes | MIT. Behind `CompassService`; young package (0.0.x) — isolated so it can be replaced. |
| `prayer_time_plus` | ^0.3.0 | Astronomical prayer-time engine | yes | MIT-style. Behind `PrayerCalculator`; validated against 10 reference fixtures. |
| `hijri` | ^3.0.1 | Umm al-Qura conversion | yes | MIT. Behind `HijriCalendarService`. |
| `cupertino_icons` | ^1.0.8 | iOS-style icon font | yes | MIT. Template default. |

`intl` was removed from the direct dependencies because all date/time
formatting is done by our own small formatters in
`lib/core/utils/formatters.dart` (which keeps output deterministic and
unit-testable without locale data).

## Dev dependencies

| Package | Purpose |
| --- | --- |
| `flutter_test` (SDK) | Unit and widget tests |
| `flutter_lints` ^6.0.0 | Static analysis rules |
| `sqflite_common_ffi` ^2.4.8 | Exercise the SQLite cache in `flutter test` |

## Data and fonts (bundled, not pub packages)

- **GeoNames** cities (CC BY 4.0) — `assets/data/cities.json.gz`; attribution
  in-app (`kGeoNamesAttribution`). Source export files are not committed; the
  generated dataset is.
- **Plus Jakarta Sans** (default body), **Space Grotesk** (default display),
  **Amiri** (Arabic), plus selectable **Inter, Poppins, Montserrat, Oswald,
  Playfair Display, Lato, Raleway, Nunito, Rubik, Bebas Neue, Playpen Sans**
  and **Patrick Hand** — SIL Open Font License 1.1. Static TTF files are
  bundled in `assets/fonts/` with their `OFL-*.txt` licence texts; the app
  never fetches fonts at runtime. See ADR 0015.

## Deliberately not used

- No analytics, crash reporting, ads, payments, subscriptions, backend SDKs
  or push services.
- No remote prayer-time API, geocoding API or remote font loading at runtime.

## Consequences

- Two packages are pre-1.0 (`true_compass`, plus `prayer_time_plus` 0.3.x);
  both sit behind our own interfaces and are covered by tests/fakes so they can
  be replaced without touching UI code.
- `prayer_time_plus` pulls in `hijri`; we also depend on `hijri` directly.
- Re-check `pub outdated` and run the full test suite before upgrading any
  package, especially the calculation engine, notifications and compass.
