# 0021 — Focused Home dashboard: no duplicate prayer times or Qibla card

## Status

Superseded in part by ADR 0023: the Times tab was removed and today's
timetable returned to Home, so the timetable-removal decision here no longer
applies. The removal of the Qibla quick card from Home still stands. Historic
record below.

Accepted. Supersedes the Home parts of ADR 0014 (key screens) and ADR 0005
(Home quick Qibla shortcut); amends ADR 0019 (Home still owns the location
chooser).

## Context

The Home dashboard repeated two of the six bottom-bar destinations:

- it rendered **today's full prayer timetable** ("Today's prayer times" with
  every prayer row and Sunrise, plus a "Monthly view" button) — the same
  timetable that the **Times** tab shows (and more, since Times also has the
  monthly table and sharing);
- it rendered a **Qibla direction** quick card with bearing/distance — the same
  information the **Qibla** tab owns (compass dial, bearing, guidance).

User feedback: *"In the home screen we have prayer times, in the bottom navbar
we also have prayer times. In the home screen we have qibla direction, we have
also qibla direction in the bottom app bar."*

## Decision

Home is now a focused dashboard with no duplicated tabs:

- **Kept on Home**
  - brand header, location chip (opens the GPS / manual city chooser,
    unchanged — ADR 0019), Gregorian + Hijri date block;
  - default-location and offline notices;
  - the **Next prayer** hero card (prayer name, clock time, live countdown,
    progress, previous/next prayer labels) — unique to Home;
  - the calculation-method card (shortcut to Settings → Calculation) and the
    "Calculated on this device · works offline" footer.
- **Removed from Home**
  - the "Today's prayer times" section, the prayer/Sunrise rows and the
    "Monthly view" button (`_buildTimetable`, `PrayerTimeRow`/`SunriseInfoRow`
    usage);
  - the Qibla quick card (`qibla-quick-card`, `_QiblaQuickCard`).
- **Single sources of truth**
  - daily timetable + monthly table + share → **Times** tab;
  - Qibla bearing/distance/compass → **Qibla** tab;
  - switching is done through the bottom navigation bar only.
- Home still watches `todayPrayerDayProvider` for its loading / error / retry
  states (a calculation failure is surfaced on Home exactly as before); the
  `nextPrayerProvider` already folds in adjustments and the Asr choice, so the
  hero card still reflects Settings changes immediately.

## Consequences

- Home is shorter and nothing is duplicated between tabs; every function
  remains reachable: timetable/times in **Times**, compass in **Qibla**.
- `home_screen_test.dart` now asserts the timetable keys and Qibla card are
  **absent** from Home and that the Times/Qibla tabs provide them; fonts test
  checks prayer-row typography on the Times tab; the Qibla test asserts Home
  has no repeated compass card; the Arabic language test no longer expects
  "Today's prayer times"/"Monthly view" on Home. New test: tab navigation from
  Home to Times (all six rows) and Qibla.
- ADR 0014's visual-design hero mention still applies to the Next prayer card;
  the Qibla quick card is gone.
