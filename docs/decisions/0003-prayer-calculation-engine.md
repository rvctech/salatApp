# 0003 — Prayer time calculation engine

## Status

Accepted.

## Context

Prayer time correctness is the highest priority in `plan.md`. The app needs
multiple calculation conventions, Standard/Hanafi Asr, high-latitude rules,
per-prayer minute adjustments, correct handling of time zones and DST, and it
must run fully offline. The engine must sit behind an interface that can be
swapped if a better provider is found.

## Decision

- Use the pure-Dart `prayer_time_plus` package (0.3.0) as the astronomical
  engine, wrapped by our own interface:

  ```dart
  abstract interface class PrayerCalculator {
    String get engineVersion;
    PrayerDay calculate(CalculationRequest request);
  }
  ```

  The default implementation is `PrayerTimePlusCalculator`; it is exposed via
  `prayerCalculatorProvider` and nothing outside `lib/features/prayer_times/`
  imports `prayer_time_plus`.

- `CalculationRequest` carries latitude, longitude, date, IANA time zone id,
  the `PrayerCalculationConfig` and an optional country code (only needed by
  method-specific rules such as Umm al-Qura in Saudi Arabia).
- The engine works on local wall-clock times. We compute the UTC offset at
  local noon of the target date (so DST transition days use the right offset)
  and return `TZDateTime` values in the location's zone. That makes results
  unambiguous instants that survive JSON caching and DST changes.
- `CalculationMethodOption` exposes 17 documented conventions (MWL, Egyptian,
  Karachi, Umm al-Qura, ISNA, Dubai, Qatar, Kuwait, Diyanet, Sudan, Morocco,
  Algeria, Tunisia, Jordan, JAKIS Malaysia, Kemenag Indonesia, UOIF). Each
  has a stable `id` persisted in settings and included in cache keys.
- Per-prayer adjustments (±30 minutes) are applied by the engine and shown in
  the UI; reminders are built from the adjusted times.
- `isRamadan` is inferred from the Umm al-Qura Hijri month of the target date
  (independent of the user's display offset) because only the Umm al-Qura
  method uses it (Isha 120 minutes after Maghrib in Saudi Arabia during
  Ramadan).

### Validation

`test/unit/prayer_calculator_test.dart` checks 10 reference fixtures captured
from the Aladhan API during development:

- Nairobi on 2026-12-22 and 2026-06-21 (MWL), plus Nairobi with Hanafi Asr
- London on 2026-06-21 and 2026-12-21 (MWL; summer solstice and winter/DST)
- New York on 2026-03-08 (ISNA; US DST start day)
- Karachi on 2026-08-15 (University of Karachi)
- Makkah on 2026-03-01 (Umm al-Qura during Ramadan)
- Sydney on 2026-12-21 (MWL, southern hemisphere summer)
- Istanbul on 2026-05-15 (Diyanet)

All fixtures must match the reference within ±2 minutes for Fajr, Sunrise,
Asr, Maghrib and Isha, and ±3 minutes for Dhuhr. Additional engine tests cover
per-prayer minute adjustments, the Umm al-Qura Ramadan rule (Isha 120 minutes
after Maghrib while Ramadan, 90 otherwise, for Saudi Arabia), DST offset
selection, and high-latitude behaviour: `none` returning nulls during
Tromsø's midnight sun, `automatic` falling back to one-seventh of the night in
London on the summer solstice, and sane fallback times for Stockholm.

The London summer fixture needs the explicit `twilightAngle` rule to match the
Aladhan reference exactly; with the app default `automatic` the engine falls
back to a seventh-of-night estimate, which is the documented, intended
behaviour.

## Consequences

- The engine can be replaced by implementing `PrayerCalculator` and overriding
  `prayerCalculatorProvider`; cache keys include `engineVersion` so stale days
  are recalculated automatically.
- Reference fixtures are the regression net for engine upgrades: after bumping
  `prayer_time_plus`, run the unit tests before anything else.
- Times are estimates; the UI, About and Methodology screens say so and point
  users to their local mosque where practice differs.
