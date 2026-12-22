# 0019 — Location: manual city or GPS, explicitly

## Status

Accepted.

## Context

Location affects prayer times, the Qibla bearing and the Hijri date context.
The product rule is simple: the user must be able to set location **manually**
(offline city list) or **use GPS** (one-time fix). Onboarding and Location
settings already offered both, but the Home location chip jumped straight into
the manual city picker, so GPS was not discoverable from the main screen.

## Decision

- Tapping the Home location chip (`home-location-button`) opens a small
  chooser sheet (`location-source-sheet`, title "Location") instead of the
  city list directly:
  - **Use my current location** (`location-use-gps`) — one-time GPS fix,
    resolved on device;
  - **Choose a city manually** (`location-choose-manual`) — opens the
    existing offline city picker sheet.
- Choosing GPS runs `LocationController.useDeviceLocation()`:
  - success → snackbar "Location set to <city>" and the active location
    becomes a `device-current` entry (never added to saved locations);
  - failure (permission denied/blocked, services off, timeout, unavailable) →
    snackbar with `locationErrorMessage(error)` plus "Choose a city manually
    instead."; the current location is unchanged and the default-location
    notice stays if applicable.
- Onboarding keeps its two explicit buttons ("Use my location" / "Choose a
  city instead"), and Location settings keeps "Use my current location" plus
  the inline offline search and saved locations.
- The provisional Nairobi default remains only a starting fallback, clearly
  labelled as "Default"; it is never presented as GPS-detected.

## Consequences

- Every location surface now offers both manual and GPS paths.
- The sheet adds one extra tap to manual selection from Home; tests cover both
  paths and the GPS-denied error copy.
