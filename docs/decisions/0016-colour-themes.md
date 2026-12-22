# 0016 — Colour themes from the reference site

## Status

Accepted.

## Context

The brief points at `https://salat-web-three.vercel.app/` as the visual
reference. Inspecting the current site (HTML + `assets/index-*.js/.css`) shows
that it has:

- **one** typography pairing (Plus Jakarta Sans + Space Grotesk + Amiri);
- **nine colour themes**, defined as `[data-theme=…]` CSS custom-property
  blocks and selectable in the site's theme picker:
  `default` ("Teal Night"), `light` ("Light"), `midnight` ("Midnight Blue"),
  `desert` ("Desert Sand"), `purple` ("Royal Purple"), `emerald`
  ("Emerald Dawn"), `ocean` ("Ocean Blue"), `rose` ("Rose Gold") and `frost`
  ("Frost"). The site stores the choice in `localStorage` (`salat.settings`)
  under the key `theme` and sets `data-theme` on `<html>`.

Before this change Salat only offered System / Light / Dark, where Light was a
custom warm-teal palette and Dark was the Teal Night look. The user asked for
the reference site's themes to be implemented. (The separate "Font & font
themes" feature comes from the user's earlier request for Inter, Poppins,
Playfair and other bundled families; the reference site has no font picker.
It remains a separate Settings entry — see ADR 0015.)

## Decision

### The nine themes

Each reference CSS block is mapped onto the app's semantic token set
(`SalatPalette`: background, backgroundAlt, surface, surfaceAlt, border,
divider, textPrimary/Secondary/Muted, primary/onPrimary, accent/onAccent,
gold/goldSoft/goldInk, success/warning/danger, hero*, nextSurface/nextBorder,
navBar/navIndicator, inputFill, scrim, isDark). Key seed values are taken
verbatim from the site:

| Theme (id) | Mode | Background gradient | Accent | Gold | Text |
| --- | --- | --- | --- | --- | --- |
| Teal Night (`tealNight`, reference `default`) | dark | `#04211F` → `#04161C` | `#1D8A82` / text-safe `#3BB8AC` | `#E9C97F` | `#F4EDDD` |
| Light (`light`) | light | `#F8F6F0` → `#E8E4DA` | `#2563EB` | `#B8860B` | `#1A1A1A` |
| Midnight Blue (`midnight`) | dark | `#111640` → `#0A0E27` | `#60A5FA` | `#E9C97F` | `#E2E8F0` |
| Desert Sand (`desert`) | light | `#F5E6C8` → `#E5D0A8` | `#C2790A` / button-safe `#8F5605` | `#8B6914` | `#3D2B1F` |
| Royal Purple (`purple`) | dark | `#2D1B4E` → `#1A0A2E` | `#A855F7` / lifted `#C791F7` | `#E9C97F` | `#F0E6FF` |
| Emerald Dawn (`emerald`) | dark | `#06261C` → `#04140F` | `#34D399` | `#E9C97F` | `#E8F5EF` |
| Ocean Blue (`ocean`) | dark | `#06243A` → `#031321` | `#38BDF8` | `#E9C97F` | `#E0F2FE` |
| Rose Gold (`rose`) | dark | `#2A101C` → `#170912` | `#FB7185` | `#F2C49B` (soft `#F8D9BD`) | `#FDE8EE` |
| Frost (`frost`) | light | `#F3F7FB` → `#DCE6F2` | `#0284C7` / button-safe `#0369A1` | `#A16207` | `#0F172A` |

Backgrounds, text colours and gold values match the site's variables exactly.
Two accessibility-driven deviations are intentional:

- **Accent contrast:** the reference's `--color-accent` is used for glows and
  large fills, but Salat also uses `accent` for small labels and icons. Where
  the reference accent would fall below 4.5:1 on the theme's surfaces, the
  palette uses a neighbouring tone for that token: Teal Night keeps the
  original Salat `#3BB8AC`, Royal Purple lifts `#A855F7` to `#C791F7`, and
  the light themes use deeper primary/accent tones (Desert `#8F5605`, Frost
  `#0369A1`) so white button text and links pass AA.
- **Derived tokens:** surfaces, borders, dividers, secondary/muted text,
  hero gradients, `nextSurface`, `navBar`, scrim and `goldSoft`/`goldInk` are
  derived from the reference seeds with consistent formulas (raised surfaces
  blend the theme accent into `night-2`; hero panels are dark tones from the
  reference's `night`/`night-2`; light themes use pale tints of the theme
  gold for chips). Every palette passes the contrast checks in
  `test/unit/theme_palettes_test.dart` (primary text ≥ 7:1, secondary ≥ 4.5:1,
  accent ≥ 4.5:1, button labels ≥ 4.5:1, hero text ≥ 4.5:1).

### Preference model and persistence

- `AppThemePreference` gains the nine themes plus `system`
  (`system, tealNight, light, midnight, desert, purple, emerald, ocean, rose,
  frost`), each with a label, description and `isLight` flag.
- `system` resolves to **Light** on a light device and **Teal Night** on a dark
  device (`resolve(systemIsDark: …)`); named themes always resolve to
  themselves and force the matching brightness.
- Persisted as before in `salat.settings.v1` under `themePreference` using the
  enum `name`. Legacy `"dark"` is migrated to `tealNight`; legacy `"light"`
  keeps working (now the reference Light palette); unknown values fall back to
  `system`. The default stays `system` per `plan.md` §18.

### Applying a theme

- `SalatPalettes` (`lib/app/theme/app_colors.dart`) maps each theme id to its
  `SalatPalette` and resolves unknown ids safely.
- `AppTheme.forPalette(palette, fonts: pair)` builds the Material theme from
  the palette's brightness and tokens; snack bars, dialogs, navigation, inputs
  and buttons all derive from it. The Qibla dial's light face gradient now
  uses the palette's `surfaceAlt → surface`, and the salat mark keeps its
  brand colours.
- `SalatApp` resolves `themePreferenceProvider` for both brightnesses and
  passes `ThemeMode.system` only for `system`; explicit themes force
  `ThemeMode.light`/`dark`. Switching themes re-themes the whole app at once
  (including pushed routes and sheets) and keeps the chosen font pair.
- `SalatBackground` already paints glows from `accent` and `gold` with alpha,
  mirroring the reference's `glow-1` / `glow-2` radial backgrounds.

### Settings UI

- Settings → **THEMES & FONTS** → **Themes** (`settings-theme-tile`) opens the
  new `ThemesScreen` at `/settings/themes` (replacing the old three-item
  sheet).
- The screen shows: a live preview hero card using the current palette and
  theme name; an **Automatic** card for System; and a two-column grid of the
  nine reference themes. Each swatch card (`theme-option-<name>`) is a
  miniature of the theme in its own colours (gradient background, accent glow,
  sample "Fajr 5:12" text in the theme's text colour, dots for gold/accent/
  primary, a primary-coloured pill) and shows the theme name and description.
  Tapping applies the theme immediately; the selected card shows a check.
- An explainer notes that themes recolour the whole app while fonts,
  calculation settings, saved locations and reminders are kept, and that
  System follows the device.

## Consequences

- The app now matches the reference site's theme gallery and its default
  "Teal Night" look; Light is now the site's blue-accented warm-white theme
  (the previous custom warm-teal light palette is superseded).
- Existing installs that stored `dark` open in Teal Night; `light` installs
  open in the reference Light theme; `system` installs follow device brightness
  between Light and Teal Night.
- Every widget already reading `context.palette` adapts automatically; only
  three hard-coded colours existed (snack bar, Qibla dial face, salat mark),
  of which the first two were made palette-driven.
- Themes are pure colour tokens (no network, no images); adding another theme
  means adding a `SalatPalette`, an enum value, and (optionally) a test row.
- 24 new tests cover palette fidelity, contrast targets, preference migration,
  the Themes screen and app-wide propagation
  (`theme_palettes_test.dart`, `themes_screen_test.dart`, updated settings
  tests).
