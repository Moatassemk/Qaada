# RTL audit

Audited `lib/` for physical left/right insets and positioning, physical
left/right alignment and text alignment, and `EdgeInsets.fromLTRB`.

## Findings and changes

| Location | Finding | Resolution |
| --- | --- | --- |
| `lib/design/app_colors.dart` | Gradient used `Alignment.topLeft` / `Alignment.bottomRight`. | Replaced with directional start/end alignment. |
| `lib/games/games_hub_screen.dart` | Gradient used physical corner alignment. | Replaced with directional start/end alignment. |
| `lib/games/connections_screen.dart` | Left-only inset. | Replaced with a directional inset. |
| `lib/games/five_things_screen.dart` | Left-only inset. | Replaced with a directional inset. |
| `lib/games/name_animal_screen.dart` | Left-only inset. | Replaced with a directional inset. |
| `lib/games/word_bomb_screen.dart` | Left-only inset. | Replaced with a directional inset. |
| `lib/games/reflex_screen.dart` | `EdgeInsets.fromLTRB`. | Replaced with `EdgeInsetsDirectional.fromSTEB`. |
| `lib/games/games_hub_screen.dart` | `EdgeInsets.fromLTRB`. | Replaced with `EdgeInsetsDirectional.fromSTEB`. |
| `lib/widgets/game_card_tile.dart` | `EdgeInsets.fromLTRB`. | Replaced with `EdgeInsetsDirectional.fromSTEB`. |
| `lib/screens/game_screen.dart` | Score-pop overlay used `Positioned(left: 0, right: 0)`. | Replaced with `PositionedDirectional(start: 0, end: 0)`. |

No `TextAlign.left/right`, physical corner `Alignment` values, or
left/right `EdgeInsets.only` remain in the UI. The remaining `Rect.fromLTRB`
calls in `lib/design/brand/qaada_mascot.dart` define fixed drawing coordinates
inside a custom-painted illustration, not layout insets, so they remain
physically fixed.

Directional forward, back, and skip icons are selected by
`directionalForwardIcon`, `directionalBackIcon`, and `directionalSkipIcon` in
`lib/design/directional_icons.dart`. Tests check the RTL and LTR mappings.
Check, timer, and trophy icons remain unchanged and non-directional.

## Verification

The final source search found no remaining layout matches for
`EdgeInsets.only(left/right)`, `EdgeInsets.fromLTRB`, physical corner
alignments, `TextAlign.left/right`, or `Positioned(left/right)`. The mascot's
canvas `Rect.fromLTRB` drawing coordinates are the sole intentional textual
match for `fromLTRB`.
