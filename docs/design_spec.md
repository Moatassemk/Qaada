# Qaada design foundation

Light theme only. The foundation lives in `lib/design/` and
`lib/theme.dart` re-exports it for old screens.

## Palette

Every colour in the UI has a role. Text colours are checked against their
background; the full list is in `lib/design/contrast.dart` and
`test/contrast_test.dart`.

| Role | Hex | Use | Text pair | Ratio |
| --- | --- | --- | --- | --- |
| surface | FFF4E0 | app background (warm sand) | onSurface | 14.31:1 |
| surfaceRaised | FFFCF5 | cards, sheets | onSurface | 15.22:1 |
| surfaceSunken | F3E5C9 | wells, selected chips | onSurface | 13.25:1 |
| onSurface | 1B2433 | primary text (ink) | surface | 14.31:1 |
| onSurfaceMuted | 5B5346 | helper text | surface | 6.95:1 |
| primary | 1F5FA8 | primary actions, blue | onPrimary | 6.44:1 |
| onPrimary | FFFFFF | text on blue | primary | 6.44:1 |
| primaryDeep | 0D2F5C | night blue, taboo card | onPrimaryDeep | 13.31:1 |
| accentGold | F2B134 | sun gold, main CTA | onAccentGold | 8.25:1 |
| onAccentGold | 1B2433 | text on gold (never white) | accentGold | 8.25:1 |
| danger | C51F38 | harissa red, skips/fouls | onDanger | 5.79:1 |
| success | 1E7A45 | correct, olive green | onSuccess | 5.35:1 |
| cardTaboo | 0D2F5C | taboo card accent | white | 13.31:1 |
| cardCharades | C51F38 | charades card accent | white | 5.79:1 |
| outline | C8B99E | decorative borders | — | — |
| outlineStrong | 9C8A69 | input/chip borders | — | — |
| scrim | 990D2F5C | dim overlay | — | — |
| team 1 | 1A4F90 | navy, circle | white | 8.19:1 |
| team 2 | 9B1A2D | red, square | white | 8.14:1 |
| team 3 | 176638 | olive, triangle | white | 7.01:1 |
| team 4 | 804A00 | bronze, star | white | 7.25:1 |

Changes from the old palette, one line each:

- Red `D7263D` → `C51F38`: deeper harissa red. White on it rises from 4.96
  to 5.79:1, and small red text on sand from 4.55 to 5.31:1.
- Green `2E9E5B` → `1E7A45`: olive-leaning green. White text reaches 5.35:1
  and it sits next to the gold without vibrating.
- Card white → `FFFCF5`: warm card face, less glare in a dim living room,
  still 15.22:1 with ink.
- Added `onSurfaceMuted` (5B5346) and `outlineStrong` (9C8A69) so helper text
  and control borders are deliberate roles, not opacity guesses.
- Blue `1F5FA8`, deep blue `0D2F5C`, sand `FFF4E0`, gold `F2B134` and ink
  `1B2433` stay: they already pass and carry the Tunisian mood.
- Gold is a surface, never a text colour. White on gold fails; ink on gold is
  8.25:1.

## Typography

Pairing: **Tajawal** for UI/body, **Lalezar** for display.

- Tajawal has a high x-height and open counters, so 14–18sp Darija stays
  readable on 720p screens. It has real 400/700/800 files.
- Lalezar is loud, rounded and friendly. One weight is enough because it is
  used only for the wordmark, headings, team names and the card word. Keeping
  it out of body copy protects legibility.
- Both are SIL Open Font License 1.1. Files and licences live in
  `assets/fonts/`; no `google_fonts`, no runtime download.
  (Source pages: fonts.google.com/specimen/Tajawal and /Lalezar.)

| Token | Family | Size | Line height | Use |
| --- | --- | --- | --- | --- |
| display | Lalezar | 72 | 1.30 | wordmark, hero moments |
| headline | Lalezar | 32 | 1.35 | screen/modal titles |
| sectionTitle | Lalezar | 24 | 1.35 | section headers |
| appBar | Lalezar | 24 | 1.30 | app bar |
| teamName | Lalezar | 40 | 1.30 | current/winning team, auto-fit |
| title | Tajawal 700 | 22 | 1.40 | card answer, names |
| body | Tajawal 400 | 18 | 1.45 | body copy |
| bodyStrong | Tajawal 700 | 18 | 1.45 | labels that need weight |
| bodySmall | Tajawal 400 | 16 | 1.40 | dense game helper lines |
| label | Tajawal 700 | 14 | 1.40 | captions, scores' names |
| button | Tajawal 800 | 18 | 1.30 | buttons |
| cardWord | Lalezar | 56 | 1.35 | card word, auto-fit to 46 |
| score | Tajawal 800 | 26 | 1.10 | team score (digits) |
| countdown | Tajawal 900 | 140 | 1.00 | 3-2-1 (digits) |

Arabic line heights are 1.3–1.5. No text is placed in a fixed-height box that
can clip. The specimen includes `حمّام • قَهوة • شمّة` to show shadda and
fatha. `test/layout_scales_test.dart` renders at 1.0 and 1.5 text scale.

## Spacing, radii, elevation, motion

- Spacing: 4, 8, 12, 16, 24, 32 (`AppSpace`). Page: 24/8/24/16. Dense side
  games: 16/8/16/16.
- Radii: 12, 20, 28, pill (`AppRadius`).
- Elevation: three levels, each two soft blue-tinted shadows
  (`AppElevation`). No black shadows.
- Motion: 160 / 240 / 320ms (`AppDurations`), `easeOutCubic` standard,
  `easeOutBack` for emphasis, `easeInCubic` for exits (`AppCurves`).

## Team marks

Each team has a colour and a shape. The shape is drawn by `TeamMark`
(CustomPainter, no bitmaps), so the scoreboard still works in bright sun or
for colour-blind players.

| Team | Colour | Shape |
| --- | --- | --- |
| 1 | 1A4F90 navy | circle |
| 2 | 9B1A2D red | square |
| 3 | 176638 olive | triangle |
| 4 | 804A00 bronze | star |

## Specimen

A debug-only screen shows the wordmark, heading, body line, button label,
card word, team marks and swatches. Open it by long-pressing the «قعدة»
wordmark on Home in a debug build. It is not linked from release UI.

## Verification

- `flutter analyze`: zero issues.
- `flutter test`: contrast test (every declared pair ≥ 4.5:1) plus layout
  tests at 360x640 and 412x915, text scale 1.0 and 1.5.
- Seen on the emulator: Home at 1080x2220, at 360x640 with text scale 1.5,
  and at 412x915 with text scale 1.0; the debug specimen screen.
- Setup, ready, playing, turn end and game over were rendered by the widget
  tests at both sizes and scales, not viewed on the emulator.
