"""Flat-ramp drawing at full size: one cell is one game pixel, as the people
are drawn (no half-size painting, no doubling). Light comes from the upper
left; shadows lean cool and lights lean warm."""
from __future__ import annotations

import colorsys

import numpy as np
from PIL import Image, ImageDraw

INK = (42, 28, 38, 255)


def rgb(h: str, a: int = 255):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def ramp(base: str):
    """Five steps of a colour, darkest first."""
    r, g, b = (v / 255.0 for v in rgb(base)[:3])
    h, l, s = colorsys.rgb_to_hls(r, g, b)
    out = []
    for dl, dh, ds in ((-0.24, 0.035, 0.04), (-0.12, 0.018, 0.02), (0, 0, 0), (0.1, -0.012, -0.03), (0.22, -0.025, -0.08)):
        c = colorsys.hls_to_rgb((h + dh) % 1.0, min(max(l + dl, 0.05), 0.96), min(max(s + ds, 0.0), 1.0))
        out.append(tuple(int(v * 255) for v in c) + (255,))
    return out


GLASS = [rgb(c) for c in ("1d2c46", "2f5274", "44789c", "7ab4c8", "cfeee8")]
RUBBER = [rgb(c) for c in ("1c1a24", "2b2a35", "3f3f4c", "5a5b68")]
STEEL = [rgb(c) for c in ("33384a", "505868", "77808e", "a6aeb6", "d6dadc")]
WOOD = [rgb(c) for c in ("4a2c22", "6a412a", "8c5a34", "ac7641", "cc9a58")]
OLDWOOD = [rgb(c) for c in ("453433", "62504a", "806a5c", "9e8873", "bda88c")]
STONE = [rgb(c) for c in ("4a4a58", "6c6b74", "8e8b8c", "b0aba2", "d2ccbc", "e9e3d0")]
CREAM = [rgb(c) for c in ("8e8a98", "bbb3ab", "ddd3bd", "efe6cf", "fbf5e4")]
GOLD = [rgb(c) for c in ("7c5020", "b47e2a", "e0b040", "f8d878", "fff0b4")]
RED = ramp("b44a3a")
GREEN = ramp("2f7048")
CANVAS_ = ramp("c9a86a")
ASPHALT = [rgb(c) for c in ("34343f", "45454f", "55555e", "68676e")]
LAMP = rgb("ffe8a8")
TAIL = [rgb(c) for c in ("8e2028", "cc3c30", "ff8a6a")]
SHADOW = (30, 22, 40, 70)


def h2(x: int, y: int, seed: int = 0) -> float:
    n = (x * 374761393 + y * 668265263 + seed * 2147483647 + 144665) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65536.0


class Art:
    def __init__(self, w: int, h: int):
        self.w, self.h = w, h
        self.im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    # boxes are (x, y, width, height)
    def px(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.im.putpixel((int(x), int(y)), c)

    def get(self, x, y):
        return self.im.getpixel((x, y))

    def rect(self, x, y, w, h, c):
        if w > 0 and h > 0:
            self.d.rectangle([x, y, x + w - 1, y + h - 1], fill=c)

    def h_(self, x, y, w, c):
        self.rect(x, y, w, 1, c)

    def v_(self, x, y, h, c):
        self.rect(x, y, 1, h, c)

    def rrect(self, x, y, w, h, r, c):
        if w > 0 and h > 0:
            self.d.rounded_rectangle([x, y, x + w - 1, y + h - 1], radius=r, fill=c)

    def box(self, x, y, w, h, c, edge=INK, r=0):
        self.rrect(x, y, w, h, r, edge)
        self.rrect(x + 1, y + 1, w - 2, h - 2, max(r - 1, 0), c)

    def poly(self, pts, c, edge=None):
        self.d.polygon(pts, fill=c, outline=edge)

    def line(self, pts, c, w=1):
        self.d.line(pts, fill=c, width=w)

    def ellipse(self, x, y, w, h, c, edge=None):
        self.d.ellipse([x, y, x + w - 1, y + h - 1], fill=c, outline=edge)

    def erase(self, x, y, w, h):
        self.rect(x, y, w, h, (0, 0, 0, 0))

    def paste(self, other: "Art", x: int, y: int):
        self.im.alpha_composite(other.im, (x, y))

    def outline(self, c=INK):
        """A one-pixel dark rim round the silhouette."""
        a = np.array(self.im)
        m = a[..., 3] == 255
        p = np.pad(m, 1)
        near = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
        a[near & (a[..., 3] < 255)] = c
        self.im = Image.fromarray(a, "RGBA")
        self.d = ImageDraw.Draw(self.im)

    def glint(self, x, y, w, h, slope=1, c=None):
        """A diagonal streak of sky across a pane."""
        c = c or GLASS[3]
        for i in range(h):
            xx = x + (h - 1 - i) * slope
            for k, col in ((0, c), (1, GLASS[4]), (3, c)):
                if x <= xx + k < x + w:
                    if self.get(xx + k, y + i)[3]:
                        self.px(xx + k, y + i, col)

    def wheel(self, cx, cy, r, hub=None, spokes=0, rim=None):
        """A wheel seen side on."""
        self.ellipse(cx - r, cy - r, 2 * r + 1, 2 * r + 1, INK)
        self.ellipse(cx - r + 1, cy - r + 1, 2 * r - 1, 2 * r - 1, RUBBER[1])
        t = max(2, r // 3)
        inner = r - t
        rim = rim or STEEL
        self.ellipse(cx - inner, cy - inner, 2 * inner + 1, 2 * inner + 1, rim[1], INK)
        self.ellipse(cx - inner + 2, cy - inner + 2, 2 * inner - 3, 2 * inner - 3, rim[3])
        h = max(2, inner // 3)
        self.ellipse(cx - h, cy - h, 2 * h + 1, 2 * h + 1, rim[1])
        self.px(cx - 1, cy - 1, rim[4])
        self.d.arc([cx - r + 2, cy - r + 2, cx + r - 2, cy + r - 2], 180, 270, fill=RUBBER[3])

    def save(self, path):
        self.im.save(path)
