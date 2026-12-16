#!/usr/bin/env python3
"""يولّد مقاطع راوي «ذيب في الحومة» بالصوت التونسي (ar-TN-HediNeural).

يقرا النصوص من `lib/loup/loup_narrator.dart` (map `loupNarratorLines`) باش
ما يكونش عندنا مصدرين للحقيقة، ويكتب `assets/audio/loup/<id>.mp3`.

التشغيل:
    pip install edge-tts
    python tool/generate_loup_narrator.py
"""
from __future__ import annotations

import asyncio
import re
import sys
from pathlib import Path

import edge_tts

ROOT = Path(__file__).resolve().parent.parent
DART = ROOT / "lib" / "loup" / "loup_narrator.dart"
OUT = ROOT / "assets" / "audio" / "loup"
VOICE = "ar-TN-HediNeural"
RATE = "-5%"  # شوية أهدى، كيما راوي على النار

# مدخلات الـmap: 'key': 'نص' (سطر واحد ولا النص في السطر اللي بعدو)
ENTRY = re.compile(
    r"'([a-z0-9_]+)':\s*(?:\n\s*)?'([^']*)'",
    re.MULTILINE,
)


def read_lines() -> dict[str, str]:
    source = DART.read_text(encoding="utf-8")
    start = source.index("const Map<String, String> loupNarratorLines = {")
    end = source.index("};", start)
    block = source[start:end]
    entries = dict(ENTRY.findall(block))
    if not entries:
        raise SystemExit("ما لقيناش النصوص في loup_narrator.dart")
    return entries


async def synth(clip_id: str, text: str) -> None:
    target = OUT / f"{clip_id}.mp3"
    communicate = edge_tts.Communicate(text, VOICE, rate=RATE)
    await communicate.save(str(target))
    size = target.stat().st_size
    print(f"  {clip_id}.mp3 ({size} bytes)")


async def main() -> None:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    lines = read_lines()
    OUT.mkdir(parents=True, exist_ok=True)
    print(f"{len(lines)} clips → {OUT} ({VOICE}, rate {RATE})")
    for clip_id, text in lines.items():
        await synth(clip_id, text)
        await asyncio.sleep(0.15)  # لطف على الخدمة
    # تأكيد: كل مقطع في الـmap عندو ملف.
    missing = [k for k in lines if not (OUT / f"{k}.mp3").exists()]
    if missing:
        print("ناقصين:", missing, file=sys.stderr)
        raise SystemExit(1)
    print("تمّ.")


if __name__ == "__main__":
    asyncio.run(main())
