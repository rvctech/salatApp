# 0007 — Prayer reminders and notification scheduling

## Status

Accepted.

## Context

`plan.md` requires local prayer reminders with per-prayer enable/disable,
at-time or before-minutes timing, sound/vibration/silent style, a test
notification, and no duplicates after refresh. It also lists an open decision:
full adhan audio vs reminder notifications for the first release.

## Decision

### Product choice

- **Reminders only in the first release — superseded by ADR 0017.** Reminders
  arrive as local notifications. ADR 0017 adds a choice of alert sound for
  Sound-style reminders: **Ping**, **Short adhan** ("Allahu akbar, Allahu
  akbar" only) or **Full adhan**, all bundled offline. There is still no
  in-app adhan player at prayer time beyond the notification sound.
- Defaults: reminders globally **off** until permission is granted; all five
  prayers enabled individually, at prayer time, sound style. Per-prayer
  configuration is stored sparsely (`AppSettings.reminders`): any prayer
  without an entry uses `AppSettings.defaultReminder` (enabled, 0 minutes,
  sound), so a partial map never silently disables other prayers.
- Timing options: 0 (at prayer time), 5, 10, 15, 30 or 60 minutes before
  (`kReminderTimingOptions`); model supports 0–120. Negative results are
  skipped.
- Styles: `sound` (sound + vibration; Android channel depends on the chosen
  alert sound — `salat_reminders_ping_v1` or `salat_reminders_adhan_v1`, see
  ADR 0017; importance max), `vibrate` (no sound, vibration, channel
  `salat_reminders_vibrate`, importance high), `silent` (no sound/vibration,
  channel `salat_reminders_silent`, importance low, `silent: true`). Android
  channels are created up front because channel settings are immutable after
  creation. iOS maps the styles to alert/banner/list with or without sound.

### Scheduling

- Horizon: **10 days** (`kNotificationHorizonDays`), so at most 5 × 10 = 50
  pending reminders — below iOS's 64 pending-notification limit even with the
  test notification. A reminder that would fire within
  `kNotificationScheduleLead` (5 s) is skipped to avoid a late/duplicate fire.
- Deterministic IDs: `((year − 2000) × 10000 + month × 100 + day) × 10 + slot`
  where slot is 1..5 for Fajr, Dhuhr, Asr, Maghrib, Isha (e.g. 2612221 for
  Fajr on 2026-12-22). IDs stay below 10 million and never collide with the
  test notification ID `kTestNotificationId = 2000000001`. Because IDs are
  stable per date+prayer, re-scheduling overwrites rather than duplicates.
- `buildReminderPlan` (pure, unit-tested) builds the sorted, de-duplicated list
  from consecutive `PrayerDay`s, applying each prayer's minutes-before and
  style. Copy: "Fajr time · 5:00 AM" / "It is time for Fajr in Nairobi." at
  time; "Fajr in 15 min" / "Fajr begins at 5:00 AM in Nairobi." before.
- `NotificationScheduler` is the **only** writer to the plugin. It:
  - serializes syncs through an internal future queue,
  - skips platform work when a signature
    (`reminderPlanSignature`: enabled flag, local date, horizon, engine
    version, location id/coordinates/zone/country, method/Asr/high-latitude/
    adjustments, clock format, every prayer's reminder) is unchanged,
  - calls `replaceSchedule`, which cancels all pending notifications before
    scheduling the new list (so a refresh can never leave duplicates),
  - stores signature, count and timestamp under
    `salat.notifications.signature.v1`, `…count.v1`, `…scheduledAt.v1`,
  - swallows scheduling errors so the UI never breaks.
- `SalatApp` triggers sync on startup (forced, post-frame), when
  `notificationInputsProvider` changes (fires on settings changes and at local
  midnight, not every second), and on `AppLifecycleState.resumed`. Android's
  `ScheduledNotificationBootReceiver` handles reboot/app-update reschedules of
  already-scheduled notifications; reopening the app reconciles anything
  stale.
- Permission is requested only when the user opts in: onboarding's "Enable
  reminders", the reminder switch, or the enable/test buttons. On Android 13+
  `requestNotificationsPermission` is used; on iOS alert+sound permissions are
  requested explicitly. Denial is never blocking and is explained with a route
  to system settings.
- Android 12+: `canScheduleExactAlarms()` is checked; exact
  (`exactAllowWhileIdle`) is used when allowed, otherwise inexact
  (`inexactAllowWhileIdle`) so reminders may be delayed a few minutes.
  Reminder settings shows an "Exact alarms are not allowed" notice with an
  "Allow exact alarms" button and a status line when allowed.
- System-level block: if reminders are on in Salat but the OS reports
  notifications disabled, a "Notifications are blocked in system settings"
  notice offers "Open system settings" and "Check again".
- Test notification: posts immediately with ID `kTestNotificationId` using the
  style of the first enabled prayer (sound if none enabled), requesting
  permission first if needed; a snackbar reports success or failure.
- Android manifest declares `POST_NOTIFICATIONS`, `VIBRATE`,
  `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM` and the plugin's
  `ScheduledNotificationReceiver` / `ScheduledNotificationBootReceiver`;
  notification icon is the white `ic_stat_salat` vector.

## Consequences

- No duplicate reminders are possible after refresh: deterministic IDs +
  cancel-all-then-reschedule + signature short-circuit.
- Delivering exact-time reminders is subject to OS battery optimizations and
  Do-Not-Disturb; the in-app help explains this and suggests excluding Salat
  from battery optimization where reminders arrive late.
- Because reminders are local only, a user who never reopens the app still
  receives only the days already scheduled (10-day horizon); the boot receiver
  restores them after reboot.
