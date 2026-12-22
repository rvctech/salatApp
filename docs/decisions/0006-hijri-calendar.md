# 0006 — Hijri calendar convention

## Status

Accepted.

## Context

`plan.md` asks for a Hijri date, an Islamic calendar and a user-adjustable
date offset (matching local moon sighting), and to document the calendar
convention and its limitations.

## Decision

- Use the **Umm al-Qura** calendar via the `hijri` package (3.0.1), wrapped by
  `HijriCalendarService`:
  - `hijriFor(date, offsetDays)`: converts `date + offsetDays` (Gregorian
    arithmetic is timezone-independent) to a `HijriDate`.
  - The supported Umm al-Qura range is 1356–1500 AH (14 March 1937 – 16
    November 2077 CE). Outside it, `hijriFor` returns `null` and the UI shows
    "Hijri date unavailable" / "Hijri date unavailable for this year" instead
    of crashing.
- Our own English month names (Muharram … Dhul-Hijjah) and Arabic month names
  are defined in `hijri_calendar_service.dart` for consistent display; the
  package's locale data is not used.
- **Offset semantics:** the offset is a shift of the displayed Hijri date.
  `offsetDays` in −2..+2 (`kMinHijriOffset`..`kMaxHijriOffset`). A positive
  offset advances the displayed Hijri date (e.g. 22 Dec 2026 = 13 Rajab 1448
  at 0, 14 Rajab at +1), which consequently moves Islamic occasions earlier on
  the Gregorian calendar; a negative offset does the reverse. This meaning is
  explained in the Calendar screen, Calendar settings and Settings → Hijri
  date adjustment. The offset never affects prayer-time calculation (Umm
  al-Qura's Ramadan rule uses the unadjusted Hijri month).
- **Occasions:** 10 curated events (`kIslamicEvents`) with English and Arabic
  titles, a description and a `isPrimary` flag for major days: Islamic New
  Year (1 Muharram), Day of Ashura (10 Muharram), Mawlid (12 Rabi' al-Awwal,
  with a note that observance varies), Isra' and Mi'raj (27 Rajab), Mid-Sha'ban
  (15 Sha'ban), Ramadan begins (1 Ramadan), Laylat al-Qadr (27 Ramadan,
  described as the most widely observed date among the last ten nights),
  Eid al-Fitr (1 Shawwal), Day of Arafah (9 Dhul-Hijjah) and Eid al-Adha
  (10 Dhul-Hijjah).
- **Calendar UI:** Gregorian month grid with Hijri day numbers in each cell,
  Fridays highlighted, today outlined, event days marked with a dot; month
  navigation; Hijri range label for the month; events in the displayed month
  ("Islamic dates in <Month>"); "Coming up next" (next 4 occasions from today
  within 420 days); a day-detail sheet on tapping any day or event; an inline
  offset stepper (−2..+2) on the calendar and in Calendar settings; a
  disclaimer that dates are estimates, not a declaration of moon sighting.
- Week start (Monday default, Sunday, Saturday) affects only the grid layout.
- The Calendar settings preview shows today's date with the adjusted Hijri
  date and, when offset ≠ 0, what the unadjusted date would have been.

## Consequences

- Dates follow a calculated Saudi calendar; local moon-sighting committees may
  differ by a day or more. This is stated in the UI; the ±2 day adjustment is
  offered as a personal preference, not a religious ruling.
- Umm al-Qura is only defined for 1937–2077; dates outside that range show a
  graceful fallback.
