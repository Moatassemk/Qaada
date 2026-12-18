# Qaada brand refresh

The visual direction is inspired by the Tunisian party-game brand board shared in December 2026.

## Brand system

- **Primary logo / badge:** smiling Qaada chechia mascot framed by a blue Tunisian arch, cream medallion, and saffron-gold geometric accents.
- **Launcher icon:** rich Tunisian blue rounded-square ground with a subtle zellij pattern; simplified red chechia, dark tassel, cream speech bubble, white jasmine and green leaves. No text, for clear app-icon recognition.
- **Wordmark:** Arabic «قعدة» in Lalezar, supported by the existing vector wordmark painter. Keep it separate from the launcher icon for scalable layouts.
- **Palette:** Sidi Bou Said / royal blue, chechia red, warm ivory, saffron gold, jasmine white, and leaf green.
- **Brand use:** use the compact icon at launcher/store icon sizes; use the mascot + wordmark lockup on splash, onboarding, home, and promotional surfaces; use the circular badge for profile, game badge, and social/avatar contexts.

## Source of truth and asset generation

The vector logo source is `lib/design/brand/qaada_logo.dart`. Existing renderer tests derive the PNG variants from this source:

- `flutter test tool/brand/render_logo_test.dart`
- `flutter test tool/brand/render_app_icons_test.dart`
- `flutter test tool/brand/render_store_assets_test.dart`

The renderer tests write the generated PNGs locally. Commit the resulting assets after running them in a Flutter-enabled environment. The Flutter app's existing splash and home `QaadaLogoLockup` keep the new primary mark and wordmark in sync automatically.

## Notes

The reference board is a visual guide rather than a pixel-perfect imported image. Keep the icon readable at small sizes and avoid text in launcher artwork.
