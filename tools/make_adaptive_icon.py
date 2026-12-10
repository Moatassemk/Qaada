"""أيقونة أندرويد التكيّفية: خلفية كحلية + رمز في الوسط."""

import pathlib

from PIL import Image, ImageDraw

SIZE = 432
GOLD = (242, 177, 52, 255)
DARK = (27, 36, 51, 255)


def make_foreground() -> Image.Image:
    image = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    scale = SIZE / 1024

    def box(x1, y1, x2, y2):
        return (x1 * scale, y1 * scale, x2 * scale, y2 * scale)

    # الدائرة داخل المنطقة الآمنة.
    draw.ellipse(box(150, 150, 874, 874), fill=GOLD)

    # الرؤوس.
    draw.ellipse(box(452, 370, 572, 490), fill=DARK)
    draw.ellipse(box(282, 420, 378, 516), fill=DARK)
    draw.ellipse(box(646, 420, 742, 516), fill=DARK)

    # الأكتاف.
    draw.rounded_rectangle(box(432, 550, 592, 690), radius=int(70 * scale), fill=DARK)
    draw.rounded_rectangle(box(292, 592, 422, 700), radius=int(52 * scale), fill=DARK)
    draw.rounded_rectangle(box(602, 592, 732, 700), radius=int(52 * scale), fill=DARK)
    return image


def main() -> None:
    path = pathlib.Path("android/app/src/main/res")
    for density, size in {
        "mipmap-mdpi": 108,
        "mipmap-hdpi": 162,
        "mipmap-xhdpi": 216,
        "mipmap-xxhdpi": 324,
        "mipmap-xxxhdpi": 432,
    }.items():
        (path / density).mkdir(parents=True, exist_ok=True)
        make_foreground().resize((size, size), Image.LANCZOS).save(
            path / density / "ic_launcher_foreground.png"
        )

    anydpi = path / "mipmap-anydpi-v26"
    anydpi.mkdir(parents=True, exist_ok=True)
    (anydpi / "ic_launcher.xml").write_text(
        """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
</adaptive-icon>
""",
        encoding="utf-8",
    )

    values = path / "values"
    values.mkdir(parents=True, exist_ok=True)
    (values / "colors.xml").write_text(
        """<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#0D2F5C</color>
</resources>
""",
        encoding="utf-8",
    )


if __name__ == "__main__":
    main()
