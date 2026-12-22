# Architecture & product decisions

Salat is an offline-first prayer companion. These records capture the
technical and product decisions taken while implementing `plan.md`, so future
contributors can see *why* things are the way they are and what is still
provisional.

| ADR | Decision |
| --- | --- |
| [0001](0001-offline-first-architecture.md) | Offline-first architecture; no runtime network dependency |
| [0002](0002-app-structure-state-and-routing.md) | Feature-first layout, Riverpod state, GoRouter navigation |
| [0003](0003-prayer-calculation-engine.md) | `prayer_time_plus` wrapped in our own `PrayerCalculator` |
| [0004](0004-kenya-default-calculation-method.md) | Provisional Kenya default: Muslim World League |
| [0005](0005-location-and-cities.md) | One-time device location + bundled GeoNames city dataset |
| [0006](0006-hijri-calendar.md) | Umm al-Qura Hijri calendar with ±2 day adjustment |
| [0007](0007-prayer-reminders.md) | Local reminders (not adhan audio), deduplicated scheduling |
| [0008](0008-qibla-compass.md) | True-north Qibla compass with fallback and calibration |
| [0009](0009-storage-and-caching.md) | SharedPreferences settings + SQLite prayer cache with full-input keys |
| [0010](0010-scope-and-v1-1-features.md) | Scope: English only, no prayer tracking, saved locations, share |
| [0011](0011-third-party-packages.md) | Package review, licences and why each dependency is used |
| [0012](0012-testing-strategy.md) | Unit + widget tests; what is covered and what needs a device |
| [0013](0013-platform-and-build-configuration.md) | Android/iOS platform configuration and build notes |
| [0014](0014-visual-design.md) | Visual direction derived from the reference site |
| [0015](0015-fonts-and-font-themes.md) | Bundled fonts (Inter, Poppins, Playfair, …) and selectable font themes |
| [0016](0016-colour-themes.md) | Nine colour themes from the reference site (Teal Night, Light, Midnight Blue, …) |
| [0017](0017-alert-sounds-and-qibla-feedback.md) | Alert sounds (ping, short adhan, full adhan) and Qibla alignment vibration + ping |
| [0018](0018-worship-features.md) | Worship tab: Prayer Tracker (+ Ramadan Fasting), Dhikr counter, Duas, 99 Names |
| [0019](0019-location-manual-or-gps.md) | Location: explicit manual city or GPS choice from Home too |
| [0020](0020-arabic-language.md) | Language: English and Arabic (right-to-left, bundled Amiri, offline catalogue) |
| [0021](0021-home-dashboard-without-duplicates.md) | Focused Home dashboard — no duplicate prayer-times list or Qibla card |
| [0022](0022-release-notification-resources.md) | Release builds keep notification icon/sounds (`keep.xml`) and re-check permission on resume |
| [0023](0023-five-tab-shell-times-on-home.md) | Five-tab bottom bar (no Times tab), prayer times on Home, no default-location banner |
| [0024](0024-back-to-home-from-tabs.md) | System back from any non-Home tab returns to Home instead of exiting |

## Related documents

- [`../manual-qa-checklist.md`](../manual-qa-checklist.md) — checks that need
  a physical device, emulator notifications and platform permissions.
- [`../../plan.md`](../../plan.md) — the original product brief.
- [`../../README.md`](../../README.md) — setup, build and test commands.
