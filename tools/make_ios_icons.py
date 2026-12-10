"""يصدّر أيقونة التطبيق لمجموعة أيقونات iOS."""

import json
import pathlib

from PIL import Image

ROOT = pathlib.Path("ios/Runner/Assets.xcassets/AppIcon.appiconset")
ICON = Image.open("assets/icon/icon.png").convert("RGB")


def main() -> None:
    data = json.loads((ROOT / "Contents.json").read_text(encoding="utf-8"))
    for image in data["images"]:
        size = image["size"].split("x")[0]
        scale = image["scale"].rstrip("x")
        pixels = round(float(size) * float(scale))
        ICON.resize((pixels, pixels), Image.LANCZOS).save(ROOT / image["filename"])
        print(image["filename"], pixels)


if __name__ == "__main__":
    main()
