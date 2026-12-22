"""The parts buildings are made of, painted on the art grid.

One cell is one art pixel (2x2 in the finished picture), the same grain as
the people and the ground. Every part is flat, clean colour from a short
ramp: no dither, no speckle. The light comes from the upper left.

Colours are (ramp, step) pairs. `Canvas.shade` moves painted cells along
their own ramp, so shadows stay in the material's family.
"""
from __future__ import annotations

import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import pixel32 as K  # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))

# Dark to light. Shadows lean cool and lights lean warm, like the ground's
# and the people's ramps (tools/art32/vivid.py).
RAMPS = {
    # roofs
    "green": ["123a34", "1f5a44", "2f7a4c", "479652", "72b35a"],
    "cedar": ["4a2a22", "74432b", "965a35", "b27641", "d09a58"],
    "red": ["4c2023", "7a3329", "a14a37", "bd6747", "d98e60"],
    "slate": ["2e3040", "474c5e", "636b7d", "838d9c", "aab5bd"],
    "shake": ["453a3e", "685b55", "8a7a69", "a89880", "c9ba9b"],
    "tin": ["3c4454", "5d6878", "808d9b", "a3b0b9", "c9d3d5"],
    # walls
    "bark": ["2c1b1a", "452a20", "5e3a26", "7a4f30", "996a3e"],
    "wood": ["452a20", "6a432a", "875733", "a5703f", "c28f52"],
    "honey": ["6a432a", "8f5c33", "b27a40", "cd984f", "e4b86c"],
    "cream": ["6f7186", "a09fa6", "c9c1b6", "e9dfc8", "faf0dc"],
    "canvas": ["6d6c7c", "a39d9c", "cbc2b2", "ebe1ca", "fbf3e0"],
    "khaki": ["5c4530", "8a6a42", "b18d54", "cfb173", "e6cf98"],
    "stucco": ["7d5f49", "a5825b", "c5a26d", "dcc08a", "ecd9a9"],
    "stone": ["2b2c36", "4f505c", "7d7d85", "a3a09f", "c5beb2", "e4dcc8"],
    # trim and small things
    "leaf": ["143f34", "2e7549", "58a04f", "8ebf56"],
    "crimson": ["5a2228", "7f2f2d", "a84438", "c8604a", "e28a66"],
    "navy": ["1b2540", "294263", "3a6488", "5487a8", "7fb0c4"],
    "glass": ["20344e", "33628a", "4f95b8", "86c8d6", "d3f0ea"],
    "gold": ["8a5a1c", "c08c2a", "e6b842", "fbe08a"],
    "rose": ["a24a6c", "e783a7", "f8c4d2"],
    "lupine": ["5a489c", "8a72c8", "bba6e6"],
    "ink": ["2c1b1a"],
    "snow": ["8ea2b6", "b0c0d2", "d0dce8", "e8eff5", "f8fbfd"],
    "iron": ["23242e", "3c3e4c", "5c606e", "888c96"],
    "sage": ["26332f", "3d5147", "566c5a", "728a6c", "9aab85"],     # the Ahwahnee's slates
}
INK = ("ink", 0)
RGB: dict[tuple[str, int], tuple[int, int, int]] = {}
IDS: list[tuple[str, int]] = []
for _r, _hexes in RAMPS.items():
    for _i, _h in enumerate(_hexes):
        RGB[(_r, _i)] = (int(_h[0:2], 16), int(_h[2:4], 16), int(_h[4:6], 16))
        IDS.append((_r, _i))
ID = {c: i + 1 for i, c in enumerate(IDS)}
_LUT = np.zeros((len(IDS) + 1, 4), np.uint8)
for _c, _i in ID.items():
    _LUT[_i] = RGB[_c] + (255,)


def step(c: tuple[str, int], d: int) -> tuple[str, int]:
    r, i = c
    return r, max(0, min(len(RAMPS[r]) - 1, i + d))


_STEP = {d: np.array([0] + [ID[step(c, d)] for c in IDS], np.int32) for d in (-2, -1, 1, 2)}

# The lamplight a lit pane should come to after dark, its top and its foot.
# The glow picture is added over the pane as night has dimmed it (to about
# NIGHT of its daytime colour), so it holds only the difference.
GLOW = ((255, 205, 112, 255), (244, 152, 66, 255))
NIGHT = 0.45


def h2(x: int, y: int, seed: int) -> float:
    """A steady 0..1 number for a spot."""
    n = (x * 374761393 + y * 668265263 + seed * 2147483647 + 144665) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65536.0


class Canvas:
    """A building: its cells, its night glow and which cells are roof."""

    def __init__(self, w: int, h: int):
        self.w, self.h = w, h
        self.a = np.zeros((h, w), np.int32)
        self.glow = np.zeros((h, w, 4), np.uint8)
        self.roof = np.zeros((h, w), bool)
        self.smoke: tuple[int, int] | None = None     # the chimney's mouth

    def put(self, x: int, y: int, c) -> None:
        if 0 <= x < self.w and 0 <= y < self.h:
            self.a[y, x] = ID[c]
            self.roof[y, x] = False
            self.glow[y, x] = 0

    def rect(self, x: int, y: int, w: int, h: int, c) -> None:
        x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, self.w), min(y + h, self.h)
        if x1 > x0 and y1 > y0:
            self.a[y0:y1, x0:x1] = ID[c]
            self.roof[y0:y1, x0:x1] = False
            self.glow[y0:y1, x0:x1] = 0

    def h_(self, x: int, y: int, w: int, c) -> None:
        self.rect(x, y, w, 1, c)

    def v_(self, x: int, y: int, h: int, c) -> None:
        self.rect(x, y, 1, h, c)

    def box(self, x: int, y: int, w: int, h: int, c, edge=INK) -> None:
        self.rect(x, y, w, h, edge)
        self.rect(x + 1, y + 1, w - 2, h - 2, c)

    def shade(self, x: int, y: int, w: int, h: int, d: int) -> None:
        """Move what is painted there along its own ramp."""
        s = (slice(max(y, 0), max(y + h, 0)), slice(max(x, 0), max(x + w, 0)))
        self.a[s] = _STEP[d][self.a[s]]

    def light(self, x: int, y: int, w: int, h: int, mid: int) -> None:
        """A pane that glows after dark, yellower above row `mid`."""
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                if 0 <= xx < self.w and 0 <= yy < self.h:
                    self.glow[yy, xx] = GLOW[0 if yy < mid else 1]

    def outline(self) -> None:
        m = self.a > 0
        p = np.pad(m, 1)
        n = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
        self.a[~m & n] = ID[INK]

    # ------------------------------------------------------------ pictures
    def picture(self, a: np.ndarray | None = None) -> np.ndarray:
        """Doubled for the game: crisp inside, its silhouette rounded off."""
        art = _LUT[self.a if a is None else a]
        big = K.nearest2x(art)
        soft = K.scale2x(art)
        clear = big[..., 3] == 0
        near = clear.copy()
        for _ in range(2):
            p = np.pad(near, 1)
            near = near | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
        big[near] = soft[near]
        return big

    def glow_picture(self) -> np.ndarray:
        g = self.glow.astype(float)
        under = _LUT[self.a].astype(float) * NIGHT
        lit = g[..., 3] > 0
        g[lit, :3] = np.clip(g[lit, :3] - under[lit, :3], 0, 255)
        return K.nearest2x(np.round(g).astype(np.uint8))

    def snow_picture(self) -> np.ndarray:
        """The same building with deep snow on its roof: soft, quiet planes
        with a bright top edge, and a lip that hangs a little over the eave."""
        a = self.a.copy()
        r = self.roof
        ids = np.array([0] + [i for _r, i in IDS])
        t = ids[a]
        out = np.where(t <= 1, ID[("snow", 2)], ID[("snow", 3)])
        a[r] = out[r]
        top = r & ~np.pad(r, ((1, 0), (0, 0)))[:-1]
        a[top] = ID[("snow", 4)]
        low = r & ~np.pad(r, ((0, 1), (0, 0)))[1:]
        for y, x in zip(*np.where(low)):
            a[y, x] = ID[("snow", 1)]
            # drips over the eave, in soft scallops
            if x % 9 in (3, 4, 5, 6) and y + 1 < self.h and a[y + 1, x] > 0:
                a[y + 1, x] = ID[("snow", 1)]
                a[y, x] = ID[("snow", 3)]
        return self.picture(a)


# ---------------------------------------------------------------- roofs
def shingle(ramp: str, x: int, up: int, seed: int, course: int = 4, tile: int = 6):
    """The colour of a shingle roof `up` cells above its eave."""
    row, r = divmod(up, course)
    if r == 0:
        return ramp, 1                      # the shadow under each course
    off = (row % 2) * (tile // 2) + (row * 5 + seed) % 3
    col, cx = divmod(x + off, tile)
    if cx == 0 and r < course - 0:
        return ramp, 1 if r == 1 else 2 if r == course - 1 and course > 4 else 1
    n = h2(col, row, seed)
    c = 2
    if r == 1:
        c = 3                               # the lit butt edge
    if n < 0.13:
        c -= 1
    elif n > 0.88:
        c += 1
    return ramp, max(1, min(c, 4))


def roof(cv: Canvas, x0: int, x1: int, ridge: int, eave: int, ramp: str, seed: int, slope: int = 3,
         plain: bool = False) -> None:
    """A roof seen from the front: a trapezoid from `ridge` down to `eave`
    (the last roof row), between x0 and x1 (both included) at the eave."""
    for y in range(ridge, eave + 1):
        inset = (eave - y) // slope
        a, b = x0 + inset, x1 - inset
        for x in range(a, b + 1):
            if plain:                       # standing-seam metal
                c = (ramp, 1) if (x - x0) % 6 == 0 else (ramp, 3) if (x - x0) % 6 == 1 else (ramp, 2)
            else:
                c = shingle(ramp, x, eave - y, seed)
            cv.put(x, y, c)
        cv.put(a, y, (ramp, 3))
        cv.put(b, y, (ramp, 1))
        cv.put(b - 1, y, (ramp, 1))
    a, b = x0 + (eave - ridge) // slope, x1 - (eave - ridge) // slope
    cv.h_(a, ridge, b - a + 1, (ramp, 4))
    cv.h_(a, ridge + 1, b - a + 1, (ramp, 3))
    cv.h_(a + 1, ridge + 2, b - a - 1, (ramp, 1))
    for y in range(ridge, eave + 1):
        inset = (eave - y) // slope
        cv.roof[y, max(0, x0 + inset):x1 - inset + 1] = True


def canvas_roof(cv: Canvas, x0: int, x1: int, ridge: int, eave: int, ramp: str = "canvas", inset: int = 6,
                panel: int = 9, bow: bool = True) -> None:
    """Canvas stretched over a ridge pole and laced down at the eave: sewn
    panels, each lit on its left and sagging into a soft fold on its right."""
    n = eave - ridge
    for y in range(ridge, eave + 1):
        t = (y - ridge) / max(1, n)
        # canvas roofs swell a little: the ends curve instead of running straight
        cut = round(inset * (1 - (t ** 0.75 if bow else t)))
        a, b = x0 + cut, x1 - cut
        mid = (x0 + x1) / 2
        for x in range(a, b + 1):
            # seams fan out from the ridge
            u = (x - mid) * (1 + (inset / max(1, mid - x0 - inset)) * (1 - t)) if bow else x - mid
            p, k = divmod(int(round(u + (x1 - x0) * 2)), panel)
            c = 1 if k == 0 else 4 if k == 1 else 3
            if k >= panel - 2 and t > 0.3:
                c = 2                       # the fold by the next seam
            elif k == panel - 3 and t > 0.72:
                c = 2
            elif k == 2 and t < 0.55:
                c = 4
            if x - a < 4:                   # the ends stay plain: lit, and shaded
                c = 4 if x - a < 2 else 3
            elif b - x < 5:
                c = 2 if b - x < 4 else 3
            cv.put(x, y, (ramp, c))
        cv.put(b, y, (ramp, 1))
    a, b = x0 + inset, x1 - inset
    cv.h_(a, ridge, b - a + 1, (ramp, 4))
    cv.h_(a, ridge + 1, b - a + 1, (ramp, 4))
    cv.h_(a + 1, ridge + 2, b - a - 1, (ramp, 2))
    for y in range(ridge, eave + 1):
        row = np.where(cv.a[y] > 0)[0]
        row = row[(row >= x0) & (row <= x1)]
        cv.roof[y, row] = True


def canvas_wall(cv: Canvas, x: int, y: int, w: int, h: int, ramp: str = "canvas", panel: int = 9) -> None:
    """A tent's side wall: the same cloth hanging, in soft folds."""
    for i in range(w):
        k = i % panel
        cv.v_(x + i, y, h, (ramp, 2 if k == 0 else 4 if k == 1 else 3))
        if k == panel - 1:
            cv.v_(x + i, y + h // 2, h - h // 2, (ramp, 2))
    cv.shade(x, y, w, 3, -1)                # under the eave
    cv.shade(x + w - 3, y, 3, h, -1)
    cv.h_(x, y + h - 1, w, (ramp, 1))       # the skirt, a little muddy


def moss(cv: Canvas, spots: int, x0: int, x1: int, y0: int, y1: int, seed: int) -> None:
    """A few soft moss cushions sitting along the shingle courses."""
    for i in range(spots):
        cx = x0 + int(h2(i, 1, seed) * (x1 - x0))
        cy = y0 + int(h2(i, 2, seed) * (y1 - y0))
        w = 4 + int(h2(i, 3, seed) * 4)
        for dy, (lo, n, c) in enumerate([(1, w - 2, 3), (0, w, 2), (0, w - 1, 1)]):
            for x in range(cx + lo, cx + lo + n):
                if 0 <= x < cv.w and cy + dy < cv.h and cv.roof[cy + dy, x]:
                    cv.put(x, cy + dy, ("leaf", c))
                    cv.roof[cy + dy, x] = True


def eave_trim(cv: Canvas, x0: int, x1: int, y: int, trim: str, rafters: bool = True) -> None:
    """The fascia under the shingles, and rafter tails peeking out below."""
    cv.h_(x0, y, x1 - x0 + 1, (trim, 3))
    cv.h_(x0, y + 1, x1 - x0 + 1, INK)
    if rafters:
        for x in range(x0 + 4, x1 - 3, 6):
            cv.rect(x, y + 1, 2, 2, (trim, 2))
            cv.h_(x, y + 3, 2, INK)


def chimney(cv: Canvas, cx: int, top: int, bottom: int, w: int = 10, ramp: str = "stone", seed: int = 0) -> None:
    x = cx - w // 2
    cv.smoke = (cx, top)
    cv.rect(x - 1, top + 3, w + 2, bottom - top - 2, INK)
    stones(cv, x, top + 3, w, bottom - top - 2, seed, rows=4, light=1, ramp=ramp)
    cv.shade(x + w - 2, top + 3, 2, bottom - top - 2, -1)
    cv.rect(x - 2, top, w + 4, 4, INK)
    cv.h_(x - 1, top + 1, w + 2, (ramp, len(RAMPS[ramp]) - 1))
    cv.h_(x - 1, top + 2, w + 2, (ramp, len(RAMPS[ramp]) - 3))
    # the shadow it throws on the shingles
    for y in range(top + 4, bottom + 1):
        if x + w + 1 < cv.w and cv.roof[y, x + w + 1]:
            cv.shade(x + w + 1, y, 2, 1, -1)


def stovepipe(cv: Canvas, cx: int, top: int, bottom: int) -> None:
    cv.smoke = (cx, top)
    cv.rect(cx - 2, top + 2, 5, bottom - top - 1, INK)
    cv.v_(cx - 1, top + 2, bottom - top - 1, ("iron", 3))
    cv.v_(cx, top + 2, bottom - top - 1, ("iron", 2))
    cv.v_(cx + 1, top + 2, bottom - top - 1, ("iron", 1))
    cv.rect(cx - 3, top, 7, 3, INK)
    cv.h_(cx - 2, top + 1, 5, ("iron", 2))


def gable(cv: Canvas, cx: int, base: int, height: int, roof_ramp: str, wall: str, trim: str, seed: int,
          window: bool = True, run: int = 1, lit: bool = False) -> None:
    """A gable end facing us. `base` is its lowest row; each row down from
    the peak it widens by `run` cells a side."""
    top = base - height + 1
    for i in range(height):
        y = top + i
        half = i * run + run
        inner = half - 3
        # the gable's own roof edge: a band of shingle, then the bargeboard
        cv.rect(cx - half, y, half * 2 + 1, 1, (roof_ramp, 3))
        cv.rect(cx + 1, y, half, 1, (roof_ramp, 2))
        for x in list(range(cx - half, cx - half + run + 0)):
            if 0 <= x < cv.w:
                cv.put(x, y, (roof_ramp, 4))
        for x in range(cx - half, cx + half + 1):
            if 0 <= x < cv.w:
                cv.roof[y, x] = True
        cv.put(cx + half, y, (roof_ramp, 1))
        if inner >= 0:
            cv.rect(cx - inner - 1, y, inner * 2 + 3, 1, INK)
        if inner >= 1:
            cv.rect(cx - inner, y, inner * 2 + 1, 1, (trim, 3))
            cv.rect(cx + 1, y, inner, 1, (trim, 2))
        core = inner - max(1, run)
        if core >= 0:
            for x in range(cx - core, cx + core + 1):
                k = (x - cx) % 5
                cv.put(x, y, (wall, 1 if k == 0 else 3 if k == 1 else 2))
            cv.put(cx - core, y, (wall, 1))
            cv.put(cx + core, y, (wall, 1))
    # shadow on the main roof to its right
    for i in range(3, height):
        y = top + i
        x = cx + i * run + run + 1
        for k in range(2):
            if 0 <= x + k < cv.w and cv.roof[y, x + k]:
                cv.shade(x + k, y, 1, 1, -1)
    if window and height * run >= 14:
        wy = base - 7 if run == 1 else base - max(8, height // 2 + 3)
        pane(cv, cx - 3, wy, 7, 6, trim, lit)


# ---------------------------------------------------------------- walls
def boards(cv: Canvas, x: int, y: int, w: int, h: int, ramp: str, seed: int, plank: int = 5) -> None:
    for i in range(w):
        p, k = divmod(i, plank)
        n = h2(p, 7, seed)
        base = 2 if n < 0.72 else 3 if n > 0.9 else 1 if n > 0.8 else 2
        base = max(1, base)
        c = 0 if k == 0 else min(base + 1, 4) if k == 1 else base
        cv.v_(x + i, y, h, (ramp, c if k else 0 if ramp != "cream" else 1))
    # a few knots
    for p in range(w // plank):
        if h2(p, 11, seed) < 0.35:
            cv.put(x + p * plank + 3, y + 3 + int(h2(p, 12, seed) * max(1, h - 6)), (ramp, 1))


def logs(cv: Canvas, x: int, y: int, w: int, h: int, ramp: str, seed: int) -> None:
    for j in range(h):
        k = (h - 1 - j) % 5
        c = [0, 1, 2, 3, 3][k] if k != 4 else 3
        cv.h_(x, y + j, w, (ramp, [0, 1, 2, 2, 3][k]))
    for j in range(h // 5 + 1):             # checks in the logs
        for i in range(w // 18):
            if h2(i, j, seed) < 0.5:
                yy = y + h - 1 - j * 5 - 2
                if yy > y:
                    cv.h_(x + 5 + int(h2(i, j, seed + 3) * (w - 14)), yy, 4, (ramp, 1))
    # crossed log ends at each corner
    for j in range(h // 5 + 1):
        by = y + h - 5 - j * 5
        for ex in (x, x + w - 4):
            if by >= y - 1:
                cv.rect(ex, by, 4, 5, INK)
                cv.rect(ex, by + 1, 4, 3, (ramp, 3))
                cv.rect(ex + 1, by + 1, 2, 3, (ramp, 4))
                cv.put(ex + 1, by + 2, (ramp, 2))


def stones(cv: Canvas, x: int, y: int, w: int, h: int, seed: int, rows: int = 5, light: int = 0,
           ramp: str = "stone") -> None:
    """Fitted granite blocks with dark joints."""
    cv.rect(x, y, w, h, (ramp, 1))
    yy, j = y, 0
    while yy < y + h:
        rh = min(rows, y + h - yy)
        xx = x - int(h2(j, 3, seed) * 4)
        i = 0
        while xx < x + w:
            bw = 5 + int(h2(i, j, seed) * 5)
            n = h2(i, j, seed + 5)
            c = 3 + (light if n > 0.4 else 0) - (1 if n < 0.22 else 0)
            for by in range(rh - 1):
                for bx in range(bw - 1):
                    px = xx + bx
                    if not x <= px < x + w:
                        continue
                    corner = (bx in (0, bw - 2)) and (by in (0, rh - 2)) and rh > 3
                    if corner and h2(i + bx, j + by, seed + 9) < 0.5:
                        continue
                    cc = c + 1 if by == 0 else c - 1 if by == rh - 2 and rh > 3 else c
                    cv.put(px, yy + by, (ramp, min(cc, len(RAMPS[ramp]) - 1)))
            xx += bw
            i += 1
        yy += rows
        j += 1


def clapboard(cv: Canvas, x: int, y: int, w: int, h: int, ramp: str = "cream") -> None:
    for j in range(h):
        cv.h_(x, y + j, w, (ramp, 2 if j % 4 == 3 else 3))


def plaster(cv: Canvas, x: int, y: int, w: int, h: int, seed: int) -> None:
    cv.rect(x, y, w, h, ("stucco", 3))
    for i in range(w * h // 70):
        px, py = x + int(h2(i, 1, seed) * (w - 4)), y + 1 + int(h2(i, 2, seed) * (h - 2))
        cv.h_(px, py, 3, ("stucco", 2))
    cv.h_(x, y + h - 1, w, ("stucco", 2))


def foundation(cv: Canvas, x: int, y: int, w: int, h: int, seed: int, tufts: bool = True) -> None:
    stones(cv, x, y, w, h, seed + 77, rows=max(h, 4), light=1)
    cv.h_(x, y, w, ("stone", 4))
    if tufts:
        for i in range(w // 7):
            if h2(i, 5, seed) < 0.55:
                gx = x + i * 7 + int(h2(i, 6, seed) * 5)
                cv.rect(gx, y + h - 1, 4, 1, ("leaf", 1))
                cv.put(gx + 1, y + h - 2, ("leaf", 2))
                cv.put(gx + 3, y + h - 2, ("leaf", 1))


def corner_posts(cv: Canvas, x: int, y: int, w: int, h: int, trim: str) -> None:
    for px in (x, x + w - 3):
        cv.rect(px, y, 3, h, (trim, 3))
        cv.v_(px + 2, y, h, (trim, 1))


# ---------------------------------------------------------------- openings
def pane(cv: Canvas, x: int, y: int, w: int, h: int, trim: str, lit: bool, curtain: str | None = None) -> None:
    """A framed sash: sky in the glass by day, amber after dark if `lit`."""
    cv.rect(x - 1, y - 1, w + 2, h + 2, INK)
    cv.rect(x, y, w, h, (trim, 3))
    cv.v_(x + w - 1, y, h, (trim, 2))
    gx, gy, gw, gh = x + 1, y + 1, w - 2, h - 2
    cv.rect(gx, gy, gw, gh, ("glass", 1))
    for j in range(gh):
        for i in range(gw):
            s = i + j
            c = 2 if j < gh // 2 else 1
            if s in (2, 3):
                c = 3 if s == 2 else c + 1
            cv.put(gx + i, gy + j, ("glass", c))
    cv.put(gx, gy, ("glass", 4))
    if curtain and gh > 4:
        for j in range(gh):
            cv.put(gx, gy + j, (curtain, 2 if j < gh - 1 else 1))
            cv.put(gx + gw - 1, gy + j, (curtain, 2 if j < gh - 1 else 1))
        cv.h_(gx, gy, gw, (curtain, 3))
    if lit:
        cv.light(gx, gy, gw, gh, gy + (gh + 1) // 2)
    mid = gx + gw // 2
    if gw >= 5:
        cv.v_(mid, gy, gh, (trim, 2))
    if gh >= 5:
        cv.h_(gx, gy + gh // 2, gw, (trim, 2))


def window(cv: Canvas, cx: int, y: int, h: int, trim: str, lit: bool, seed: int, w: int = 9, curtain: str | None = None,
           box: bool = False, shutter: str | None = None) -> None:
    x = cx - w // 2
    if shutter:
        for sx in (x - 4, x + w + 1):
            cv.rect(sx - 1, y - 1, 5, h + 2, INK)
            cv.rect(sx, y, 3, h, (shutter, 2))
            for j in range(1, h - 1, 2):
                cv.h_(sx, y + j, 3, (shutter, 1))
    pane(cv, x, y, w, h, trim, lit, curtain)
    # the sill
    cv.h_(x - 1, y + h, w + 2, (trim, 4))
    cv.h_(x - 1, y + h + 1, w + 2, INK)
    if box:
        flower_box(cv, x - 1, y + h - 1, w + 2, seed)


BLOOMS = [("rose", 1), ("gold", 2), ("crimson", 2), ("lupine", 1), ("cream", 4)]


def flower_box(cv: Canvas, x: int, y: int, w: int, seed: int) -> None:
    a = BLOOMS[int(h2(x, 1, seed) * 5) % 5]
    b = BLOOMS[int(h2(x, 2, seed) * 5) % 5]
    for i in range(w):
        cv.put(x + i, y, ("leaf", 2 if i % 3 else 1))
        cv.put(x + i, y + 1, ("leaf", 1))
        if i % 2 == 0 and 0 < i < w - 1:
            cv.put(x + i, y - (i // 2) % 2, a if (i // 2) % 3 else b)
    cv.rect(x - 1, y + 2, w + 2, 4, INK)
    cv.h_(x, y + 3, w, ("honey", 2))
    cv.h_(x, y + 4, w, ("honey", 1))


def door(cv: Canvas, cx: int, bottom: int, h: int, color: str, trim: str, w: int = 9, glass: bool = True,
         lit: bool = True, double: bool = False) -> None:
    """`bottom` is the threshold's row."""
    if double:
        w = max(w, 13)
    x, y = cx - w // 2, bottom - h + 1
    cv.rect(x - 2, y - 2, w + 4, h + 2, INK)
    cv.rect(x - 1, y - 1, w + 2, h + 1, (trim, 3))
    cv.v_(x + w, y - 1, h + 1, (trim, 2))
    cv.h_(x - 2, y - 2, w + 4, (trim, 4))
    cv.h_(x - 2, y - 3, w + 4, INK)
    cv.rect(x, y, w, h, INK)
    leaves = [(x, w // 2), (x + w // 2 + 1, w // 2)] if double else [(x, w)]
    for lx, lw in leaves:
        cv.rect(lx, y, lw, h, (color, 2))
        cv.v_(lx, y, h, (color, 3))
        cv.v_(lx + lw - 1, y, h, (color, 1))
        g = max(3, h // 3)
        if glass:
            cv.rect(lx + 1, y + 1, lw - 2, g + 1, INK)
            cv.rect(lx + 2, y + 2, lw - 4, g - 1, ("glass", 2))
            cv.put(lx + 2, y + 2, ("glass", 4))
            if lit:
                cv.light(lx + 2, y + 2, lw - 4, g - 1, y + 3)
        else:
            cv.rect(lx + 2, y + 2, lw - 4, g - 1, (color, 1))
            cv.h_(lx + 2, y + 2 + g - 2, lw - 4, (color, 3))
        py = y + g + 3
        ph = bottom - 1 - py
        if ph >= 2:
            cv.rect(lx + 2, py, lw - 4, ph, (color, 1))
            cv.h_(lx + 2, py + ph - 1, lw - 4, (color, 3))
    kx = x + w - 2 if not double else x + w // 2 - 1
    cv.put(kx, y + h // 2 + 1, ("gold", 3))
    if double:
        cv.put(x + w // 2 + 1, y + h // 2 + 1, ("gold", 3))


def lantern(cv: Canvas, cx: int, y: int) -> None:
    cv.h_(cx - 1, y, 3, INK)
    cv.rect(cx - 2, y + 1, 5, 5, INK)
    cv.rect(cx - 1, y + 2, 3, 3, ("gold", 3))
    cv.h_(cx - 1, y + 4, 3, ("gold", 2))
    cv.light(cx - 1, y + 2, 3, 3, y + 4)


def steps(cv: Canvas, cx: int, y: int, bottom: int, w: int = 15, ramp: str = "stone") -> None:
    for i, yy in enumerate(range(y, bottom + 1, 2)):
        ww = w + i * 2
        cv.rect(cx - ww // 2 - 1, yy, ww + 2, 2, INK)
        cv.h_(cx - ww // 2, yy, ww, (ramp, 5 if ramp == "stone" else 4))
        if yy + 1 <= bottom:
            cv.h_(cx - ww // 2, yy + 1, ww, (ramp, 3 if ramp == "stone" else 2))


# ---------------------------------------------------------------- porch
def post(cv: Canvas, x: int, y: int, h: int, trim: str, brace: bool = True) -> None:
    cv.rect(x - 2, y, 5, h, INK)
    cv.v_(x - 1, y, h, (trim, 4))
    cv.v_(x, y, h, (trim, 3))
    cv.v_(x + 1, y, h, (trim, 2))
    if brace:
        for s in (-1, 1):
            for k in range(3):
                cv.put(x + s * (4 - k), y + k, (trim, 3 if s < 0 else 2))
                cv.put(x + s * (4 - k), y + k + 1, INK)


def rail(cv: Canvas, x0: int, x1: int, y: int, h: int, trim: str) -> None:
    cv.shade(x0, y + 2, x1 - x0 + 1, h - 2, -2 if trim == "cream" else -1)
    for x in range(x0, x1 + 1):
        if (x - x0) % 3 == 1:
            cv.v_(x, y + 2, h - 2, (trim, 3))
    cv.h_(x0, y - 1, x1 - x0 + 1, INK)
    cv.h_(x0, y, x1 - x0 + 1, (trim, 4))
    cv.h_(x0, y + 1, x1 - x0 + 1, (trim, 1))
    cv.h_(x0, y + h - 1, x1 - x0 + 1, (trim, 2))


def deck(cv: Canvas, x: int, y: int, w: int, trim: str) -> None:
    cv.h_(x, y - 1, w, INK)
    cv.h_(x, y, w, (trim, 4))
    cv.h_(x, y + 1, w, (trim, 2))
    for i in range(x + 5, x + w, 7):
        cv.put(i, y + 1, (trim, 1))
    cv.h_(x, y + 2, w, INK)


def awning(cv: Canvas, x: int, y: int, w: int, h: int, a: str, b: str = "cream", band: int = 5) -> None:
    cv.rect(x - 1, y - 1, w + 2, h + 1, INK)
    for i in range(w):
        r = a if (i // band) % 2 == 0 else b
        for j in range(h):
            if j == h - 1 and i % band in (0, band - 1):
                continue
            hi = len(RAMPS[r]) - 1
            c = hi if j == 0 else hi - 1 if j < h - 2 else hi - 2
            cv.put(x + i, y + j, (r, c))
    cv.h_(x, y + h, w, INK)


# ---------------------------------------------------------------- lettering
FONT = {
    "A": ".##.|#..#|####|#..#|#..#", "B": "###.|#..#|###.|#..#|###.", "C": ".###|#...|#...|#...|.###",
    "D": "###.|#..#|#..#|#..#|###.", "E": "####|#...|###.|#...|####", "F": "####|#...|###.|#...|#...",
    "G": ".###|#...|#.##|#..#|.###", "H": "#..#|#..#|####|#..#|#..#", "I": "#|#|#|#|#",
    "J": "...#|...#|...#|#..#|.##.", "K": "#..#|#.#.|##..|#.#.|#..#", "L": "#...|#...|#...|#...|####",
    "M": "#...#|##.##|#.#.#|#...#|#...#", "N": "#...#|##..#|#.#.#|#..##|#...#", "O": ".##.|#..#|#..#|#..#|.##.",
    "P": "###.|#..#|###.|#...|#...", "Q": ".##.|#..#|#..#|#.#.|.#.#", "R": "###.|#..#|###.|#.#.|#..#",
    "S": ".###|#...|.##.|...#|###.", "T": "#####|..#..|..#..|..#..|..#..", "U": "#..#|#..#|#..#|#..#|.##.",
    "V": "#...#|#...#|.#.#.|.#.#.|..#..", "W": "#...#|#...#|#.#.#|##.##|#...#", "X": "#..#|#..#|.##.|#..#|#..#",
    "Y": "#...#|.#.#.|..#..|..#..|..#..", "Z": "####|..#.|.#..|#...|####", "'": "#|#|.|.|.", ".": ".|.|.|.|#",
    "-": "...|...|###|...|...", "&": ".#..|#.#.|.#..|#.#.|.#.#", " ": "..|..|..|..|..",
    "0": ".##.|#..#|#..#|#..#|.##.", "1": ".#|##|.#|.#|.#", "2": "###.|...#|.##.|#...|####",
    "3": "###.|...#|.##.|...#|###.", "4": "#..#|#..#|####|...#|...#", "5": "####|#...|###.|...#|###.",
    "6": ".##.|#...|###.|#..#|.##.", "7": "####|...#|..#.|.#..|.#..",
    "8": ".##.|#..#|.##.|#..#|.##.", "9": ".##.|#..#|.###|...#|.##.",
}
NARROW = {
    "N": "#..#|##.#|#.##|#..#|#..#", "T": "###|.#.|.#.|.#.|.#.", "Y": "#.#|#.#|.#.|.#.|.#.", "E": "###|#..|##.|#..|###",
    "L": "#..|#..|#..|#..|###", "F": "###|#..|##.|#..|#..", "V": "#.#|#.#|#.#|#.#|.#.",
    "C": ".##|#..|#..|#..|.##", "S": ".##|#..|.#.|..#|##.", " ": ".|.|.|.|.",
}


def glyphs(text: str, narrow: bool) -> list[list[str]]:
    return [((NARROW.get(ch) if narrow else None) or FONT[ch]).split("|") for ch in text]


def text_width(text: str, narrow: bool = False) -> int:
    return sum(len(g[0]) + 1 for g in glyphs(text, narrow)) - 1


def letters(cv: Canvas, x: int, y: int, text: str, c, narrow: bool = False) -> None:
    for g in glyphs(text, narrow):
        for j, row in enumerate(g):
            for i, on in enumerate(row):
                if on == "#":
                    cv.put(x + i, y + j, c)
        x += len(g[0]) + 1


def sign(cv: Canvas, cx: int, bottom: int, text: str, ramp: str = "bark", ink=("cream", 4), room: int | None = None) -> int:
    """A name board; returns its top row. Lines are split on a newline."""
    lines = text.split("\n")
    room = room or cv.w - 4
    narrow = max(text_width(t) for t in lines) + 6 > room
    w = max(text_width(t, narrow) for t in lines) + 8
    w = max(min(w, room), min(cv.w - 2, max(text_width(t, narrow) for t in lines) + 4))
    if (w - text_width(lines[0], narrow)) % 2:
        w += 1 if w < room else -1
    h = 6 * len(lines) + 5
    x, y = cx - w // 2, bottom - h + 1
    cv.rect(x, y, w, h, INK)
    cv.rect(x + 1, y + 1, w - 2, h - 2, (ramp, 2))
    cv.h_(x + 1, y + 1, w - 2, ("honey", 3))
    cv.h_(x + 1, y + h - 2, w - 2, (ramp, 1))
    for i, t in enumerate(lines):
        letters(cv, x + (w - text_width(t, narrow)) // 2, y + 3 + i * 6, t, ink, narrow)
    return y


# ---------------------------------------------------------------- goods
def barrel(cv: Canvas, x: int, bottom: int) -> None:
    cv.rect(x, bottom - 8, 8, 9, INK)
    cv.rect(x + 1, bottom - 7, 6, 7, ("honey", 2))
    cv.v_(x + 2, bottom - 7, 7, ("honey", 3))
    cv.v_(x + 6, bottom - 7, 7, ("honey", 1))
    for y in (bottom - 6, bottom - 2):
        cv.h_(x + 1, y, 6, ("iron", 2))
    cv.h_(x + 1, bottom - 8, 6, ("honey", 1))


def crate(cv: Canvas, x: int, bottom: int, fill: str = "crimson") -> None:
    cv.rect(x, bottom - 6, 10, 7, INK)
    cv.rect(x + 1, bottom - 3, 8, 3, ("honey", 2))
    cv.h_(x + 1, bottom - 3, 8, ("honey", 3))
    for i in range(4):
        cv.rect(x + 1 + i * 2, bottom - 5, 2, 2, (fill, 2))
        cv.put(x + 1 + i * 2, bottom - 5, (fill, 3))
