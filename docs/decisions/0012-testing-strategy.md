# 0012 — Testing strategy and coverage

## Status

Accepted.

## Decision

Testing uses `flutter_test` with three layers. Everything runs offline on a
developer machine or CI (`flutter test`); SQLite is exercised through
`sqflite_common_ffi` and platform integrations are replaced by fakes.

### Unit tests (`test/unit/`)

| File | Covers |
| --- | --- |
| `prayer_calculator_test.dart` | 10 Aladhan reference fixtures across methods/time zones/DST/Asr; adjustments; Ramadan rule; high-latitude rules; DST offset selection |
| `angle_qibla_test.dart` | Circular angle math (normalize, shortest delta, lerp, compass labels, turn instructions); Qibla bearing and distance for cities worldwide |
| `hijri_calendar_test.dart` | Umm al-Qura reference dates, offset roll-over, out-of-range fallback, events on/in month/upcoming, month range labels, week-grid helpers |
| `next_prayer_test.dart` | Next-prayer resolution across the day, sunrise skipping, tomorrow fallback, instant comparison across zones, progress/remaining calculations |
| `prayer_cache_test.dart` | Cache key sensitivity to every input; `PrayerDay` JSON; LRU eviction; persistent-store fallback; cache failure tolerance |
| `sqlite_prayer_cache_test.dart` | Real SQLite via FFI: lazy open, round-trip, overwrite, persistence across instances, pruning, corrupt payloads, open failure |
| `reminder_plan_test.dart` | Deterministic IDs, 5 s lead cutoff, offsets, styles/copy, disabled/past/missing prayers, max limit, duplicate days, signature sensitivity |
| `notification_scheduler_test.dart` | Sync/skip/force, enabled/disabled schedules, settings change replaces schedule, new day reschedule, serialized concurrency, errors swallowed, permission enable/deny, disable, exact alarms, test notification style, system settings |
| `settings_test.dart` | Defaults, JSON round-trip and corruption fallbacks, clamping, `SettingsRepository`, every `SettingsController` setter, saved-location behaviour/cap, persistence |
| `location_controller_test.dart` | Device fix → nearest city/name/zone, empty/unknown fallback, error capture, busy guard, dataset failure tolerance, error copy |
| `city_repository_test.dart` | Bundled-format decoding, search ranking/diacritics/alternates/regions/countries, featured list, nearest city, haversine distance |
| `timetable_share_test.dart` | Monthly/daily share text, 12/24h, sunrise toggle, adjustments, Qibla line, Hijri offset, reminder summary |
| `core_utils_test.dart` | `CalendarDate` arithmetic, formatters, time-zone helpers/DST, `SavedLocation` JSON, `Prayer` enum |
| `app_fonts_test.dart` | Bundled font catalog (ids, families, weights, files + OFL texts on disk), attribution completeness, `kUniformFonts`, `AppFontPair` uniform/signature/legacy-mix labels and validation, settings JSON round-trip, `SettingsController.setFont` (uniform display+body) and `applySignatureFont`, persistence |
| `theme_palettes_test.dart` | Nine reference colour themes (names, order, seed colours), WCAG contrast targets for every palette, surface layering, preference resolution (System → Teal Night/Light), `SalatPalettes.resolve` fallbacks, `AppTheme.forPalette` ThemeData mapping, theme JSON round-trip and legacy `dark` migration |
| `app_icon_test.dart` | Android legacy/round/adaptive/monochrome layers at every density, adaptive XML + gradient background, manifest icon/roundIcon, iOS AppIcon set matches Contents.json and is opaque RGB, masters, launch backgrounds, generator script |
| `sound_assets_test.dart` | Bundled ping/chime WAV headers, short vs full adhan MP3s, Android raw copies identical, iOS CAF/WAV bundle files present and referenced in `project.pbxproj`, `AlertSound` options/round-trip/default, resource-name constants |
| `android_notification_resources_test.dart` | Release resource-shrinking guard: `res/raw/keep.xml` exists with `tools:keep` for `drawable/ic_stat_salat` and `raw/ping|adhan_short|adhan_full`, those resources exist and are non-empty, the service still uses `ic_stat_salat`, and every `kRawSound*` constant is covered by the keep rule |
| `worship_test.dart` | Dhikr/Dua/99 Names data integrity and search, name-of-day determinism, streak logic, last-7-days, Ramadan range with Hijri offset, `WorshipStore` keys/round-trip, tracker/fasting/dhikr controllers (persistence, chime/haptic on completion, clamping) |
| `app_language_test.dart` | `AppLanguage` codes/direction/fallbacks, Arabic exact entries, templates with recursively translated values, token replacement (weekdays, months, prayers, clocks, AM/PM, compass letters, units), English passthrough and fallback/collector, `AppSettings.languageCode` validation + JSON round-trip, `SettingsController.setLanguage` persistence, Arabic weekday initials and prayer-name translation |

### Widget tests (`test/widget/`)

All widget tests boot the real `SalatApp` with the shared harness in
`test/support/app_harness.dart`: mocked `SharedPreferences`, in-memory prayer
cache, fake notification/location/compass/share services, a fixed clock
(Tuesday 22 December 2026, 09:00 Nairobi), the bundled fonts, and an offline
city fixture. Scrolling helpers handle lazily-built lists. For coverage
audits the harness can force Arabic for every widget test (`SALAT_LANG=ar`)
and record any string that falls back to English (`SALAT_COLLECT=1`).

| File | Covers |
| --- | --- |
| `home_screen_test.dart` | Next prayer + countdown, dates, today's full timetable on Home (five prayers + Sunrise), Monthly view pushing `/times?view=monthly` above the tabs and back returning Home, no Qibla card on Home, no default-location banner (only the Default pill on the location chip), calculation card, adjustments/Asr/24h/Hijri offset reflected on Home, offline banner, theme brightness, five-tab bottom navigation without a Times tab, location chip → GPS/manual chooser → city picker / GPS fix / GPS refusal → persistence, startup reminder scheduling, unknown route |
| `onboarding_test.dart` | Splash routing (first run vs returning), three-step onboarding, reminders granted/denied/skipped, skip, device location success/error/blocked, manual city, small screen |
| `prayer_times_screen_test.dart` | Pushed `/times` page (no bottom bar, back button): daily view rows, highlighting, summary, shortcuts, daily/monthly share, 24h/sunrise, monthly grid and navigation, year boundary |
| `qibla_screen_test.dart` | Bearing readout, live readings and turn instructions, wrap across north, vibration + ping alignment feedback (once per alignment, hysteresis, ignored when calibration needed), calibration banner, magnetic notice, no-sensor fallback, retry, permission prompt/denied, sensor errors, worldwide location, Home does not repeat the compass card |
| `calendar_screen_test.dart` | Month grid and Hijri numbers, week-start rotation, day sheet, Eid sheet, year navigation, offset stepper/clamping/reset, events listings, offset moving occasions, settings shortcut, small screen |
| `settings_screen_test.dart` | Hub contents, theme/time-format/Asr/high-latitude/Hijri sheets, sunrise toggle, language tile → Language screen, reminders switch (granted/denied), tile navigation and back, calculation settings, adjustments steppers and limits, calendar settings, About/licences, Privacy, Methodology |
| `location_screen_test.dart` | Active card, device fix success/error shortcuts, offline search switching/saving, saved switching/removing, empty search, saved cap |
| `notification_settings_test.dart` | Off state, opt-in permission, denied permission, master switch, system-block recheck, per-prayer timing/style, disabling prayers, alert sound card (Ping / Short adhan / Full adhan), previews, selection persistence + rescheduling, test notification sound, exact alarms, automatic permission re-check on app resume, small screen |
| `fonts_settings_test.dart` | Fonts screen: live preview, one uniform list (Salat Signature + 12 font cards previewed in their own font), picking a font applies it uniformly to display and body and persists, tracking per font, Default restores Signature, legacy mixed pair shown + unifiable, Settings hub summary/navigation, fonts on Home/Qibla, painted dial family, Amiri kept for Arabic, small screen |
| `themes_screen_test.dart` | Themes screen: live preview, System card, all nine swatches rendered in their own colours, applying every dark/light theme (palette, brightness, color scheme, hero gradient, persistence), System following device brightness, pre-selected stored theme, Settings hub navigation and app-wide propagation to Home/Qibla, small screen |
| `worship_screen_test.dart` | Worship tab: prayer checklist/progress/streak/last-7-days/persistence, Ramadan-only Fasting Tracker, dhikr counter with target presets/custom target/chime/extra-tap/reset, returning-user restore, Duas filter+search+empty state, 99 Names name-of-day/search/show-all, bottom-bar navigation, small screen |
| `back_navigation_test.dart` | System back (`popRoute`) from every bottom-bar tab returns Home instead of exiting and `PopScope.canPop` is false on non-Home tabs / true on Home, nav-bar switching then back, pushed sub-pages pop to their parent first (Settings → Language → Settings → Home), pushed Prayer Times page pops to Home, Arabic RTL tab back returns Home |
| `language_screen_test.dart` | Language screen: live preview, English/العربية options and selection, instant RTL switch, Amiri applied to the Arabic interface, persistence and switch back, Settings hub summary, Arabic main tabs and prayer/date strings, tapping العربية updates the hub, small-screen Arabic scroll passes over all five tabs (Home now with the timetable), every settings sub-page and every Worship section with no overflow |

At the time of writing the suite has **483 passing tests** (`flutter test
--reporter expanded`), and `flutter analyze` reports no issues across `lib/`
and `test/`. The harness loads every bundled font family with `FontLoader`
before pumping the app so typography-dependent tests use real metrics.

### What is not automated

- Real Android/iOS notification delivery (channels, exact alarms, battery
  optimization, reboot), system permission dialogs and share-sheet UI.
- Physical compass readings, magnetic interference and true-north declination
  on hardware; device GPS.
- iOS build and runtime (requires macOS/Xcode).
- Real-device screen sizes and dynamic text scaling.

These are covered by the manual checklist in `docs/manual-qa-checklist.md`
and are noted as follow-ups in the README.

## Consequences

- Widget tests use real fonts and explicit pumps rather than
  `pumpAndSettle`, avoiding timeouts from the splash timer or animations.
- Fakes record calls (permission requests, scheduled plans, shared text) so
  behaviour is asserted at the boundary, not just by text on screen.
