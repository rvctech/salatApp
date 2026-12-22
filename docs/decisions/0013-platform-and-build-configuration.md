# 0013 — Platform configuration and build notes

## Status

Accepted.

## Android

- `compileSdk = 37` (required by `flutter_local_notifications` 23.x and
  AndroidX Core 1.19), `targetSdk`/`minSdk` follow the Flutter template.
- **Core library desugaring** enabled (`isCoreLibraryDesugaringEnabled = true`
  with `com.android.tools:desugar_jdk_libs:2.1.4`) as required by
  `flutter_local_notifications`.
- **Gradle / AGP:** `androidx.core:core-ktx:1.19.0` requires AGP ≥ 9.1.0, and
  AGP 9.1.x requires Gradle 9.3.1. The project therefore uses
  `com.android.application` **9.1.1** in `android/settings.gradle.kts` and
  Gradle **9.3.1** in `gradle-wrapper.properties`. `android.newDsl=false` and
  `android.builtInKotlin=false` remain from the template.
- `AndroidManifest.xml`:
  - label `Salat`;
  - permissions `POST_NOTIFICATIONS`, `VIBRATE`, `RECEIVE_BOOT_COMPLETED`,
    `SCHEDULE_EXACT_ALARM`, `ACCESS_COARSE_LOCATION`, `ACCESS_FINE_LOCATION`;
  - receivers `com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver`
    and `ScheduledNotificationBootReceiver` with `BOOT_COMPLETED`,
    `MY_PACKAGE_REPLACED`, `QUICKBOOT_POWERON` and HTC quickboot intents so
    scheduled reminders survive reboot and app updates.
- `res/drawable/ic_stat_salat.xml`: white crescent-and-star vector used as the
  status-bar notification icon (`ic_stat_salat`).
- Dependency resolution needs network access to Google Maven / Maven Central
  when building (this is a build-time requirement only).
- The debug APK built successfully on Windows (`flutter build apk --debug`,
  ~188 MB debug) and the release APK built successfully as a single universal
  APK (`flutter build apk --release`, 72.5 MB before the extra fonts were
  bundled, 77.5 MB with all 15 font families; R8/tree-shaking enabled, signed
  with the template debug key). Release builds need a real signing
  configuration before distribution (see README).

### Build environment notes observed during implementation

- The first Android build failed with a plugin Kotlin build-cache corruption;
  `flutter clean` resolved it.
- `flutter_local_notifications` 23.x requires AGP ≥ 9.1.0; AGP 9.1.1 requires
  Gradle 9.3.1 (the template shipped AGP 9.0.1 / Gradle 9.1.0).
- `flutter_local_notifications_web` is pulled in transitively by the plugin
  even for mobile-only projects and produces a benign build warning about
  future Kotlin plugin support in `true_compass`.

## iOS

- `ios/Runner/Info.plist`: added
  `NSLocationWhenInUseUsageDescription` (one-time location use to calculate
  prayer times and Qibla) and `ITSAppUsesNonExemptEncryption=false`.
- Deployment target follows the Flutter template (iOS 13.0). No `Podfile` is
  committed: `flutter build ios` / `pod install` generates it on macOS.
- Notification permissions are requested at runtime through
  `flutter_local_notifications` (`DarwinInitializationSettings` disables the
  automatic prompt at startup; sound/alerts are requested when the user opts
  in). Reminder styles map to alert/banner/list presentation with or without
  sound; no critical alerts or badges are used.
- iOS builds cannot be produced on Windows (no Xcode/Simulator); the iOS
  configuration is limited to manifest/plist preparation and Dart-level tests.
  Run `flutter build ios --no-codesign` and device QA on a Mac before release.

## Fonts and assets

- Fonts: static TTF files in `assets/fonts/` registered in `pubspec.yaml`
  under 15 families (`PlusJakartaSans`, `SpaceGrotesk`, `Inter`, `Poppins`,
  `Montserrat`, `Oswald`, `PlayfairDisplay`, `Lato`, `Raleway`, `Nunito`,
  `Rubik`, `BebasNeue`, `PlaypenSans`, `PatrickHand`, `Amiri`) with explicit
  weights; OFL licence text files sit alongside them. See ADR 0015.
- `assets/data/cities.json.gz` is the only bundled data asset.
