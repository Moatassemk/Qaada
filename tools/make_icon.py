"""يرسم أيقونة «قعدة» ويصدّرها لكل كثافات أندرويد."""

from PIL import Image, ImageDraw

BASE = 1024
NAVY = (13, 47, 92, 255)
GOLD = (242, 177, 52, 255)
DARK = (27, 36, 51, 255)


def draw_mark(draw: ImageDraw.ImageDraw) -> None:
    """دائرة ذهبية + 3 أشخاص، بشكل بسيط ومقروء من بعيد."""
    draw.ellipse((150, 150, 874, 874), fill=GOLD)

    # الرؤوس.
    draw.ellipse((452, 370, 572, 490), fill=DARK)
    draw.ellipse((282, 420, 378, 516), fill=DARK)
    draw.ellipse((646, 420, 742, 516), fill=DARK)

    # الأكتاف، كل واحد منفصل.
    draw.rounded_rectangle((432, 550, 592, 690), radius=70, fill=DARK)
    draw.rounded_rectangle((292, 592, 422, 700), radius=52, fill=DARK)
    draw.rounded_rectangle((602, 592, 732, 700), radius=52, fill=DARK)


def make_icon() -> Image.Image:
    image = Image.new("RGBA", (BASE, BASE), NAVY)
    draw_mark(ImageDraw.Draw(image))
    return image


def main() -> None:
    icon = make_icon()
    icon.save("assets/icon/icon.png")

    sizes = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    for folder, size in sizes.items():
        resized = icon.resize((size, size), Image.LANCZOS)
        resized.save(f"android/app/src/main/res/{folder}/ic_launcher.png")


if __name__ == "__main__":
    main()
