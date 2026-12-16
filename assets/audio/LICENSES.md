# Audio asset sources and licenses

These five sound effects were synthesized specifically for Qaada using
procedural waveforms. They contain no third-party samples or recordings.
Each file is dedicated to the public domain under CC0 1.0:
<https://creativecommons.org/publicdomain/zero/1.0/>.

| File | Source | License |
| --- | --- | --- |
| `tick.wav` | Original synthesized soft percussive tick | CC0 1.0 |
| `success.wav` | Original synthesized ascending three-note cue | CC0 1.0 |
| `skip.wav` | Original synthesized descending two-note cue | CC0 1.0 |
| `turn_end.wav` | Original synthesized warm two-note turn-end cue | CC0 1.0 |
| `win.wav` | Original synthesized darbuka-inspired percussion and melodic flourish | CC0 1.0 |

## Werewolf narrator clips (`loup/*.mp3`)

The 35 narrator clips were synthesized from the game's own Tunisian-dialect
lines using the Microsoft Neural TTS voice `ar-TN-HediNeural` (Tunisian
Arabic) through the `edge-tts` package. No human recordings or third-party
samples were used. The script is `tool/generate_loup_narrator.py`; the texts
are in `lib/loup/loup_narrator.dart` (`loupNarratorLines`).

Re-generate with: `python tool/generate_loup_narrator.py`

Note for store review: these are synthetic voice clips generated from text
we wrote; no personal data is involved. If you later replace them with a
human recording, keep the consent/credit of the speaker here.
