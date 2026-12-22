# Salat Flutter App — Development Plan

## 1. Project Overview

Build a polished, reliable Islamic prayer companion as a cross-platform Flutter application for Android and iOS, inspired by the reference website:

- Reference: https://salat-web-three.vercel.app/
- Reference page title: **Salat Times — Prayer Times, Hijri Date & Qibla**
- Primary purpose: help users view accurate daily salah times, prepare for each prayer, find the Qibla direction, and consult the Islamic date/calendar.
- Initial audience and default locale: Kenya, with Nairobi as the initial example location. The app must support users worldwide.

The mobile app should retain the reference product's core concepts while using a mobile-first interface and native device capabilities. Do not assume the website's exact layout or undocumented behavior; use it as a visual/product reference and validate detailed screens against it during implementation.

## 2. Product Goals

1. Show accurate prayer times for the user's current location or a manually selected city.
2. Clearly identify the next prayer and time remaining until it.
3. Provide Qibla direction using the phone's sensors, with calibration and accuracy guidance.
4. Display the current Hijri date and an Islamic calendar.
5. Send dependable, configurable prayer reminders.
6. Work offline after the required location, calculation settings, and calendar data have been cached.
7. Give users control over calculation methods, madhab/asr method, high-latitude rules, time format, and notification preferences.
8. Keep the experience simple, respectful, accessible, and battery-conscious.

## 3. Scope and Priorities

### MVP — Version 1

- Onboarding and location permission flow
- Home dashboard with today's prayer times
- Next-prayer countdown
- Daily Hijri and Gregorian dates
- Manual city/location selection
- Prayer calculation settings
- Qibla compass
- Prayer notifications and adhan/reminder options
- Basic Islamic calendar view
- Offline caching of prayer times and settings
- Settings, privacy information, and app support/about screen

### Version 1.1

- Monthly prayer timetable
- Multiple saved locations
- Home-screen widgets (platform support permitting)
- Optional silent/vibration reminders
- Prayer time adjustment by minutes for each prayer
- Export/share prayer timetable
- More complete Hijri calendar events

### Later / Optional

- Prayer tracking (mark prayers as completed)
- Qibla map view
- Nearby mosques and halal facilities (requires a location/search data provider)
- Custom adhan audio selection
- Wearable or smartwatch companion
- Cloud backup and synchronization (only if accounts are introduced)
- Additional languages

Keep the MVP focused. Do not add accounts, social features, or a backend unless a concrete requirement justifies them.

## 4. Target Platforms and Technology

- Framework: Flutter, using the current stable SDK at project setup.
- Language: Dart with sound null safety.
- Platforms: Android and iOS.
- Architecture: feature-first, layered architecture with clear separation between presentation, domain, and data.
- State management: Riverpod (or another single, consistently applied state-management solution).
- Navigation: GoRouter.
- Local persistence: Isar or SQLite/Drift for structured data; SharedPreferences only for simple settings.
- Location: Geolocator or an actively maintained equivalent.
- Compass/sensors: Flutter compass or a maintained sensor package, with native platform handling if needed.
- Notifications: flutter_local_notifications, including timezone-aware scheduling.
- Connectivity: connectivity_plus, used only to inform the UI—not as proof that a server is reachable.
- Date/time: intl and timezone-aware date handling.
- Prayer calculations: a maintained Dart prayer-time library with documented calculation methods. If no suitable library meets requirements, implement the calculation engine behind a well-tested interface and validate it against trusted reference calculations.
- Testing: flutter_test, integration_test, and unit tests.
- Dependency management: pin compatible package versions and review maintenance, licensing, and platform support before adoption.

Avoid putting calculation logic directly in widgets. The calculation engine must be independently testable.

## 5. Main User Experience and Screens

### 5.1 Splash Screen

- Display the app mark and name.
- Load saved settings and cached location.
- Avoid a long artificial loading animation.
- Navigate to onboarding for first-time users or Home for returning users.

### 5.2 Onboarding

Explain the app's main benefits in a short sequence:

1. Accurate prayer times for a selected location.
2. Prayer reminders at user-selected times.
3. Qibla direction using the device compass.

Request permissions only when the relevant feature is introduced:

- Location: explain why it is needed and offer manual city selection if declined.
- Notifications: explain prayer reminders before requesting permission.
- Sensor access: handle unavailable or restricted compass hardware gracefully.

Never block the app because a permission was denied.

### 5.3 Home Dashboard

This is the primary screen and should make the next prayer immediately obvious.

Display:

- Current location/city
- Gregorian date
- Hijri date
- Current or next prayer name
- Countdown to the next prayer
- Today's prayer timetable:
  - Fajr
  - Sunrise (displayed separately; it is not a salah prayer)
  - Dhuhr
  - Asr
  - Maghrib
  - Isha
- Highlight the next upcoming prayer.
- Show whether a prayer time has passed.
- Provide quick access to Qibla, Calendar, and Settings.

Behavior:

- Recalculate when the date or selected location changes.
- Refresh the countdown without repeatedly recalculating the entire timetable.
- Handle midnight, daylight-saving changes, and time-zone changes correctly.
- If location is unavailable, use the last saved location and clearly label it.

### 5.4 Prayer Times Screen

Provide daily and monthly timetable views.

Daily view:
- All prayer times and sunrise.
- Next prayer highlighted.
- Optional per-prayer adjustment indicators.

Monthly view:
- Calendar/list of daily prayer times.
- Month navigation.
- Share/export action.
- Clearly identify the selected location and calculation settings.

### 5.5 Qibla Screen

Display:

- Compass dial
- Qibla bearing in degrees
- Direction indicator
- Device heading, where available
- Calibration guidance
- A clear warning when sensor accuracy is low or unavailable

Implementation requirements:

- Calculate the initial Qibla bearing from the user's coordinates to the Kaaba.
- Read the device's compass heading and rotate the compass UI accordingly.
- Account for device orientation and sensor conventions.
- Use circular angle arithmetic so the compass does not jump incorrectly around 0°/360°.
- Explain that magnetic interference, metal surfaces, cases, and nearby electronics can reduce accuracy.
- Provide a non-compass fallback showing the calculated bearing and a simple directional explanation.
- Do not claim precise direction when sensor data is unreliable.

### 5.6 Islamic Calendar

Display:

- Gregorian month and year
- Corresponding Hijri month and year
- Daily Hijri date
- Important Islamic dates/events where supported
- Month navigation

Hijri dates can differ by one day depending on local moon-sighting practice and calendar convention. Provide a user-adjustable Hijri date offset (for example, -2 to +2 days) and explain that displayed dates are calendar estimates, not a declaration of moon sighting.

### 5.7 Settings

Organize settings into clear groups:

**Location**
- Use device location
- Select city manually
- Saved locations (if implemented)
- Display selected time zone

**Prayer calculation**
- Calculation method
- Asr juristic method: Standard/Shafi'i or Hanafi
- High-latitude rule
- Per-prayer minute adjustments
- Sunrise display

**Notifications**
- Enable/disable reminders globally
- Enable/disable each prayer individually
- Reminder timing: at prayer time or a chosen number of minutes before
- Sound, vibration, and silent options
- Adhan audio only where legally and technically supported
- Test notification

**Appearance and format**
- Light, dark, and system theme
- 12-hour or 24-hour time
- Language
- Week-start preference if calendar layout requires it

**Calendar**
- Hijri date adjustment
- Calendar convention, if supported

**About**
- App version
- Privacy policy
- Calculation methodology
- Acknowledgements and support/contact

## 6. Prayer-Time Calculation Requirements

Prayer times must be calculated locally on the device wherever possible.

Inputs:

- Latitude and longitude
- Local date
- Time zone
- Calculation method
- Asr juristic method
- High-latitude adjustment rule
- Per-prayer minute adjustments

The calculation engine should return:

- Fajr
- Sunrise
- Dhuhr
- Asr
- Sunset (internal/reference value if needed)
- Maghrib
- Isha

Requirements:

- Support a range of recognized calculation methods, including commonly used methods in East Africa and internationally.
- Do not hard-code Nairobi prayer times.
- Use the selected location's actual time zone, not a fixed UTC offset.
- Handle locations at high latitudes where normal twilight calculations may fail.
- Document how each calculation method defines Fajr and Isha angles or intervals.
- Make calculation settings visible to the user.
- Include a small, clearly explained default configuration suitable for first launch in Kenya; allow the user to change it.
- Validate outputs against trusted calculation references for multiple cities and dates.
- Keep the calculation provider replaceable so future corrections do not require rewriting the UI.

Important: prayer-time calculation conventions vary. The app must not imply that one method is universally correct.

## 7. Location and Time-Zone Handling

Location flow:

1. Ask permission with a clear explanation.
2. Obtain coordinates when permission is granted.
3. Resolve the relevant time zone.
4. Calculate prayer times locally.
5. Cache the selected coordinates, city label, and time zone.
6. Allow manual city selection if permission is denied or location is inaccurate.

Requirements:

- Do not repeatedly request GPS updates when the user is stationary.
- Prefer a one-time location fix and refresh only when needed.
- Provide a manual location fallback.
- Clearly show the active location.
- Handle denied, restricted, disabled, and unavailable location services.
- Avoid storing a precise location on a remote server in the MVP.

If a geocoding service is used for city names or manual search, document its provider, limits, privacy implications, and offline fallback.

## 8. Notifications and Adhan

Prayer reminders are a core feature and require careful platform-specific implementation.

For each prayer, users should be able to choose:

- No notification
- At prayer time
- A configurable number of minutes before
- Silent notification
- Sound/vibration reminder
- Adhan audio, if supported and explicitly enabled

Technical requirements:

- Schedule notifications locally on the device.
- Use local time-zone-aware scheduling.
- Recalculate and reschedule after location, date, calculation method, time zone, or adjustment changes.
- Refresh schedules after device reboot where platform support allows.
- Handle Android notification permission and exact-alarm restrictions according to the OS version.
- Handle iOS notification authorization and scheduling limits.
- Do not promise that an alarm will always play full adhan audio; operating-system restrictions, Focus modes, silent settings, and manufacturer battery management may affect delivery.
- Avoid duplicate notifications when schedules are refreshed.
- Provide a test notification and clear troubleshooting guidance.

Use a single notification scheduling service rather than scheduling notifications independently from multiple screens.

## 9. Offline-First Behavior

The core app should not need internet after installation and initial configuration.

Available offline:

- Prayer-time calculations
- Cached location and settings
- Daily and monthly timetable generation
- Qibla bearing calculation (compass hardware permitting)
- Previously bundled or cached Hijri calendar data
- Locally scheduled notifications

Internet may be used for:

- Searching for a city, if a geocoding provider is selected
- Updating optional Islamic calendar/event data
- Downloading optional audio assets
- App updates

Provide sensible offline states and never show a blank screen because a network request failed.

## 10. Data Model

Suggested local models:

### AppSettings
- themeMode
- languageCode
- timeFormat
- useDeviceLocation
- selectedLocationId
- calculationMethodId
- asrMethod
- highLatitudeRule
- hijriDateOffset
- perPrayerAdjustments
- onboardingCompleted

### SavedLocation
- id
- displayName
- latitude
- longitude
- timeZoneId
- isCurrent
- createdAt

### PrayerNotificationSettings
- prayerName
- enabled
- reminderType
- minutesBefore
- soundEnabled
- vibrationEnabled

### PrayerDay
Prefer calculating prayer times on demand and caching by a stable key:
- date
- location coordinates or location ID
- timeZoneId
- calculation method
- Asr method
- high-latitude rule
- adjustments
- calculated prayer times

Do not cache prayer times without including the calculation settings and time zone in the cache key.

## 11. Suggested Flutter Project Structure

```text
lib/
  main.dart
  app/
    app.dart
    router.dart
    theme/
      app_theme.dart
      colors.dart
      typography.dart
  core/
    constants/
    errors/
    extensions/
    services/
      location_service.dart
      timezone_service.dart
      notification_service.dart
      storage_service.dart
    utils/
  features/
    onboarding/
      data/
      domain/
      presentation/
    home/
      data/
      domain/
      presentation/
    prayer_times/
      data/
      domain/
      presentation/
    qibla/
      data/
      domain/
      presentation/
    islamic_calendar/
      data/
      domain/
      presentation/
    settings/
      data/
      domain/
      presentation/
  shared/
    models/
    widgets/
```

Keep domain logic independent of Flutter widgets and platform APIs. Use repositories/interfaces to make services mockable in tests.

## 12. Design Direction

Visual direction:

- Modern, calm, minimal, and respectful.
- Strong readability and clear hierarchy.
- Use a restrained Islamic-inspired visual identity without excessive ornamentation.
- Consider deep emerald/green, warm neutral backgrounds, and subtle gold accents; verify contrast in both themes.
- Use a consistent spacing, typography, icon, and corner-radius system.
- Support dynamic text sizing and accessibility.
- Avoid cluttering the home screen with secondary information.

Suggested navigation:

- Home
- Prayer Times
- Qibla
- Calendar
- Settings

Use a bottom navigation bar for the main sections. Keep the next prayer and countdown prominent on Home.

## 13. Security, Privacy, and Permissions

- Do not require user registration for the MVP.
- Do not upload precise location data to a server.
- Request location and notification permissions only when needed.
- Explain why each permission is requested.
- Store settings locally.
- Do not include analytics that collect sensitive location data by default.
- If analytics or crash reporting is added, document what is collected and provide appropriate consent/privacy disclosures.
- Publish a privacy policy describing location, notifications, and any third-party services.

## 14. Testing and Quality Assurance

### Unit tests
- Prayer-time calculations across methods and dates
- Asr calculation differences
- High-latitude rules
- Time-zone and daylight-saving transitions
- Midnight/date-boundary behavior
- Qibla bearing calculations for known coordinates
- Circular compass-angle calculations
- Hijri date offset behavior
- Notification schedule generation and duplicate prevention
- Cache-key correctness

### Widget tests
- Home dashboard states
- Next-prayer highlighting and countdown
- Daily/monthly prayer timetable
- Settings controls
- Permission-denied and offline states
- Light and dark themes

### Integration tests
- First launch and onboarding
- Permission granted/denied flows
- Manual location selection
- Changing calculation settings and verifying refreshed times
- Enabling/disabling reminders
- Relaunch and reboot-related schedule recovery where testable
- Offline operation

### Device testing
Test on:
- Multiple Android versions and manufacturers
- At least one small and one large Android screen
- Multiple iPhone sizes and supported iOS versions
- Devices with and without a reliable compass sensor

### Acceptance criteria
- Prayer times match the chosen calculation method within the agreed tolerance against trusted references.
- Changing location or calculation settings refreshes the timetable.
- The app remains usable when location permission is denied.
- Qibla screen explains unavailable or inaccurate sensor readings.
- Notifications are not duplicated after schedule refresh.
- Cached core functionality works without internet.
- No critical screen overflows at supported text sizes.

## 15. Development Phases

### Phase 1 — Project foundation
- Create Flutter project and configure Android/iOS.
- Establish architecture, routing, theme, and state management.
- Add local storage and core service interfaces.
- Build reusable design components.

### Phase 2 — Prayer calculation and location
- Integrate and validate calculation engine.
- Implement location permission and manual location selection.
- Implement time-zone resolution.
- Add settings and local caching.
- Build prayer timetable UI.

### Phase 3 — Home dashboard
- Build date/location header.
- Add next-prayer logic and countdown.
- Add today's prayer list and navigation.
- Handle loading, permission, and offline states.

### Phase 4 — Qibla
- Implement Kaaba bearing calculation.
- Integrate compass/sensor readings.
- Add calibration and low-accuracy states.
- Test on physical devices.

### Phase 5 — Hijri calendar
- Add Hijri date display.
- Build monthly calendar.
- Add configurable date offset.
- Document calendar convention and limitations.

### Phase 6 — Notifications
- Implement notification permission flow.
- Schedule prayer reminders.
- Handle rescheduling, time-zone changes, and reboot behavior.
- Test Android and iOS restrictions.

### Phase 7 — Polish and release
- Complete accessibility and responsive layouts.
- Run unit, widget, and integration tests.
- Optimize battery usage and startup performance.
- Prepare app icon, screenshots, privacy policy, and store listing.
- Release internal builds, then closed testing, then production.

## 16. Definition of Done

The MVP is ready when:

- A user can install and use the app without creating an account.
- The app can determine or accept a location and show prayer times.
- The next prayer and countdown update correctly.
- Calculation settings are configurable and persist.
- The Qibla screen works on supported devices and degrades gracefully without a compass.
- Hijri date and calendar are displayed with a clear date-adjustment option.
- Prayer reminders can be configured and scheduled without duplicates.
- Core features work offline.
- Privacy, permission, and calculation-method explanations are available.
- Automated tests cover the critical calculation and scheduling logic.
- Android and iOS release builds pass QA.

## 17. Important Implementation Notes for the Coding Agent

1. Start by inspecting the reference website and documenting its actual visible sections, content hierarchy, colors, typography, and interactions. Do not invent details about the website.
2. Build a Flutter-native experience; do not simply embed the website in a WebView.
3. Prioritize prayer-time correctness over visual polish. Validate the calculation engine before building complex UI around it.
4. Keep all prayer calculations deterministic and unit-tested.
5. Treat location, time zone, calculation method, Asr method, and adjustments as inputs to every timetable calculation.
6. Do not hard-code one city's prayer times.
7. Do not assume compass readings are accurate; expose sensor status and a fallback.
8. Use local notifications and explain OS limitations.
9. Keep the MVP offline-first and account-free.
10. Do not add paid APIs, subscriptions, advertisements, analytics, or a backend without explicit product approval.
11. Record important technical decisions in `docs/decisions/`.
12. Before adding a package, check that it is maintained and supports the target Android/iOS versions.

## 18. Initial Defaults

Use these as provisional first-run defaults, and make them configurable:

- Initial example location: Nairobi, Kenya (not a hard-coded user location).
- Theme: System.
- Time format: 12-hour or device locale default.
- Location: Ask the user; offer manual city selection.
- Calculation method: Select a documented method appropriate for the initial Kenya launch and clearly display its name. Confirm the preferred local convention before release.
- Asr method: Standard by default, configurable to Hanafi.
- Hijri adjustment: 0 days by default.
- Notifications: Off until the user grants permission and enables them.

## 19. Open Product Decisions Before Release

Resolve these decisions during implementation rather than silently guessing:

- Which prayer calculation convention should be the default for Kenya?
- Which Hijri calendar source/convention should be used?
- Should the app include full adhan audio, or only notification reminders in the first release?
- Which languages are required at launch?
- Should multiple saved locations be part of the MVP or a later release?
- Is prayer tracking wanted, or should the first release remain a prayer-times utility?

---

**Recommended build order:** calculation engine → location/time-zone handling → prayer timetable → Home dashboard → Qibla → Hijri calendar → notifications → polish and release.
