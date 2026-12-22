# 0001 — Offline-first architecture

## Status

Accepted.

## Context

The brief repeatedly stresses that Salat must work without internet: prayer
times, Qibla, the Hijri calendar, city selection and reminders are core
worship tools and may be used where there is no connectivity. The user
explicitly asked for an offline app and to avoid runtime dependence on remote
services (Aladhan, Nominatim, online geocoding, remote fonts).

## Decision

- **No runtime network calls anywhere in `lib/`.** Prayer times are calculated
  on the device, the city list is bundled, time zones come from the bundled
  IANA database and timezone boundary polygons, fonts are bundled as TTF files
  and the Qibla declination model ships inside `true_compass`.
- **Network is only ever used for remote assets during development** (e.g.
  fetching reference values for tests or GeoNames source files). Those assets
  are committed to the repository and baked into the app bundle.
- `connectivity_plus` is used **only** to show honest offline banners on Home
  and in Settings. Every feature works identically whether that check reports
  online or offline; if the platform fails to answer, the app assumes online
  and stays quiet.
- Reference values captured from Aladhan during development live only in
  tests (`test/unit/prayer_calculator_test.dart`), never in the app.
- Reminders are scheduled locally with `flutter_local_notifications`; there is
  no backend, account, analytics or push service.

## Consequences

- The app is fully functional in airplane mode after install. The APK is larger
  because it carries cities, fonts, timezone boundaries and the timezone
  database (the debug APK is ~188 MB; release size is dominated by the
  Flutter engine and bundled assets).
- Any future feature must keep the offline path as the primary path. A remote
  enhancement (e.g. optional city search online) would have to degrade to the
  bundled data and be strictly opt-in.
- The calculation engine version is part of every cache key, so upgrading the
  engine invalidates stale cached days automatically (see ADR 0009).
