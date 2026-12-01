"""Draws the app icon (grape bunch with vine leaf on vineyard green) and
writes every size for iOS, Android and the web, plus the iOS launch screen.

Run from app/: python3 tool/make_icon.py  (needs Pillow)
"""

import json
import math
import re
from pathlib import Path

from PIL import Image, ImageDraw

TOP = (0x7F, 0xAE, 0x45)
BOTTOM = (0x3F, 0x6A, 0x1C)
# Dark mode: the motif itself in the light vineyard green of the dark theme.
DARK_TOP = (0xB2, 0xDD, 0x7A)
DARK_BOTTOM = (0x7F, 0xB5, 0x48)
WHITE = (255, 255, 255, 255)
SUPERSAMPLE = 4


def lerp(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def ellipse(cx, cy, rx, ry, angle, n=90):
    a = math.radians(angle)
    return [
        (
            cx + rx * math.cos(t) * math.cos(a) - ry * math.sin(t) * math.sin(a),
            cy + rx * math.cos(t) * math.sin(a) + ry * math.sin(t) * math.cos(a),
        )
        for t in (2 * math.pi * i / n for i in range(n))
    ]


def render(size, scale=1.0, background=True, motif=True):
    """The icon at [size] pixels; [scale] shrinks the motif into a safe zone."""
    s = size * SUPERSAMPLE
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    if background:
        grad = Image.new("RGBA", (1, s))
        for y in range(s):
            grad.putpixel((0, y), lerp(TOP, BOTTOM, y / (s - 1)) + (255,))
        img.paste(grad.resize((s, s)))
    if not motif:
        return img.resize((size, size), Image.LANCZOS)
    d = ImageDraw.Draw(img)
    k = s / 1024 * scale

    def p(x, y):
        return (s / 2 + (x - 512) * k, s / 2 + (y - 512) * k)

    # Bunch: rows of 4, 3, 2, 1 berries.
    r, dx = 60, 128
    dy = dx * math.sin(math.radians(60))
    top = 495
    for row, count in enumerate([4, 3, 2, 1]):
        y = top + row * dy
        for i in range(count):
            x = 512 + (i - (count - 1) / 2) * dx
            cx, cy = p(x, y)
            d.ellipse([cx - r * k, cy - r * k, cx + r * k, cy + r * k], fill=WHITE)

    # Stalk from the top of the bunch to the leaf.
    leaf_base = (590, 330)
    stalk = [
        p(512 + (leaf_base[0] - 512) * t, top - 70 + (leaf_base[1] - top + 70) * t - 25 * math.sin(math.pi * t))
        for t in (i / 20 for i in range(21))
    ]
    d.line(stalk, fill=WHITE, width=round(28 * k), joint="curve")
    for x, y in (stalk[0], stalk[-1]):
        w = 14 * k
        d.ellipse([x - w, y - w, x + w, y + w], fill=WHITE)

    # Vine leaf: five pointed lobes, a notch at the stalk, tilted to the right.
    tilt = math.radians(42)
    size_leaf = 170
    outline = []
    for i in range(1441):
        phi = -math.pi + 2 * math.pi * i / 1440  # 0 is the middle tip
        lobes = 1 - abs(math.sin(2.5 * phi))  # pointed tips at 0, ±72°, ±144°
        notch = min(1.0, (math.pi - abs(phi)) / 0.45)
        radius = size_leaf * (0.6 + 0.4 * lobes**1.2) * notch**0.5
        radius *= 1 - 0.42 * (abs(phi) / math.pi) ** 2  # lower lobes smaller
        a = phi + tilt - math.pi / 2
        outline.append(p(leaf_base[0] + radius * math.cos(a), leaf_base[1] + radius * math.sin(a)))
    # A thin gap in the ground colour sets the leaf off the bunch.
    gap = (lerp(TOP, BOTTOM, 0.3) + (255,)) if background else (0, 0, 0, 0)
    d.line(outline + outline[:1], fill=gap, width=round(20 * k), joint="curve")
    d.polygon(outline, fill=WHITE)
    # Main veins in the ground colour.
    if background:
        vein = lerp(TOP, BOTTOM, leaf_base[1] / 1024) + (255,)
    else:
        vein = (0, 0, 0, 0)
    for angle in (0, math.radians(72), -math.radians(72)):
        a = angle + tilt - math.pi / 2
        d.line(
            [
                p(leaf_base[0] + 22 * math.cos(a), leaf_base[1] + 22 * math.sin(a)),
                p(leaf_base[0] + 120 * math.cos(a), leaf_base[1] + 120 * math.sin(a)),
            ],
            fill=vein,
            width=round(11 * k),
        )

    return img.resize((size, size), Image.LANCZOS)


def colorize(motif, top, bottom):
    """The motif's shape filled with a gradient from [top] to [bottom]."""
    size = motif.size[0]
    grad = Image.new("RGBA", (1, size))
    for y in range(size):
        grad.putpixel((0, y), lerp(top, bottom, y / (size - 1)) + (255,))
    out = grad.resize(motif.size)
    out.putalpha(motif.getchannel("A"))
    return out


def _ios_image(filename, appearance=None):
    image = {"filename": filename, "idiom": "universal", "platform": "ios", "size": "1024x1024"}
    if appearance:
        image["appearances"] = [{"appearance": "luminosity", "value": appearance}]
    return image


IOS_CONTENTS = {
    "images": [
        _ios_image("Icon-App-1024x1024@1x.png"),
        _ios_image("Icon-App-Dark-1024x1024@1x.png", "dark"),
        _ios_image("Icon-App-Tinted-1024x1024@1x.png", "tinted"),
    ],
    "info": {"author": "xcode", "version": 1},
}


def save(img, path, opaque=False):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    (img.convert("RGB") if opaque else img).save(path)


def main():
    # iOS: one opaque square, the system rounds the corners and makes the
    # small sizes. Since iOS 18 also a dark and a tinted variant: the motif on
    # a transparent ground, the system lays its own dark ground beneath.
    ios = Path("ios/Runner/Assets.xcassets/AppIcon.appiconset")
    for f in ios.glob("Icon-App-*.png"):
        f.unlink()
    save(render(1024), ios / "Icon-App-1024x1024@1x.png", opaque=True)
    motif = render(1024, background=False)
    save(colorize(motif, DARK_TOP, DARK_BOTTOM), ios / "Icon-App-Dark-1024x1024@1x.png")
    save(motif, ios / "Icon-App-Tinted-1024x1024@1x.png")
    (ios / "Contents.json").write_text(json.dumps(IOS_CONTENTS, indent=2) + "\n")

    # iOS launch screen: the white motif centred on the middle of the icon's
    # green, 160 pt wide. The storyboard sets the same green as background.
    launch = Path("ios/Runner/Assets.xcassets/LaunchImage.imageset")
    for factor, suffix in ((1, ""), (2, "@2x"), (3, "@3x")):
        save(render(160 * factor, background=False), launch / f"LaunchImage{suffix}.png")
    r, g, b = (c / 255 for c in lerp(TOP, BOTTOM, 0.5))
    board = Path("ios/Runner/Base.lproj/LaunchScreen.storyboard")
    board.write_text(
        re.sub(
            r'<color key="backgroundColor" [^>]*/>',
            f'<color key="backgroundColor" red="{r:.4f}" green="{g:.4f}" blue="{b:.4f}" '
            'alpha="1" colorSpace="custom" customColorSpace="sRGB"/>',
            board.read_text(),
        )
    )

    # Android: legacy icon plus adaptive icon (motif within the 66 of 108 dp).
    res = Path("android/app/src/main/res")
    for density, px in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
        save(render(px), res / f"mipmap-{density}/ic_launcher.png")
        save(render(px * 108 // 48, scale=0.62, background=False), res / f"mipmap-{density}/ic_launcher_foreground.png")
        save(render(px * 108 // 48, motif=False), res / f"mipmap-{density}/ic_launcher_background.png")

    # Web: plain and maskable (motif within the inner 80 %).
    save(render(16), "web/favicon.png")
    for px in (192, 512):
        save(render(px), f"web/icons/Icon-{px}.png")
        save(render(px, scale=0.8), f"web/icons/Icon-maskable-{px}.png")


if __name__ == "__main__":
    main()
