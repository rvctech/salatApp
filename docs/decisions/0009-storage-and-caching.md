# 0009 — Storage, settings persistence and prayer cache

## Status

Accepted.

## Context

Settings must persist across launches and survive corrupt data. Prayer times
are deterministic and cheap to compute, but caching daily timetables avoids
recalculation churn and supports the offline promise. The plan calls for local
storage, offline caching and cache-key correctness.

## Decision

### Settings: SharedPreferences + single JSON document

- `AppSettings` is an immutable model with `toJson`/`fromJson`. It is stored
  as one JSON string under `salat.settings.v1` by `SettingsRepository`
  (`shared_preferences`), loaded synchronously before `runApp` so the first
  frame already has the user's settings and location.
- `fromJson` is defensive: unknown enum names, wrong types, malformed
  locations, unknown prayer keys and out-of-range numbers fall back to
  defaults or clamp (Hijri offset −2..+2, adjustments ±30, reminder minutes
  0..120). Corrupt JSON or a non-object payload makes `load()` return
  defaults instead of throwing.
- `SettingsController._commit` updates Riverpod state immediately and writes
  asynchronously; widgets never await disk I/O.
- Includes: theme (system or one of nine colour themes, see ADR 0016), display
  and body font ids (see ADR 0015), time format (12/24h), week start
  (Monday/Sunday/Saturday), show sunrise, Hijri offset, calculation config
  (method id, Asr, high-latitude rule, adjustments), notifications enabled,
  sparse per-prayer reminders, onboarding complete, active location, saved
  locations, language code (`en`).

### Prayer cache: in-memory LRU + SQLite

- `PrayerCacheStore` is the storage interface (`get`, `put`, `deleteOlderThan`,
  `clear`). Production implementation `SqlitePrayerCacheStore` uses `sqflite`
  with a lazily opened database (`salat_cache_v1.db`) and a single table
  `prayer_cache(cache_key PRIMARY KEY, payload TEXT, created_at INTEGER)`.
  Rows older than 400 days are pruned every 300 writes (best effort).
- `InMemoryPrayerCacheStore` is used in tests and previews.
- `PrayerTimesService` resolves a day from: in-memory LRU (default 400
  entries, refreshed on hit) → persistent store → `PrayerCalculator`. Cache
  read/write failures are swallowed (the calculator is deterministic and
  local, so a broken cache costs milliseconds, never correctness). A
  `cacheWrites` counter exists for tests.
- **Cache key** (`PrayerCacheKey.build`, schema `v1`):
  `v1 | engineVersion | yyyy-mm-dd | lat(5dp) | lon(5dp) | timeZoneId | methodId | asr | highLatitudeRule | f,sr,d,a,m,i adjustments | COUNTRY`.
  Every input that changes the result is included; changing any setting,
  location, date, engine version or country yields a fresh key.
- `PrayerDay` serialises each time as epoch milliseconds plus the IANA zone
  and rebuilds `TZDateTime`s in that zone, so DST and wall-clock display are
  preserved. Malformed payloads or unknown zones decode to `null` and are
  recalculated.

### Notification schedule state

Stored separately in SharedPreferences (`salat.notifications.signature.v1`,
`count.v1`, `scheduledAt.v1`) so the scheduler can skip redundant work and
report the last applied schedule (see ADR 0007).

## Consequences

- No migration layer exists yet; schema changes will need a version bump in
  the key (`salat.settings.v1`, cache `v1`) and/or a new DB version.
- Clearing app data resets everything; there is no cloud backup or account.
- SQLite behaviour is tested with `sqflite_common_ffi` on desktop/CI.
