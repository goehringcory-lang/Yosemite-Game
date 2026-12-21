"""Drawing for the outdoor props, one painted cell per game pixel.

Unlike the older painters this one never doubles: what is drawn is what is
shipped, so a prop has the same 1px grain as the people. Materials are short
hue-shifted ramps (cool shadows, warm lights), light comes from the upper
left, and every prop gets a one-pixel dark warm outline.
"""
from __future__ import annotations

import numpy as np
from PIL import Image, ImageDraw

INK = "2a1c26"

# dark to light
RAMPS = {
    "wood": ["3a2118", "58331f", "7a4a28", "9b6534", "bd8445", "dba862"],
    "oldwood": ["332a2c", "4d403c", "6c5b4e", "8c7862", "ab9779", "c8b795"],
    "darkwood": ["2c1b1a", "43291f", "5c3a26", "774c2e", "93623a", "b07e4a"],
    "iron": ["23242e", "373a48", "505463", "6c7281", "8f97a3", "bac2c9"],
    "steel": ["3d4353", "596173", "7a8494", "9fa9b4", "c3ccd1", "e6ecec"],
    "stone": ["35343f", "54525c", "76737a", "99958f", "bbb4a6", "dcd4be"],
    "canvas": ["6b5a58", "968069", "bea57f", "d8c497", "ebdcb2", "f8eed0"],
    "white": ["6f7186", "9a9ca8", "c1c0bf", "ded9cc", "f0eadb", "fdf9ec"],
    "red": ["46161f", "6e2227", "9a342f", "c04a3a", "dc6e4c", "f09a6a"],
    "orange": ["5e2418", "8c3a1c", "bc5a24", "e07c30", "f6a344", "ffc86c"],
    "gold": ["5a3612", "87581a", "b47f22", "d6a730", "efcb4c", "fbe78a"],
    "green": ["0f2a26", "1b4636", "2a6442", "3f854a", "62a551", "96c566"],
    "olive": ["242a1e", "3b442a", "556035", "737f42", "969d55", "bcbd74"],
    "blue": ["14213a", "203a5c", "2f5a82", "417ea4", "5ea6bf", "96cdd2"],
    "teal": ["102c34", "1a4a50", "286c6c", "3c9084", "64b4a0", "a0d6c0"],
    "purple": ["221838", "3a2a5c", "54407e", "725aa0", "9680c0", "beace0"],
    "pink": ["4c1c34", "7c304e", "b04c6c", "d8708a", "f29cac", "fccbd0"],
    "glow": ["8a4a14", "c8701c", "f0a030", "ffcc58", "ffe890", "fff8d0"],
    "soil": ["231717", "38251f", "50362a", "6b4a36", "866045", "a27a58"],
    "leaf": ["102e24", "1d5036", "2f7542", "4b9a48", "7abb52", "b4da6c"],
    "char": ["17131a", "241e24", "352d31", "4a4042", "615656", "7c706c"],
}


def rgba(name: str, i: int | None = None, a: int = 255) -> tuple[int, int, int, int]:
    """("wood", 3), or "wood3", or "ink"."""
    if name == "ink":
        h = INK
    else:
        if i is None:
            name, i = name[:-1], int(name[-1])
        h = RAMPS[name][max(0, min(5, i))]
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a


def noise(x: float, y: float, seed: int = 0) -> float:
    n = (int(x) * 374761393 + int(y) * 668265263 + seed * 2246822519 + 144665) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65536.0


def grown(m: np.ndarray) -> np.ndarray:
    """A mask plus its one-pixel rim, for drawing its outline first."""
    g = m.copy()
    g[1:] |= m[:-1]
    g[:-1] |= m[1:]
    g[:, 1:] |= m[:, :-1]
    g[:, :-1] |= m[:, 1:]
    return g


class Canvas:
    def __init__(self, w: int, h: int, seed: int = 0):
        self.w, self.h, self.seed = w, h, seed
        self.a = np.zeros((h, w, 4), np.uint8)

    # ---------------------------------------------------------- marks
    def px(self, x, y, c) -> None:
        x, y = int(x), int(y)
        if 0 <= x < self.w and 0 <= y < self.h:
            self.a[y, x] = rgba(c) if isinstance(c, str) else c

    def rect(self, x, y, w, h, c) -> None:
        x0, y0 = max(int(x), 0), max(int(y), 0)
        x1, y1 = min(int(x + w), self.w), min(int(y + h), self.h)
        if x1 > x0 and y1 > y0:
            self.a[y0:y1, x0:x1] = rgba(c) if isinstance(c, str) else c

    def hl(self, x, y, w, c) -> None:
        self.rect(x, y, w, 1, c)

    def vl(self, x, y, h, c) -> None:
        self.rect(x, y, 1, h, c)

    def line(self, x0, y0, x1, y1, c, width: int = 1) -> None:
        n = int(max(abs(x1 - x0), abs(y1 - y0), 1))
        for i in range(n + 1):
            x = round(x0 + (x1 - x0) * i / n)
            y = round(y0 + (y1 - y0) * i / n)
            self.rect(x, y, width, width, c)

    def mask_poly(self, pts) -> np.ndarray:
        im = Image.new("1", (self.w, self.h), 0)
        ImageDraw.Draw(im).polygon([(round(x), round(y)) for x, y in pts], fill=1, outline=1)
        return np.array(im, bool)

    def mask_ellipse(self, cx, cy, rx, ry) -> np.ndarray:
        ys, xs = np.mgrid[0:self.h, 0:self.w]
        return ((xs - cx) / max(rx, 0.5)) ** 2 + ((ys - cy) / max(ry, 0.5)) ** 2 <= 1.0

    def fill(self, m: np.ndarray, c) -> None:
        self.a[m] = rgba(c) if isinstance(c, str) else c

    def poly(self, pts, c) -> None:
        self.fill(self.mask_poly(pts), c)

    def ellipse(self, cx, cy, rx, ry, c) -> None:
        self.fill(self.mask_ellipse(cx, cy, rx, ry), c)

    # ---------------------------------------------------------- materials
    def box(self, x, y, w, h, ramp: str, base: int = 3, edge: bool = True) -> None:
        """A flat face: lit top and left, shaded right and foot, ink edge."""
        if edge:
            self.rect(x, y, w, h, "ink")
            x, y, w, h = x + 1, y + 1, w - 2, h - 2
        if w <= 0 or h <= 0:
            return
        self.rect(x, y, w, h, rgba(ramp, base))
        if h > 2:
            self.hl(x, y, w, rgba(ramp, base + 1))
            self.hl(x, y + h - 1, w, rgba(ramp, base - 1))
        if w > 3:
            self.vl(x, y + 1, h - 2, rgba(ramp, base + 1))
            self.vl(x + w - 1, y + 1, h - 1, rgba(ramp, base - 1))

    def plank(self, x, y, w, h, ramp: str = "wood", base: int = 3, edge: bool = True, grain: bool = True) -> None:
        """A sawn board lying level, with a few runs of grain."""
        self.box(x, y, w, h, ramp, base, edge)
        if edge:
            x, y, w, h = x + 1, y + 1, w - 2, h - 2
        if not grain or h < 3 or w < 8:
            return
        for yy in range(int(y) + 1, int(y + h) - 1):
            xx = int(x) + 2 + int(noise(x, yy, self.seed) * 6)
            while xx < x + w - 4:
                n = 2 + int(noise(xx, yy, self.seed + 1) * 6)
                self.hl(xx, yy, min(n, x + w - 2 - xx), rgba(ramp, base - 1 if noise(xx, yy, 7) < 0.7 else base + 1))
                xx += n + 5 + int(noise(xx, yy, self.seed + 2) * 14)

    def pole(self, x, y, w, h, ramp: str = "wood", cap: bool = True, edge: bool = True) -> None:
        """An upright round post: lit on its left, a ring cap on top."""
        if edge:
            self.rect(x, y, w, h, "ink")
            x, y, w, h = x + 1, y + 1, w - 2, h - 2
        for i in range(int(w)):
            t = (i + 0.5) / w
            k = 4 if t < 0.34 else 3 if t < 0.62 else 2 if t < 0.84 else 1
            self.vl(x + i, y, h, rgba(ramp, k))
        for yy in range(int(y) + 3, int(y + h) - 2):
            if noise(x, yy, self.seed + 5) < 0.16 and w >= 3:
                self.vl(x + 1 + int(noise(yy, x, self.seed) * (w - 2)), yy, 2 + int(noise(x, yy, 9) * 3),
                        rgba(ramp, 2))
        if cap and w >= 3:
            self.hl(x, y, w, rgba(ramp, 5))
            self.hl(x, y + 1, w, rgba(ramp, 4))
            self.hl(x, y + 2, w, rgba(ramp, 1))
        self.hl(x, y + h - 1, w, rgba(ramp, 0))

    def rail(self, x, y, w, h, ramp: str = "wood", ends: bool = False, edge: bool = True) -> None:
        """A round pole lying level: lit along the top, shadowed below."""
        if edge:
            self.rect(x, y - 1, w, h + 2, "ink")
        for j in range(int(h)):
            t = (j + 0.5) / h
            k = 5 if j == 0 and h > 3 else 4 if t < 0.36 else 3 if t < 0.66 else 2 if t < 0.86 else 1
            self.hl(x, y + j, w, rgba(ramp, k))
        for xx in range(int(x) + 3, int(x + w) - 5, 11):
            if noise(xx, y, self.seed) < 0.6:
                self.hl(xx, y + h // 2, 2 + int(noise(xx, y, 3) * 4), rgba(ramp, 2))
        if ends:
            for ex in (x, x + w - 3):
                self.rect(ex, y, 3, h, rgba(ramp, 4))
                self.rect(ex + 1, y + 1, 1, max(1, h - 2), rgba(ramp, 2))

    def log_end(self, cx, cy, r, ramp: str = "wood") -> None:
        """The sawn end of a log: bark ring, pale rings, a heart."""
        self.ellipse(cx, cy, r + 1.2, r + 1.2, "ink")
        self.ellipse(cx, cy, r + 0.3, r + 0.3, rgba("darkwood", 2))
        self.ellipse(cx, cy, r - 0.9, r - 0.9, rgba(ramp, 5))
        if r >= 4:
            self.ellipse(cx, cy, r - 2.2, r - 2.2, rgba(ramp, 4))
        self.px(round(cx), round(cy), rgba(ramp, 2))
        self.px(round(cx) + 1, round(cy), rgba(ramp, 3))

    def stone(self, cx, cy, rx, ry, ramp: str = "stone", base: int = 3, seed: int = 0) -> None:
        """One lumpy rock with a lit crown and a shaded foot."""
        pts = []
        for i in range(10):
            a = i / 10 * 6.2832
            k = 0.86 + 0.28 * noise(i, cx, seed + self.seed)
            pts.append((cx + np.cos(a) * rx * k, cy + np.sin(a) * ry * k))
        m = self.mask_poly(pts)
        self.fill(grown(m), "ink")
        self.fill(m, rgba(ramp, base))
        self.fill(m & self.mask_ellipse(cx - rx * 0.25, cy - ry * 0.4, rx * 0.72, ry * 0.6), rgba(ramp, base + 1))
        self.fill(m & self.mask_ellipse(cx - rx * 0.4, cy - ry * 0.6, rx * 0.35, ry * 0.25), rgba(ramp, base + 2))
        low = m & ~self.mask_ellipse(cx - rx * 0.1, cy - ry * 0.35, rx * 1.02, ry * 0.95)
        self.fill(low, rgba(ramp, base - 1))

    def shade(self, m: np.ndarray, d: int = -1) -> None:
        """Move painted cells along whichever ramp they belong to."""
        src = self.a.copy()
        for ramp in RAMPS:
            for i in range(6):
                sel = m & np.all(src == np.array(rgba(ramp, i), np.uint8), axis=-1)
                if sel.any():
                    self.a[sel] = rgba(ramp, i + d)
                    m = m & ~sel

    # ---------------------------------------------------------- finish
    def outline(self, c="ink") -> None:
        m = self.a[..., 3] == 255
        self.a[(self.a[..., 3] == 0) & grown(m)] = rgba(c)

    def image(self) -> Image.Image:
        return Image.fromarray(self.a, "RGBA")
