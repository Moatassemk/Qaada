# Qaada motion system — «الفازات»

Qaada's motion is part of the game feel, not decoration pasted on top. The
chechia reacts, cards deal and flip, scores pop, timers get nervous, and
waiting states stay alive — while rules, content, scoring and the online
protocol stay exactly as they were.

## Principles

1. **Every phase answers back.** A tap, a correct answer, a mistake, a turn
   change, a join/ready/vote event and a win each have a visible (and, where
   appropriate, haptic) response.
2. **One shared system.** Screens compose the primitives in
   `lib/widgets/fun_motion.dart` plus the older `ConfettiBurst`, `FlipCard`,
   `PulsingTimer`, `ScorePop`, `StaggeredItem`, `TimerRing` and
   `AnimatedBackground`. No screen owns a bespoke animation controller for a
   standard effect.
3. **Reduced motion is a first-class state.** Everything checks
   `qaadaReduceMotion(context)` (`MediaQuery.disableAnimations`). With reduced
   motion, entrances/phases are instant, pulses/loops stop, and the same
   information is carried by text, icons, colour **and** face/phrase state —
   never by motion or colour alone.
4. **Haptics respect settings.** All haptics go through the existing
   `playHaptic` gate. No new sounds were added.
5. **Performance budget.** Entrances are finite `TweenAnimationBuilder`s with
   stagger index capped at 8; the zellij background animates once on entry
   (no infinite ticker); looping pulses are reserved for small focal elements
   (timer, streak, waiting dots, companion idle) and dispose their
   controllers. Lists/grids never get a ticker per row.
6. **RTL, semantics, touch targets.** Motion is direction-aware where it
   slides; count-ups expose only the final value to screen readers; countdown
   and validation messages are live regions; interactive companions keep a
   ≥48px hit target; text scaling and small screens were proof-rendered.

## Shared primitives (`lib/widgets/fun_motion.dart`)

| Primitive | Use |
| --- | --- |
| `QaadaPressable` | Pointer-down scale/tilt/translate for buttons, tiles, chips, icon buttons. Never steals the child's gesture, focus or semantics. Optional settings-respecting haptic. |
| `QaadaEntrance` | Finite fade/slide/scale/rotation entrance; stagger index capped at 8. |
| `QaadaPhaseSwitcher` | Keyed fade/slide/scale between phases: cards, turns, answers, online phases, timer digits. |
| `QaadaShake` | Wrong-answer / validation shake, replayed by incrementing a trigger. |
| `QaadaPulse` | Gentle loop for timer urgency, streaks, waiting icons. Static under reduced motion. |
| `QaadaCountUp` | Score/result/tally count-up; semantics expose the final value only. |
| `QaadaSparkleBurst` | Deterministic star burst on correct/reveal/copy; brief static burst under reduced motion. |
| `QaadaChechiaCompanion` | Small living chechia: idle bob/blink/tassel sway, moods (idle, cheer, shh, thinking, worried, celebrate), tap phrases with speech bubble, external `reactionTrigger`. |
| `QaadaCountdownPhase` | Companion + label + keyed countdown number, live-region semantics. |
| `QaadaTurnBanner` | Keyed turn/phase banner with icon and colour. |
| `QaadaShimmer` | Moving highlight for daily/saved-room/example cards; static under reduced motion. |
| `QaadaAnimatedProgress` | Animated progress with optional urgency pulse. |
| `QaadaStreakBadge` | Flame + pulsing live streak + keyed count. |
| `QaadaSelectionPop` | Selected-state pop plus press feedback for chips/tiles/keys. |
| `QaadaRevealCard` | Secret/reveal flip transition. |
| `QaadaStateCard` | Friendly empty/waiting/error state: companion, message, optional loading dots/action. |
| `QaadaLoadingDots` | Three bouncing zellij diamonds; static under reduced motion. |
| `showQaadaDialog` / `showQaadaBottomSheet` | Fade/scale/slide entrances; instant under reduced motion. |

Motion tokens live in `lib/design/motion.dart` (`press`, `entrance`, `phase`,
`shake`, `sparkle`, `companionIdle`, `shimmer`, real stagger values).
`QaadaPageRoute` slides RTL-aware with fade, a tiny scale settle and previous
page parallax/dim; reduced motion returns the child directly.
`ConfettiBurst` gained `burstId` so wins can replay; `ScorePop` takes a label
and colour (`+1`, `−1`, `قالها! −1`); `TimerRing` pulses when critical and
announces at 10s/5s.

## Screen-by-screen coverage

- **Splash** — interactive logo lockup, loading diamonds, tagline entrance,
  tap-to-skip, reduced-motion short/static path, “Developed by ElkouzPROD”.
- **Home** — interactive chechia, shimmer feature pill, pressable
  settings/rules, selection-pop switches, staggered rules steps, Qaada bottom
  sheets.
- **Onboarding** — companion header, page parallax/fade/scale, cheer/shh
  companions per page, tappable progress dots with semantics.
- **Settings** — thinking companion, selection-pop toggles, Qaada confirm
  dialog, icon SnackBar feedback.
- **Setup** — thinking companion, staggered groups/team rows, add/remove team
  haptics, selection-pop mode/pack tiles, last-pack validation shake with a
  live-region message, keyed summary phase.
- **Games hub / detail** — Qaada page routes, companion header, category
  tab/PageView parallax, tappable dots, shimmer + pulsing online banner,
  staggered pressable tiles, detail companion + icon badge, shimmer example
  card, staggered stats.
- **Main game (`game_screen`)** — ready companion + turn banner, pulsing mode
  card, companion countdown overlay and 3-2-1 phase, in-game companion mood
  by timer, animated urgent progress, card deal/flip with rotation/scale,
  correct sparkle + `+1` pop, skip/foul `−1` pops, pressable foul/skip/exit,
  count-chip/team-pill phases, turn-end companion + count-up + staggered
  stats, game-over celebrate companion, dare-card phase on reroll.
- **Scoreboard** — staggered team tiles, active-team transition, score
  count-up, animated target progress.
- **Card deck** — companion mood by timer, pulsing timer, turn banner,
  animated urgent progress, card deal phase, expired shake + banner.
- **Who Am I / Truth-Dare / Count-Replace** — shh→cheer reveal with sparkles,
  thinking/cheer moods, keyed card/title/number/answer phases, pressable
  actions.
- **Name-Animal-Plant-Country / Last Letter / Five Things / Word Bomb** —
  start companions, timer pulse/phase/progress, letter/category phases,
  staggered chips, validation shake, success sparkles/confetti, selection-pop
  player chips, explosion shake + worried companion, shimmer syllable card,
  turn banner on pass.
- **Quiz / Daily Question** — thinking/cheer/worried companion, streak badge,
  progress, question phase, staggered options, wrong shake, correct sparkle,
  selection pop, results companion + pulsing trophy + count-ups + confetti.
- **Connections** — mistake grid shake, solved-group staggered snap + sparkle,
  tile entrance/selection pop, progress, win confetti.
- **Wordle** — cell entrance/animated colour/letter phase with state semantics,
  invalid-guess row shake + haptic, key selection pop, pressable
  enter/backspace, win confetti + finished banner.
- **Reflex** — animated background colour, false-start shake, score/instruction
  phases, zone scale + pulsing trophy/touch icon, winner confetti.
- **Impostor (offline)** — shh start/reveal, cheer after reveal, turn banner,
  secret-card phase + sparkles, player progress, discuss timer pulse/phase/
  progress, result confetti.
- **Online** — companion AppBar, animated background, setup companion + pulsing
  wifi, field entrances, shimmer saved-room card, code-field validation shake,
  reconnect companion + loading dots, error shake with live region, pressable
  copy-code chip with sparkle + icon SnackBar, keyed phase switcher, player
  chip entrances with ready/voted/offline icon phases, lobby companion +
  count phase/progress + waiting state card, secret reveal phase/sparkles,
  discuss/vote timer urgency, vote card entrances/selection pop + Qaada
  confirm dialog + voted waiting card, result companion + word phase +
  tally count-ups + caught confetti. **No protocol, room logic or session
  handling changed.**
- **Dialogs / sheets / empty / loading / error** — all dialogs and bottom
  sheets go through the Qaada helpers; waiting/empty/error states use
  `QaadaStateCard`; loading buttons show spinner + diamonds.
- **Style specimen (debug)** — motion block demonstrating companion moods,
  pressable, streak, loading dots, countdown and state card.

## Deliberate exclusions

- No huge mascot on dense gameplay screens — a small companion/badge only, so
  cards, timers and answers are never obscured.
- No infinite animated background (battery + test hygiene); finite entrance
  only.
- No new sounds; haptics only through the existing settings gate.
- No game-rule, content, scoring or network-protocol changes.
- Launcher/brand PNGs are still generated locally from the vector source
  (`tool/brand/render_logo_test.dart`); this pass does not change the installed
  launcher icon by itself.
