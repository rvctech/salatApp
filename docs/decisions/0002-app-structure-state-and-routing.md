# 0002 — App structure, state management and routing

## Status

Accepted.

## Context

`plan.md` asks for a feature-first, layered architecture where domain logic is
independent of widgets and platform APIs, with replaceable providers and
testable services.

## Decision

### Folder layout

```
lib/
  main.dart                  # bootstrap: timezone DB, SharedPreferences, notifications
  app/                       # SalatApp, router, bottom-nav shell, theme
  core/                      # constants, providers, services (share, connectivity), utils
  features/
    home/                    # dashboard presentation + next-prayer card
    onboarding/              # 3-step onboarding (welcome, location, reminders)
    splash/                  # branded splash + first-run routing
    location/                # location controller, CityRepository, LocationService, pickers
    prayer_times/            # domain (pure Dart), data (cache + service), application (providers), presentation
    notifications/           # reminder plan (pure), NotificationService boundary, NotificationScheduler
    qibla/                   # compass service boundary, providers, screen + dial painter
    islamic_calendar/        # Hijri service + calendar screen
    settings/                # AppSettings model, SettingsRepository, SettingsController, all settings screens
  shared/                    # cross-feature models (SavedLocation, City) and design widgets
```

Each feature separates `domain/` (pure Dart, no Flutter widgets or platform
channels), `data/` (I/O and platform boundaries), `application/` (Riverpod
providers and controllers) and `presentation/` (screens and widgets). Small
features keep only the layers they need.

### State: Riverpod 3

- `settingsControllerProvider` (`NotifierProvider<SettingsController, AppSettings>`)
  is the single source of truth for preferences. Every setter updates state and
  writes the whole JSON snapshot through `SettingsRepository`.
- Derived values are selectors (`activeLocationProvider`, `use24HourProvider`,
  `calculationConfigProvider`, `hijriOffsetProvider`, `qiblaBearingProvider`, …).
- Async data (`todayPrayerDayProvider`, `nextPrayerProvider`, `monthPrayerDaysProvider`,
  `cityDataProvider`) is exposed through providers so widgets never call the
  calculator or repositories directly.
- `clockProvider` (a `DateTime Function()`) and `nowProvider` make time
  injectable. `nowTickStreamProvider` ticks once per second and is
  auto-disposed when nothing watches it; tests override `nowProvider` with a
  fixed instant to avoid timers.
- Platform services are interfaces with provider overrides:
  `prayerCalculatorProvider`, `prayerCacheStoreProvider`,
  `notificationServiceProvider`, `locationServiceProvider`,
  `cityRepositoryProvider`, `compassServiceProvider`, `shareServiceProvider`,
  `connectivityServiceProvider`.

### Routing: GoRouter

- `routerProvider` builds a single `GoRouter` with `rootNavigatorKey`.
- `initialRouteProvider` decides the initial location (`/splash` in production)
  so tests can start on any screen.
- A `StatefulShellRoute.indexedStack` holds the five tabs: `/home`, `/times`,
  `/qibla`, `/calendar`, `/settings`.
- Secondary pages (`/settings/location|calculation|adjustments|notifications|calendar|about|methodology|privacy`,
  `/onboarding`, `/splash`) are top-level routes pushed above the shell.
- Unknown routes show a friendly error page with a "Go to Home" action.

## Consequences

- Widget tests bootstrap the real `SalatApp` with fake services via
  `ProviderScope` overrides; no widget contains calculation or scheduling logic.
- Switching the calculation engine or a platform integration is a one-line
  provider override (see ADR 0003 for the engine boundary).
