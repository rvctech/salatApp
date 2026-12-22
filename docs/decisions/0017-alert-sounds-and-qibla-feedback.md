# 0017 — Alert sounds (ping, short adhan, full adhan) and Qibla feedback

## Status

Accepted. Supersedes the "reminders only, no adhan" part of ADR 0007.

## Context

Users asked for:

- the phone to **vibrate and play a ping** when the Qibla compass is aligned;
- a choice of **ping or adhan** when a prayer time arrives, with both a
  **short adhan** — *"Allahu akbar, Allahu akbar" only* — and the **full
  adhan**;
- everything continuing to work offline.

The reference site (`salat-web-three.vercel.app`) bundles `adhan.mp3`, offers
`alertSound: "ping" | "adhan"`, synthesises the ping with WebAudio (sine tones
at 880 Hz then 1174.66 Hz, 0.28 s apart, exponential decay) and uses vibration
for alerts.

## Decision

### Bundled sound assets (`tool/build_sounds.py`)

| Asset | Content | How it is made |
| --- | --- | --- |
| `assets/sounds/ping.wav` | Gentle two-note ping (A5 880 Hz → D6 1174.66 Hz) | Synthesised in Python (sine, 20 ms attack, exponential decay) matching the reference site's WebAudio ping; 16-bit PCM mono 44.1 kHz, ~0.8 s |
| `assets/sounds/chime.wav` | Three-note chime (E5 → A5 → E6) for dhikr target completion | Same synthesis, matching the reference site's completion chime |
| `assets/sounds/adhan_short.mp3` | **Opening takbir only** — "Allahu akbar, Allahu akbar" (~11 s) | The first two phrases of the reference `adhan.mp3` (0.55–11.6 s, faded out in the pause before "Ash-hadu…"), 96 kbps mono MP3 |
| `assets/sounds/adhan_full.mp3` | Complete adhan (~1 min 26 s) | The reference site's `adhan.mp3`, bundled unchanged |

Copies for platform notifications:

- **Android**: `android/app/src/main/res/raw/ping.wav`,
  `adhan_short.mp3`, `adhan_full.mp3` (raw resources used by notification
  channels). Verified identical to the bundled assets in tests.
- **iOS**: `ios/Runner/ping.wav`, `adhan_short.caf`, `adhan_full.caf` — local
  notification sounds must be CAF/AIFF/WAV files in the app bundle, so the
  adhans are converted to IMA4 CAF (22.05 kHz mono, ~130 KB / ~1 MB) and all
  three files are added to the Runner target's Copy Bundle Resources in
  `project.pbxproj`.
- `pubspec.yaml` exposes `assets/sounds/` for in-app playback.

All audio is bundled; nothing is streamed or downloaded at runtime. The
generator script is reproducible (it uses the ffmpeg binary from
`imageio_ffmpeg` when available for the trim and CAF conversion).

### Alert sound setting

- New `AlertSound` enum in `app_settings.dart`:
  - `ping` — "Ping": gentle two-note chime (default);
  - `adhanShort` — "Short adhan": *"Allahu akbar, Allahu akbar" — the opening
    takbir only*;
  - `adhanFull` — "Full adhan": the complete call to prayer.
- `AppSettings.alertSound` (default `ping`) is persisted in
  `salat.settings.v1` under `alertSound`; unknown/missing values fall back to
  `ping`. `SettingsController.setAlertSound` saves immediately.
- The alert sound applies to reminders whose per-prayer style is **Sound**.
  Vibrate and Silent reminders are unchanged.
- `reminderPlanSignature` includes the alert sound, so changing it reschedules
  all pending reminders.

### Notification delivery

- Android channels (versioned ids so existing installs get the new sounds;
  channel settings are immutable once created):
  - `kChannelPing = salat_reminders_ping_v1` — `RawResourceAndroidNotificationSound('ping')`, notification audio usage;
  - `kChannelAdhan = salat_reminders_adhan_v1` — `RawResourceAndroidNotificationSound('adhan_short' | 'adhan_full')`, `AudioAttributesUsage.alarm` so the adhan is audible even when media volume is low;
  - `salat_reminders_vibrate` and `salat_reminders_silent` unchanged.
- iOS: `DarwinNotificationDetails(sound: …, presentSound: true, presentAlert/Banner/List: true)` with `ping.wav` for Ping, `adhan_short.caf` for Short adhan and also for Full adhan (iOS caps notification sounds at 30 s, so the 86 s full adhan would otherwise fall back to the generic system sound; the in-app preview still plays the full recording).
- `NotificationService.replaceSchedule(reminders, sound: …)` and
  `showTestNotification(style:, sound:)` receive the chosen sound;
  `NotificationScheduler` passes `settings.alertSound` and test notifications
  use the selected sound with the first enabled prayer's style.
- Reminder Settings gains an **Alert sound** card (`alert-sound-card`) with
  three selectable rows (`alert-sound-ping`, `alert-sound-adhanShort`,
  `alert-sound-adhanFull`), each with a preview button
  (`preview-sound-<id>`). Tapping a row selects it, saves, reschedules and
  plays a preview; preview buttons play without changing the selection.
- Copy that previously said reminders never play the adhan was updated in
  onboarding, reminder settings help and Methodology.

### Qibla alignment feedback

- In `QiblaScreen`, every compass sample computes the heading and the angular
  distance to the Qibla bearing (great-circle bearing from `qiblaBearingProvider`).
- When the phone is within the 5° alignment tolerance
  (`QiblaDialPainter.alignmentTolerance`) and the reading is dependable (not
  `needsCalibration`), Salat **vibrates** (`HapticsService.qiblaAligned`: heavy
  impact followed by a medium impact 110 ms later) and **plays the ping**
  (`SoundService.playPing` → `assets/sounds/ping.wav`).
- Feedback fires **once** per alignment: it re-arms only after turning more
  than 8° away (tolerance + 3° hysteresis), so holding the phone steady gives a
  single ping rather than a repeating sound. Low/unreliable accuracy readings
  never trigger feedback.
- The "For best accuracy" guidance card includes a tip explaining the
  vibration + ping (`qibla-feedback-tip`).

### Service boundaries

- `SoundService` (`lib/core/services/sound_service.dart`,
  `soundServiceProvider`): `playPing`, `playChime`, `playAdhanShort`,
  `playAdhanFull`, `stopAdhan`, `dispose`. Implementation
  `AudioPlayersSoundService` uses `audioplayers` ^6.8.1 with bundled assets and
  swallows playback errors. Replaced by `FakeSoundService` in tests.
- `HapticsService` (`lib/core/services/haptics_service.dart`,
  `hapticsServiceProvider`): `selection`, `qiblaAligned`, `dhikrTarget`,
  `prayerAlert`. Implementation uses Flutter's built-in `HapticFeedback`
  (no extra plugin); replaced by `FakeHapticsService` in tests.

## Consequences

- The app grows by the two adhan recordings (~1.45 MB MP3 in assets + 1.45 MB
  raw copy + ~1.1 MB iOS CAF) and the `audioplayers` plugin; the release APK
  still stays under ~82 MB.
- Adhan notifications on Android play on the alarm audio stream; on iOS the
  custom sounds must be verified on a physical device (iOS could not be built
  in this environment).
- Notification permission / exact alarm / DND rules still apply; the in-app
  help explains them. **Release builds:** the status icon and raw sounds are
  referenced by name at runtime and must stay covered by
  `android/app/src/main/res/raw/keep.xml` (see ADR 0022); without it the
  release shrinker strips them and reminders report "blocked".
- If audio is unavailable (e.g. emulator without audio output, silent mode),
  the ping/chime is silently skipped and the visual feedback still works.
- iOS limits custom notification sounds to 30 seconds. The short adhan (~11 s)
  and ping (~0.8 s) work on both platforms; on iPhone the Full adhan choice
  notifies with the short adhan clip, while Android plays the full 86-second
  recording. In-app previews play the full recording on both platforms.
