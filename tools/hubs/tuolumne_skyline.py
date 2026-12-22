#!/usr/bin/env python3
"""Paints the High Sierra skyline hung above Tuolumne Meadows' north edge
(scenes/world/tuolumne_skyline.tscn): what you see past the lodgepoles when
you walk to the top of the map and the camera looks up.

West to east, left to right as the map runs: Mount Hoffmann far off at the
west end, a low ridge of granite domes behind the meadow, the jagged teeth
of Ragged Peak, White Mountain, the broad granite block of Mount Conness,
and at the east end the rust-red metamorphic summits of Mount Dana and
Mount Gibbs over Tioga Pass. Four layers, farthest first, each hazier and
bluer the farther it is: the high peaks with their snowfields, fading into
a pale haze at their feet; a far blue ridge; a forested middle ridge with
granite outcrops, lit along its crest; and the near forest's crowns along
the bottom (most of which hide behind the map's own trees). Colours shift
hue with the light like the rest of the 32px art: granite cream in the sun
and violet-blue in shade, snow blue in shade, forest from deep teal to a
sunlit yellow-green.

Two pictures: summer (snow left in the high gullies) and winter (spring and
winter: deep snow on everything above the trees). Painted at full size,
one picture pixel a game pixel. The ranges are drawn from memory
of their shapes, not measured: the cloud sessions can't reach the USGS.

    python3 tools/hubs/tuolumne_skyline.py
    godot --headless --path . --import
"""
from __future__ import annotations

import math
import os

import numpy as np
from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "assets", "sprites", "tuolumne")
W, H = 2240, 180  # art pixels (each 2x2 on screen): 4480 x 360, the map's width

SKY_TOP = (0x4A, 0x80, 0xA5)  # the seam backdrop's sky (scripts/world/seam_backdrop.gd)
SKY_LOW = (0x9C, 0xBF, 0xD6)
# the sky's bands, top down. OutdoorSky repaints exactly these blues with the
# hour's sky (assets/shaders/outdoor_sky.gdshader), so use no others.
SKY_BANDS = [(86, 147, 188), (98, 156, 195), (112, 165, 200), (124, 173, 205), (135, 182, 208)]

# the far peaks: granite, and Dana and Gibbs's red metamorphic rock
GRANITE = {"lit": [(0xE4, 0xDF, 0xD6), (0xD0, 0xCC, 0xC6)], "shade": [(0x90, 0x94, 0xBA), (0x7A, 0x7E, 0xA8)]}
RED = {"lit": [(0xCC, 0x96, 0x7E), (0xB4, 0x80, 0x6E)], "shade": [(0x88, 0x6C, 0x88), (0x72, 0x5C, 0x78)]}
SNOW = {"lit": (0xFA, 0xF8, 0xF2), "shade": (0xBC, 0xC8, 0xEA), "edge": (0x9C, 0xAA, 0xD6)}
RIM = (0xF4, 0xEE, 0xE2)  # the sunlit edge along every crest
# the haze the far peaks fade into at their feet (the sky near the horizon)
HAZE = (0xB2, 0xCC, 0xE0)
# a far ridge between the peaks and the forest, blue with distance
FAR = {"body": (0x7C, 0x9C, 0xBA), "lit": (0x94, 0xB2, 0xC8), "snow": (0xD4, 0xE0, 0xF0)}
# the middle ridge, bluer for the distance, lit along its crest
MID = {"forest": [(0x2C, 0x56, 0x5C), (0x38, 0x66, 0x64), (0x4C, 0x7C, 0x6C)], "tip": (0x6C, 0x96, 0x72),
       "rock": [(0xB8, 0xBA, 0xD0), (0x90, 0x94, 0xB4)], "snow": (0xDA, 0xE4, 0xF2)}
# the near crowns, the scene's lodgepole greens: deep teal shade to sunlit tips
NEAR = [(0x10, 0x2C, 0x2A), (0x18, 0x40, 0x30), (0x2A, 0x5C, 0x36), (0x4E, 0x80, 0x3E), (0x7C, 0xA2, 0x48)]


# [centre x, height above the foot, half-width, roundness, jag, rock]
# heights in art rows above row H (the bottom); roundness is the power of
# the profile (1 a straight-sided cone, 2 a broad rounded hulk, more a
# flat-topped block), jag adds teeth along the crest
PEAKS = [
    (150, 112, 260, 1.7, 0.45, "granite"),   # Mount Hoffmann, far west
    (470, 96, 210, 1.5, 0.3, "granite"),     # Tuolumne Peak
    (800, 88, 200, 1.6, 0.2, "granite"),     # the ridge north of the domes
    (1200, 128, 170, 1.25, 1.0, "granite"),  # Ragged Peak
    (1450, 134, 190, 1.5, 0.35, "granite"),  # White Mountain
    (1720, 150, 220, 2.6, 0.3, "granite"),   # Mount Conness, a broad block
    (2000, 162, 250, 1.7, 0.15, "red"),      # Mount Dana, a big rounded hulk
    (2230, 146, 210, 1.9, 0.15, "red"),      # Mount Gibbs
]


def _hash(*v: int) -> float:
    h = 2166136261
    for x in v:
        h = ((h ^ (x & 0xFFFFFFFF)) * 16777619) & 0xFFFFFFFF
    h ^= h >> 13
    h = (h * 1274126177) & 0xFFFFFFFF
    return (h & 0xFFFFFF) / float(0x1000000)


def _noise(x: float, sd: int) -> float:
    """Smooth 1-D value noise, 0..1."""
    i = math.floor(x)
    f = x - i
    f = f * f * (3 - 2 * f)
    return _hash(i, sd) * (1 - f) + _hash(i + 1, sd) * f


def _peak_height(p, x: float) -> float:
    cx, ht, hw, sharp, jag, _ = p
    d = abs(x - cx) / hw
    if d >= 1.0:
        return 0.0
    v = max(0.0, 1.0 - d ** sharp)
    # teeth along the crest, most near the top
    teeth = (_noise(x / 6.0, int(cx)) - 0.5) * 2.0 * jag * 10.0 * v
    rough = (_noise(x / 23.0, int(cx) + 1) - 0.5) * 8.0 * v
    return ht * v + teeth + rough


def far_profile() -> tuple[np.ndarray, np.ndarray]:
    """The skyline's height per column and which peak owns it."""
    tops = np.zeros(W, np.float32)
    owner = np.full(W, -1, np.int32)
    for x in range(W):
        best, who = 74.0 + (_noise(x / 40.0, 3) - 0.5) * 16.0, -1
        for i, p in enumerate(PEAKS):
            h = _peak_height(p, x)
            if h > best:
                best, who = h, i
        tops[x] = best
        owner[x] = who
    return tops, owner


def _vnoise(w: int, h: int, cx: float, cy: float, seed: int) -> np.ndarray:
    """Smooth 2-D value noise 0..1, its bumps about cx across and cy tall."""
    rng = np.random.default_rng(seed)
    gw, gh = int(w / cx) + 3, int(h / cy) + 3
    g = rng.random((gh, gw)).astype(np.float32)
    x, y = np.arange(w) / cx, np.arange(h) / cy
    ix, iy = x.astype(int), y.astype(int)
    fx, fy = (x - ix).astype(np.float32), (y - iy).astype(np.float32)[:, None]
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a, b = g[iy][:, ix], g[iy][:, ix + 1]
    c, d = g[iy + 1][:, ix], g[iy + 1][:, ix + 1]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def _line(w: int, cx: float, seed: int) -> np.ndarray:
    return _vnoise(w, 1, cx, 1.0, seed)[0]


def _conifer(rgb: np.ndarray, x: int, base: int, tall: int, half: int, cols, snow=None) -> None:
    """One fir or lodgepole: tiers of boughs, lit on the left, to a sharp tip."""
    dark, body, lit, tip = cols
    H, W = rgb.shape[:2]
    top = base - tall
    tier = max(3, tall // 6)
    for y in range(max(0, top), H):
        k = y - top
        t = min(1.0, k / max(tall, 1))
        r = int(round(half * t * (0.55 + 0.45 * ((k % tier) + 1) / tier)))
        x0, x1 = max(0, x - r), min(W, x + r + 1)
        if x0 >= x1:
            continue
        rgb[y, x0:x1] = body
        rgb[y, x0:max(x0, min(x1, x - r // 3))] = lit
        rgb[y, max(x0, min(x1, x + (r + 1) // 2)):x1] = dark
        if k % tier == 0 and r > 1:
            rgb[y, x0:x1] = dark
        elif k % tier == tier - 1 and r > 1:
            rgb[y, x0] = tip
            if snow is not None:
                rgb[y, x0:x1 - r // 2] = snow
    if 0 <= top < H and 0 <= x < W:
        rgb[top, x] = tip if snow is None else snow


def paint(winter: bool) -> Image.Image:
    """The picture at full size, one pixel a game pixel. W, H and PEAKS are in
    half-size units (the map's width over two)."""
    w, h = W * 2, H * 2
    rgb = np.zeros((h, w, 3), np.uint8)
    yy, xx = np.mgrid[0:h, 0:w]
    # the sky: clean bands from the high blue down to the pale horizon, each
    # edge a little uneven
    bands = len(SKY_BANDS)
    wave = (_line(w, 90, 1) - 0.5) * 9.0
    t = np.clip(((yy + wave) / (h * 0.8) * (bands - 1)).astype(int), 0, bands - 1)
    t[0] = 0
    rgb[:] = np.array(SKY_BANDS, np.uint8)[t]

    # ---- the far peaks
    half_tops, half_owner = far_profile()
    owner = np.repeat(half_owner, 2)
    tops = np.interp(np.arange(w) / 2.0, np.arange(W), half_tops) * 2.0
    jag = np.array([PEAKS[o][4] if o >= 0 else 0.2 for o in owner])
    tops += ((_line(w, 7, 2) - 0.5) * 7.0 + (_line(w, 3, 3) - 0.5) * 2.5) * jag
    top = np.clip(h - np.round(tops), 0, h - 1).astype(int)
    rock = yy >= top[None, :]
    depth = yy - top[None, :]
    warp = (_vnoise(w, h, 18, 14, 4) - 0.5) * 14.0 + (_vnoise(w, h, 6, 5, 5) - 0.5) * 4.0
    lit = np.zeros((h, w), bool)
    snowfield = np.zeros((h, w), bool)
    red = np.zeros((h, w), bool)
    u = np.zeros((h, w), np.float32)
    low = owner < 0
    for i, pk in [(-1, None)] + list(enumerate(PEAKS)):
        cols = owner == i
        if not cols.any():
            continue
        cx = pk[0] * 2.0 if pk else 0.0
        ht = pk[1] * 2.0 if pk else 100.0
        ridge = cx + (yy - (h - ht)) * 0.35 + warp * 1.4
        side = xx < ridge
        m = cols[None, :] & rock
        lit[m] = side[m] if pk else (_vnoise(w, h, 70, 60, 12) > 0.45)[m]
        red[m] = bool(pk and pk[5] == "red")
        # fall lines run down and away from the ridge
        u[m] = np.where(side, xx + (yy - (h - ht)) * 0.75, xx - (yy - (h - ht)) * 0.75)[m]
    ui = np.clip(np.round(u + warp).astype(int) + 800, 0, w + 1599)
    broad = _line(w + 1600, 17, 6)[ui] + (_vnoise(w, h, 30, 22, 7) - 0.5) * 0.45
    fine = _line(w + 1600, 6, 8)[ui] + (_vnoise(w, h, 9, 12, 9) - 0.5) * 0.5
    dk = lambda c, f: tuple(int(v * f) for v in c)  # noqa: E731
    for tint, stone in ((~red, GRANITE), (red, RED)):
        m = rock & tint
        hi, mid = stone["lit"]
        s0, s1 = stone["shade"]
        a = m & lit
        rgb[a] = hi
        rgb[a & (broad > 0.56)] = mid
        rgb[a & (broad > 0.56) & (fine > 0.72)] = s0
        rgb[a & (fine < 0.2)] = RIM
        b = m & ~lit
        rgb[b] = s0
        rgb[b & (broad > 0.55)] = s1
        rgb[b & (broad < 0.3) & (fine < 0.3)] = mid
        rgb[b & (broad > 0.55) & (fine > 0.74)] = dk(s1, 0.86)
    # snow lying in the gullies, down the fall lines
    hts = np.array([PEAKS[o][1] * 2.0 if o >= 0 else 0.0 for o in owner])[None, :]
    gully = _line(w + 1600, 13, 11)[ui] + (fine - 0.5) * 0.25
    reach = hts * (0.6 if winter else 0.34) * (0.35 + 0.9 * gully) + (_vnoise(w, h, 5, 9, 13) - 0.5) * 14
    snowfield = rock & ~low[None, :] & (depth < reach) & (gully > (0.3 if winter else 0.72))
    if winter:
        snowfield |= rock & ~low[None, :] & (depth < 15 + (fine - 0.5) * 16)
    rgb[snowfield & lit] = SNOW["lit"]
    rgb[snowfield & ~lit] = SNOW["shade"]
    under = np.zeros_like(snowfield)
    under[2:] = snowfield[:-2]
    rgb[rock & under & ~snowfield] = SNOW["edge"]
    # air in front of the lower rock: three flat veils with uneven edges
    veil = np.clip((yy - (h - 224) + warp * 1.5) / 100.0, 0.0, 1.0)
    for step, lo in ((0.14, 0.2), (0.14, 0.5), (0.14, 0.8)):
        m = rock & (veil > lo)
        rgb[m] = (rgb[m] + (np.array(HAZE) - rgb[m]) * step).astype(np.uint8)
    cols_x = np.arange(w)
    rgb[top, cols_x] = np.where((winter & ~low)[:, None], SNOW["lit"], RIM)

    # ---- a far ridge in front of the peaks' feet: one hazy blue, lit on top
    ftop = h - np.round(140 + (_line(w, 110, 41) - 0.5) * 28 + (_line(w, 26, 42) - 0.5) * 8 + (_line(w, 4, 43) - 0.5) * 3).astype(int)
    far = yy >= ftop[None, :]
    rgb[far] = FAR["body"]
    rgb[far & (_vnoise(w, h, 34, 11, 44) > 0.6)] = dk(FAR["body"], 0.93)
    rgb[far & (yy < ftop[None, :] + 2)] = FAR["lit"]
    if winter:
        rgb[far & (yy < ftop[None, :] + 4)] = FAR["snow"]
        rgb[far & (_vnoise(w, h, 22, 4, 45) > 0.68)] = FAR["snow"]

    # ---- the middle ridge: granite domes standing out of the forest
    xs = np.arange(w)
    mtop = 120 + (_line(w, 140, 21) - 0.5) * 56 + (_line(w, 34, 22) - 0.5) * 16
    dome = np.maximum(0.0, 1.0 - np.abs(((xs + 280) % 760) - 380) / 140.0)
    size = np.array([_hash((int(x) + 280) // 760, 23) for x in xs])
    mtop += dome * dome * 44 * size
    mt = h - np.round(mtop).astype(int)
    mid_m = yy >= mt[None, :]
    rgb[mid_m] = MID["forest"][0]
    d = yy - mt[None, :]
    bare = mid_m & (d < ((dome - 0.25) * 58 * size)[None, :] + (_vnoise(w, h, 7, 7, 24) - 0.5) * 12)
    sunny = ((xs + 280) % 760 < 380 + 0)[None, :] & np.ones((h, 1), bool)
    rgb[bare & sunny] = MID["rock"][0]
    rgb[bare & ~sunny] = MID["rock"][1]
    sheet = (d + _vnoise(w, h, 40, 30, 25) * 14).astype(int) % 11 == 0
    rgb[bare & sheet & (_vnoise(w, h, 18, 8, 26) > 0.45)] = dk(MID["rock"][1], 0.85)
    rgb[bare & (d < 1)] = MID["snow"] if winter else RIM
    cols = (MID["forest"][0], MID["forest"][1], MID["forest"][2], MID["tip"])
    rng = np.random.default_rng(27)
    for row in range(8):
        x = int(rng.integers(0, 6))
        while x < w:
            base = mt[x] + 8 + row * 9 + int(rng.integers(-4, 5))
            if not (base < h and bare[min(base, h - 1), x]):
                _conifer(rgb, x, base, int(rng.integers(9, 18)), int(rng.integers(2, 5)), cols, MID["snow"] if winter and rng.random() < 0.55 else None)
            x += int(rng.integers(4, 9))

    # ---- the near forest: lodgepole crowns along the bottom
    near = (NEAR[0], NEAR[1], NEAR[2], NEAR[3])
    rgb[yy >= (h - np.round(26 + (_line(w, 40, 31) - 0.5) * 16).astype(int))[None, :]] = NEAR[0]
    for row, (lift, lo, hi) in enumerate(((44, 22, 40), (30, 20, 34), (14, 16, 28))):
        x = int(rng.integers(0, 8))
        swell = (_line(w, 120, 32 + row) - 0.5) * 30
        while x < w:
            tall = int(rng.integers(lo, hi))
            base = int(h - lift + tall * 0.45 - swell[x] * 0.5)
            _conifer(rgb, x, base, tall, max(3, tall // 5), near, SNOW["lit"] if winter and rng.random() < 0.3 else None)
            x += int(rng.integers(5, 12))
    return Image.fromarray(np.dstack([rgb, np.full((h, w), 255, np.uint8)]), "RGBA")


def main() -> None:
    for name, winter in (("skyline_summer", False), ("skyline_winter", True)):
        path = os.path.join(OUT, name + ".png")
        paint(winter).save(path, optimize=True)
        print("painted", os.path.relpath(path, ROOT))


if __name__ == "__main__":
    main()
