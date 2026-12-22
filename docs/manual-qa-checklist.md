# Manual QA checklist (physical devices)

The automated suite (`flutter test`, 483 tests) covers calculations, cache
keys, reminder plans, scheduler behaviour with fakes, and all screens with
fake services. The items below depend on real OS behaviour, hardware or a Mac
and must be checked manually before release.

## Build & install

- [ ] `flutter clean && flutter pub get`
- [ ] `flutter analyze` → no issues
- [ ] `flutter test` → all tests pass
- [ ] `flutter build apk --release --split-per-abi` (or `--release`) succeeds
      with a real upload keystore configured (template currently signs release
      with the debug key)
- [ ] `flutter build appbundle --release` succeeds for Play Console
- [ ] On macOS: `flutter build ios --no-codesign` (and archive with a team)
      succeeds; `pod install` completes; app launches on a simulator/device
- [ ] Install the APK on at least two Android versions (e.g. Android 10/11 and
      Android 14/15) and two manufacturers (e.g. Pixel and Samsung/Xiaomi)

## First launch & onboarding

- [ ] Cold start shows the branded splash, then onboarding for a fresh install
- [ ] "Get started" → location step shows "Nairobi, Kenya" flagged as
      "Starting default"
- [ ] "Use my location": first prompt asks for location permission; granting
      resolves a nearby city name and continues
- [ ] Denying location shows the inline error, offers manual city selection,
      and "Continue" still works
- [ ] Denying permanently shows "Open app settings"
- [ ] Turning device location services off shows "Open location settings"
- [ ] "Choose a city instead" opens the offline picker; search finds a city
      offline; selecting it updates the current selection
- [ ] Reminders step: "Enable reminders" triggers the OS notification prompt;
      granting schedules reminders and shows "Start using Salat"; denying or
      "Continue without reminders" still finishes onboarding
- [ ] "Skip" on step 1 completes onboarding
- [ ] Second launch goes splash → Home (no onboarding)

## Home & timetable

- [ ] Bottom bar has exactly five destinations: Home, Qibla, Worship,
      Calendar, Settings — there is no Times tab
- [ ] Home shows: brand/location chip (with a "Default" pill while the
      provisional Nairobi default is active), dates, the Next prayer card,
      the Today's prayer times list (five prayers + Sunrise) with a
      "Monthly view" button, the calculation card and the offline footer.
      It shows **no** Qibla direction card and **no** "You are viewing … as
      the default location" info banner
- [ ] Location chip opens the GPS/manual chooser; switching updates the
      chip (the Default pill disappears for a real city), Home's timetable
      and the next-prayer card immediately
- [ ] Turning on airplane mode shows the offline banner but everything works
- [ ] Next-prayer countdown ticks every second and rolls to the next prayer
      at the exact prayer time; after Isha it shows tomorrow's Fajr
- [ ] Changing calculation method / Asr / adjustments in Settings refreshes
      the Home next-prayer countdown and today's timetable immediately
- [ ] "Monthly view" on Home opens the Prayer Times page above the tabs
      (no bottom bar, back arrow visible) straight on the monthly table; the
      back arrow returns to Home with the bottom bar restored
- [ ] The Prayer Times page's Monthly segment builds the full month offline,
      highlights today, navigates across months and the year boundary,
      "Today" returns; switching to Daily shows the date card, UP NEXT, the
      full calculation summary and Change/Edit shortcuts
- [ ] Share (daily and monthly, from the Prayer Times page) opens the system
      share sheet with the expected text
- [ ] The Qibla tab shows the compass/bearing (and Home has no compass card)
- [ ] 12/24-hour, show Sunrise, Hijri offset and theme changes apply everywhere

## System back navigation

- [ ] On each bottom-bar tab other than Home (Qibla, Worship, Calendar,
      Settings), press the Android back button and use the back gesture:
      the app returns to **Home** and does not exit (test both button and
      edge-swipe gesture on Android 13+ / predictive back)
- [ ] On Home, back exits the app normally (or returns to the previous app)
- [ ] From a pushed page (Home → Monthly view → Prayer Times, or Settings → a
      sub-page), back pops that page to its parent first; from the parent
      tab the next back goes Home
- [ ] An open sheet/dialog (location chooser, option sheet, city picker)
      closes on back without navigating away
- [ ] The same back-to-Home behaviour works while the interface is in
      Arabic (right-to-left)

## Location settings

- [ ] Home location chip opens the chooser: "Use my current location" (GPS)
      and "Choose a city manually" (offline list); choosing GPS gets a fix and
      switches to the nearest city; choosing manual opens the city picker
- [ ] Denying GPS permission shows the explanation snackbar pointing to manual
      selection, and the previous location stays active
- [ ] "Use my current location" obtains a fix, stores "Device location", and
      never adds the previous default to saved locations
- [ ] Switching A → B → A keeps the non-active manual city under Saved
      locations; tapping it switches back; the remove button removes it
- [ ] Offline search finds cities by name, alternate name, region and country
      without any network connection
- [ ] Saved list stops at 8 entries

## Qibla compass

- [ ] On a device with a magnetometer: first reading appears, heading changes
      smoothly as the phone rotates, turns across 0°/360° without a jump
- [ ] Turn instruction matches the dial; "Facing the Qibla" appears within ±5°
- [ ] Moving near metal triggers the calibration banner; figure-eight motion
      recovers accuracy
- [ ] Bearing matches an independent source for your city
- [ ] On an emulator or device without a compass: fallback card + north-up
      dial are shown and useful; "Check sensor again" retries
- [ ] If the OS requires sensor permission: "Enable compass" prompt flow
      works; if denied, "Open settings" and "Check again" work
- [ ] Changing the active location updates the bearing, distance and
      declination input
- [ ] Turning the phone to face the Qibla (live compass, good accuracy)
      vibrates once and plays the soft ping; it does not repeat while staying
      aligned; turning away (> 8°) and back triggers it again
- [ ] With low/unreliable accuracy (calibration banner) no ping or vibration
      fires even if the heading roughly matches
- [ ] Silent mode / media volume behaviour: the ping respects the device's
      sound settings; audio unavailability never crashes the screen

## Hijri calendar

- [ ] Today's Hijri date matches Umm al-Qura references for your region (±
      local sighting adjustment)
- [ ] Offset stepper on the Calendar and in Calendar settings shifts dates,
      clamps at ±2, resets to 0, and persists across restarts
- [ ] Events, "Coming up next" and the day sheet show correct dates; ordering
      changes consistently with the offset
- [ ] Week start preference changes the grid order

## Reminders (real OS behaviour)

- [ ] Android 13+: permission prompt appears when opting in; after denial,
      settings write "reminders off" and explain
- [ ] Android 12+: with exact alarms allowed, reminders arrive on time;
      with exact alarms denied, the "Exact alarms are not allowed" notice and
      "Allow exact alarms" button open the system screen; reminders still
      arrive (possibly a few minutes late)
- [ ] Turning reminders off cancels all pending notifications (check the OS
      notification/incoming list)
- [ ] Changing location, method, Asr, adjustments, timing or style replaces
      the pending schedule without duplicates (count pending notifications)
- [ ] Reloading the app repeatedly / toggling settings does not duplicate
      notifications
- [ ] **Release build check:** install the release APK (not debug) and confirm
      Prayer reminders opens with no "Notifications are blocked in system
      settings" notice when the OS permission is granted; "Send a test
      notification" posts with the Salat status-bar icon and selected sound;
      `adb shell dumpsys alarm | grep salatapp` lists scheduled reminders
- [ ] Revoke notification permission in system settings (or deny the prompt),
      open Prayer reminders (blocked notice appears), then allow it in system
      settings and return to the app: the notice clears automatically on
      resume without tapping "Check again"
- [ ] "Send a test notification" posts immediately with the expected style
      and the selected alert sound
- [ ] Alert sound card: Ping, Short adhan and Full adhan can be selected; each
      plays its preview on tap and via the play button; the choice persists
      and reschedules pending reminders
- [ ] Short adhan plays only "Allahu akbar, Allahu akbar"; Full adhan plays
      the complete call to prayer (~1 min 26 s) on Android; ping plays the
      two-note chime
- [ ] On iPhone: ping and short adhan play as notification sounds; Full adhan
      notifies with the short adhan clip (iOS 30 s notification sound limit);
      full adhan still plays in the in-app preview
- [ ] Device restart: scheduled reminders still fire afterwards (boot
      receiver); reopening the app refreshes the 10-day horizon
- [ ] Do-Not-Disturb / battery saver behaviour matches the in-app help text
- [ ] Notification icon appears correctly (white crescent/star) on Android
      status bars across OS versions and OEM skins

## Worship tab

- [ ] Bottom bar has five destinations (Home, Qibla, Worship, Calendar,
      Settings) and Worship opens on Prayer Tracker
- [ ] Prayer Tracker: tapping each prayer marks it done (check + "Done", time
      shown); progress bar and "N/5 today" update; completing all five shows
      "Complete", plays the chime, and shows "5/5 today · 1-day streak"; the
      last-7-days grid shows the expected counts; state survives an app restart
- [ ] Unchecking a prayer breaks the streak correctly; previously completed
      consecutive days count toward the streak
- [ ] During Ramadan (e.g. set the device date or Hijri offset): Fasting
      Tracker appears with "x/y fasts kept"; Fasted today / Missed toggle and
      persist; tapping the same status clears it; the card is absent outside
      Ramadan
- [ ] Dhikr Counter: six phrases switch with their own saved counts and
      targets; tapping the circle increments, updates "today", persists and
      ticks; reaching the target plays the chime and a stronger vibration once;
      extra taps count beyond target without re-chiming; −1, Reset, preset
      targets and a custom target (1–100,000) work; invalid custom values show
      the inline error
- [ ] Daily Duas: 15 duas; occasion chips filter; search finds by Arabic,
      transliteration, translation and reference; empty state shows the query;
      repeat badges (3x, 7x) and references are visible
- [ ] 99 Names: Name of the day matches the date; first 9 names show then
      "Show all 99 names"/"Show less"; search by name, meaning, number and
      Arabic works; empty state works
- [ ] All four sections render without overflow on a small phone, in light and
      dark themes, and with the chosen theme/fonts

## Language & Arabic interface

- [ ] Settings → Language shows English and العربية with a live preview;
      tapping العربية switches the entire app to Arabic instantly, lays it
      out right-to-left, and sets Arabic text in Amiri; tapping English
      switches back to left-to-right with the chosen Latin font
- [ ] Bottom bar, Home, Prayer Times (daily and monthly), Qibla, Worship
      (Tracker, Dhikr, Duas, Names), Calendar, Settings hub and every
      settings sub-page (Location, Calculation, Adjustments, Notifications,
      Themes, Fonts, Language, Calendar, About, Privacy, Methodology) read
      in Arabic; no major label or paragraph is left in English (city names,
      font names and Latin transliterations are expected in Latin)
- [ ] Arabic screens show no clipped or overflowing text on a small phone
      (≈320×568) or with larger system font size
- [ ] Qibla dial cardinal letters show Arabic compass letters (ش/ق/ج/غ) and
      the heading/turn instructions are Arabic
- [ ] The choice persists after an app restart; the app still works fully
      offline and notifications/reminders behave the same in Arabic

## App icon & launch screen

- [ ] Launcher icon on the home screen, app drawer and recents is the branded
      gold crescent + star on deep teal (not the Flutter logo) — check a
      circular and a squircle/rounded-square launcher mask
- [ ] Android 13+ themed icons (monochrome) look correct when enabled
- [ ] Cold start shows the dark teal launch window (Android 12+ splash and
      pre-12 launch background, iOS launch screen) before the Salat splash

## Settings, privacy, about

- [ ] Settings → Themes: System and all nine colour swatches (Teal Night,
      Light, Midnight Blue, Desert Sand, Royal Purple, Emerald Dawn, Ocean
      Blue, Rose Gold, Frost) are listed; each swatch shows its own colours
- [ ] Tapping each theme re-themes the whole app immediately (Home, Times,
      Qibla, Calendar, Settings, sheets and the next-prayer hero card) and
      every theme is legible at small and large text sizes
- [ ] System follows the device: switch the OS between light and dark mode and
      the app follows (Light ↔ Teal Night) while the Themes screen is open
- [ ] A chosen theme survives an app restart; upgrading from a build that
      stored "Dark" opens in Teal Night
- [ ] Settings → Fonts: live preview reflects each tap; the single uniform
      list shows Salat Signature (Default) plus all 12 fonts (Inter, Poppins,
      Montserrat, Oswald, Playfair Display, Lato, Raleway, Nunito, Rubik,
      Bebas Neue, Playpen Sans, Patrick Hand), each sample rendered in its own
      typeface with no missing-glyph boxes; Arabic stays in Amiri
- [ ] Picking a font applies it everywhere (titles, prayer times, body and
      labels) on Home, Times, Qibla, Calendar, Worship and Settings, including
      the Qibla dial letters; the choice survives an app restart
- [ ] "Default" restores Salat Signature (Space Grotesk + Plus Jakarta Sans);
      an older saved mixed pair shows as "Display + Body" and becomes uniform
      after tapping a font
- [ ] Calculation settings lists all 17 methods, default marked, selection
      persists after restart
- [ ] Prayer adjustments ± buttons clamp at ±30, "Reset all" clears them
- [ ] Language dialog, About (version, attributions, licences page), Privacy
      and Methodology open and are readable
- [ ] Notifications permission blocked at OS level: the "blocked" notice,
      "Open system settings" and "Check again" work
- [ ] Accessibility: TalkBack/VoiceOver announces prayer rows and the Qibla
      dial sensibly; large system font (up to 200%) does not break critical
      screens (text scale is clamped at 1.3)

## Screens & devices

- [ ] Small phone (≈320–360 dp wide), large phone and a tablet/landscape
      show no overflow errors
- [ ] Dark and light themes look correct on real OLED/LCD panels
