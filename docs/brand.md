# Qaada brand assets

All brand art is vector: Dart `CustomPainter` code in `lib/design/brand/`.
The app bundles no brand PNGs, so the mark, the wordmark and the mascot cost
zero asset bytes and stay sharp at any size.

## The mark

Concept C: an 8-point khatam star with two cards in the centre.

- Source: `lib/design/brand/qaada_logo.dart` (`QaadaLogoPainter`).
- Geometry: the star is two overlapping squares, so its inner vertices sit at
  0.763 of the tip radius. That is what makes it a khatam and not a starburst.
- Colours: gold `F2B134` background, deep blue `0D2F5C` star, sand `F3E5C9`
  back card, card `FFFCF5` front card with a blue keyline.
- `diameter` is the star width as a fraction of the box. The adaptive
  foreground uses 0.61, the legacy and iOS icons use 0.72 and 0.78.

## App icon

| Asset | Size | Where it is used |
| --- | --- | --- |
| `assets/brand/icon_1024.png` | 1024x1024 | store listing, iOS master |
| `assets/brand/adaptive_foreground_432.png` | 432x432 | Android foreground master (108dp at 4x) |
| `assets/brand/adaptive_monochrome_432.png` | 432x432 | Android monochrome master |
| `android/.../mipmap-mdpi/ic_launcher.png` | 48x48 | legacy launcher |
| `android/.../mipmap-hdpi/ic_launcher.png` | 72x72 | legacy launcher |
| `android/.../mipmap-xhdpi/ic_launcher.png` | 96x96 | legacy launcher |
| `android/.../mipmap-xxhdpi/ic_launcher.png` | 144x144 | legacy launcher |
| `android/.../mipmap-xxxhdpi/ic_launcher.png` | 192x192 | legacy launcher |
| `android/.../mipmap-*/ic_launcher_foreground.png` | 108, 162, 216, 324, 432 | adaptive foreground |
| `android/.../mipmap-*/ic_launcher_monochrome.png` | 108, 162, 216, 324, 432 | themed icons |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png` | 20 to 1024, 15 files | iOS |

- Adaptive icon: `mipmap-anydpi-v26/ic_launcher.xml` has a solid colour
  background (`@color/ic_launcher_background` = `#001847`, the squircle's deep
  navy), a foreground and a monochrome layer. The foreground is the chechia +
  jasmine content kept inside the centre 66% safe zone (`app_icon_fg_1024.png`),
  so it survives every launcher mask.
- Monochrome layer: the star is white and the two cards are cut out, so the
  system tint keeps the card shape.
- iOS: 1024x1024, RGB with no alpha channel, no pre-rounded corners.

## Wordmark

«قعدة» in Lalezar, with two customisations:

1. the joins are thickened by a hairline stroke of the same colour, so the word
   holds together at 28 px;
2. one accent: the two dots of the final ة are drawn in gold.

The accent position is optical, measured from a 300 px render of the same
string in the same font, and stored as fractions of the line box.

| Asset | Size | Where it is used |
| --- | --- | --- |
| `lib/design/brand/qaada_wordmark.dart` | vector | Home, any lockup |
| `docs/brand/word_light.png` | 200, 96, 56, 28 px on sand | light-background reference |
| `docs/brand/word_dark.png` | 200, 96, 56, 28 px on deep blue | dark-background reference |
| `docs/brand/word_light_28.png` | 28 px at 8x | legibility check |

On Home the wordmark is 64 px high, in `onPrimary` white, with the gold accent.

## Mascot

«فنّوش», a fennec head. Original: flat shapes, very large ears, a warm cream
muzzle, and no resemblance to any existing character. It is used only on the
home screen, the win screen and empty states.

| Asset | Size | Where it is used |
| --- | --- | --- |
| `lib/design/brand/qaada_mascot.dart` | vector, 3 poses | Home, win screen, empty states |
| `docs/brand/mascot_poses.png` | 400 and 96 px, light and dark | pose reference |
| Home | 140 px, `neutral` | above the wordmark |
| Win screen | 150 px, `cheering` | above «مبروك للفريق» |
| Empty states | 120 px, `shh` or `neutral` | reserved; the app has no empty state yet |

Poses: `neutral` (open eyes, small smile), `cheering` (happy arcs, open mouth,
four gold sparkles), `shh` (sly eyes, paw with a raised finger over the lips).

## Screens

| Asset | Size | What it shows |
| --- | --- | --- |
| `docs/brand/home_brand.png` | 824x1830 | Home with the mascot and the wordmark |
| `docs/brand/win_screen.png` | 824x1830 | win screen with the cheering mascot |
| `docs/brand/icon_sizes.png` | 1032x1160 | icon at 512, 192, 96, 48, 24 on light and dark |
| `docs/brand/icon_adaptive.png` | 1104x280 | circle and squircle masks, themed icon |
| `docs/brand/concepts/` | 512 px | the three concepts from step 1 |

## Regenerate

```bash
flutter test tool/brand/render_app_icons_test.dart   # icons
flutter test tool/brand/render_wordmark_test.dart    # wordmark ladder
flutter test tool/brand/render_mascot_test.dart      # mascot poses
flutter test tool/brand/capture_screens_test.dart    # Home and win screen
```

`tool/brand/icon_concepts.dart` keeps the three step-1 concepts for reference.
