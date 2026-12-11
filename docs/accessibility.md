# Accessibility and low-end device checks

## Checks

- The app clamps text scaling to 2.0. The six main game states were pumped at
  360x640 with scales 1.0, 1.5, and 2.0; the two larger screenshot sizes were
  pumped at 1.0 and 1.5. Setup includes four 14-character team names.
- Setup and Playing at 2.0 pass `androidTapTargetGuideline`,
  `labeledTapTargetGuideline`, and `textContrastGuideline`. Playing's two
  actions are at least 64 dp tall.
- Declared color pairs are checked against WCAG AA, including team colors on
  white/surface and white text on team colors. Correct/skip, teams, and card
  type use labels plus icon/shape cues.
- The timer is a live region at 10 and 5 seconds; the card exposes one merged
  Arabic semantic label. Zellige, confetti, and mascot visuals are excluded
  from semantics. Icon-only buttons have Arabic tooltips.
- Main screens and shared game pages use `SafeArea`; portrait orientation is
  locked in `lib/main.dart`. Camera-cutout and gesture-navigation behavior was
  not manually verified on physical hardware.
- `flutter analyze`: clean. `flutter test`: 163 tests passed.

## Screen-awake approval

`wakelock_plus` was already a dependency and is already used by the game and
Reflex screens. No further screen-awake package or behavior was added because
the requested approval was cancelled. No additional permission was introduced.

## Device and measurements

Only the Android 14 API 34 emulator (`sdk gphone64 x86 64`, `emulator-5554`)
was available; no physical low-end Android device was connected. APK sizes
below are release, split-per-ABI outputs. The 15 MB target is not met.

| Measurement | Device / build | Result |
| --- | --- | --- |
| `armeabi-v7a` release APK | Release build | 15,950,637 bytes (15.95 MB) |
| `arm64-v8a` release APK | Release build | 18,421,501 bytes (18.42 MB) |
| `x86_64` release APK | Release build | 19,707,193 bytes (19.71 MB) |
| Size contributors, x86_64 | `flutter build apk --analyze-size --target-platform android-x64` | `libflutter.so` 12.34 MB; `libapp.so` (Dart AOT) 5.90 MB; all other APK contents are much smaller. |
| Images over 200 KB in `assets/` | Workspace scan | None found |
| Cold launch | Android 14 API 34 emulator, `adb am start -W`, cold process | `TotalTime: 3,586 ms`, `WaitTime: 3,666 ms`; over the 2 s target. This is Activity launch time, not an isolated Flutter first-frame timestamp. |
| Setup scroll, profile | Android 14 API 34 emulator; five up/down swipe pairs | `gfxinfo` captured 6 frames: 100% janky, median 26 ms, 90th/max 48 ms; 6 slow issue-draw-command frames. |
| Ten card swaps, profile | Android 14 API 34 emulator; ten correct taps, tally confirmed 10 | `gfxinfo` captured 4 frames: 3/4 over 16 ms, median 28 ms, 90th/max 34 ms; GPU 90th percentile 23 ms. |

All ABIs exceed the 15 MB target. The x86_64 size report attributes most of
the APK to the Flutter engine and Dart AOT runtime; the app's Flutter assets
are about 389 KB, including approximately 65 KB of audio and 203 KB of fonts.
The profile build ran with the performance overlay enabled. Emulator startup
also logged 195 skipped frames on initial launch. `gfxinfo` captured only a
small fraction of the expected Flutter frames, so the frame samples are
incomplete and no individual slow frame can be causally assigned; the Android
counter reports slow issue-draw commands, but that does not prove a specific
widget or establish low-end-device performance. No physical device was
available, so these emulator measurements are not proof for low-end phones.

## Layout notes

- Ready content can scroll vertically when large text needs more room; Playing
  remains non-scrollable.
- The compact Setup summary stays on one line and uses a constrained text scale
  to avoid covering the primary action.
