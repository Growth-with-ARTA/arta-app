"""Draws the ARTA icon for Android and web. Needs Pillow.

Run from the repo root: python tool/make_icons.py

The mark is a gunungan drawn as an "A": the same two paths as
lib/shared/mark.dart and web/index.html, on a canvas of 100 by 100.
"""
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

TOP, BOTTOM = (0x20, 0x20, 0x23), (0x06, 0x06, 0x07)  # background
PEAK, FOOT = 9, 90
GLASS = (0.80, 0.36)  # how solid the right side is at its peak and foot

# From the peak down the outer side, along the ground, and up to the fold.
OUTER = [(50, 9), (40, 34), (20, 58), (12, 90)]
INNER = [(33, 90), (37, 76), (43, 66), (50, 57)]

SCALE = 4  # supersampling for smooth edges

# The mark on the 108 unit canvas of Android adaptive icons: inside the central
# 66 units that no launcher mask cuts, a little high because its foot is wide.
MARK = 58
MARK_AT = ((108 - MARK) / 2, (108 - MARK) / 2 - 1.5)


def bezier(points, steps=64):
    a, b, c, d = points
    for i in range(steps + 1):
        t = i / steps
        u = 1 - t
        yield tuple(u**3 * a[k] + 3 * u * u * t * b[k] + 3 * u * t * t * c[k] + t**3 * d[k] for k in (0, 1))


def fade(size, top, bottom, start, end):
    """A vertical gradient of single values between two rows."""
    column = Image.new("L", (1, size))
    for y in range(size):
        t = min(1, max(0, (y - start) / (end - start)))
        column.putpixel((0, y), round(top + (bottom - top) * t))
    return column.resize((size, size))


def icon(size, view=108.0, corner=0.0):
    """view: how much of the canvas is shown. corner: radius as a fraction."""
    big = size * SCALE
    unit = big / view

    def at(point, mirror):
        x = 100 - point[0] if mirror else point[0]
        return tuple(
            (start + value * MARK / 100 - (108 - view) / 2) * unit
            for start, value in zip(MARK_AT, (x, point[1]))
        )

    image = Image.merge("RGB", [fade(big, a, b, 0, big) for a, b in zip(TOP, BOTTOM)])
    for mirror, light in [(True, GLASS), (False, (1, 1))]:
        side = Image.new("L", (big, big), 0)
        outline = [*bezier(OUTER), *bezier(INNER)]
        if not mirror:  # reaches just over the fold, as in mark.dart
            outline += [(50.3, 57), (50.3, 9)]
        ImageDraw.Draw(side).polygon([at(p, mirror) for p in outline], fill=255)
        shade = fade(big, 255 * light[0], 255 * light[1], at((0, PEAK), False)[1], at((0, FOOT), False)[1])
        image.paste((255, 255, 255), mask=ImageChops.multiply(side, shade))

    mask = Image.new("L", (big, big), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, big - 1, big - 1), radius=corner * big, fill=255)
    image.putalpha(mask)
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
        '    xmlns:aapt="http://schemas.android.com/aapt"\n'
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
        save(icon(size, view=84, corner=0.22), web / "icons" / f"Icon-{size}.png")
        save(icon(size, view=96), web / "icons" / f"Icon-maskable-{size}.png")

    # Android 7 and older; newer versions use the adaptive icon below.
    for density, size in [("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)]:
        save(icon(size, view=84, corner=0.22), res / f"mipmap-{density}" / "ic_launcher.png")

    foreground = vector([
        f'    <group android:scaleX="{MARK / 100}" android:scaleY="{MARK / 100}"\n'
        f'        android:translateX="{MARK_AT[0]}" android:translateY="{MARK_AT[1]}">',
        '        <path android:pathData="M50,9 C60,34 80,58 88,90 L67,90 C63,76 57,66 50,57 Z">\n'
        '            <aapt:attr name="android:fillColor">\n'
        f'                <gradient android:type="linear" android:startX="0" android:startY="{PEAK}"\n'
        f'                    android:endX="0" android:endY="{FOOT}"\n'
        f'                    android:startColor="#{round(GLASS[0] * 255):02X}FFFFFF"\n'
        f'                    android:endColor="#{round(GLASS[1] * 255):02X}FFFFFF" />\n'
        '            </aapt:attr>\n'
        '        </path>',
        '        <path android:fillColor="#FFFFFF"\n'
        '            android:pathData="M50,9 C40,34 20,58 12,90 L33,90 C37,76 43,66 50,57 L50.3,57 L50.3,9 Z" />',
        '    </group>',
    ])
    background = (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        "<!-- Written by tool/make_icons.py -->\n"
        '<shape xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <gradient android:angle="270"\n'
        f'        android:startColor="#{bytes(TOP).hex().upper()}" android:endColor="#{bytes(BOTTOM).hex().upper()}" />\n'
        "</shape>\n"
    )
    adaptive = (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        "<!-- Written by tool/make_icons.py -->\n"
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@drawable/ic_launcher_background" />\n'
        '    <foreground android:drawable="@drawable/ic_launcher_foreground" />\n'
        '    <monochrome android:drawable="@drawable/ic_launcher_foreground" />\n'
        "</adaptive-icon>\n"
    )
    for path, text in [
        (res / "drawable" / "ic_launcher_foreground.xml", foreground),
        (res / "mipmap-anydpi-v26" / "ic_launcher.xml", adaptive),
        (res / "drawable" / "ic_launcher_background.xml", background),
    ]:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
