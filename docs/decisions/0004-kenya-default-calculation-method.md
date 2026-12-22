# 0004 — Provisional Kenya default calculation method

## Status

Provisional — confirm before public release.

## Context

`plan.md` asks which calculation convention should be the default for the
initial Kenya launch, and instructs not to hard-code one city's prayer times or
to silently guess. Salat should open with a documented, world-recognised method
that suits East Africa.

## Decision

- Default method id: **`mwl` — Muslim World League (Fajr 18°, Isha 17°)**.
- Default Asr: Standard (Shafi'i, Maliki, Hanbali).
- Default high-latitude rule: Automatic (recommended).
- Default per-prayer adjustments: all zero.
- Default location: **Nairobi, Kenya** (`SavedLocation.nairobiDefault`), clearly
  flagged as a starting default rather than a detected position. Home and the
  Location settings screen show a notice explaining this, and nothing treats it
  as GPS.
- The Calculation settings screen carries a visible "Provisional default for
  Kenya" note explaining that MWL is the starting default for the launch and
  that local mosques may follow Karachi (18°/18°) or another convention.
- The About → Calculation methodology screen states the convention and that
  local practice can differ.

## Alternatives considered

- **Karachi (18°/18°)** — widely used by some communities in East Africa and
  offered in the method picker, but MWL has broader documented usage across
  East Africa.
- **Umm al-Qura** — specific to Saudi Arabia; Isha is a fixed interval after
  Maghrib, which is not representative of Kenyan practice.

## Consequences

- Changing the default later is a one-line change to `kDefaultCalculationMethodId`,
  the `'mwl'` fallback in `PrayerCalculationConfig`, and the provider default.
  Existing users keep their persisted choice; MWL remains labelled "Default"
  only when it is the default constant.
- This decision should be confirmed with local scholars/community
  representatives before a public release. Nothing in the code prevents that.
