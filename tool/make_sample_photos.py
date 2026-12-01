#!/usr/bin/env python3
"""Paints the sample photos the store screenshots show
(test/screenshots/store_screenshots_test.dart): landscapes drawn from
gradients and ridge lines, so no one else's photos end up in the stores.

Writes screenshots/photos/*.jpg (not committed). Same seed, same pictures.

Run:
    python3 tool/make_sample_photos.py
"""

from __future__ import annotations

import pathlib
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "screenshots" / "photos"

Color = tuple[int, int, int]


def mix(a: Color, b: Color, t: float) -> Color:
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))  # type: ignore[return-value]


def gradient(size: tuple[int, int], stops: list[tuple[float, Color]]) -> Image.Image:
    """A vertical gradient through [stops] (position 0..1, color)."""
    w, h = size
    column = Image.new("RGB", (1, h))
    pixels = column.load()
    for y in range(h):
        t = y / max(h - 1, 1)
        for (p0, c0), (p1, c1) in zip(stops, stops[1:]):
            if p0 <= t <= p1:
                pixels[0, y] = mix(c0, c1, (t - p0) / max(p1 - p0, 1e-9))
                break
    return column.resize((w, h))


def ridge(rng: random.Random, width: int, base: float, roughness: float, points: int = 9) -> list[float]:
    """Heights (0..1 from the top) of a hill line, by midpoint displacement."""
    line = [base + rng.uniform(-roughness, roughness) for _ in range(2)]
    spread = roughness
    for _ in range(points):
        spread *= 0.55
        new = []
        for a, b in zip(line, line[1:]):
            new += [a, (a + b) / 2 + rng.uniform(-spread, spread)]
        line = new + [line[-1]]
    return line


def draw_ridge(img: Image.Image, heights: list[float], color: Color, blur: float = 0) -> None:
    w, h = img.size
    step = w / (len(heights) - 1)
    polygon = [(i * step, y * h) for i, y in enumerate(heights)] + [(w, h), (0, h)]
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).polygon(polygon, fill=(*color, 255))
    if blur:
        layer = layer.filter(ImageFilter.GaussianBlur(blur))
    img.paste(layer, (0, 0), layer)


def glow(img: Image.Image, center: tuple[float, float], radius: float, color: Color, strength: int) -> None:
    w, h = img.size
    layer = Image.new("RGB", img.size, (0, 0, 0))
    cx, cy = center[0] * w, center[1] * h
    ImageDraw.Draw(layer).ellipse([cx - radius, cy - radius, cx + radius, cy + radius], fill=color)
    layer = layer.filter(ImageFilter.GaussianBlur(radius * 1.2))
    img.paste(ImageChops.add(img, layer.point(lambda v: v * strength // 100)))


def sun(img: Image.Image, center: tuple[float, float], radius: float, color: Color) -> None:
    w, h = img.size
    cx, cy = center[0] * w, center[1] * h
    glow(img, center, radius * 3, color, 70)
    ImageDraw.Draw(img).ellipse([cx - radius, cy - radius, cx + radius, cy + radius], fill=color)


def reflect(img: Image.Image, horizon: float) -> None:
    """Water below [horizon]: the sky mirrored, darker and a bit wavy."""
    w, h = img.size
    y0 = round(horizon * h)
    sky = img.crop((0, max(0, 2 * y0 - h), w, y0)).transpose(Image.Transpose.FLIP_TOP_BOTTOM)
    sky = sky.resize((w, h - y0)).filter(ImageFilter.GaussianBlur(3))
    dark = Image.new("RGB", sky.size, (10, 20, 35))
    water = Image.blend(sky, dark, 0.35)
    draw = ImageDraw.Draw(water)
    rng = random.Random(y0)
    for _ in range(140):
        y = rng.uniform(0, water.height)
        x = rng.uniform(0, w)
        length = rng.uniform(w * 0.02, w * 0.12)
        draw.line([(x, y), (x + length, y)], fill=(255, 255, 255), width=1)
    water = Image.blend(water, water.filter(ImageFilter.GaussianBlur(1)), 0.6)
    img.paste(water, (0, y0))


def trees(img: Image.Image, rng: random.Random, line: float, color: Color, count: int, size: float) -> None:
    w, h = img.size
    draw = ImageDraw.Draw(img)
    for _ in range(count):
        x = rng.uniform(0, w)
        tree_h = size * h * rng.uniform(0.6, 1.2)
        base = line * h + rng.uniform(0, h * 0.02)
        half = tree_h * 0.22
        draw.polygon([(x, base - tree_h), (x - half, base), (x + half, base)], fill=color)


def noise(img: Image.Image, amount: int = 6) -> Image.Image:
    grain = Image.effect_noise(img.size, amount * 4).convert("RGB")
    return Image.blend(img, ImageChops.overlay(img, grain), 0.08)


def sunset_sea(size, rng):
    img = gradient(size, [(0, (38, 52, 112)), (0.35, (233, 120, 92)), (0.55, (255, 196, 120)), (1, (255, 214, 150))])
    sun(img, (0.62, 0.52), size[0] * 0.05, (255, 236, 190))
    draw_ridge(img, ridge(rng, size[0], 0.53, 0.02), (92, 70, 98), blur=2)
    reflect(img, 0.58)
    return img


def alpine(size, rng):
    img = gradient(size, [(0, (96, 150, 214)), (0.5, (178, 212, 236)), (1, (220, 236, 245))])
    draw_ridge(img, ridge(rng, size[0], 0.42, 0.14), (176, 190, 214), blur=3)
    draw_ridge(img, ridge(rng, size[0], 0.52, 0.1), (118, 136, 168), blur=1)
    draw_ridge(img, ridge(rng, size[0], 0.66, 0.05), (62, 104, 74))
    trees(img, rng, 0.72, (32, 64, 44), 70, 0.08)
    draw_ridge(img, ridge(rng, size[0], 0.8, 0.02), (70, 120, 60))
    return img


def lake(size, rng):
    img = gradient(size, [(0, (120, 160, 205)), (0.45, (240, 205, 170)), (0.55, (250, 225, 190))])
    sun(img, (0.3, 0.44), size[0] * 0.035, (255, 245, 220))
    draw_ridge(img, ridge(rng, size[0], 0.42, 0.06), (112, 128, 150), blur=2)
    trees(img, rng, 0.52, (36, 56, 52), 90, 0.06)
    draw_ridge(img, ridge(rng, size[0], 0.52, 0.006), (36, 56, 52))
    reflect(img, 0.55)
    return img


def dunes(size, rng):
    img = gradient(size, [(0, (250, 190, 140)), (0.45, (255, 226, 184)), (1, (255, 236, 205))])
    sun(img, (0.75, 0.3), size[0] * 0.04, (255, 250, 230))
    for base, color in [(0.55, (226, 160, 104)), (0.65, (206, 132, 82)), (0.78, (182, 108, 62)), (0.9, (160, 90, 50))]:
        draw_ridge(img, ridge(rng, size[0], base, 0.06, points=5), color, blur=1)
    return img


def dusk_hills(size, rng):
    img = gradient(size, [(0, (24, 30, 70)), (0.5, (120, 76, 140)), (0.75, (246, 150, 120)), (1, (252, 190, 140))])
    glow(img, (0.5, 0.78), size[0] * 0.2, (255, 170, 120), 60)
    for base, color in [(0.6, (90, 66, 112)), (0.7, (64, 46, 86)), (0.82, (40, 30, 58)), (0.92, (22, 18, 36))]:
        draw_ridge(img, ridge(rng, size[0], base, 0.05), color, blur=1.5)
    return img


def meadow(size, rng):
    img = gradient(size, [(0, (90, 150, 220)), (0.55, (190, 220, 245)), (1, (190, 220, 245))])
    for _ in range(5):
        x, y = rng.uniform(0.1, 0.9), rng.uniform(0.1, 0.3)
        glow(img, (x, y), size[0] * rng.uniform(0.025, 0.045), (255, 255, 255), 45)
    draw_ridge(img, ridge(rng, size[0], 0.58, 0.05), (128, 176, 92), blur=1)
    draw_ridge(img, ridge(rng, size[0], 0.7, 0.04), (96, 156, 64))
    draw = ImageDraw.Draw(img)
    w, h = img.size
    for _ in range(600):
        x, y = rng.uniform(0, w), rng.uniform(0.74 * h, h)
        r = rng.uniform(1.5, 4) * w / 1600
        draw.ellipse([x - r, y - r, x + r, y + r], fill=rng.choice([(250, 220, 80), (255, 255, 255), (230, 90, 120)]))
    return img


SCENES = [
    ("sunset_sea", sunset_sea, (2400, 1600)),
    ("alpine", alpine, (2400, 1600)),
    ("lake", lake, (1600, 2400)),
    ("dunes", dunes, (2400, 1600)),
    ("dusk_hills", dusk_hills, (2400, 1350)),
    ("meadow", meadow, (2400, 1600)),
]


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for i, (name, paint, size) in enumerate(SCENES):
        for variant in range(3):
            rng = random.Random(i * 10 + variant)
            image = noise(paint(size, rng))
            path = OUT / f"{name}_{variant + 1}.jpg"
            image.save(path, "JPEG", quality=88)
            print(path.relative_to(ROOT))


if __name__ == "__main__":
    main()
