"""يبدّل نداءات الاهتزاز والصوت في الألعاب بالمساعدين اللي يتبعو الإعدادات."""

import pathlib
import re

root = pathlib.Path("lib/games")
pattern_haptic = re.compile(
    r"HapticFeedback\.(lightImpact|mediumImpact|heavyImpact|selectionClick)\(\)"
    r"\.catchError\(\(Object _\) \{\}\)"
)
pattern_sound = re.compile(
    r"SystemSound\.play\(SystemSoundType\.click\)\s*\.catchError\(\(Object _\) \{\}\)"
)

for path in root.glob("*_screen.dart"):
    text = path.read_text(encoding="utf-8")
    original = text
    text = pattern_haptic.sub(r"playHaptic(HapticFeedback.\1)", text)
    text = pattern_sound.sub("playClick()", text)
    if text != original and "utils/feedback.dart" not in text:
        lines = text.splitlines()
        last_import = max(i for i, line in enumerate(lines) if line.startswith("import "))
        lines.insert(last_import + 1, "import '../utils/feedback.dart';")
        text = "\n".join(lines) + ("\n" if original.endswith("\n") else "")
        path.write_text(text, encoding="utf-8")
        print("updated", path)
