# 0014 — Visual design system

## Status

Accepted.

## Context

The brief points to `https://salat-web-three.vercel.app/` as a visual
reference but requires a Flutter-native build, not a WebView. The reference
site and a mobile screenshot were inspected during implementation (captured
under the developer temp directory `salat-ref/`, not part of the app).

## Decision

- **Direction:** a calm, premium "night sky and gold" palette. The signature
  theme, **Teal Night** (the reference site's default), uses deep teal/navy
  backgrounds (`#04211F`, `#062B28`, `#04161C`), gold accents (`#E9C97F`,
  `#F3E2B6`), cream text (`#F4EDDD`) and a teal accent; glass-like cards with
  large radii (rounded 20–30 px) and subtle borders. The reference site also
  defines eight more colour themes — Light, Midnight Blue, Desert Sand, Royal
  Purple, Emerald Dawn, Ocean Blue, Rose Gold and Frost — which are all
  implemented in Salat; see ADR 0016 for the palettes and token mapping.
- **Typography:** the default pairing remains Plus Jakarta Sans for body/UI and
  Space Grotesk for display numbers and titles (tabular figures for times,
  countdown, bearings), with Amiri for Arabic text. Users can choose from 14
  bundled Latin families and nine one-tap font themes in Settings → Font &
  font themes; see ADR 0015. All fonts are bundled and work offline.
- **Themes:** `AppTheme.forPalette(palette, fonts: …)` builds the Material
  theme from one of the nine `SalatPalette`s, driven by
  `AppSettings.themePreference` (System default: Light in light mode, Teal
  Night in dark mode). `SalatBackground` paints the theme's gradient/glow
  backdrop; `context.palette` exposes semantic colours so screens use the same
  tokens in every theme.
- **Shared components:** `SalatCard`, `SettingTile`, `SectionHeader`,
  `StatusPill`, `InlineNotice`, `LoadingView`, `ErrorView`, `SalatMark`
  (crescent/star logo), `SalatSubPage` (secondary page scaffold with back
  button), `showOptionSheet` (single-choice bottom sheet), and
  `showCityPickerSheet`.
- **Hero surfaces:** the next-prayer card (Home) always uses the theme's dark
  hero gradient (`heroStart` → `heroEnd`) with light text and a gold accent,
  echoing the reference site's hero panel — even in light themes, where hero
  panels are dark ink/sand/navy. (The Qibla quick card was removed from Home
  in ADR 0021.)
- **Key screens:** Home (header, location chip with Default pill, dates,
  hero countdown card, today's prayer timetable + Monthly view button,
  calculation summary — no Qibla card or default-location banner, ADR 0023),
  Prayer Times (pushed page from Monthly view: daily/monthly toggle and
  share), Qibla (dial + bearing card + guidance),
  Calendar (month grid, offset control, occasions), Settings hub with grouped
  cards, and branded splash/onboarding.
- **Accessibility:** semantic labels on the Qibla dial and prayer rows, large
  tap targets, text scale clamped to 0.9–1.3 in `MaterialApp.builder` to keep
  fixed rows from overflowing while still scaling, and layouts tested on small
  screens (320×568, 360×740).

## Consequences

- Colours and typography live in `lib/app/theme/` and shared widgets; new
  screens should compose those instead of hard-coding colours.
- The visual language follows the reference direction but is implemented
  entirely with Flutter widgets and `CustomPainter` (no HTML/WebView).
