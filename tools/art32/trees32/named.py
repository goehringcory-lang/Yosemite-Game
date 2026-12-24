#!/usr/bin/env python3
"""Paints the one-off plant pictures at game resolution: the Mariposa Grove's
named trees, the Village's young sequoia, fallen logs and stumps, the flower
beds and the small litter of grass, sedge and leaves (tools/art32/trees32/
paint.py does the species).

    python3 tools/art32/trees32/named.py [--out DIR] [NAME...]

Each keeps its canvas and the row its lowest pixel stood on, so nothing in a
scene moves.

SUPERSEDED but for the litter (wild_leaves, wild_needles_*, wild_cones,
wild_twigs, wild_lichen): the rest is now grown in Blender by
tools/blender/plants/bake.py, so it is only painted here with --out.
"""
from __future__ import annotations

import math
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)

import broadleaf as B  # noqa: E402
import pines  # noqa: E402
import plants32 as P  # noqa: E402
import valley_plants  # noqa: E402,F401  (adds its ramps to broadleaf)
import conifers  # noqa: E402
from kit import Art, S, value_noise  # noqa: E402

for _k, _v in conifers.RAMPS.items():
    B.RAMPS.setdefault(_k, _v)
B.RAMPS.update({
    "log_bark": ["1c100e", "2e1b14", "45291b", "5f3a24", "7a4e30", "946540"],
    "log_cut": ["6b4a2c", "8c6439", "ad8249", "c9a062", "e0bd80", "efd6a0"],
    "moss": ["1b3320", "274a26", "38662c", "508232", "6e9c3a", "94b84a"],
    "burnt": ["0e0b0e", "171216", "231b1e", "332729", "473638", "5c4a48"],
    "stone": ["3f3a44", "575260", "716c78", "8d8890", "aaa6a8", "c8c4c0"],
    "soil": ["1e120c", "2f1d12", "432b1a", "573a22", "6c4a2c"],
    "litter_a": ["5a3410", "7c4c16", "a06a20", "c08a2c", "d8a83c"],
    "litter_b": ["5c2410", "803614", "a44e1a", "c46c22", "dc8e30"],
    "litter_c": ["2a4a20", "3c6228", "527c30", "6c963c", "8cb04c"],
})


def put_on(img: np.ndarray, top: np.ndarray, x: int = 0, y: int = 0) -> None:
    """Lays [param top]'s pixels over [param img] with its corner at x, y."""
    h, w = img.shape[:2]
    th, tw = top.shape[:2]
    x0, y0, x1, y1 = max(0, x), max(0, y), min(w, x + tw), min(h, y + th)
    part = top[y0 - y:y1 - y, x0 - x:x1 - x]
    m = part[..., 3] > 0
    img[y0:y1, x0:x1][m] = part[m]


def stand(img: np.ndarray, size: tuple[int, int], bottom: int) -> np.ndarray:
    """[param img] on a canvas of [param size], centred, its lowest pixel on
    row bottom - 1."""
    w, h = size
    out = np.zeros((h, w, 4), np.uint8)
    ys = np.nonzero(img[..., 3])[0]
    put_on(out, img, (w - img.shape[1]) // 2, bottom - 1 - int(ys.max()))
    return out


# ------------------------------------------------------------ the named trees

def burned_snag(w: int, h: int) -> np.ndarray:
    """A sequoia-grove snag the fire took: a black, checked column with stubs."""
    art = Art(w, h, B.ramps(bark="burnt", cut="limb_red"), 3301)
    rng = np.random.default_rng(3301)
    bx, by = w / 2.0, h - 4.0
    pts = [(bx, by), (bx - 0.8, h * 0.6), (bx + 0.6, h * 0.3), (bx, 6.0)]
    m, info = art.polyline(pts, 6.5, 2.4)
    flare = (art.Y > by - 9) & (art.Y < by + 1) & (np.abs(art.X + 0.5 - bx) < 6.5 + 4 * np.clip((art.Y - by + 9) / 9, 0, 1) ** 2)
    art.put(m | flare, "bark", 0.15 + 0.65 * Art.diffuse(info[1], info[2] * 0))
    # the alligator checking of charred bark
    for gy in range(8, int(by), 4):
        row = (m | flare) & (np.abs(art.Y + 0.5 - gy - np.sin(art.X * 0.9 + gy) * 1.2) < 0.45)
        art.shade(row, -0.22)
    art.shade((m | flare) & (np.abs(((art.X + value_noise(w, h, 6, 5) * 3) % 3.2) - 0.3) < 0.3), -0.2)
    for y, side, ln in ((24, -1, 11), (38, 1, 13), (55, -1, 9), (66, 1, 7), (84, -1, 8)):
        y = y * h / 120.0
        m2, i2 = art.capsule(bx + side * 2, y, bx + side * ln, y - 3 - rng.random() * 3, 2.0, 0.8)
        art.put(m2, "bark", 0.25 + 0.6 * Art.diffuse(i2[1], i2[2]))
    # red heartwood showing where the top broke
    m3, _ = art.capsule(bx - 1, 7, bx + 0.5, 12, 1.0, 0.5)
    art.put(m3, "cut", 0.55)
    return art.render()


def telescope(w: int, h: int) -> np.ndarray:
    """The Telescope Tree: burned hollow to the sky, its foot open."""
    art = pines.giant(w, h, 4071, r_base=w * 0.16, lean=1.0, crown_w=0.4, spike_top=False,
                      scars=[(0.0, 0.33, 0.62)], top_pad=14)
    bx, by = w / 2.0, h - 4.0
    door = (np.abs(art.X + 0.5 - bx) < 5.5) & (art.Y > by - 16) & (((art.X + 0.5 - bx) / 5.5) ** 2 +
                                                                  (np.minimum(art.Y - (by - 10), 0) / 6) ** 2 < 1) & (art.Y < by + 1)
    art.put(door, "char", 0.05)
    return art.render()


def clothespin(w: int, h: int) -> np.ndarray:
    """The Clothespin Tree: fire has eaten clean through its foot, leaving two
    great legs you can see between."""
    art = pines.giant(w, h, 1932, r_base=w * 0.17, lean=0.0, crown_w=0.42, scars=[], top_pad=12)
    bx, by = w / 2.0, h - 4.0
    tall = h * 0.34
    f = np.clip((art.Y - (by - tall)) / tall, 0, 1)
    half = 8.5 * f ** 0.55
    gap = (art.Y > by - tall) & (np.abs(art.X + 0.5 - bx) < half)
    edge = (art.Y > by - tall - 2) & (np.abs(art.X + 0.5 - bx) < half + 1.8) & ~gap & (art.mat >= 0)
    art.put(edge, "char", np.where(art.X < bx, 0.25, 0.6))
    art.mat[gap] = -1
    return art.render()


def faithful_couple(w: int, h: int) -> np.ndarray:
    """The Faithful Couple: two sequoias grown into one foot."""
    img = np.zeros((h * S, w * S, 4), np.uint8)
    for dx, seed, tall, lean in ((-13, 1864, 1.0, -3.0), (13, 1865, 0.94, 3.0)):
        tree = pines.giant(int(w * 0.72), int(h * tall), seed, r_base=w * 0.11, lean=lean, crown_w=0.42, scars=[],
                           top_pad=10).render()
        put_on(img, tree, (w * S - tree.shape[1]) // 2 + dx * S, h * S - tree.shape[0])
    # the one fire scar the pair share, where their feet have grown together
    foot = Art(w, h, B.ramps(char="char"), 1866)
    bx, by = w / 2.0, h - 4.0
    up = np.clip((foot.Y - (by - 30)) / 30, 0, 1)
    foot.put((foot.Y > by - 30) & (foot.Y < by + 1) & (np.abs(foot.X + 0.5 - bx) < 4.5 * up ** 0.8), "char", 0.3)
    scar = foot.render(outline=False)
    scar[img[..., 3] == 0] = 0
    put_on(img, scar)
    return img


def wawona_tunnel(w: int, h: int) -> np.ndarray:
    """The fallen Wawona Tunnel Tree: the great log on its side since 1969,
    the old stage road's arch still through it, its broken rounds beyond."""
    art = Art(w, h, B.ramps(bark="sequoia_bark", fissure="sequoia_fissure", soil="root_soil", root="limb_red",
                          cut="cut_wood", char="char"), 1969)
    rng = np.random.default_rng(1969)
    x0, x1 = 22.0, w - 36.0
    base = h - 2.0
    u = np.clip((art.X + 0.5 - x0) / (x1 - x0), 0, 1)
    half = 21.0 - 11.0 * u
    cy = base - half
    v = (art.Y + 0.5 - cy) / half
    log = (art.X + 0.5 >= x0) & (art.X + 0.5 <= x1) & (np.abs(v) <= 1.0)
    ph = (art.Y + 0.5 - cy + (value_noise(w, h, 9, 3) - 0.5) * 3) / 2.4
    lit = Art.diffuse(np.full_like(v, -0.15), np.clip(v * 0.8 + np.sin(ph * math.pi) * 0.35, -1, 1))
    art.put(log, "bark", 0.14 + 0.86 * lit)
    art.put(log & (np.abs(np.cos(ph * math.pi)) > 0.92) & (value_noise(w, h, 5, 4) > 0.4), "fissure", 0.3 + 0.4 * lit)
    art.put(log & (art.X + 0.5 > x1 - 2.5), "cut", 0.55 + 0.3 * (np.floor(art.Y) % 2 == 0))
    # the arch, with its pale cut lining
    ax = 52.0
    dx = (art.X + 0.5 - ax) / 11.0
    top = base - 36
    arch = (np.abs(dx) < 1) & (art.Y < base) & (art.Y > top + 12 * dx * dx)
    lining = (np.abs(dx) < 1.28) & (art.Y < base) & (art.Y > top - 3 + 12 * dx * dx) & ~arch
    art.put(lining & log, "cut", np.where(dx < 0, 0.85, 0.45))
    art.put(arch, "char", 0.05 + 0.35 * np.clip((art.Y - top) / 36, 0, 1))
    # the root plate on end
    rx, ry = (art.X + 0.5 - 21.0) / 20.0, (art.Y + 0.5 - (base - 28)) / 28.0
    plate = rx * rx + ry * ry <= 1.0 + (value_noise(w, h, 3.0, 6) - 0.5) * 0.45
    art.put(plate & (art.Y < base), "soil", 0.62 - rx * 0.3 - ry * 0.35 + (value_noise(w, h, 1.5, 8) - 0.5) * 0.45)
    for i in range(12):
        a = i / 12 * 6.283 + rng.normal() * 0.2
        m, info = art.capsule(21 + math.cos(a) * 15, base - 28 + math.sin(a) * 22,
                              min(max(21 + math.cos(a) * 21.5, 1.0), w - 2), min(max(base - 28 + math.sin(a) * 30, 2.0), base - 2), 1.7, 0.6)
        art.put(m, "root", 0.3 + 0.55 * Art.diffuse(info[1], info[2]))
    # the broken rounds, standing where they rolled
    for cx, r, tall in ((x1 + 6, 4.5, 9), (x1 + 15, 4.5, 8), (x1 + 23, 4.5, 12), (x1 + 31, 4.0, 8)):
        side = (np.abs(art.X + 0.5 - cx) < r) & (art.Y > base - tall) & (art.Y < base)
        art.put(side, "bark", 0.55 - 0.45 * (art.X + 0.5 - cx) / r)
        art.put(art.ellipse(cx, base - tall, r, 2.4), "cut", 0.75)
        art.put(art.ellipse(cx, base - tall, r * 0.5, 1.1), "cut", 0.45)
    return art.render()


def young_sequoia(w: int, h: int) -> np.ndarray:
    return pines.giant(w, h, 2441, r_base=w * 0.13, lean=0.5, crown_frac=0.72, crown_w=0.45, scars=[], top_pad=6,
                       limb_gap=3.6).render()


# ------------------------------------------------------------ logs and stumps

def _rings(art: Art, cx: float, cy: float, rx: float, ry: float) -> None:
    """A sawn face: bark rim, pale wood, growth rings and a check."""
    art.put(art.ellipse(cx, cy, rx, ry), "bark", 0.3)
    d = np.sqrt(((art.X + 0.5 - cx) / (rx - 1.0)) ** 2 + ((art.Y + 0.5 - cy) / (ry - 1.0)) ** 2)
    face = d <= 1.0
    light = 0.78 - 0.14 * (art.X - cx) / rx - 0.14 * (art.Y - cy) / ry
    art.put(face, "cut", light)
    art.shade(face & ((d * min(rx, ry) * 1.25) % 2.0 < 0.55) & (d > 0.15), -0.22)
    art.put(face & (d < 0.16), "cut", 0.35)
    m, _ = art.capsule(cx, cy, cx + rx * 0.55, cy + ry * 0.4, 0.35, 0.3)
    art.put(m & face, "cut", 0.15)


def fallen_log(w: int, h: int, seed: int, mossy: bool) -> np.ndarray:
    art = Art(w, h, B.ramps(bark="log_bark", fissure="log_bark", cut="log_cut", moss="moss", cap="cap", gill="gill"), seed)
    rng = np.random.default_rng(seed)
    r = h / 2.0 - 3.0
    cy = h - r - 1.5
    x0, x1 = 5.0, w - 3.0
    # a broken limb stub standing up, behind
    sx = w * (0.64 if mossy else 0.36)
    m, info = art.capsule(sx, cy - r * 0.5, sx + 3.5, cy - r - 2.5, 2.2, 1.4)
    art.put(m, "bark", 0.3 + 0.6 * Art.diffuse(info[1], info[2]))
    v = (art.Y + 0.5 - cy) / r
    body = (np.abs(v) <= 1) & (art.X + 0.5 > x0) & (art.X + 0.5 < x1 - np.abs(v) * 2.0 - value_noise(w, h, 1.5, seed) * 2.5)
    lit = np.clip(0.62 - v * 0.42 - 0.12 * (v > 0.55), 0.05, 1)
    art.put(body, "bark", lit)
    # long furrows and the plates between them
    wob = (value_noise(w, h, 8, seed + 1) - 0.5) * 2.6
    ph = (art.Y + 0.5 - cy + wob) / 2.7
    furrow = body & (np.abs(np.cos(ph * math.pi)) > 0.9) & (value_noise(w, h, 5, seed + 2) > 0.3)
    art.shade(furrow, -0.26)
    art.shade(body & np.roll(furrow, -S, axis=0) & ~furrow, 0.14)
    _rings(art, x0 + 1.0, cy, 4.2, r)
    if mossy:
        moss = body & (art.X > x0 + 5) & (v < -0.3 + (value_noise(w, h, 4, seed + 3) - 0.5) * 1.6)
        art.put(moss, "moss", np.clip(0.75 - (v + 0.6) * 0.5 + (value_noise(w, h, 1.2, seed + 4) - 0.5) * 0.6, 0.1, 1))
        for i in range(3):
            mx = w * 0.3 + i * 3.4 + rng.random() * 2
            my = cy + r * 0.45 + (i % 2) * 1.4
            art.put(art.ellipse(mx, my + 1.2, 0.8, 1.3), "gill", 0.7)
            art.put(art.ellipse(mx, my, 2.1, 1.3), "cap", 0.75 - 0.15 * i)
    else:
        for _ in range(9):
            x, y = rng.uniform(x0 + 7, x1 - 5), cy - r + rng.uniform(0.4, 2.0)
            art.put(art.ellipse(x, y, rng.uniform(1.0, 2.6), 0.8) & body, "moss", 0.7)
    return art.render()


def stump(w: int, h: int, seed: int) -> np.ndarray:
    art = Art(w, h, B.ramps(bark="log_bark", cut="log_cut", moss="moss"), seed)
    rng = np.random.default_rng(seed)
    cx, by = w / 2.0, h - 1.0
    rx, ry = w * 0.36, max(2.6, h * 0.17)
    top = ry + 1.5
    for dx in (-1.0, 1.0, -0.35, 0.45):
        m, info = art.capsule(cx + dx * rx * 0.7, by - 4, cx + dx * (w / 2 - 2), by - 1.2 - (abs(dx) < 0.5) * -0.2, 2.4, 0.9)
        art.put(m, "bark", 0.25 + 0.6 * Art.diffuse(info[1], info[2]))
    half = rx + 1.2 * np.clip((art.Y - (by - 6)) / 6, 0, 1)
    body = (np.abs(art.X + 0.5 - cx) < half) & (art.Y > top) & (art.Y < by - 0.5)
    u = (art.X + 0.5 - cx) / half
    art.put(body, "bark", np.clip(0.52 - u * 0.38, 0.05, 1))
    ph = (art.X + 0.5 - cx + (value_noise(w, h, 4, seed) - 0.5) * 2) / 2.3
    art.shade(body & (np.abs(np.cos(ph * math.pi)) > 0.88), -0.24)
    _rings(art, cx, top, rx + 0.6, ry + 0.6)
    art.put(body & (art.Y > by - 5) & (u < -0.2) & (value_noise(w, h, 2.0, seed + 2) > 0.5), "moss", 0.55 + 0.3 * rng.random())
    return art.render()


# ------------------------------------------------------------ flower beds, litter

def bed(w: int, h: int, seed: int, flowers: tuple[str, ...], season: str = "summer") -> np.ndarray:
    """A raised bed edged in river stones, planted thick."""
    leaf = {"fall": "brack_fall", "winter": "fern_dead"}.get(season, "rose_leaf")
    names = dict(leaf=leaf, stone="stone", soil="soil", snow="snow")
    for f in flowers:
        names[f] = f
    art = Art(w, h, B.ramps(**names), seed)
    art.massed = False
    rng = np.random.default_rng(seed)
    cx, cy, rx, ry = w / 2.0, h - h * 0.38, w / 2.0 - 2.0, h * 0.36 - 1.0
    art.put(art.ellipse(cx, cy, rx, ry), "soil", 0.45)
    ring = max(14, int(w / 3.2))
    stones = [(cx + math.cos(a) * (rx - 1.5), cy + math.sin(a) * (ry - 0.5), a) for a in np.linspace(0, 2 * math.pi, ring, endpoint=False)]

    def lay(x: float, y: float) -> None:
        sx, sy = rng.uniform(2.6, 3.4), rng.uniform(1.9, 2.5)
        m = art.ellipse(x, y, sx, sy)
        art.put(m, "stone", np.clip(0.62 - (art.X - x) / sx * 0.2 - (art.Y - y) / sy * 0.34 + rng.uniform(-0.1, 0.1), 0, 1))
    for x, y, a in sorted(stones, key=lambda s: s[1]):
        if math.sin(a) <= 0.15:
            lay(x, y)
    spots = []
    for _ in range(int(w * h / 19)):
        a, d = rng.uniform(0, 6.283), math.sqrt(rng.random())
        spots.append((cy + math.sin(a) * d * (ry - 2.5), cx + math.cos(a) * d * (rx - 4.5)))
    for i, (y, x) in enumerate(sorted(spots)):
        tall = 0.0 if season == "winter" else rng.uniform(1.0, 4.0 if season == "summer" else 3.0)
        for sd in (-1, 1):
            m, _ = art.capsule(x, y, x + sd * rng.uniform(1.5, 3.0), y - rng.uniform(0.5, 3.0), 0.9, 0.4)
            art.put(m, "leaf", 0.35 + 0.25 * rng.random() - 0.1 * sd)
        if season == "summer" and i % 4 < 3 or season == "fall" and i % 6 == 0:
            kind = flowers[(int((x - cx + rx) / (rx * 2) * len(flowers) * 2)) % len(flowers)]
            m, _ = art.capsule(x, y, x, y - tall, 0.45, 0.4)
            art.put(m, "leaf", 0.5)
            art.put(art.ellipse(x, y - tall, 1.5, 1.2), kind, 0.55 + 0.4 * rng.random())
            art.put(art.ellipse(x - 0.4, y - tall - 0.4, 0.55, 0.5), kind, 1.0)
    if season == "winter":
        for _ in range(14):
            a, d = rng.uniform(0, 6.283), math.sqrt(rng.random())
            x, y = cx + math.cos(a) * d * (rx - 7), cy + math.sin(a) * d * (ry - 3)
            art.put(art.ellipse(x, y, rng.uniform(3, 7), rng.uniform(1.4, 2.6)), "snow", 0.75 - 0.2 * rng.random())
    for x, y, a in sorted(stones, key=lambda s: s[1]):
        if math.sin(a) > 0.15:
            lay(x, y)
            if season == "winter":
                art.put(art.ellipse(x, y - 1.6, 2.2, 0.9), "snow", 0.85)
    return art.render()


def tuft(w: int, h: int, seed: int, leaf: str, seeds: str = "") -> np.ndarray:
    art = Art(w, h, B.ramps(leaf=leaf, seed=seeds or leaf), seed)
    art.massed = False
    rng = np.random.default_rng(seed)
    by = h - 0.8
    for i in sorted(range(9), key=lambda i: (i * 4) % 9):
        f = (i + 0.5) / 9 - 0.5
        a = f * 1.9 + rng.normal() * 0.08
        ln = (h - 1.5) * rng.uniform(0.65, 0.98)
        x1, y1 = w / 2 + f * 2 + math.sin(a) * ln * 0.75, by - math.cos(a) * ln
        x1, y1 = min(max(x1, 0.8), w - 0.8), max(y1, 0.8)
        m, info = art.polyline([(w / 2 + f * 3, by), ((w / 2 + x1) / 2, (by + y1) / 2 - 1.0), (x1, y1)], 0.5, 0.3)
        art.put(m, "leaf", (0.85 if i % 2 else 0.5) - 0.3 * (1 - info[0]))
        if seeds and i % 3 == 0:
            art.put(art.ellipse(x1, y1, 0.6, 1.0), "seed", 0.8)
    return art.render()


def leaves(w: int, h: int) -> np.ndarray:
    """A few fallen oak and maple leaves lying flat."""
    art = Art(w, h, B.ramps(a="litter_a", b="litter_b", c="litter_c"), 1717)
    art.massed = False
    rng = np.random.default_rng(1717)
    for i, (fx, fy) in enumerate(((0.16, 0.6), (0.36, 0.3), (0.5, 0.68), (0.68, 0.38), (0.84, 0.64), (0.3, 0.72))):
        x, y, a = fx * w, fy * h, rng.uniform(-0.6, 0.6) + (math.pi if i % 2 else 0)
        kind = "abacab"[i]
        dx, dy = math.cos(a) * 2.2, math.sin(a) * 1.1
        for off, r in ((-0.6, 1.1), (0.1, 1.45), (0.8, 0.8)):
            art.put(art.ellipse(x + dx * off, y + dy * off, r, r * 0.72), kind, 0.7 - 0.2 * off)
        m, _ = art.capsule(x - dx * 1.4, y - dy * 1.4, x + dx, y + dy, 0.28, 0.25)
        art.put(m, kind, 0.25)
    return art.render()


# ------------------------------------------------------- more dead giants, litter

def dead_giant(w: int, h: int) -> np.ndarray:
    """The Tuolumne Grove's Dead Giant: a sequoia snag sixty feet round, its
    top gone silver, a stage-road tunnel cut through its foot in 1878."""
    art = Art(w, h, B.ramps(bark="sequoia_bark", fissure="sequoia_fissure", silver="deadlimb", cut="cut_wood",
                            char="char", sky="tunnel_light", grass="tunnel_grass"), 1878)
    rng = np.random.default_rng(1878)
    bx, by, top = w / 2.0, h - 2.0, 4.0
    t = np.clip((by - art.Y) / (by - top), 0, 1)
    jag = top + (value_noise(w, h, 3.0, 2) - 0.5) * 7
    half = 19.0 + (w / 2 - 20.0) * np.clip((art.Y - (by - 34)) / 34, 0, 1) ** 2 + 7 * (1 - t) - 2.0 * t
    half = half + (value_noise(w, h, 4.0, 3) - 0.5) * 2.4
    body = (np.abs(art.X + 0.5 - bx) < half) & (art.Y > jag) & (art.Y < by)
    ph = (art.X + 0.5 - bx + (value_noise(w, h, 10, 4) - 0.5) * 4) / 3.0
    lit = Art.diffuse(np.clip((art.X - bx) / half * 0.8 + np.sin(ph * math.pi) * 0.4, -1, 1), np.zeros_like(t))
    art.put(body, "bark", 0.14 + 0.86 * lit)
    art.put(body & (np.abs(np.cos(ph * math.pi)) > 0.9) & (value_noise(w, h, 5, 5) > 0.3), "fissure", 0.25 + 0.6 * lit)
    # the weathered top, bare wood streaking down into the bark
    silver = body & (value_noise(w, h, 2.4, 6) * 0.5 + value_noise(w, h, 9.0, 7) * 0.5 < (t - 0.45) * 1.7)
    art.put(silver, "silver", 0.1 + 0.8 * lit)
    art.shade(silver & (np.abs(np.cos(ph * math.pi)) > 0.9), -0.25)
    for x, tall, wide in ((bx - 9, 62.0, 5.0), (bx + 12, 40.0, 4.0)):
        scar = (art.Y > by - tall) & (np.abs(art.X + 0.5 - x) < wide * np.clip((art.Y - (by - tall)) / tall, 0, 1) ** 0.6)
        art.put(scar & body, "char", 0.2 + 0.3 * lit)
    for _ in range(14):
        x, y = bx + rng.uniform(-14, 14), rng.uniform(top + 6, top + 50)
        m, _i = art.capsule(x, y, x + rng.uniform(-1, 1), y + rng.uniform(3, 8), 0.45, 0.3)
        art.shade(m, -0.3)
    # the tunnel: daylight at the far end, pale cut wood round the near one
    dx = (art.X + 0.5 - bx) / 12.0
    arch = by - 30
    inside = (np.abs(dx) < 1) & (art.Y > arch + 9 * dx * dx) & (art.Y < by)
    lining = (np.abs(dx) < 1.22) & (art.Y > arch - 3 + 9 * dx * dx) & (art.Y < by) & ~inside
    art.put(lining, "cut", np.where(dx < 0, 0.85, 0.4))
    art.put(inside, "char", 0.1 + 0.3 * np.clip((by - art.Y) / 30, 0, 1))
    far = (np.abs(dx) < 0.45) & (art.Y > by - 15) & (art.Y < by)
    art.put(far, "sky", 0.6)
    art.put(far & (art.Y > by - 6), "grass", 0.55)
    return art.render()


def sentinel_jeffrey(w: int, h: int) -> np.ndarray:
    """What is left of the Jeffrey pine on Sentinel Dome: the silver, twisted
    trunk lying on the granite where it fell, its limbs still reaching."""
    art = Art(w, h, B.ramps(bark="deadlimb", old="limb"), 1976)
    cy = h - 7.0
    for x, ln, lean, down in ((12, 9, 2, False), (22, 11, 3, False), (35, 10, 3, False), (19, 4, 1, True), (30, 5, -1, True)):
        y1 = cy + ln if down else cy - ln
        m, info = art.polyline([(x, cy), (x + lean * 0.3, (cy + y1) / 2), (x + lean + 1, min(y1, h - 1.0))], 1.8, 0.5)
        art.put(m, "bark", 0.3 + 0.65 * Art.diffuse(info[1], info[2]))
    pts = [(4.0, cy + 0.5), (20.0, cy - 0.5), (40.0, cy - 1.0), (58.0, cy - 2.0)]
    m, info = art.polyline(pts, 2.4, 5.4)
    art.put(m, "bark", 0.15 + 0.85 * Art.diffuse(info[1], info[2]))
    grain = np.cos((art.Y + 0.5 + np.sin(art.X * 0.23) * 2.0 + art.X * 0.12) / 2.2 * math.pi)
    art.shade(m & (np.abs(grain) > 0.88) & (value_noise(w, h, 3, 9) > 0.25), -0.28)
    art.put(m & (value_noise(w, h, 5, 10) > 0.68) & (art.Y > cy), "old", 0.45)
    # the torn-up root end
    for a in (-1.3, -0.5, 0.2, 0.9, 1.6):
        m2, info = art.capsule(60.0, cy - 2, 60 + math.cos(a) * 8, cy - 2 + math.sin(a) * 6, 2.0, 0.6)
        art.put(m2, "bark", 0.2 + 0.6 * Art.diffuse(info[1], info[2]))
    return art.render()


def orchard_apple(w: int, h: int) -> np.ndarray:
    return B.apple(w, h, "a", "summer").render()


def needles(w: int, h: int, seed: int, n: int) -> np.ndarray:
    """Shed pine needles in their bundles."""
    art = Art(w, h, B.ramps(a="litter_a", b="litter_b"), seed)
    art.massed = False
    rng = np.random.default_rng(seed)
    for i in range(n):
        x, y, a = rng.uniform(3, w - 3), rng.uniform(2, h - 2), rng.uniform(0, 6.283)
        for spread in (-0.28, 0.0, 0.28):
            m, _ = art.capsule(x, y, x + math.cos(a + spread) * 3.4, y + math.sin(a + spread) * 1.8, 0.26, 0.22)
            art.put(m, "a" if i % 3 else "b", 0.55 + 0.35 * rng.random())
    return art.render(outline=False)


def cones(w: int, h: int) -> np.ndarray:
    art = Art(w, h, B.ramps(cone="cone"), 62)
    art.accents.add("cone")
    # two cones lying on their sides, broad at the stalk and pointed
    for x0, y0, x1, y1, r in ((2.6, 3.6, 7.4, 2.6, 1.7), (7.0, 5.2, 10.8, 4.6, 1.3)):
        body, info = art.capsule(x0, y0, x1, y1, r, 0.4)
        art.put(body, "cone", 0.3 + 0.4 * Art.diffuse(info[1], info[2]))
        # the scales in slanting rows, lit on their upper edges
        rows = ((art.X + art.Y * 0.8) % 1.5 < 0.5)
        art.shade(body & rows, 0.4)
        art.shade(body & ((art.X - art.Y * 0.8) % 1.5 < 0.45) & ~rows, -0.2)
    return art.render()


def twigs(w: int, h: int) -> np.ndarray:
    art = Art(w, h, B.ramps(wood="deadlimb", old="limb"), 76)
    for i, (pts, r) in enumerate((([(1.5, 5), (6, 4), (11, 4.5), (18, 3)], 0.6), ([(6, 4), (8.5, 1.5)], 0.35),
                                  ([(11, 4.5), (13.5, 6.5)], 0.35), ([(3, 2), (7, 2.5)], 0.35), ([(13, 6), (17, 6.2)], 0.4))):
        m, info = art.polyline(pts, r, 0.3)
        art.put(m, "old" if i == 3 else "wood", 0.45 + 0.5 * Art.diffuse(info[1], info[2]))
    return art.render()


def lichen(w: int, h: int) -> np.ndarray:
    """A pale stone crusted with map lichen."""
    art = Art(w, h, B.ramps(stone="stone", moss="moss", gold="litter_a"), 158)
    art.massed = False
    cx, cy = w / 2.0, h / 2.0
    rx, ry = w / 2.0 - 1.0, h / 2.0 - 0.8
    rock = art.ellipse(cx, cy, rx, ry)
    art.put(rock, "stone", np.clip(0.68 - (art.X - cx) / rx * 0.22 - (art.Y - cy) / ry * 0.34, 0, 1))
    art.put(rock & (value_noise(w, h, 2.2, 1) > 0.62), "moss", 0.8)
    art.put(rock & (value_noise(w, h, 1.6, 2) > 0.72), "gold", 0.85)
    return art.render()


def seedling(w: int, h: int) -> np.ndarray:
    """A young pine, knee high."""
    art = Art(w, h, B.ramps(needle="ponderosa_needle", bark="ponderosa_bark"), 186)
    cx, by = w / 2.0, h - 1.0
    m, _ = art.capsule(cx, by, cx, by - 4, 0.8, 0.6)
    art.put(m, "bark", 0.5)
    for i, (y, half) in enumerate(((by - 3, 4.0), (by - 5.5, 3.2), (by - 8, 2.3), (by - 10, 1.4))):
        m, nx, ny = art.blob(cx, y, half, 9, 0.55, 190 + i, 0.55)
        art.put(m, "needle", 0.3 + 0.6 * Art.diffuse(nx, ny) + 0.05 * i)
    return art.render()


# ------------------------------------------------------------ the pictures

A = "assets/sprites/ahwahnee/"
MG = "assets/sprites/mariposa_grove/"
C = "assets/sprites/clutter/"


def _season(name: str, s: str) -> str:
    return A + "seasons/%s_%s.png" % (name, s)


# path -> (canvas in pixels, row under the lowest pixel, painter(units w, h))
PICTURES: dict[str, tuple[tuple[int, int], int, object]] = {
    MG + "tree_burned_snag.png": ((80, 240), 236, burned_snag),
    MG + "tree_telescope.png": ((184, 408), 404, telescope),
    MG + "tree_clothespin.png": ((208, 420), 416, clothespin),
    MG + "tree_faithful_couple.png": ((264, 432), 428, faithful_couple),
    MG + "tree_fallen_wawona_tunnel.png": ((392, 120), 120, wawona_tunnel),
    "assets/sprites/buildings/tree_sequoia.png": ((68, 156), 154, young_sequoia),
    A + "log_fallen_a.png": ((128, 40), 34, lambda w, h: fallen_log(w, h - 2, 8101, True)),
    A + "log_fallen_b.png": ((104, 36), 30, lambda w, h: fallen_log(w, h - 2, 8102, False)),
    A + "log_stump.png": ((52, 44), 44, lambda w, h: stump(w, h, 8201)),
    "assets/sprites/curry/stump.png": ((32, 28), 28, lambda w, h: stump(w, h, 8202)),
    C + "wild_dry_grass.png": ((20, 18), 16, lambda w, h: tuft(w, h - 1, 406, "grass_fall", "grass_seed")),
    C + "wild_sedge.png": ((20, 18), 16, lambda w, h: tuft(w, h - 1, 405, "grass_leaf")),
    C + "wild_leaves.png": ((32, 16), 14, leaves),
    C + "wild_needles_a.png": ((36, 16), 16, lambda w, h: needles(w, h, 401, 9)),
    C + "wild_needles_b.png": ((26, 12), 12, lambda w, h: needles(w, h, 402, 6)),
    C + "wild_cones.png": ((24, 14), 14, cones),
    C + "wild_twigs.png": ((40, 16), 14, twigs),
    C + "wild_lichen.png": ((28, 14), 14, lichen),
    C + "wild_seedling.png": ((18, 26), 26, seedling),
    "assets/sprites/crane_flat/dead_giant.png": ((184, 300), 296, dead_giant),
    "assets/sprites/glacier/sentinel_jeffrey.png": ((144, 48), 44, sentinel_jeffrey),
    "assets/sprites/curry/apple_tree.png": ((72, 84), 80, orchard_apple),
}
for _i, _f in enumerate((("f_red", "f_yellow", "f_white"), ("f_purple", "f_white", "f_pink"), ("f_yellow", "f_orange", "f_red"))):
    PICTURES[C + "flower_bed_%d.png" % _i] = ((68, 24), 22, lambda w, h, f=_f, i=_i: bed(w, h, 520 + i, f))
for _v, _f in zip("abc", (("f_purple", "f_white"), ("f_orange", "f_yellow", "f_red"), ("f_pink", "f_white", "f_purple"))):
    for _s in ("summer", "fall", "winter"):
        _p = A + "garden_flowerbed_%s.png" % _v if _s == "summer" else _season("garden_flowerbed_" + _v, _s)
        PICTURES[_p] = ((104, 48), 48, lambda w, h, f=_f, s=_s, v=_v: bed(w, h, 600 + ord(v), f, s))


LITTER = {"wild_leaves", "wild_needles_a", "wild_needles_b", "wild_cones", "wild_twigs", "wild_lichen"}


def main() -> None:
    args = sys.argv[1:]
    out_dir = None
    if args[:1] == ["--out"]:
        out_dir, args = args[1], args[2:]
        os.makedirs(out_dir, exist_ok=True)
    for path, (size, bottom, painter) in PICTURES.items():
        name = os.path.basename(path)[:-4]
        if args and name not in args:
            continue
        if out_dir is None and name not in LITTER:
            continue  # tools/blender/plants/bake.py makes it
        img = stand(painter(size[0] // S, size[1] // S), size, bottom)
        Image.fromarray(img, "RGBA").save(os.path.join(out_dir, name + ".png") if out_dir else os.path.join(ROOT, path))
    print("painted")


if __name__ == "__main__":
    main()
