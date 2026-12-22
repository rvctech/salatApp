# 0010 — Scope decisions: language, tracking, saved locations, sharing

## Status

Accepted (open product decisions are recorded as provisional).

## Context

`plan.md` §19 lists open product decisions to resolve rather than silently
guess: Kenya default method (see ADR 0004), Hijri convention (ADR 0006),
adhan audio vs reminders (ADR 0007), launch languages, saved locations in the
MVP or later, and prayer tracking vs a prayer-times utility. The brief also
asks to implement select V1.1 items: monthly timetable, saved locations,
per-prayer minute adjustments, share timetable and richer Hijri events.

## Decision

- **Language: English only at launch — superseded by ADR 0020.** The first
  release shipped English copy with Arabic prayer names and Hijri month names
  shown alongside as religious text. ADR 0020 adds a complete bundled Arabic
  interface (right-to-left, Amiri) with a Settings → Language picker for
  English and العربية; `AppSettings.languageCode` now stores `en` or `ar`.
- **Prayer tracking: not in the initial scope — superseded by ADR 0018.**
  The original release was a prayer-times companion only. ADR 0018 adds an
  optional, private **Worship** tab with a Prayer Tracker (five prayers per
  day, streak, 7-day history), a Ramadan Fasting Tracker, a Dhikr counter,
  Daily Duas and the 99 Names of Allah, all stored only on the device.
- **Saved locations (V1.1): included.** Implemented as "the active location is
  stored separately; cities you switch away from are kept in a saved list (up
  to 8) for quick switching and removal". Timing and reminders always apply to
  the active location only; saved locations are not scheduled, avoiding
  duplicate reminders for cities you are not in. The list is managed in
  Location settings (`/settings/location`), and the active city appears as
  "Saved locations: N saved · names" in the Settings hub.
- **Monthly timetable (V1.1): included** as a Daily/Monthly segmented toggle
  on the Prayer Times tab. Monthly view computes the full Gregorian month
  offline for the active location/settings (`monthPrayerDaysProvider`), shows
  Gregorian day + weekday, Hijri-aware month range, prayer columns (sunrise
  optional), highlights today and the next prayer row, supports month
  navigation with a "Today" jump, and notes the calculation method, Asr and
  clock format in use.
- **Per-prayer minute adjustments (V1.1): included** in Settings →
  Prayer adjustments, ±30 minutes per prayer (including Sunrise), with a
  summary of active adjustments, per-row steppers, and "Reset all". Changes
  apply to every day and to reminder scheduling immediately.
- **Share timetable (V1.1): included** via the share button on the Prayer
  Times tab. Daily share text includes Gregorian date, Hijri date, method,
  all prayer times, Qibla bearing line and an "offline" footer. Monthly share
  text includes header (app, location, month, method, Asr, adjustment note),
  one line per day and footer. Sharing goes through `ShareService`
  (`share_plus`); failure shows a snackbar. Text generation is pure and
  unit-tested (`timetable_share.dart`).
- **Richer Hijri events (V1.1): included** — 10 events with Arabic titles,
  descriptions, "Major" badges for primary occasions, events highlighted in
  the month grid, listed for the displayed month, "Coming up next" list and
  day-detail sheet (see ADR 0006).

## Consequences

- Adding a language later means introducing localisation tooling; Arabic
  strings currently live as content constants, not translations.
- Saved-location reminders follow the active location only; users who travel
  switch the active location (Home chip or Location settings), which
  reschedules reminders for the new place.
- The V1.1 features chosen are listed in the README; anything else from the
  V1.1 list (e.g. additional languages, prayer tracking, adhan audio) remains
  out of scope for this release.
