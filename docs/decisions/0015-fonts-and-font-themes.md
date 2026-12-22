# 0015 — Bundled fonts and selectable font themes

## Status

Accepted.

## Context

Users asked for more typographic choice — fonts such as Inter, Poppins,
Montserrat, Oswald, Playfair Display, Lato, Raleway, Nunito, Rubik, Bebas
Neue, Playpen Sans and Patrick Hand, alongside the original Space Grotesk /
Plus Jakarta Sans pairing. Salat is offline-first, so no font may be fetched
from Google Fonts or any CDN at runtime, and the choice must fit the existing
light/dark palette and Arabic typography (Amiri).

## Decision

### Bundled families (all shipped as static TTF assets)

14 Latin families are registered in `pubspec.yaml` and bundled in
`assets/fonts/` with their OFL licence texts (`OFL-<Family>.txt`):

| Id | Family | Category | Weights bundled |
| --- | --- | --- | --- |
| `spaceGrotesk` | Space Grotesk | Display | 500, 600, 700 |
| `plusJakartaSans` | Plus Jakarta Sans | Sans-serif | 400, 500, 600, 700, 800 |
| `inter` | Inter | Sans-serif | 400, 500, 600, 700, 800 |
| `poppins` | Poppins | Sans-serif | 400, 500, 600, 700 |
| `montserrat` | Montserrat | Sans-serif | 400, 500, 600, 700 |
| `oswald` | Oswald | Display | 400, 500, 600, 700 |
| `playfairDisplay` | Playfair Display | Serif | 400, 500, 600, 700 |
| `lato` | Lato | Sans-serif | 400, 600, 700 |
| `raleway` | Raleway | Sans-serif | 400, 500, 600, 700 |
| `nunito` | Nunito | Sans-serif | 400, 500, 600, 700 |
| `rubik` | Rubik | Sans-serif | 400, 500, 600, 700 |
| `bebasNeue` | Bebas Neue | Display | 400 (single weight; all-caps, display only) |
| `playpenSans` | Playpen Sans | Handwritten | 400, 700 |
| `patrickHand` | Patrick Hand | Handwritten | 400 (single weight) |

Amiri (regular + bold) remains the **only** Arabic face and is never replaced
by a Latin selection. All families are SIL Open Font License 1.1.

Static instances were produced during development from the upstream Google
Fonts files (variable fonts such as Inter, Montserrat, Oswald, Playfair
Display, Raleway, Nunito, Rubik and Playpen Sans were pinned to static weights
with `fontTools.varLib.instancer`; Poppins, Lato, Bebas Neue and Patrick Hand
ship as static files upstream). Only the generated TTFs and licence texts are
committed; no font is downloaded at runtime.

### Model (`lib/core/typography/app_fonts.dart`)

- `AppFont`: `id`, `name`, `family`, `category`, `description`, `canBeBody`,
  `tracking`, `weights`, `assetPrefix`.
- `AppFontPair`: `displayId` + `bodyId` with `validated()` fallback to the
  defaults (`spaceGrotesk`, `plusJakartaSans`) for unknown ids and to the
  default body font for body-unfriendly ids (Bebas Neue has
  `canBeBody: false`, so it never appears in the body grid and cannot be
  stored as a body font).
- `AppFontTheme`: a curated one-tap pairing. Nine presets ship:
  - **Salat Signature** — Space Grotesk + Plus Jakarta Sans (default, original
    look)
  - **Modern** — Poppins + Inter
  - **Clean** — Montserrat + Inter
  - **Editorial** — Playfair Display + Lato
  - **Bold** — Oswald + Rubik
  - **Poster** — Bebas Neue + Montserrat
  - **Soft** — Raleway + Nunito
  - **Cosy** — Playpen Sans + Nunito
  - **Handwritten** — Patrick Hand + Playpen Sans
- `tracking` adds a small letter-spacing adjustment to display/headline styles
  for condensed faces (Oswald +0.5, Bebas Neue +0.8) and tightens serif and
  handwriting faces (Playfair Display −0.2, Playpen Sans −0.2).
- `fontStyleSummary(pair)` produces the Settings hub subtitle:
  `Editorial · Playfair Display + Lato`, or `Custom · Poppins + Lato` when the
  display/body mix does not match a preset.

### Theming and propagation

- `SalatFonts` (a `ThemeExtension` in `lib/app/theme/salat_fonts.dart`, exposed
  via `context.fonts`) carries the active `displayFamily`, `bodyFamily` and
  `arabicFamily`. `AppTheme.forPalette(palette, fonts: pair)` builds the
  Material text theme with the pair (`AppTypography.textTheme(..., fonts:
  pair)`), sets the default `fontFamily` and button/label/input/tooltip styles
  to the body font, and registers `SalatFonts` alongside the palette.
- `SalatApp` watches `fontPairProvider` and rebuilds the active theme(s) when
  the choice changes, so the whole app updates immediately, including pushed
  pages and bottom sheets.
- Widgets that build explicit `TextStyle`s read `context.fonts.bodyFamily` /
  `context.fonts.displayFamily` instead of hard-coded family names. The Qibla
  dial painter receives the active display family as a constructor argument
  (and compares it in `shouldRepaint`).
- Arabic styles (`AppTypography.arabic`) and the Arabic title text continue to
  use Amiri.

### Settings

- `AppSettings` gains `displayFontId` and `bodyFontId` (defaults above),
  persisted in the existing `salat.settings.v1` JSON. Unknown or invalid ids
  fall back to defaults on load and in `copyWith`.
- `SettingsController.setDisplayFont`, `setBodyFont` and `applyFontTheme`
  update and persist immediately; `fontPairProvider` exposes the validated
  pair.
- **Naming:** the app has two distinct customisation axes, and the UI keeps
  their names separate to avoid confusion:
  - **Themes** — colour/appearance: System plus the nine reference colour
    themes (Teal Night, Light, Midnight Blue, …), opened from the
    `settings-theme-tile` → `/settings/themes`; see ADR 0016.
  - **Font & font themes** — typography: the bundled font families and the
    one-tap font themes (Settings → Font & font themes, route
    `/settings/fonts`, tile key `settings-fonts-tile`).
- The Settings hub groups them under **THEMES & FONTS** (Themes, then Font &
  font themes with the current summary as its subtitle), with **FORMAT**
  (time format, language) as a separate group below.
- The Font & font themes screen (`FontsSettingsScreen`, title
  "Font & font themes") contains:
  1. a live preview card (display sample `Fajr 5:12 AM`, body sample text,
     font chips, active font theme pill and an Amiri Arabic line);
  2. the nine **Font themes** cards (`font-theme-<id>` keys), each previewed
     in its own fonts, with a "Default" action to reset to Salat Signature;
  3. a display-font grid (all 14 fonts) and a body-font grid (13 fonts,
     excluding Bebas Neue), each tile rendered in its own face;
  4. a note that all fonts are bundled under the SIL OFL and Arabic stays in
     Amiri.

## Consequences

- All fonts together are ~11.5 MB of TTF assets (including the original three
  families); the universal release APK grew from 72.5 MB to 77.5 MB (assets
  are compressed in the APK). Fonts are loaded lazily by the platform on first
  use, so startup cost is unchanged. If size becomes a concern, drop less-used
  weights or split per ABI.
- The default look is unchanged for existing users (and for users upgrading
  from a build without font settings, whose stored JSON lacks the new keys).
- Adding a font later means: bundle the TTF + OFL text, register the family in
  `pubspec.yaml`, add an `AppFont` entry with its weights, and (optionally)
  reference it in a font theme.
- Tests load every bundled family with `FontLoader`
  (`test/support/app_harness.dart`), so real font metrics apply in widget
  tests that switch styles.

## Revision — one uniform Fonts picker

Following feedback ("just have Fonts so it's uniform rather than having Font
themes and display font"), the picker was simplified:

- The Settings entry is now titled **Fonts** (`settings-fonts-tile`, subtitle
  = current choice: `Salat Signature`, `Inter`, `Montserrat`, …); the screen
  is titled **Fonts**.
- The nine curated font themes, the separate Display-font grid and the Body-
  font grid were removed, along with `AppFontTheme`, `kAppFontThemes`,
  `fontThemeForPair` and the display/body-only "can be body" restriction.
- The screen now shows a single uniform list: the default **Salat Signature**
  option (`font-option-signature`, Space Grotesk + Plus Jakarta Sans) followed
  by one card per uniform font (`font-option-<id>`, all 12 other bundled
  families, including Bebas Neue). Tapping a font sets **both** the display
  and body font ids to that family, so titles, times, body text and labels all
  use it. The **Default** action restores the Signature pairing.
- `AppFontPair` keeps separate `displayId`/`bodyId` internally so the default
  pairing still looks like the original Salat design, and so settings saved by
  an earlier build with a mixed pair (e.g. Poppins + Lato) still load and show
  as "Poppins + Lato" until the user picks a single font. New helpers:
  `AppFontPair.uniform(id)`, `isSignature`, `isUniform`; `summary` returns
  `Salat Signature`, the font name, or `Display + Body` for legacy mixes.
- `SettingsController` replaces `setDisplayFont`, `setBodyFont` and
  `applyFontTheme` with `setFont(fontId)` (uniform) and `applySignatureFont()`.
- The live preview card shows the active label pill (`Salat Signature`, the
  font name, or a legacy mix), the display/body samples, a single
  `<Font> · Whole app` chip for uniform fonts (two chips for Signature or a
  legacy mix) and an Amiri Arabic line.
- `AppSettings` JSON is unchanged (`displayFontId`, `bodyFontId`), so no
  migration is needed. Arabic continues to use Amiri in all cases.
