"""Builds Salat's launcher icons from the brand mark (no image editor needed).

The artwork is drawn procedurally with Pillow so it matches the in-app
SalatMark (gold crescent and four-point star on a deep teal roundel):

  assets/icon/app_icon.png             1024x1024 opaque master (iOS, legacy)
  assets/icon/app_icon_foreground.png  1024x1024 transparent adaptive foreground

Outputs
  android/app/src/main/res/mipmap-<density>/ic_launcher.png             legacy rounded icon
  android/app/src/main/res/mipmap-<density>/ic_launcher_round.png       legacy circular roundIcon
  android/app/src/main/res/mipmap-<density>/ic_launcher_foreground.png  adaptive foreground (108dp)
  android/app/src/main/res/mipmap-<density>/ic_launcher_monochrome.png  Android 13+ themed icon
  android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml (+_round)  adaptive icon XML
  android/app/src/main/res/drawable/ic_launcher_background.xml          adaptive background gradient
  ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-*.png          every size in Contents.json

Usage (from the project root, requires Pillow):
  python tool/build_app_icon.py
"""

from __future__ import annotations

import json
import math
import os
import re
import sys

from PIL import Image, ImageChops, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ANDROID_RES = os.path.join(ROOT, "android", "app", "src", "main", "res")
IOS_ICONS = os.path.join(
    ROOT, "ios", "Runner", "Assets.xcassets", "AppIcon.appiconset"
)
ICON_SRC = os.path.join(ROOT, "assets", "icon")
MASTER_SIZE = 1024
# Drawn at 2x and downsampled for clean anti-aliasing.
WORK = MASTER_SIZE * 2

# --------------------------------------------------------------------- colours
BG_STOPS = [
    (0.0, "#14695F"),   # teal highlight
    (0.45, "#073632"),
    (1.0, "#04161C"),   # deep navy-emerald
]
GOLD_STOPS = [
    (0.0, "#F8E7BC"),
    (0.5, "#E9C97F"),
    (1.0, "#C79A45"),
]
TEAL_GLOW = "#1D8A82"
GOLD_GLOW = "#E9C97F"

# Emblem geometry, in fractions of a design canvas whose gold ring has radius
# 0.34 (all offsets are from the canvas centre).
RING_RADIUS = 0.34
RING_WIDTH = 0.040          # relative to ring radius
CRESCENT_OUTER_OFFSET = (-0.028, 0.008)
CRESCENT_OUTER_RADIUS = 0.195
CRESCENT_CUT_OFFSET = (0.038, -0.017)
CRESCENT_CUT_RADIUS = 0.163
STAR_OFFSET = (0.117, -0.095)
STAR_RADIUS = 0.082
STAR_INNER_RATIO = 0.36
DOT_OFFSET = (0.165, 0.115)
DOT_RADIUS = 0.020

DENSITIES = {
    "mdpi": 1.0,
    "hdpi": 1.5,
    "xhdpi": 2.0,
    "xxhdpi": 3.0,
    "xxxhdpi": 4.0,
}


def hex_rgb(value: str) -> tuple[int, int, int]:
    value = value.lstrip("#")
    return tuple(int(value[i : i + 2], 16) for i in (0, 2, 4))


def lerp(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def _stop_color(stops, t):
    if t <= stops[0][0]:
        return stops[0][1]
    for (ta, ca), (tb, cb) in zip(stops, stops[1:]):
        if t <= tb:
            u = (t - ta) / (tb - ta) if tb > ta else 0.0
            return lerp(ca, cb, u)
    return stops[-1][1]


def linear_gradient(size: int, stops, start=(0.0, 0.0), end=(1.0, 1.0), work=256):
    """Multi-stop linear gradient rendered small and upscaled smoothly."""
    rgb_stops = [(t, hex_rgb(c) if isinstance(c, str) else c) for t, c in stops]
    dx, dy = end[0] - start[0], end[1] - start[1]
    denom = dx * dx + dy * dy
    img = Image.new("RGB", (work, work))
    px = img.load()
    for y in range(work):
        v = (y + 0.5) / work
        for x in range(work):
            u = (x + 0.5) / work
            t = ((u - start[0]) * dx + (v - start[1]) * dy) / denom
            t = 0.0 if t < 0 else 1.0 if t > 1 else t
            px[x, y] = tuple(int(round(c)) for c in _stop_color(rgb_stops, t))
    return img.resize((size, size), Image.BICUBIC)


def radial_glow(size: int, center, radius: float, color: str, alpha_max: float, work=256):
    """Soft radial light as an RGBA overlay (centre/radius in 0..1 units)."""
    r, g, b = hex_rgb(color)
    img = Image.new("RGBA", (work, work), (0, 0, 0, 0))
    px = img.load()
    for y in range(work):
        v = (y + 0.5) / work
        for x in range(work):
            u = (x + 0.5) / work
            d = math.hypot(u - center[0], v - center[1]) / radius
            if d < 1.0:
                a = alpha_max * ((1.0 - d) ** 2)
                px[x, y] = (r, g, b, int(round(a * 255)))
    return img.resize((size, size), Image.BICUBIC)


# --------------------------------------------------------------------- emblem
def _circle_mask(size: int, cx: float, cy: float, radius: float) -> Image.Image:
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).ellipse(
        [cx - radius, cy - radius, cx + radius, cy + radius], fill=255
    )
    return mask


def _ring_mask(size: int, cx: float, cy: float, outer: float, inner: float) -> Image.Image:
    mask = Image.new("L", (size, size), 0)
    draw = ImageDraw.Draw(mask)
    draw.ellipse([cx - outer, cy - outer, cx + outer, cy + outer], fill=255)
    draw.ellipse([cx - inner, cy - inner, cx + inner, cy + inner], fill=0)
    return mask


def _star_mask(size: int, cx: float, cy: float, outer: float, inner_ratio: float) -> Image.Image:
    mask = Image.new("L", (size, size), 0)
    points = []
    for i in range(8):
        angle = -math.pi / 2 + i * math.pi / 4
        radius = outer if i % 2 == 0 else outer * inner_ratio
        points.append((cx + math.cos(angle) * radius, cy + math.sin(angle) * radius))
    ImageDraw.Draw(mask).polygon(points, fill=255)
    return mask


def draw_emblem(size: int, ring_fraction: float, *, ring_alpha=0.58, monochrome=False) -> Image.Image:
    """The Salat emblem (ring, crescent, four-point star, dot) as RGBA.

    [ring_fraction] is the ring radius as a fraction of [size]. Geometry is
    scaled about the canvas centre relative to the reference design where the
    ring radius is [RING_RADIUS].
    """
    scale = ring_fraction / RING_RADIUS
    c = size / 2.0
    ring_r = ring_fraction * size
    ring_inner = ring_r * (1.0 - RING_WIDTH)

    def pos(offset):
        return (c + offset[0] * size * scale, c + offset[1] * size * scale)

    ring = _ring_mask(size, c, c, ring_r, ring_inner)
    ring = ring.point(lambda v: int(v * ring_alpha))

    ox, oy = pos(CRESCENT_OUTER_OFFSET)
    outer = _circle_mask(size, ox, oy, CRESCENT_OUTER_RADIUS * size * scale)
    cx2, cy2 = pos(CRESCENT_CUT_OFFSET)
    cut = _circle_mask(size, cx2, cy2, CRESCENT_CUT_RADIUS * size * scale)
    crescent = ImageChops.subtract(outer, cut)

    sx, sy = pos(STAR_OFFSET)
    star = _star_mask(size, sx, sy, STAR_RADIUS * size * scale, STAR_INNER_RATIO)

    dx, dy = pos(DOT_OFFSET)
    dot = _circle_mask(size, dx, dy, DOT_RADIUS * size * scale)
    dot = dot.point(lambda v: int(v * 0.82))

    solid = ImageChops.lighter(ImageChops.lighter(crescent, star), ring)
    solid = ImageChops.lighter(solid, dot)

    if monochrome:
        layer = Image.new("RGBA", (size, size), (255, 255, 255, 0))
        layer.putalpha(solid)
        return layer

    gold = linear_gradient(size, GOLD_STOPS, start=(0.2, 0.12), end=(0.82, 0.9), work=128)

    def tinted(mask: Image.Image) -> Image.Image:
        layer = gold.convert("RGBA")
        layer.putalpha(mask)
        return layer

    # Ring sits behind the crescent/star; the dot floats in the opening.
    ring_layer = tinted(ring)
    fill_layer = tinted(ImageChops.lighter(crescent, star))
    dot_layer = tinted(dot)
    return Image.alpha_composite(Image.alpha_composite(ring_layer, fill_layer), dot_layer)


def build_master() -> Image.Image:
    """Opaque 1024x1024 app icon: teal gradient background + emblem."""
    bg = linear_gradient(
        WORK, BG_STOPS, start=(0.08, 0.04), end=(0.92, 0.98)
    ).convert("RGBA")
    bg = Image.alpha_composite(
        bg, radial_glow(WORK, (0.26, 0.16), 0.78, TEAL_GLOW, 0.32)
    )
    bg = Image.alpha_composite(
        bg, radial_glow(WORK, (0.84, 0.88), 0.62, GOLD_GLOW, 0.13)
    )
    emblem = draw_emblem(WORK, RING_RADIUS, ring_alpha=0.58)
    composite = Image.alpha_composite(bg, emblem)
    return composite.convert("RGB").resize((MASTER_SIZE, MASTER_SIZE), Image.LANCZOS)


def build_foreground(ring_fraction: float, *, mono=False) -> Image.Image:
    """Transparent 1024x1024 adaptive-icon foreground (or monochrome layer)."""
    emblem = draw_emblem(WORK, ring_fraction, ring_alpha=0.62, monochrome=mono)
    return emblem.resize((MASTER_SIZE, MASTER_SIZE), Image.LANCZOS)


# --------------------------------------------------------------------- outputs
def rounded(icon: Image.Image, size: int, radius_fraction=0.225, ss=4) -> Image.Image:
    big = icon.resize((size * ss, size * ss), Image.LANCZOS).convert("RGBA")
    mask = Image.new("L", (size * ss, size * ss), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, size * ss - 1, size * ss - 1],
        radius=int(round(size * ss * radius_fraction)),
        fill=255,
    )
    big.putalpha(mask)
    return big.resize((size, size), Image.LANCZOS)


ADAPTIVE_BACKGROUND_XML = """<?xml version="1.0" encoding="utf-8"?>
<!-- Salat adaptive-icon background: the Teal Night gradient used by the app icon. -->
<shape xmlns:android="http://schemas.android.com/apk/res/android"
    android:shape="rectangle">
    <gradient
        android:angle="315"
        android:startColor="#14695F"
        android:centerColor="#073632"
        android:endColor="#04161C"
        android:type="linear" />
</shape>
"""

ADAPTIVE_ICON_XML = """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome" />
</adaptive-icon>
"""


def write_text(path: str, text: str):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


def main():
    os.makedirs(ICON_SRC, exist_ok=True)

    master = build_master()
    master.save(os.path.join(ICON_SRC, "app_icon.png"), optimize=True)

    # Adaptive foreground: keep the ring inside the 66dp safe zone of the
    # 108dp layer (33/108 = 0.3056), with a small margin → 0.285.
    adaptive_ring = 0.285
    foreground = build_foreground(adaptive_ring)
    foreground.save(os.path.join(ICON_SRC, "app_icon_foreground.png"), optimize=True)

    # Android legacy + adaptive layers per density.
    mono_master = build_foreground(adaptive_ring, mono=True)
    for name, factor in DENSITIES.items():
        folder = os.path.join(ANDROID_RES, f"mipmap-{name}")
        os.makedirs(folder, exist_ok=True)
        legacy_px = int(round(48 * factor))
        rounded(master, legacy_px).save(
            os.path.join(folder, "ic_launcher.png"), optimize=True
        )
        # Circular variant for launchers that ask for android:roundIcon.
        rounded(master, legacy_px, radius_fraction=0.5).save(
            os.path.join(folder, "ic_launcher_round.png"), optimize=True
        )
        fg_px = int(round(108 * factor))
        foreground.resize((fg_px, fg_px), Image.LANCZOS).save(
            os.path.join(folder, "ic_launcher_foreground.png"), optimize=True
        )
        mono_master.resize((fg_px, fg_px), Image.LANCZOS).save(
            os.path.join(folder, "ic_launcher_monochrome.png"), optimize=True
        )

    anydpi = os.path.join(ANDROID_RES, "mipmap-anydpi-v26")
    write_text(os.path.join(anydpi, "ic_launcher.xml"), ADAPTIVE_ICON_XML)
    write_text(os.path.join(anydpi, "ic_launcher_round.xml"), ADAPTIVE_ICON_XML)
    write_text(
        os.path.join(ANDROID_RES, "drawable", "ic_launcher_background.xml"),
        ADAPTIVE_BACKGROUND_XML,
    )

    # iOS AppIcon set: regenerate every file listed in Contents.json.
    contents_path = os.path.join(IOS_ICONS, "Contents.json")
    with open(contents_path, encoding="utf-8") as f:
        contents = json.load(f)
    count = 0
    for image in contents.get("images", []):
        filename = image.get("filename")
        if not filename:
            continue
        px = int(round(float(image["size"].split("x")[0]) * float(image["scale"].rstrip("x"))))
        out = master.resize((px, px), Image.LANCZOS).convert("RGB")
        out.save(os.path.join(IOS_ICONS, filename), optimize=True)
        count += 1

    print(f"master: {MASTER_SIZE}px, iOS icons: {count}, Android densities: {len(DENSITIES)}")
    for name, factor in DENSITIES.items():
        print(f"  mipmap-{name}: legacy {int(round(48*factor))}px, layers {int(round(108*factor))}px")


if __name__ == "__main__":
    sys.exit(main())
