# Qaada in-game visual refresh

This refresh extends the Tunisian brand-board direction into the existing app UI while preserving the current Flutter architecture, gameplay state machines, content packs, online protocol, and shared `qaada_core` rules.

## Shared visual language

- Deep Sidi Bou Said / city-night blue headers with subtle eight-point zellij tile pattern.
- Warm ivory game canvas, raised cream cards, soft navy shadows, gold highlights, and harissa/olive accents for game-specific states.
- Cairo for readable interface text and Lalezar for Arabic display titles.
- Existing mascot companion and motion primitives remain the reusable personality layer.

## Coverage

The shared `GamePage` styles the regular game screens centrally, so the change applies across the existing hub lineup without copying UI code into every game. The 16 visible hub games include:

- ما تقولهاش، مثّل، على جبينك، كمّل المثل، دندن الأغنية
- شكون ما يعرفش؟، ذيب في الحومة، حقيقة ولا تحدّي، ما تضحكش، شكون الأكثر احتمالاً؟، خمسة حوايج، بومبة الكلمة
- تريفيا عامة، جمّع الكلمات، كلمة اليوم، ردّ الفعل

Special layouts remain intentional: ذيب في الحومة keeps its custom night/day scene, ردّ الفعل keeps its high-contrast reaction zones and receives a subtle zellij texture, and online game flows keep their own state/layout while using the app-wide branded AppBar theme.

## Implementation points

- `lib/design/app_theme.dart`: branded navy app bars with ivory title/action contrast.
- `lib/games/game_ui.dart`: shared patterned game header and richer reusable paper-card treatment.
- `lib/games/games_hub_screen.dart`: blue-and-gold arch frames for game detail cards; category colors remain for icons, stats, and start buttons.
- `lib/games/reflex_screen.dart`: low-contrast zellij overlay that preserves the active color signal.
- `lib/loup/loup_screen.dart`: custom night/day artwork and phase palette preserved.

No game rules, score calculations, timers, role secrecy, room protocol, or data pools are changed as part of this visual refresh.
