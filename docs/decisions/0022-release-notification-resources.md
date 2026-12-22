# 0022 — Keep notification resources in release builds; refresh permission on resume

## Status

Accepted. Amends ADR 0017 (reminders / alert sounds).

## Context

User report: *"The prayer reminder settings is blocked even when I give it
access it says blocked."*

Reproduced on a release APK in the Android emulator (Pixel 6, Android 12),
with logcat:

```
Notification initialization failed: PlatformException(invalid_icon, The resource
ic_stat_salat could not be found. Please make sure it has been added as a
drawable resource to your Android head project., null, null)
```

`aapt2 dump resources app-release.apk` showed that the release APK contained
**neither** `drawable/ic_stat_salat` **nor** `raw/ping`, `raw/adhan_short`,
`raw/adhan_full`. The sources exist in `android/app/src/main/res/`, but the
release build's resource shrinker strips resources that are not referenced
statically. `flutter_local_notifications` looks the status icon and the sound
resources up **by name at runtime** (`getIdentifier`), so they were removed:

- `LocalNotificationService.initialize()` failed (`invalid_icon`) and left
  `_initialized = false`;
- every permission/schedule/test call then returned `false`, so Prayer
  reminders showed **"Notifications are blocked in system settings"** even when
  the OS permission was granted, and no reminder was ever scheduled;
- debug builds and widget tests do not shrink resources, which is why this was
  invisible in development.

A second, independent usability problem: the Prayer reminders screen read the
system permission only on first open / manual "Check again". Returning from
the system notification settings (via "Open system settings") left the stale
"blocked" notice on screen until the user found the small "Check again"
button.

## Decision

### 1. Explicit resource keep rule

`android/app/src/main/res/raw/keep.xml`:

```xml
<resources xmlns:tools="http://schemas.android.com/tools"
    tools:keep="@drawable/ic_stat_salat,@raw/ping,@raw/adhan_short,@raw/adhan_full" />
```

The `tools:keep` rule tells the Android resource shrinker to always keep the
notification status icon and all three alert sounds (the names match the
`kRawSound*` constants in `app_constants.dart`).

### 2. Refresh permission state when the app resumes

`_NotificationSettingsScreenState` is now a `WidgetsBindingObserver`:
`didChangeAppLifecycleState(AppLifecycleState.resumed)` calls
`_refreshSystemState()` automatically. Returning from the system settings
screen clears the blocked notice (and refreshes exact-alarm status) without
tapping "Check again". The "Check again" button remains.

### 3. Regression tests

- `test/unit/android_notification_resources_test.dart`:
  - `res/raw/keep.xml` exists, has `tools:keep` and lists
    `@drawable/ic_stat_salat` and `@raw/ping|adhan_short|adhan_full`;
  - each kept resource exists in the Android source set and is non-empty;
  - the service still initialises with `ic_stat_salat` and the `kRawSound*`
    constants are all covered by the keep rule.
- `test/widget/notification_settings_test.dart`: "returning from system
  settings re-checks the permission automatically" simulates paused →
  resumed after the fake service is allowed and expects the blocked notice to
  disappear without tapping "Check again".

## Consequences

- The release APK now contains `drawable/ic_stat_salat` and the three raw
  sounds (`aapt2 dump resources` confirms `0x7f07007b drawable/ic_stat_salat`,
  `raw/ping`, `raw/adhan_short`, `raw/adhan_full`).
- Verified on an Android 12 emulator with the release APK:
  - launch produces no "Notification initialization failed" log lines;
  - Settings → Prayer reminders shows "On · 5 of 5 prayers enabled" with no
    blocked notice;
  - "Send a test notification" posts "Salat test reminder" with icon resource
    `ic_stat_salat` on the chosen alert-sound channel;
  - `dumpsys alarm` lists the scheduled `ScheduledNotificationReceiver`
    alarms.
- APK size grew from 81.3 MB to **82.9 MB** because the alert-sound raw
  resources (previously stripped by mistake) are now actually packaged.
- Any future notification resource referenced only by name on Android must be
  added to this keep rule; the unit test enforces that the raw sounds listed
  in `app_constants.dart` are kept.
- iOS is unaffected by Android resource shrinking; its notification sounds
  remain bundled as CAF/WAV resources (ADR 0017).
