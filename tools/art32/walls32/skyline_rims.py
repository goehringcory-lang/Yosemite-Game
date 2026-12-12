#!/usr/bin/env python3
"""Gives the cliff bands of the areas outside the Valley a skyline.

The Valley's walls are painted from lidar, each with its real rim against the
sky. The areas built later (the lake basins, Little Yosemite Valley, the
canyons) got a stand-in: one band of cliff the full height of the picture
with a hedge of forest ruled straight along its top, the same everywhere, and
no sky. The lidar is out of reach from the cloud sessions, so this works on
the pictures themselves:

- the rim is lowered by a different amount in every column (each column of
  cliff slides down behind its own foot, which stays where it is, so the
  talus, the trees at the foot and the collision outline are unchanged), in
  swells, saddles and notches, and the sky shows above it, deep blue to a
  pale horizon, with a hazy forested ridge far behind;
- where a real landmark stands over the place, its silhouette rises out of
  the rim as bare granite, lit from the upper left, shaded on its far side,
  with the curving joints of an exfoliating dome or the broken teeth of a
  glacial horn, and a few trees on its gentler shoulders:
    Tenaya Lake             Polly Dome and Stately Pleasure Dome over the
                            north shore, Pywiack Dome at the lake's head
    Little Yosemite Valley  the round back of Half Dome with Sub Dome on its
                            shoulder, and Moraine Dome
  The shapes are from photographs and memory, not measured.

Only for a wall with nothing but woods past its top. Tuolumne Meadows' map
lies over the top of Cathedral Lakes' wall, so a sky there shows as a blue
band under Tuolumne's ground with its trees standing in it: Cathedral Peak
and the Echo Peaks (CATHEDRAL and ECHO below, drawn as horns) wait for
another way to show them, and Merced Lake's wall the same (Fletcher Creek
lies over its top). The other stand-in walls had steps in their foot that
this slide turned into blocks; since they were smoothed (redraw_wall.gd
smooth) Hetch Hetchy (with Hetch Hetchy Dome between Tueeulala and Wapama
Falls), the Grand Canyon of the Tuolumne, Glen Aulin, Pate Valley and
Ostrander Lake (Horse Ridge) have their rims too. After carving, a new
colour on a landmark is snapped to the nearest colour the wall already had
(the wall was regraded by rich_rock.py and wall_tone.py since).

Afterwards run tools/seams/wall_skies.py, which tells the edge woods how far
down the new sky runs.

Run once on the stand-in pictures (a picture whose top row is already sky is
left alone):

    python3 tools/art32/walls32/skyline_rims.py [region ids]
    python3 tools/art32/walls32/skyline_rims.py --out DIR [ids]   # to look first
    python3 tools/seams/wall_skies.py
    godot --headless --path . --import
"""
from __future__ import annotations

import os
import sys

import numpy as np
from PIL import Image, PngImagePlugin

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)
from ramps import RAMPS  # noqa: E402

DIR = os.path.join(ROOT, "assets", "sprites", "valley")


def _hex(h: str) -> tuple[int, int, int]:
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


GRANITE = np.array([_hex(h) for h in RAMPS["granite"]], np.int32)
SKY = np.array([_hex(h) for h in RAMPS["sky"]], np.uint8)
HAZE = np.array([_hex(h) for h in RAMPS["haze"]], np.uint8)
FOREST = np.array([_hex(h) for h in RAMPS["forest"]], np.uint8)

# Per wall picture: how far the rim comes down (art rows, of 2 screen pixels),
# and the landmarks standing on it: (centre x in picture pixels, height in art
# rows above the rim, kind, profile as (pixels from the centre, 0..1 of the
# height), how wide to draw the profile).
CATHEDRAL = [(-640, 0), (-500, .1), (-380, .26), (-270, .45), (-190, .58), (-168, .8), (-150, .6), (-100, .76),
             (-46, .94), (-14, 1.0), (8, .95), (30, .99), (58, .84), (130, .6), (240, .4), (390, .2), (560, .06), (680, 0)]
ECHO = [(-300, 0), (-240, .3), (-200, .62), (-178, .5), (-150, .86), (-120, .58), (-84, 1.0), (-52, .66), (-20, .9),
        (16, .6), (48, .8), (90, .5), (130, .68), (176, .36), (240, .14), (300, 0)]
POLLY = [(-820, 0), (-620, .22), (-400, .52), (-170, .84), (30, 1.0), (210, .93), (360, .72), (460, .62),
         (540, .66), (650, .5), (740, .2), (800, 0)]
PYWIACK = [(-230, 0), (-185, .36), (-125, .72), (-55, .94), (0, 1.0), (62, .92), (132, .64), (190, .3), (230, 0)]
HALF_DOME_BACK = [(-540, 0), (-470, .36), (-385, .68), (-250, .9), (-80, 1.0), (80, .97), (220, .84), (320, .66),
                  (385, .56), (440, .53), (500, .4), (560, .15), (600, 0)]
# Hetch Hetchy Dome over the north shore, west of Wapama Falls: a broad
# granite crown with a steep face toward the reservoir
HETCH_HETCHY_DOME = [(-520, 0), (-400, .3), (-260, .66), (-120, .9), (0, 1.0), (110, .95), (210, .8), (300, .5),
                     (380, .22), (440, 0)]
MORAINE = [(-340, 0), (-250, .4), (-130, .82), (0, 1.0), (140, .86), (260, .46), (340, 0)]

WALLS: dict[str, dict] = {
    "tenaya_lake": {"file": "tenaya_lake_wall.png", "rim": 60,
                    "masses": [(1560, 54, "dome", POLLY, 1.0), (2790, 40, "dome", PYWIACK, 0.9)]},
    "little_yosemite_valley": {"file": "little_yosemite_wall.png", "rim": 72,
                               "masses": [(720, 66, "dome", HALF_DOME_BACK, 0.9), (1640, 30, "dome", MORAINE, 1.0)]},
    # the stand-in walls smoothed since (tools/art32/walls32/redraw_wall.gd
    # smooth): their feet no longer step, so the slide keeps them whole
    "hetch_hetchy": {"file": "hetch_hetchy_wall.png", "rim": 50,
                     "masses": [(1900, 44, "dome", HETCH_HETCHY_DOME, 1.0)]},
    "grand_canyon_tuolumne": {"file": "grand_canyon_tuolumne_wall.png", "rim": 46, "masses": []},
    "pate_valley": {"file": "pate_valley_wall.png", "rim": 40, "masses": []},
    "ostrander_lake": {"file": "ostrander_lake_wall.png", "rim": 40, "masses": []},
    "glen_aulin": {"file": "glen_aulin_wall.png", "rim": 36, "masses": []},
}


def _hash(*v: int) -> float:
    h = 2166136261
    for x in v:
        h = ((h ^ (int(x) & 0xFFFFFFFF)) * 16777619) & 0xFFFFFFFF
    h ^= h >> 13
    h = (h * 1274126177) & 0xFFFFFFFF
    return (h & 0xFFFFFF) / float(0x1000000)


def _noise1(n: int, cell: float, seed: int) -> np.ndarray:
    """Smooth 1-D value noise, 0..1, for columns 0..n-1."""
    x = np.arange(n) / cell
    i = np.floor(x).astype(int)
    f = x - i
    f = f * f * (3 - 2 * f)
    table = np.array([_hash(k, seed) for k in range(int(i.max()) + 3)])
    return table[i] * (1 - f) + table[i + 1] * f


def _smooth(v: np.ndarray, r: int) -> np.ndarray:
    k = np.ones(2 * r + 1) / (2 * r + 1)
    return np.convolve(np.pad(v, r, mode="edge"), k, mode="valid")


def _is_rock(px: np.ndarray) -> np.ndarray:
    """Grey granite (not forest, lichen gold or talus shadow blue)."""
    r, g, b = px[..., 0].astype(int), px[..., 1].astype(int), px[..., 2].astype(int)
    return (np.abs(r - g) < 14) & (b - r < 26) & (b - r > -22) & (r > 52)


def _shift_tone(px: np.ndarray, steps: np.ndarray) -> np.ndarray:
    """Moves granite pixels along the walls' granite ramp by whole steps."""
    flat = px.reshape(-1, 3).astype(np.int32)
    d = ((flat[:, None, :] - GRANITE[None, :, :]) ** 2).sum(axis=2)
    idx = np.clip(d.argmin(axis=1) + steps.reshape(-1), 0, len(GRANITE) - 1)
    return GRANITE[idx].astype(np.uint8).reshape(px.shape)


def carve(name: str, cfg: dict, seed: int) -> Image.Image | None:
    path = os.path.join(DIR, cfg["file"])
    old = np.array(Image.open(path).convert("RGBA"))
    H, W = old.shape[:2]
    top_px = old[2, W // 2, :3].astype(int)
    if top_px[2] > top_px[1] and top_px[2] > 140:
        print(f"  {name}: already has a sky, left alone")
        return None
    a = old[::2, ::2]  # one sample per art pixel (the picture is 2x2 blocks, rounded)
    h, w = a.shape[:2]
    alpha = a[..., 3] > 0
    last = np.array([np.nonzero(c)[0].max() if c.any() else -1 for c in alpha.T])
    # The solid cliff's foot: where each column first shows the ground,
    # taken as the lowest of its neighbours and smoothed, so the scatter of
    # talus below it doesn't make each column slide by a different amount.
    solid = np.array([np.argmin(c) - 1 if not c.all() else h - 1 for c in alpha.T]).astype(float)
    pad = np.pad(solid, 8, mode="edge")
    foot = _smooth(np.array([pad[i:i + 17].min() for i in range(w)]), 6)
    # how deep the hedge along the top is, to know what to carry on the rim
    hedge = 12

    # ---- the rim: how many rows of sky stand over each column
    rim = cfg["rim"] * (0.72 + 0.56 * _noise1(w, 150.0, seed + 1)) + (_noise1(w, 31.0, seed + 2) - 0.5) * 12.0
    # a notch here and there, where a gully cuts the rim
    notch = _noise1(w, 47.0, seed + 3)
    rim += np.clip((notch - 0.72) * 60.0, 0.0, 12.0)
    t = rim.copy()
    kind = np.zeros(w, np.int8)  # 0 forested rim, 1 dome, 2 horn
    rise = np.zeros(w)
    xs = np.arange(w) * 2.0
    for cx, tall, shape, prof, wide in cfg["masses"]:
        px, py = zip(*prof)
        hgt = np.interp((xs - cx) / wide, px, py, left=0.0, right=0.0) * tall
        if shape == "horn":
            hgt += (hgt > 3) * ((_noise1(w, 3.0, seed + cx) - 0.5) * 3.0 + (_noise1(w, 9.0, seed + cx + 1) - 0.5) * 3.0)
        else:
            hgt += (hgt > 3) * (_noise1(w, 22.0, seed + cx) - 0.5) * 2.0
        # the landmark stands on a level shoulder of the rim, not on its bumps
        inside = hgt > 0.5
        level = float(np.median(rim[inside])) if inside.any() else 0.0
        mt = level - hgt
        better = inside & (mt < t)
        t = np.where(better, mt, t)
        rise = np.where(better, hgt, rise)
        kind = np.where(better & (hgt > 5), 1 if shape == "dome" else 2, kind)
    # leave room: some sky over the summit, cliff over the foot, and nothing
    # carved where the band is only a hedge over a gap (a trail or a creek)
    t = np.maximum(t, 5.0)
    whole = _smooth((foot > 64).astype(float), 40)
    whole = np.clip((whole - 0.75) * 4.0, 0.0, 1.0)
    t = _smooth(np.minimum(t, np.maximum(foot - 46.0, 0.0)) * whole, 2) if not cfg["masses"] else np.minimum(t, np.maximum(foot - 46.0, 0.0)) * whole
    t = np.rint(t).astype(int)
    kind = np.where(t < 2, 0, kind)

    # ---- slide each column down behind its foot
    out = np.zeros_like(a)
    yy = np.arange(h)
    keep_rows = 30 + (_noise1(w, 36.0, seed + 4) - 0.5) * 10
    for x in range(w):
        col = a[:, x]
        f = int(last[x])
        if f < 0:
            continue
        s = t[x]
        if s <= 0:
            out[:, x] = col
            continue
        pivot = min(max(int(foot[x] - keep_rows[x]), s + hedge), f + 1)  # from here down the column stays put
        src = np.where(yy < pivot, yy - s, yy)
        ok = (yy >= s) & (yy <= f)
        out[ok, x] = col[np.clip(src[ok], 0, h - 1)]
        if kind[x]:
            # bare rock to the skyline: the granite from under the hedge
            for k in range(hedge + 4):
                y = s + k
                if y < pivot:
                    sy = hedge + 6 + (k * 3 + int(_hash(x, k, seed + 5) * 3)) % 14
                    out[y, x, :3] = col[min(sy, h - 1), :3]

    # ---- light the landmarks: lit toward the upper left, shaded beyond the crest
    slope = np.gradient(_smooth(t.astype(float), 3))  # < 0: the skyline climbs to the right (a west face)
    yy2, xx2 = np.mgrid[0:h, 0:w]
    depth = yy2 - t[None, :]
    mass = (kind[None, :] > 0) & (depth >= 0) & (out[..., 3] > 0) & (depth < rise[None, :] + 26)
    rock = mass & _is_rock(out[..., :3])
    steps = np.zeros((h, w), np.int32)
    fade = np.clip(1.0 - depth / np.maximum(rise[None, :] + 26.0, 1.0), 0.0, 1.0)
    face = np.clip(-slope[None, :] * 2.2, -2.0, 2.0)
    steps += np.rint(face * fade * 1.4 + 0.9 * fade).astype(np.int32)  # bare rock in the sun is pale
    # an exfoliating dome: shells parallel to the skyline
    dome = rock & (kind[None, :] == 1)
    for off, sd in ((6, 11), (15, 12), (26, 13), (39, 14)):
        wob = np.rint((_noise1(w, 40.0, seed + sd) - 0.5) * 6.0).astype(int)
        on = _noise1(w, 14.0, seed + sd + 20) > 0.38
        line = dome & (depth == (off + wob)[None, :]) & on[None, :]
        steps[line] -= 3
        under = np.zeros_like(line)
        under[1:] = line[:-1]
        steps[under & dome] += 1
    # a horn: frost-riven, ribs and gullies down the fall line
    horn = rock & (kind[None, :] == 2)
    rib = np.array([_hash(x // 2, seed + 30) for x in range(w)])
    rib2 = np.array([[_hash(x // 2, y // 9, seed + 31) for x in range(w)] for y in range(0, h, 9)]).repeat(9, axis=0)[:h]
    steps[horn & (rib[None, :] > 0.74) & (rib2 > 0.35)] -= 2
    steps[horn & (rib[None, :] < 0.16) & (rib2 > 0.5)] += 1
    out[..., :3][rock] = _shift_tone(out[..., :3][rock], steps[rock])
    # the skyline's own dark edge
    crest = np.zeros((h, w), bool)
    cx_ = np.arange(w)
    ok = (kind > 0) & (t < h)
    crest[t[ok], cx_[ok]] = True
    out[..., :3][crest & (out[..., 3] > 0)] = GRANITE[3]
    # a few trees on the gentler shoulders
    for x in range(2, w - 2):
        if kind[x] and abs(slope[x]) < 0.55 and _hash(x, seed + 40) < (0.05 if kind[x] == 2 else 0.11) and rise[x] > 6:
            tall = 4 + int(_hash(x, seed + 41) * 4)
            base = t[x] + 1 + int(_hash(x, seed + 42) * min(rise[x], 18))
            for k in range(tall):
                half = (k + 1) // 3
                y = base - tall + k
                for dx in range(-half, half + 1):
                    if 0 <= y < h and out[y, x + dx, 3] > 0 and y >= t[x + dx]:
                        out[y, x + dx, :3] = FOREST[4 if dx < 0 else 2]

    # ---- the sky, and a hazy ridge far behind the rim
    sky = np.zeros((h, w), bool)
    sky[yy2 < t[None, :]] = True
    sky &= t[None, :] > 0
    span = max(int(t.max()), 1)
    g = np.clip(yy2 / (span * 1.1), 0.0, 1.0) * 5.4 + 2.0  # ramp steps 2 (overhead) .. 7 (the horizon)
    dith = ((xx2 & 1) * 2 + (yy2 & 1)) / 4.0 + 0.125
    si = np.clip(np.floor(g + dith * 0.9), 0, len(SKY) - 1).astype(int)
    far = rim - 9.0 - _noise1(w, 110.0, seed + 50) * 16.0 - _noise1(w, 23.0, seed + 51) * 5.0
    far2 = rim - 2.0 - _noise1(w, 70.0, seed + 52) * 11.0 - _noise1(w, 13.0, seed + 53) * 3.0
    rgb = SKY[si]
    r1 = sky & (yy2 >= far[None, :])
    rgb[r1] = HAZE[np.where((yy2 - far[None, :] < 2), 6, 5)[r1]]
    r2 = sky & (yy2 >= far2[None, :])
    rgb[r2] = HAZE[np.where((yy2 - far2[None, :] < 2), 4, np.where(((xx2 // 2 + yy2) % 5 == 0), 2, 3))[r2]]
    out[..., :3][sky] = rgb[sky]
    out[..., 3][sky] = 255

    big = out.repeat(2, axis=0).repeat(2, axis=1)[:H, :W]
    # keep the picture's own rounded pixels wherever nothing moved
    same = (t.repeat(2)[:W] <= 0)
    big[:, same] = old[:, same]
    return Image.fromarray(big, "RGBA")


def snap_to_wall(im: Image.Image, wall: np.ndarray) -> Image.Image:
    """Moves every colour the carving brought in (landmark granite, trees
    from the house ramps) to the nearest one the wall already has, sky and
    haze aside: the walls were regraded (rich_rock.py, wall_tone.py) after
    the ramps were written, so the ramps' own greys stand out on them."""
    out = np.array(im.convert("RGBA"))
    keep = {tuple(c) for c in np.concatenate([SKY, HAZE])}
    pal = np.unique(wall[wall[..., 3] > 0][:, :3], axis=0).astype(float)
    known = {tuple(c) for c in pal.astype(int)}

    def lab(c: np.ndarray) -> np.ndarray:
        c = np.asarray(c, float)
        return np.stack([0.3 * c[..., 0] + 0.59 * c[..., 1] + 0.11 * c[..., 2],
                         (c[..., 0] - c[..., 1]) * 0.5, (c[..., 2] - c[..., 1]) * 0.5], -1)

    pl = lab(pal)
    flat = out.reshape(-1, 4)
    cols = np.unique(flat[flat[:, 3] > 0][:, :3], axis=0)
    for c in cols:
        t = tuple(int(v) for v in c)
        if t in known or t in keep:
            continue
        d = ((pl - lab(c)) ** 2 * np.array([2.0, 1.0, 1.0])).sum(axis=1)
        hit = (flat[:, :3] == c).all(axis=1) & (flat[:, 3] > 0)
        flat[hit, :3] = pal[d.argmin()].astype(np.uint8)
    return Image.fromarray(flat.reshape(out.shape), "RGBA")


def main() -> None:
    args = sys.argv[1:]
    out_dir = None
    if "--out" in args:
        i = args.index("--out")
        out_dir = args[i + 1]
        del args[i:i + 2]
        os.makedirs(out_dir, exist_ok=True)
    for name, cfg in WALLS.items():
        if args and name not in args:
            continue
        seed = sum(ord(c) * (i + 3) for i, c in enumerate(name)) * 131
        im = carve(name, cfg, seed)
        if im is None:
            continue
        src = Image.open(os.path.join(DIR, cfg["file"]))
        src.load()
        im = snap_to_wall(im, np.array(src.convert("RGBA")))
        info = PngImagePlugin.PngInfo()
        for k, v in src.text.items():
            info.add_text(k, v)
        path = os.path.join(out_dir or DIR, cfg["file"])
        im.save(path, pnginfo=info)
        print("carved", os.path.relpath(path, ROOT) if not out_dir else path)


if __name__ == "__main__":
    main()
