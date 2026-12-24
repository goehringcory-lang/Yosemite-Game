#!/usr/bin/env python3
"""Paints what the slackline's woods are hung with (SlackAtlas draws them).

  assets/sprites/slackline/boughs_<kind>.png   a row of boughs, each reaching
      right from its trunk at the cell's left edge, then clumps seen end on,
      for the limbs that come straight at you
  assets/sprites/slackline/litter_<kind>.png   what lies and grows on the
      ground there: tufts, ferns, cones, twigs, pebbles, flowers

Each kind comes in the same five-step ramps as the park's own trees
(docs/ART32.md): a dark that isn't black, broad planes of light from the
upper right, and no speckle. SlacklineScenery.BOUGHS and LITTER hold the
cells' sizes: keep them the same as here.

Run: python3 tools/slackline/paint_woods.py
"""
import math
import os

import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "sprites", "slackline")

# a bough's cell, where it leaves the trunk in it, and how many boughs and
# end-on clumps there are
CELL = (208, 136)
ROOT = (4, 78)
BOUGHS, CLUMPS = 5, 3
# a piece of litter's cell and its foot
BIT = (40, 40)

WOOD = ["2a1b18", "4a3022", "744a30"]
LEAVES = {
    # outline, shade, body, light, sunlit, and what's under snow
    "pine": ["12241f", "1d4030", "2f6638", "57923f", "9cc04e"],
    "fir": ["10222a", "1a3c3a", "27604a", "3f8a58", "7cb872"],
    "cedar": ["17261c", "2a4a28", "447034", "6f9a3e", "b0c654"],
    "leaf": ["1c2a1c", "2c5228", "4a7e30", "7cac3c", "c2d860"],
    "leaf_fall": ["3a1c1a", "7a3a1e", "b8641f", "e0982c", "ffd65c"],
    "aspen": ["243420", "446e30", "6a9a3c", "9cc850", "dcec84"],
    "aspen_fall": ["4a2c14", "94601a", "d09422", "f4c436", "fff08a"],
}
SNOW = ["7c92b8", "b8cce4", "f2f7fb"]


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def lattice(rng, n):
    """A smooth run of numbers round a circle."""
    v = rng.random(n)
    return lambda t: v[np.floor(t * n).astype(int) % n]


class Art:
    def __init__(self, w, h):
        self.a = np.zeros((h, w, 4), np.uint8)
        self.yy, self.xx = np.mgrid[0:h, 0:w]

    def put(self, mask, col):
        self.a[mask] = (*rgb(col), 255)

    def line(self, p, q, wide, col):
        p, q = np.array(p, float), np.array(q, float)
        d = q - p
        t = np.clip(((self.xx - p[0]) * d[0] + (self.yy - p[1]) * d[1]) / max(d @ d, 1e-6), 0, 1)
        off = np.hypot(self.xx - p[0] - d[0] * t, self.yy - p[1] - d[1] * t)
        self.put(off <= wide / 2, col)

    def limb(self, pts, wide):
        """A branch along `pts`, thinning to its tip: dark under, lit on top."""
        n = len(pts) - 1
        for step, (grow, dy, col) in enumerate([(2.2, 0, WOOD[0]), (0, 0, WOOD[1]), (-1.6, -1, WOOD[2])]):
            for i in range(n):
                w = wide * (1 - 0.75 * i / n) + grow
                if w > 0.6:
                    self.line((pts[i][0], pts[i][1] + dy), (pts[i + 1][0], pts[i + 1][1] + dy), w, col)

    def leaves(self, clumps, ramp, rng, size=3.6):
        """Clumps (x, y, r) of single leaves with the sky showing between
        them at the edges, each clump lit from the upper right."""
        for x, y, r in clumps:
            n = int(r * r * 0.2)
            t, d = rng.uniform(0, math.tau, n), np.sqrt(rng.random(n)) * r
            lx, ly = x + np.cos(t) * d * 1.12, y + np.sin(t) * d * 0.8
            up = (-(ly - y) * 0.95 + (lx - x) * 0.4) / r + rng.uniform(-0.26, 0.26, n)
            turn = rng.uniform(-0.9, 0.9, n)
            shape = []
            for i in range(n):
                c, s = math.cos(turn[i]), math.sin(turn[i])
                u, v = (self.xx - lx[i]) * c + (self.yy - ly[i]) * s, (self.yy - ly[i]) * c - (self.xx - lx[i]) * s
                shape.append(np.abs(u) / size + np.abs(v) / (size * 0.62))
            self.put(np.minimum.reduce(shape) < 1.42, ramp[0])
            for i in np.argsort(up):
                self.put(shape[i] < 1, ramp[1 if up[i] < -0.34 else (2 if up[i] < 0.14 else (3 if up[i] < 0.6 else 4))])

    def puff(self, x, y, rx, ry, ramp, rng, droop=0.0, snow=False):
        """A tuft of needles, its edge a burst of points, lit from the upper
        right in flat planes."""
        dx, dy = (self.xx - x) / rx, (self.yy - y - droop * np.abs(self.xx - x)) / ry
        r = np.hypot(dx, dy)
        turn = (np.arctan2(dy, dx) / math.tau) % 1.0
        n = int(max(rx, ry) * 1.7)
        spike = lattice(rng, n)(turn)
        edge = 0.74 + 0.36 * spike
        streak = (lattice(rng, n)(turn) - 0.5) * 0.5
        inside = r < edge
        # one dark pixel round it
        px = 1.0 / min(rx, ry)
        rim = (r < edge + px * 1.35) & ~inside
        self.put(rim, ramp[0])
        up = -dy * 0.82 + dx * 0.34 + streak
        for low, col in [(-9, 1), (-0.28, 2), (0.22, 3), (0.66, 4)]:
            self.put(inside & (up > low), ramp[col])
        if snow:
            top = inside & (-dy * 0.95 + dx * 0.1 + streak * 0.35 > 0.12)
            self.put(top, SNOW[2])
            self.put(top & (-dy + streak * 0.35 < 0.34), SNOW[1])


def bough(kind, ramp, rng, snow):
    w, h = CELL
    a = Art(w, h)
    x0, y0 = ROOT
    long = rng.integers(158, 184)
    if kind == "pine":
        # up from the trunk and out, all its needles in brushes toward the end
        lift = rng.uniform(16, 34)
        pts = [(x0 + long * t, y0 - lift * math.sin(t * 1.7) + 8 * t) for t in np.linspace(0, 1, 9)]
        side = [(0.42, 20), (0.58, -22), (0.74, 18), (0.86, -16)]
        a.limb(pts, 7)
        tufts = []
        for t, dy in side:
            p = pts[int(t * 8)]
            q = (p[0] + rng.uniform(16, 26), p[1] + dy)
            a.limb([p, ((p[0] + q[0]) / 2, p[1] + dy * 0.7), q], 4)
            tufts.append((q[0], q[1], rng.uniform(17, 22)))
        for t in np.linspace(0.36, 1.0, 7):
            p = pts[min(int(round(t * 8)), 8)]
            tufts.append((p[0] + rng.uniform(-6, 6), p[1] - rng.uniform(2, 12), rng.uniform(19, 26)))
        tufts.sort(key=lambda s: -s[1])
        for x, y, r in tufts:
            a.puff(min(x, w - r - 8), y, r, r * 0.74, ramp, rng, snow=snow)
    elif kind in ("fir", "cedar"):
        # a flat spray, drooping a little (a cedar's hangs), feathered to a point
        fall = rng.uniform(10, 18) if kind == "fir" else rng.uniform(26, 38)
        pts = [(x0 + long * t, y0 - 26 + fall * t * t) for t in np.linspace(0, 1, 9)]
        a.limb(pts, 5)
        sprays = []
        for i in range(12):
            t = 0.1 + 0.9 * i / 11
            p = pts[min(int(round(t * 8)), 8)]
            r = (25 - 11 * t) * rng.uniform(0.8, 1.2)
            sprays.append((x0 + long * t + rng.uniform(-6, 6), p[1] - r * 0.1, r, -1))
            if i % 2 == 0:
                # the twigs that hang off its underside
                hang = rng.uniform(0.5, 1.25) * (1.0 if kind == "fir" else 1.35)
                sprays.append((x0 + long * t + rng.uniform(-4, 8), p[1] + r * hang, r * 0.92, 1))
        sprays.sort(key=lambda s: -s[1])
        for x, y, r, s in sprays:
            a.puff(min(x, w - r - 8), y, r, r * (0.46 if kind == "fir" else 0.6), ramp, rng, droop=0.12, snow=snow and s < 0)
    else:
        lift = rng.uniform(18, 36)
        pts = [(x0 + long * 0.92 * t, y0 - lift * t + 10 * math.sin(t * 5)) for t in np.linspace(0, 1, 9)]
        a.limb(pts, 8)
        clumps = []
        small = kind == "aspen"
        for i in range(12 if small else 10):
            t = rng.uniform(0.28, 1.0)
            p = pts[int(t * 8)]
            r = rng.uniform(15, 21) if small else rng.uniform(21, 30)
            clumps.append((np.clip(p[0] + rng.uniform(-8, 8), 34, w - r * 1.2 - 8), np.clip(p[1] + rng.uniform(-26, 20), r + 4, h - r - 4), r))
        clumps.sort(key=lambda s: -s[1])
        a.leaves(clumps, ramp, rng, 3.0 if small else 4.0)
    return a.a


def clump(kind, ramp, rng, snow):
    """A limb coming at you: foliage with a bit of wood behind it."""
    w, h = CELL
    a = Art(w, h)
    cx, cy = w / 2, ROOT[1] - 8
    spots = []
    for i in range(9):
        t = rng.uniform(0, math.tau)
        d = math.sqrt(rng.random())
        r = rng.uniform(19, 27)
        spots.append((cx + math.cos(t) * d * 46, cy + math.sin(t) * d * (20 if kind in ("fir", "cedar") else 30), r))
    spots.sort(key=lambda s: -s[1])
    if kind in ("leaf", "aspen"):
        a.leaves(spots, ramp, rng, 3.0 if kind == "aspen" else 4.0)
        return a.a
    for x, y, r in spots:
        a.puff(x, y, r, r * (0.76 if kind == "pine" else 0.55), ramp, rng, snow=snow)
    return a.a


def bare(rng):
    """A leafless limb, for the oaks and aspens in winter."""
    a = Art(*CELL)
    x0, y0 = ROOT
    def grow(p, ang, long, wide, deep):
        q = (p[0] + math.cos(ang) * long, p[1] - math.sin(ang) * long)
        m = ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2 + rng.uniform(-3, 3))
        a.limb([p, m, q], wide)
        if deep:
            for s in (-1, 1):
                grow(q, ang + s * rng.uniform(0.2, 0.62), long * rng.uniform(0.55, 0.78), wide * 0.66, deep - 1)
    grow((x0, y0), 0.16, 62, 7, 3)
    return a.a


def boughs():
    rng_of = lambda name: np.random.default_rng(sum(map(ord, name)) * 7)
    sets = {k: (k.split("_")[0], LEAVES[k], False) for k in LEAVES}
    sets |= {k + "_winter": (k, LEAVES[k], True) for k in ("pine", "fir", "cedar")}
    for name, (kind, ramp, snow) in sets.items():
        rng = rng_of(name.replace("_winter", "").replace("_fall", ""))
        cells = [bough(kind, ramp, rng, snow) for _ in range(BOUGHS)] + [clump(kind, ramp, rng, snow) for _ in range(CLUMPS)]
        save(cells, "boughs_" + name)
    rng = rng_of("bare")
    save([bare(rng) for _ in range(BOUGHS + CLUMPS)], "boughs_bare")


# ------------------------------------------------------------------ litter

def blade(a, x, y, tall, lean, cols, wide=2):
    for i in range(int(tall)):
        t = i / tall
        xx = int(round(x + lean * t * t))
        yy = int(y - i)
        if 0 <= yy < a.a.shape[0]:
            w = wide if t < 0.55 else 1
            for k in range(w):
                if 0 <= xx + k < a.a.shape[1]:
                    a.a[yy, xx + k] = (*rgb(cols[1 if t < 0.35 else (2 if t < 0.75 else 3)] if k or w == 1 else cols[0 if t < 0.3 else 1]), 255)


def tuft(rng, cols, tall, n, spread=11, heads=None):
    a = Art(*BIT)
    for i in np.argsort(-np.abs(np.linspace(-1, 1, n))):
        s = np.linspace(-1, 1, n)[i]
        h = tall * (1 - 0.35 * abs(s)) * rng.uniform(0.8, 1.1)
        blade(a, 20 + s * spread * 0.45, 38, h, s * spread * 0.8, cols)
        if heads and rng.random() < 0.6:
            hx, hy = int(20 + s * spread * 1.2), int(38 - h)
            for ox, oy, c in [(0, 0, 1), (1, 0, 1), (0, -1, 0), (1, -1, 0), (-1, 0, 0), (2, 0, 1), (0, -2, 0)]:
                if 0 <= hy + oy < 40 and 0 <= hx + ox < 40:
                    a.a[hy + oy, hx + ox] = (*rgb(heads[c]), 255)
    return a.a


def fern(rng, cols):
    a = Art(*BIT)
    for s in (-1.0, 1.0, -0.62, 0.62, -0.2, 0.25):
        long = rng.uniform(17, 22)
        for i in range(int(long)):
            t = i / long
            x, y = 20 + s * i * 0.85, 37 - math.sin(t * 2.2) * 19 * (1 - 0.4 * abs(s))
            leaf = int(4.5 * math.sin(math.pi * min(t + 0.15, 1)) + 0.5)
            for k in range(-leaf, leaf + 1):
                yy, xx = int(y + k * 0.8), int(x + abs(k) * 0.5 * np.sign(s))
                if 0 <= yy < 40 and 0 <= xx < 40 and (i % 2 == 0 or k == 0):
                    a.a[yy, xx] = (*rgb(cols[3 if k < -1 else (2 if k < 1 else 1)]), 255)
    return a.a


def stone(rng, cols, r):
    a = Art(*BIT)
    k = lattice(rng, 9)
    dx, dy = (a.xx - 20) / r, (a.yy - 37 + r * 0.5) / (r * 0.62)
    d = np.hypot(dx, dy) + (k((np.arctan2(dy, dx) / math.tau) % 1) - 0.5) * 0.26
    a.put(d < 1 + 1.6 / r, cols[0])
    up = -dy + dx * 0.5
    for low, c in [(-9, 1), (-0.35, 2), (0.42, 3)]:
        a.put((d < 1) & (up > low), cols[c])
    return a.a


def cone(rng):
    a = Art(*BIT)
    cols = ["2a1b18", "5a3622", "8a5a34", "c08a50"]
    dx = (a.xx - 20) / 7.5
    dy = (a.yy - 34) / (4.6 - 1.6 * dx)
    d = np.hypot(dx, dy)
    a.put(d < 1.2, cols[0])
    a.put(d < 1, cols[1])
    a.put((d < 1) & ((a.xx + a.yy) % 4 < 2) & (dy < 0.4), cols[2])
    a.put((d < 0.9) & ((a.xx + a.yy) % 4 == 0) & (dy < -0.05), cols[3])
    return a.a


def twig(rng):
    a = Art(*BIT)
    s = rng.uniform(-3, 3)
    pts = [(4, 35 + s), (16, 33), (28, 35 - s * 0.5), (36, 32)]
    a.limb(pts, 2.6)
    a.limb([(18, 33), (25, 28)], 1.8)
    return a.a


def needles(rng, cols):
    """Fallen needles in their threes, lying every way."""
    a = Art(*BIT)
    for i in range(9):
        x, y, t = rng.uniform(8, 32), rng.uniform(30, 37), rng.uniform(-0.5, 0.5)
        for f in (-0.16, 0.12):
            a.line((x, y), (x + math.cos(t + f) * 9, y + math.sin(t + f) * 4), 1.0, cols[i % len(cols)])
    return a.a


def leaves(rng, cols):
    a = Art(*BIT)
    for i in range(7):
        x, y = rng.integers(8, 32), rng.integers(31, 37)
        c = cols[rng.integers(0, len(cols))]
        a.put((np.abs(a.xx - x) + np.abs(a.yy - y) * 1.6) < 3.2, c)
        a.put((a.yy == y) & (np.abs(a.xx - x) < 2), cols[0])
    return a.a


def drift(rng):
    a = Art(*BIT)
    dx, dy = (a.xx - 20) / rng.uniform(11, 16), (a.yy - 38) / rng.uniform(4, 7)
    d = np.hypot(dx, dy)
    a.put((d < 1) & (a.yy < 38), SNOW[1])
    a.put((d < 0.86) & (a.yy < 37) & (dx * 0.4 - dy > 0.28), SNOW[2])
    return a.a


def litter():
    rng = np.random.default_rng(5)
    green = ["1c3424", "2f5a30", "548a3a", "9cc050"]
    dry = ["4a3a24", "8a6e3a", "c4a052", "f0d488"]
    sedge = ["24382c", "44663a", "7c9a48", "c0c468"]
    grey = ["3a3440", "7c7684", "b0a8a8", "e4dccc"]
    straw = ["8a6236", "b88a4c", "5a3c26"]
    small = lambda c, n=5: tuft(rng, c, 11, n, 8)
    tall = lambda c, n=9, heads=None: tuft(rng, c, 27, n, 12, heads)
    kits = {
        # ten pieces each: the first four grow, the next three lie flat, the last three are stones and bits
        "duff": [small(green), small(dry), fern(rng, green), small(sedge, 7), needles(rng, straw), needles(rng, straw), twig(rng), cone(rng), stone(rng, grey, 5), stone(rng, grey, 8)],
        "fern": [fern(rng, green), fern(rng, green), fern(rng, ["1c3a24", "3c6e2c", "6ea43c", "b8d85c"]), small(green), needles(rng, straw), twig(rng), twig(rng), cone(rng), cone(rng), stone(rng, grey, 7)],
        "meadow": [tall(green), tall(sedge), tall(green, 7, ["f7f2e4", "e8b83a"]), tall(green, 7, ["b48ae4", "7a54b4"]), tall(green, 6, ["ffb03a", "d85a2a"]), small(green, 7), small(sedge, 7), small(green, 7), small(green), stone(rng, grey, 6)],
        "meadow_fall": [tall(dry), tall(dry), tall(sedge), tall(dry, 11), tall(["5a3020", "a04a26", "d0762c", "f4b04c"], 6), small(dry, 7), small(dry, 7), small(sedge, 7), small(dry), stone(rng, grey, 6)],
        "dry": [tall(dry), tall(dry, 11), tall(dry, 7, ["f4c43a", "c87a1e"]), small(dry, 7), small(dry), leaves(rng, ["6a4a26", "a87a3c", "caa050"]), twig(rng), stone(rng, grey, 5), stone(rng, grey, 7), stone(rng, grey, 9)],
        "granite": [small(sedge, 7), small(dry, 7), small(green, 5), tuft(rng, green, 12, 7, 9, ["e47ab0", "a83a78"]), needles(rng, straw), twig(rng), cone(rng), stone(rng, grey, 6), stone(rng, grey, 9), stone(rng, grey, 11)],
        "gravel": [tall(sedge), small(sedge, 7), small(green, 7), stone(rng, grey, 4), stone(rng, grey, 6), stone(rng, ["322e3a", "5e5a6a", "8c8a94", "c0bcc0"], 7), stone(rng, ["3a2c2a", "7a5e52", "a88a76", "d8c0a4"], 8), stone(rng, grey, 9), stone(rng, ["322e3a", "5e5a6a", "8c8a94", "c0bcc0"], 11), twig(rng)],
        "snow": [drift(rng), drift(rng), drift(rng), tuft(rng, dry, 12, 5, 8), tuft(rng, dry, 16, 5, 9), drift(rng), drift(rng), twig(rng), cone(rng), stone(rng, ["4a5068", "8a94b0", "d4deec", "f8fbfd"], 8)],
    }
    for name, cells in kits.items():
        save(cells, "litter_" + name)


def save(cells, name):
    im = Image.fromarray(np.concatenate(cells, axis=1), "RGBA")
    im.save(os.path.join(OUT, name + ".png"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    boughs()
    litter()
    print(len(os.listdir(OUT)), "files in", os.path.normpath(OUT))
