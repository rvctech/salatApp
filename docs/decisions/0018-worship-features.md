# 0018 — Worship tab: Prayer Tracker, Dhikr, Duas and 99 Names

## Status

Accepted. Supersedes the "prayer tracking not in this release" part of ADR 0010.

## Context

The reference site has five tabs — Times, Tracker, Dhikr, Duas and Names — and
the user asked for the last four to be added to the app too. They are all
local, private acts of worship: no accounts, no network, data stored only on
the device. The content (dhikr phrases, duas, 99 Names) was extracted from the
reference site's current JavaScript bundle so the wording, references and
counts match.

## Decision

### Navigation

- A bottom-bar destination, **Worship** (`/worship`, `Icons.mosque_*`),
  sits between Qibla and Calendar (it was the sixth destination when the
  Times tab existed; the bar is now five destinations, ADR 0023):
  Home · Qibla · Worship · Calendar · Settings.
- `WorshipScreen` has the same header + pill tab-bar pattern as Prayer Times
  with four sections: **Tracker**, **Dhikr**, **Duas**, **Names**
  (`worship-tab-<name>` keys, `worship-tab-bar`). The selected section is kept
  by the shell's `IndexedStack` when switching bottom tabs.
- Code lives in `lib/features/worship/{domain,data,application,presentation}`.

### Data (all bundled, offline)

- **Dhikr** (`domain/dhikr.dart`): six phrases — SubhanAllah (33),
  Alhamdulillah (33), Allahu Akbar (34), Astaghfirullah (100), La ilaha illa
  Allah (100), La hawla wa la quwwata illa billah (100). Target presets
  `[33, 100, 500, 1000, 5000, 10000]` plus a custom target clamped to
  1–100,000.
- **Duas** (`domain/dua.dart`): 15 duas with Arabic, transliteration,
  translation, reference and optional repetition badge (`3x`, `7x`), filtered
  by the four occasions Morning, Evening, After Prayer, Daily Life.
- **99 Names** (`domain/divine_name.dart`): the 99 names in traditional order
  with Arabic, transliteration and meaning; the "Name of the day" is
  deterministic from the date (days since 2026-01-01 modulo 99, so each day
  shows the next name).
- **Prayer tracker** (`domain/tracker.dart`): the five salah prayers per day,
  trailing seven-day history, and streak rules.
- **Ramadan fasting tracker**: derived from the Umm al-Qura calendar with the
  user's Hijri offset — the range is the Ramadan month containing today, and
  the card is only shown while today is in Ramadan.

### Storage (`data/worship_store.dart`, SharedPreferences)

| Key | Value |
| --- | --- |
| `salat.track.<yyyy-mm-dd>` | string list of prayer keys marked done today (e.g. `fajr`, `isha`) |
| `salat.fast.<yyyy-mm-dd>` | `kept` or `missed` |
| `salat.dhikr.count.<id>` | current count for that dhikr phrase |
| `salat.dhikr.target.<id>` | custom target for that phrase (absent → its default) |
| `salat.dhikr.total.<yyyy-mm-dd>` | total dhikr taps counted that day across phrases |

Everything is local; clearing app data resets it.

### Behaviour

- **Prayer Tracker** (`TrackerTab`, `prayerTrackerProvider`):
  - Card header shows `doneCount/5 today` and, when > 0, `· N-day streak`;
    when all five are done a **Complete** pill appears and the progress bar
    reaches 100 %.
  - Each prayer row (`tracker-toggle-fajr` … `tracker-toggle-isha`) toggles
    done / not done, shows the prayer's clock time from today's timetable,
    a check circle and a **Done** label. Only the five salah prayers count
    (Sunrise is never listed).
  - **Streak**: consecutive days with all five prayers marked done; if today
    is not complete yet the streak is anchored on yesterday, so an in-progress
    day never breaks the chain. Completing the day for the first time plays
    the chime with a stronger haptic pulse; every toggle gives a light
    selection tick.
  - **Last 7 days**: seven cells ending today (oldest → newest), each showing
    the weekday initial and how many prayers were done that day; today is
    outlined, complete days filled with the primary colour.
  - Note: "Saved on this device only · a streak counts days when all 5 prayers
    are marked done."
  - **Fasting Tracker** (only during Ramadan): gold-tinted card with
    `keptCount/elapsedDays fasts kept`, two toggle buttons **Fasted today**
    (`fasting-option-kept`) and **Missed** (`fasting-option-missed`); tapping
    the selected status again clears the day. Elapsed days are Ramadan days up
    to and including today. The note also reminds that children, travellers,
    the ill and others with valid excuses are not expected to fast.
- **Dhikr Counter** (`DhikrTab`, `dhikrProvider`):
  - "N today" total pill, six phrase chips (`dhikr-chip-<id>`), large Arabic
    text and `transliteration · target N`.
  - Target panel with the six presets and a custom numeric field + **Set**
    (`dhikr-custom-target`, `dhikr-set-target`); invalid values show an inline
    error and leave the target unchanged.
  - Large circular count button (`dhikr-count-button`) shows the count and
    "of N · tap" (or "target N · +extra"). Each tap adds one, persists the
    count and today's total, and gives a light haptic tick. Crossing the
    target for the first time plays `chime.wav` and a stronger haptic pulse;
    further taps count as extra without chiming again. Lowering the target
    below the current count marks it complete without replaying the chime.
  - `−1` (`dhikr-decrement`) corrects the count; **Reset** (`dhikr-reset`)
    zeroes it. Neither changes today's cumulative total (matching the
    reference site). At target, a message reads "Target reached — may it be
    accepted." plus extra count when beyond target.
- **Daily Duas** (`DuasTab`): occasion filter chips (`dua-filter-all`,
    `dua-filter-morning`, `dua-filter-evening`, `dua-filter-after-prayer`,
    `dua-filter-daily-life`), search field (`dua-search-field`) matching
    Arabic, transliteration, translation, reference and category, filtered
    count pill (`duas-count`), empty state `No duas match "…".`, and cards
    (`dua-card-<id>`) with category + repeat badges, Arabic (Amiri, RTL),
    italic transliteration, translation and reference.
- **99 Names** (`NamesTab`): "Name of the day" card
    (`names-name-of-day`), search field (`names-search-field`) matching
    transliteration, meaning, Arabic and exact number, count pill
    (`names-count`), the first 9 names shown initially with a **Show all 99
    names** / **Show less** toggle (`names-show-all`), rows
    (`name-card-<id>`) with number, transliteration, meaning and Arabic, and
    an empty state `No names match "…".`.

## Consequences

- The bottom navigation had six destinations at the time and now has five
  (ADR 0023); labels stay short enough for small screens (tested at
  320×568).
- All four features are pure Flutter + bundled data; they add no dependencies,
  no permissions and no network use.
- The reference site's data is reproduced verbatim (including references such
  as Sahih Muslim / Jami' at-Tirmidhi); the Tracker is described as a private
  personal checklist, not a religious ruling.
- 33 new tests cover the domain data, store, controllers, widgets for all four
  tabs, persistence, Ramadan-only visibility and small-screen layout
  (`worship_test.dart`, `worship_screen_test.dart`).
