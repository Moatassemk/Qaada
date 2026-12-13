# Qaada logo system

The Qaada mark combines four ideas in one bold badge:

- a smiling red chechia for the Tunisian gathering and the existing mascot;
- a Sidi Bou Said blue Tunisian arch with a saffron bead ring;
- two fanned game cards for play;
- an eight-point khatam halo for zellij geometry and instant recognition.

Palette: city-night navy, Sidi Bou Said blue, harissa red, saffron gold and
wall-lime cream. The vector source of truth is
`lib/design/brand/qaada_logo.dart` (`QaadaLogoMark`, `QaadaLogoLockup`,
`DeveloperCredit`). `paintQaadaMark` delegates to the same painter so older
brand tooling cannot drift back to the generic star-and-blank-cards mark.

Regenerate PNG brand assets with:

```bash
flutter test tool/brand/render_logo_test.dart
```

Outputs:

- `assets/brand/icon_1024.png`
- `assets/icon/icon.png`
- `assets/brand/adaptive_foreground_432.png`
- `assets/brand/adaptive_monochrome_432.png`

The splash, home and onboarding screens use the vector lockup directly and
carry the studio credit **Developed by ElkouzPROD**.
