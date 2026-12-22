# 0008 — Qibla compass

## Status

Accepted.

## Context

The Qibla screen must show the direction to the Kaaba from the active
location, use the device compass when available, and degrade gracefully with
clear calibration and sensor-accuracy guidance when it is not.

## Decision

- **Bearing and distance** are computed by our own pure functions
  (`core/utils/qibla.dart`): the initial great-circle bearing to the Kaaba
  (21.422487° N, 39.826206° E) measured clockwise from **true north**, and the
  great-circle (haversine) distance. Unit-tested against reference values for
  Nairobi (7.2°), Mombasa (0.3°), London (119.0°), New York, Jakarta, Cairo,
  Cape Town and Sydney. Bearing 0° at the Kaaba is handled without NaN.
- **Compass sensor** is accessed only through the `CompassService` interface
  (`checkAvailability`, `requestPermission`, `headings()`, `setLocation`,
  `dispose`), implemented by `TrueCompassService` over `true_compass` 0.0.3.
  The interface is replaced by a fake in widget tests.
- `true_compass` provides platform rotation-vector / Core Location headings
  and applies the World Magnetic Model **offline** to produce a true heading
  from the magnetic heading. We pass the active location so declination is
  location-aware and re-send it if the active location changes. Low-pass
  smoothing (alpha 0.25) is enabled; the screen additionally accumulates
  shortest-angle deltas to animate continuously across 0°/360°.
- **Fallback:** a reading without `trueHeading` uses the magnetic heading and
  shows "Showing magnetic north…" notice; heading is null-safe.
- **Sensor states** are explicit:
  - `available` — live compass; heading text, 16-point cardinal facing,
    turn instruction ("Turn 42° right" / "Facing the Qibla" within 5°).
  - `permissionRequired` — "Allow compass access" card with an "Enable
    compass" button.
  - `permissionDenied` / `unsupported` / `unknown` — fallback card with
    "Check again" and "Open settings".
  - `noSensor` — "No compass sensor on this device" fallback card with
    "Check sensor again".
  - Stream error / start failure — "Compass interrupted" notice with retry
    guidance; the bearing remains usable.
- **Always-available fallback:** even without a sensor the screen shows the
  numeric bearing, 8/16-point cardinal directions, distance to the Kaaba, a
  north-up dial with the gold Qibla marker, a plain-language direction ("The
  Qibla is north, slightly east from true north." + "Face 7.2° clockwise from
  true north (N)…"), and a "For best accuracy" card with figure-eight
  calibration, flat-holding, metal/electronics avoidance and verification
  advice. Low/unreliable accuracy shows a "Compass needs calibration" banner
  and "Recalibrate for a dependable reading" in the reading card.
- The dial (`QiblaDialPainter`) is drawn with `CustomPainter`: tick marks,
  cardinal labels, phone-heading indicator, Qibla pointer with Kaaba marker,
  aligned state highlight and live vs north-up distinction; it carries a
  Semantics label describing bearing and state.
- Sensors only run while `headings()` has a listener; the subscription is
  cancelled on dispose and the service is disposed with the provider.

## Consequences

- Compass accuracy depends on device hardware and local magnetic
  interference; the UI never presents a reading as authoritative and always
  shows the calculated bearing as the source of truth.
- Physical rotation-vector / Core Location behaviour and real sensor
  calibration cannot be exercised in widget tests; they require device
  testing (see `docs/manual-qa-checklist.md`).
