"""Paints the Windows and macOS app icons: the logo's emblem, a sun going
down behind Half Dome with pines in front.

It is drawn from shapes at each size it ships in, so no size is a stretched
copy of another. Needs numpy and Pillow.

    python3 tools/build/make_icons.py

Writes assets/icon/.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "assets" / "icon"

INK = (43, 27, 42, 255)


def paint(size: int) -> Image.Image:
    """The roundel at [size] pixels, supersampled four times."""
    n = size * 4
    k = n / 1024.0

    def pts(seq):
        return [(x * k, y * k) for x, y in seq]

    def disc(d, x, y, r, colour):
        d.ellipse([(x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k], fill=colour)

    sky = Image.new("RGBA", (n, n))
    d = ImageDraw.Draw(sky)
    bands = [(255, 228, 160), (253, 212, 144), (251, 192, 134), (246, 170, 122), (232, 146, 118)]
    for i, colour in enumerate(bands):
        d.rectangle([0, i * 160 * k, n, n], fill=colour + (255,))
    disc(d, 760, 400, 232, (255, 220, 148, 255))
    disc(d, 760, 400, 196, (255, 236, 170, 255))
    disc(d, 760, 400, 140, (255, 249, 214, 255))
    for y, x0, x1 in ((206, 120, 390), (236, 190, 470), (318, 610, 900), (452, 60, 210)):
        d.rounded_rectangle([x0 * k, y * k, x1 * k, (y + 18) * k], radius=9 * k, fill=(255, 240, 204, 255))
    # the dome: a sheer face on the left, the long round shoulder to the right
    foot, crown, face, end = 820.0, 236.0, 236.0, 850.0
    top = []
    for i in range(61):
        u = i / 60.0
        top.append((face + (end - face) * u, foot - (foot - crown) * math.sqrt(max(0.0, 1.0 - u * u)) ** 0.45))
    d.polygon(pts([(face, foot), *top, (end, foot)]), fill=(98, 72, 118, 255))
    rng = np.random.default_rng(4)
    for x in range(330, 800, 46):
        u = (x - face) / (end - face)
        y = foot - (foot - crown) * math.sqrt(1.0 - u * u) ** 0.45 + rng.uniform(50, 130)
        colour = (70, 50, 90, 255) if rng.random() < 0.6 else (114, 86, 136, 255)
        d.line(pts([(x, y), (x, y + rng.uniform(110, 300))]), fill=colour, width=max(1, int(16 * k)))
    d.polygon(pts([(face, foot), (face, top[0][1] if top[0][1] < foot else 330), (face + 34, 300),
            (face + 56, 420), (face + 92, 560), (face + 104, foot)]), fill=(68, 48, 90, 255))
    d.line(pts(top[1:]), fill=(232, 160, 150, 255), width=max(1, int(14 * k)), joint="curve")
    d.line(pts([(x, y + 22) for x, y in top[1:]]), fill=(138, 106, 154, 255), width=max(1, int(30 * k)), joint="curve")
    # the valley floor and its pines
    d.rectangle([0, 800 * k, n, n], fill=(52, 36, 62, 255))
    x = 90.0
    while x < 940:
        h = rng.uniform(100, 230)
        for t in range(4):
            y = 815 - h + t * h / 4.6
            half = 18 + t * 13
            d.polygon(pts([(x, y), (x + half, y + h / 2.6), (x - half, y + h / 2.6)]), fill=(52, 36, 62, 255))
            d.polygon(pts([(x, y), (x - half, y + h / 2.6), (x, y + h / 2.9)]), fill=(44, 34, 58, 255))
        x += rng.uniform(52, 108)
    mask = Image.new("L", (n, n))
    disc(ImageDraw.Draw(mask), 512, 512, 468, 255)
    art = Image.new("RGBA", (n, n))
    disc(ImageDraw.Draw(art), 512, 512, 500, INK)
    art.paste(sky, (0, 0), mask)
    return art.resize((size, size), Image.LANCZOS)


def main() -> None:
    sizes = [16, 24, 32, 48, 64, 128, 256]
    images = [paint(s) for s in sizes]
    images[-1].save(OUT / "valley_days.ico", sizes=[(s, s) for s in sizes], append_images=images[:-1])
    # macOS draws its own margin poorly for a full square, so leave the
    # margin Apple's icons have (the art at 832 of 1024).
    mac = Image.new("RGBA", (1024, 1024))
    mac.paste(paint(832), (96, 96))
    mac.save(OUT / "valley_days_mac.png")


if __name__ == "__main__":
    main()
