# 0005 — Location, time zone and offline cities

## Status

Accepted.

## Context

The app needs a location for prayer times, Qibla and the Hijri date context.
Location permission may be denied or unavailable (no GPS, emulator, user
preference), and manual city selection must work fully offline without remote
geocoding.

## Decision

### Location sources

Three sources, tracked explicitly on `SavedLocation.source`:

- `device` — one-time GPS fix from `geolocator` (medium accuracy, 20 s
  timeout, falling back to the last known position). The app never tracks
  location in the background.
- `manual` — a city picked from the bundled dataset.
- `defaultLocation` — Nairobi, Kenya (`SavedLocation.nairobiDefault`), shown
  only until the user chooses something else. On Home the location chip shows
  the city with a "Default" pill (no extra info banner, ADR 0023); onboarding
  and Location settings explain that it is a starting default.

Any failure (`serviceDisabled`, `permissionDenied`, `permissionDeniedForever`,
`timeout`, `unavailable`) is surfaced as an `AsyncError` on
`locationControllerProvider` and translated by `locationErrorMessage` into
guidance with a manual-city fallback; it never blocks onboarding or Home.

### Time zones

- `timezone_finder` resolves the IANA zone from coordinates using embedded
  boundary polygons (offline). If that fails, `flutter_timezone` supplies the
  device zone; otherwise UTC.
- If a device fix reports `UTC` or an empty zone, the nearest bundled city's
  zone is used when available.
- The `timezone` package's full IANA database ships with the app; all
  calculations take an explicit IANA id and `TZDateTime` values, so results
  for another location are correct even when the device zone differs.

### Offline city dataset

- `assets/data/cities.json.gz` (~1.36 MB gzipped) is built by
  `tool/build_cities.mjs` from GeoNames `cities15000.txt`,
  `admin1CodesASCII.txt` and `countryInfo.txt`: **31,823 cities across 252
  countries**, with population, region, coordinates, IANA time zone and a few
  alternate names (e.g. Mecca, Cairo, Munich, Taif).
- Licence: GeoNames is CC BY 4.0. Attribution is shown in the city picker,
  Location settings, About and Privacy (`kGeoNamesAttribution`).
- `CityRepository` loads and decodes the gzip file lazily once (shared
  future), builds folded search entries once, and supports:
  - `search(query)`: diacritic-insensitive (São → sao, München → munchen),
    apostrophe/hyphen tolerant, multi-token (e.g. "mombasa kenya" or
    "makkah province"), exact/prefix/alternate/region/country scoring with
    population as tie-breaker.
  - `featuredCities()`: major Kenyan towns first (Nairobi, Mombasa, Kisumu,
    Nakuru, …), then the most populous cities worldwide — the list shown
    before typing.
  - `nearest(lat, lon, maxDistanceKm: 100)`: nearest bundled city for naming a
    GPS fix; optional label only. Raw coordinates still work if no city is
    near or the dataset fails to load.
- The dataset is never re-downloaded at runtime. Rebuilding it is a
  development task (see README and the script header).

### Saved locations

- The active location is stored separately from `savedLocations`.
- Switching away from a manual (or previously saved) location pushes the old
  active location to the front of `savedLocations` (max 8,
  `kMaxSavedLocations`). The provisional Nairobi default and the ephemeral
  `device-current` entry are never saved.
- The Location settings screen also supports switching back to a saved
  location and removing it, and the city picker includes search.

## Consequences

- No geocoding API, API key or network permission is needed for manual city
  search.
- The city file adds ~1.4 MB to the bundle; acceptable for full offline use.
- Reverse geocoding is intentionally coarse: a GPS fix is named after the
  nearest city within 100 km, otherwise "Current location".
