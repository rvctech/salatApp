# 0023 — Five-tab shell: prayer times on Home; no default-location banner

## Status

Accepted. Supersedes ADR 0021 in part (today's timetable returns to Home now
that the Times tab is removed; the Qibla quick card stays removed) and amends
ADR 0004/0005/0019 (the "Default" pill on the Home location chip is the only
default-location marker; the informational banner is gone).

## Context

After the Times tab and the Qibla quick card had been removed from Home
(ADR 0021), the bottom bar still had six destinations and prayer times were
one tab away. User feedback:

1. *"I was thinking we remove the bottom navbar with Times and have it at the
   homes screen to reduce the bottom navbar items."*
2. *"Since we have the location at the top of the homes screen, we should
   remove the message information, You are viewing Nairobi, Kenya as the
   default location."*

The location chip at the top of Home already names the city and shows a
**Default** pill when the provisional Nairobi default is active, so the
"InlineNotice" below the dates repeated the same information.

## Decision

### Five bottom-bar destinations

`MainShell` now has **five** destinations, in order:

1. **Home** (`/home`)
2. **Qibla** (`/qibla`)
3. **Worship** (`/worship`)
4. **Calendar** (`/calendar`)
5. **Settings** (`/settings`)

There is no **Times** destination. Existing `/qibla`, `/worship`, `/calendar`
and `/settings` branch paths are unchanged; the Arabic bottom bar drops the
`المواقيت` label automatically (five entries).

### Prayer times live on Home

Home now contains, below the header/date/notices and the Next prayer hero
card:

- a **Today's prayer times** section header (subtitle = active location) with
  a **Monthly view** button;
- the full daily timetable for today: all five prayers plus Sunrise (when
  "Show Sunrise" is on), using the same `PrayerTimeRow` / `SunriseInfoRow`
  widgets with next/passed highlighting, adjustments hints and 12/24-hour
  formatting;
- the calculation-method shortcut card and the offline footer.

The Qibla direction card is still **not** on Home (the Qibla tab owns it).

### `/times` is a pushed detail page, not a tab

The full `PrayerTimesScreen` (Daily/Monthly segmented toggle, daily date card
with UP NEXT, full calculation summary with Change/Edit shortcuts, monthly
grid with month navigation and Hijri range, share button for daily/monthly
text) is now a top-level route above the shell:

- **Opened from Home:** "Monthly view" pushes `/times?view=monthly`, so the
  page opens directly on the monthly table. Switching to "Daily" still shows
  the detailed daily view (date card, summary, share).
- **Deep link / initial route `/times`:** opens on Daily by default
  (`PrayerTimesScreen(startMonthly: false)`).
- The page sits above the bottom bar (`NavigationBar` is not visible) and has
  a back button (`times-back-button`) in its header: pops when possible,
  otherwise goes to `/home`.
- Sharing (daily or monthly timetable text) stays on this page via
  `share-timetable-button`.

### No default-location banner on Home

The `default-location-notice` `InlineNotice` ("You are viewing Nairobi, Kenya
as the default location…") was removed from Home. The location chip at the top
still shows the city and a **Default** pill (`StatusPill('Default')`) while the
provisional Nairobi default is active; choosing a real city or using GPS
removes the pill. Other surfaces (onboarding, Location settings) keep their
existing default-location explanations. Only the offline notice remains as an
informational banner on Home.

## Consequences

- The bottom bar is lighter (five items) and prayer times are on the first
  screen. Reaching the monthly table, full summary and sharing takes one tap
  ("Monthly view").
- Tests updated:
  - `home_screen_test.dart`: Home shows the full timetable again, shows no
    Qibla card and no default-location banner (only the `Default` pill),
    "Monthly view" pushes `/times` in monthly mode with no bottom bar and
    back returns Home; bottom navigation has exactly five destinations and no
    Times tab; adjustments/Asr/24h/Hijri tests run on Home again.
  - `prayer_times_screen_test.dart` keeps passing with `/times` as a pushed
    page.
  - `fonts_settings_test.dart` checks prayer-row typography on Home again.
  - `language_screen_test.dart`: five Arabic nav labels, no `المواقيت`; Home
    shows the Arabic timetable, "العرض الشهري" and no Qibla card; small-screen
    Arabic scroll passes cover Home (with timetable), Qibla, Worship, Calendar,
    Settings and all sub-pages.
  - `onboarding_test.dart` and `home_screen_test.dart` GPS-refusal tests check
    the `Default` pill instead of the removed banner.
- Docs/ADR trail: ADR 0021 is now historical for the timetable decision (the
  Qibla-card removal still applies); ADR 0014/0012/README/manual QA updated.
