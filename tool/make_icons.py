"""Draws the ARTA icon for Android and web. Needs Pillow.

Run from the repo root: python tool/make_icons.py

The mark is an "A" that rises like a chart peak, with a gold coin as its
crossbar. Coordinates are on the 108 unit canvas of Android adaptive icons; the
mark stays inside the central 66 units that no launcher mask cuts.
"""
from math import hypot
from pathlib import Path

from PIL import Image, ImageDraw

BLACK = "#0C0C0D"
WHITE = "#FFFFFF"
GOLD = "#F2B84B"

LEGS = [(34, 74), (54, 32), (74, 74)]
STROKE = 10
COIN = (54, 64, 7)  # centre x, centre y, radius

SCALE = 4  # supersampling for smooth edges


def icon(size, view=108.0, corner=0.0):
    """view: how much of the canvas is shown. corner: radius as a fraction."""
    big = size * SCALE
    image = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    draw.rounded_rectangle((0, 0, big - 1, big - 1), radius=corner * big, fill=BLACK)

    unit = big / view
    offset = (108 - view) / 2

    def at(x, y):
        return ((x - offset) * unit, (y - offset) * unit)

    def dot(x, y, radius, fill):
        cx, cy = at(x, y)
        r = radius * unit
        draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=fill)

    # Exact quads plus round caps: Pillow's wide lines leave notches.
    for (ax, ay), (bx, by) in zip(LEGS, LEGS[1:]):
        length = hypot(bx - ax, by - ay)
        nx, ny = -(by - ay) / length * STROKE / 2, (bx - ax) / length * STROKE / 2
        draw.polygon([at(ax + nx, ay + ny), at(bx + nx, by + ny), at(bx - nx, by - ny), at(ax - nx, ay - ny)], fill=WHITE)
    for x, y in LEGS:
        dot(x, y, STROKE / 2, WHITE)
    dot(*COIN, GOLD)
    return image.resize((size, size), Image.LANCZOS)


def save(image, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, optimize=True)


def vector(paths):
    body = "\n".join(paths)
    return (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        "<!-- Written by tool/make_icons.py -->\n"
        '<vector xmlns:android="http://schemas.android.com/apk/res/android"\n'
        '    android:width="108dp" android:height="108dp"\n'
        '    android:viewportWidth="108" android:viewportHeight="108">\n'
        f"{body}\n"
        "</vector>\n"
    )


def main():
    root = Path(__file__).resolve().parent.parent
    web = root / "web"
    res = root / "android" / "app" / "src" / "main" / "res"

    save(icon(48, view=72, corner=0.22), web / "favicon.png")
    for size in (192, 512):
        save(icon(size, view=72, corner=0.22), web / "icons" / f"Icon-{size}.png")
        save(icon(size, view=96), web / "icons" / f"Icon-maskable-{size}.png")

    # Android 7 and older; newer versions use the adaptive icon below.
    for density, size in [("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)]:
        save(icon(size, view=72, corner=0.22), res / f"mipmap-{density}" / "ic_launcher.png")

    (x1, y1), (x2, y2), (x3, y3) = LEGS
    cx, cy, r = COIN
    foreground = vector([
        f'    <path android:pathData="M{x1},{y1} L{x2},{y2} L{x3},{y3}"\n'
        f'        android:strokeColor="{WHITE}" android:strokeWidth="{STROKE}"\n'
        '        android:strokeLineCap="round" android:strokeLineJoin="round" />',
        f'    <path android:pathData="M{cx - r},{cy} a{r},{r} 0 1,0 {2 * r},0 a{r},{r} 0 1,0 -{2 * r},0 z"\n'
        f'        android:fillColor="{GOLD}" />',
    ])
    adaptive = (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        "<!-- Written by tool/make_icons.py -->\n"
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@color/ic_launcher_background" />\n'
        '    <foreground android:drawable="@drawable/ic_launcher_foreground" />\n'
        '    <monochrome android:drawable="@drawable/ic_launcher_foreground" />\n'
        "</adaptive-icon>\n"
    )
    colors = (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        "<!-- Written by tool/make_icons.py -->\n"
        "<resources>\n"
        f'    <color name="ic_launcher_background">{BLACK}</color>\n'
        "</resources>\n"
    )
    for path, text in [
        (res / "drawable" / "ic_launcher_foreground.xml", foreground),
        (res / "mipmap-anydpi-v26" / "ic_launcher.xml", adaptive),
        (res / "values" / "ic_launcher_colors.xml", colors),
    ]:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
