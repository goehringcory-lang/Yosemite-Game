#!/usr/bin/env python3
"""Repaints at full size the drops, side walls and stonework that were painted
at half size and doubled: one picture pixel is one game pixel. (The far views
past the drops are tools/vistas/overlooks.py's.)

The composition stays (the same rivers, ridges, cliffs and stones in the same
places, read from the picture as it was at BASE); everything on top of it is
painted new at 1 px:

- the dithered fields settle into flat tones, and their edges are re-cut
  ragged at 1 px (rock breaks in blocks, forest in crowns);
- forest is painted as single conifers, lit on the left;
- rock gets joints with a lit lower lip, ledges, grain, and a lit edge
  wherever a paler face stands over a darker one;
- water gets thin glints along the current, sky stays in clean flat bands.

    python3 tools/art32/views32.py [--out DIR] [path under assets/sprites ...]

With no paths it repaints every picture in FILES. Needs Pillow, numpy, scipy.
"""
from __future__ import annotations

import io
import os
import subprocess
import sys
import zlib

import numpy as np
from PIL import Image
from scipy import ndimage as ndi
from scipy.spatial import cKDTree

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
BASE = "5451641b"
S = "assets/sprites/"
FILES = [
    "north_rim/eagle_peak_drop", "north_rim/north_dome_drop", "north_rim/yosemite_point_drop",
    "north_rim/falls_trail_walls", "north_rim/lost_arrow",
    "glacier/view_below", "glacier/union_point_view", "glacier/dewey_point_view",
    "glacier/illilouette_view", "glacier/rim_wall_h", "glacier/rim_wall_v",
    "clouds_rest/clouds_rest_view",
    "valley/tunnel_view_below", "valley/hetch_hetchy_below", "valley/hetch_hetchy_gorge",
    "valley/hetch_hetchy_entrance", "valley/hetch_hetchy_tunnel_roof",
    "echo_creek/bunnell_point", "echo_creek/matthes_south", "lyell/potter_point",
    "sunrise_lakes/sunrise_mountain", "buildings/crow_overhang",
    "lamon/leaching_basin", "tioga/road_wall", "tioga/tailings",
    "ahwahnee/garden_wall_h", "ahwahnee/garden_wall_pillar", "ahwahnee/garden_wall_v",
    "curry/curry_wall", "curry/seasons/curry_wall_snow", "valley/seasons/housekeeping_wall_snow",
]
SKY, FOREST, ROCK, WATER, SNOW = range(5)


def original(rel: str) -> np.ndarray:
    data = subprocess.check_output(["git", "show", f"{BASE}:{S}{rel}.png"], cwd=ROOT)
    return np.array(Image.open(io.BytesIO(data)).convert("RGBA"))


def noise(h: int, w: int, cx: float, cy: float, rng) -> np.ndarray:
    """Smooth noise -1..1, bumps about cx by cy pixels."""
    g = rng.random((int(h / cy) + 3, int(w / cx) + 3)).astype(np.float32) * 2 - 1
    x, y = np.arange(w, dtype=np.float32) / cx, np.arange(h, dtype=np.float32) / cy
    ix, iy = x.astype(int), y.astype(int)
    fx, fy = x - ix, (y - iy)[:, None]
    a, b = g[iy][:, ix], g[iy][:, ix + 1]
    c, d = g[iy + 1][:, ix], g[iy + 1][:, ix + 1]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def undither(rgb: np.ndarray) -> np.ndarray:
    """Checkers and stipples of any contrast (haze, soft edges): a pixel
    that differs from all four of its neighbours in a repeating
    pattern marks a dithered patch, and the patch takes the local mix."""
    pad = np.pad(rgb, ((2, 2), (2, 2), (0, 0)), mode="edge")
    h, w = rgb.shape[:2]

    def like(offsets):
        return sum((np.abs(pad[2 + dy:2 + dy + h, 2 + dx:2 + dx + w] - rgb).sum(axis=2) <= 24).astype(np.int32)
                   for dy, dx in offsets)

    alone = like(((0, 1), (0, -1), (1, 0), (-1, 0))) == 0
    again = like(((1, 1), (1, -1), (-1, 1), (-1, -1))) >= 3
    again |= like(((0, 2), (0, -2), (2, 0), (-2, 0))) >= 3
    zone = ndi.uniform_filter((alone & again).astype(np.float32), 7) > 0.1
    mix = ndi.uniform_filter(rgb, size=(4, 4, 1))
    return np.where(zone[..., None], mix, rgb)


def settle(small: np.ndarray) -> np.ndarray:
    """The half-size picture with its dithering gone: a checker's two tones
    become their mean tone wherever neighbours differ only a little."""
    out = small.copy()
    rgb = small[..., :3].astype(np.float32)
    rgb = undither(rgb)
    total = np.zeros_like(rgb)
    count = np.zeros(rgb.shape[:2], np.float32)
    pad = np.pad(rgb, ((1, 1), (1, 1), (0, 0)), mode="edge")
    h, w = rgb.shape[:2]
    for dy in (0, 1, 2):
        for dx in (0, 1, 2):
            n = pad[dy:dy + h, dx:dx + w]
            close = np.abs(n - rgb).sum(axis=2) < 48
            total += n * close[..., None]
            count += close
    mean = total / count[..., None]
    # in steps of 6 so fields stay flat
    out[..., :3] = np.clip(np.round(mean / 6.0) * 6, 0, 255).astype(np.uint8)
    return out


def kinds(rgb: np.ndarray) -> np.ndarray:
    r, g, b = (rgb[..., i].astype(np.int32) for i in range(3))
    lum = (r * 3 + g * 6 + b) // 10
    k = np.full(r.shape, ROCK, np.uint8)
    k[(g > r + 14) & (g >= b - 8)] = FOREST
    k[(b > r + 40) & (b >= g - 4) & (g > r + 14)] = WATER
    k[(b > r + 40) & (b > g + 10) & (lum > 110)] = SKY
    k[(lum > 205) & (b >= r - 6)] = SNOW
    return k


def scale(c: np.ndarray, f) -> np.ndarray:
    return np.clip(c.astype(np.float32) * f, 0, 255).astype(np.uint8)


def shifted(a: np.ndarray, dy: int, dx: int) -> np.ndarray:
    return ndi.shift(a, (dy, dx) + (0,) * (a.ndim - 2), order=0, mode="nearest")


def conifers(rgb, woods, rng) -> None:
    """Single trees wherever there is forest: crowns lit on the left, packed
    in rows from the back, each in the tones of the ground it stands on."""
    h, w = woods.shape
    n = int(woods.sum() / 20)
    if not n:
        return
    ys, xs = np.nonzero(woods)
    pick = rng.integers(0, len(ys), n)
    order = np.argsort(ys[pick])
    under = rgb.copy()
    big = noise(h, w, 90, 70, rng)
    for y, x in zip(ys[pick][order], xs[pick][order]):
        tall = int(np.clip(6 + big[y, x] * 4 + rng.integers(-1, 4), 4, 12))
        half = max(1, tall // 4)
        col = under[y, x]
        lit, body, dark, tip = scale(col, 1.16), scale(col, 0.93), scale(col, 0.70), scale(col, (1.34, 1.3, 1.1))
        for k in range(tall):
            yy = y - tall + 1 + k
            if yy < 0:
                continue
            r = int(round(half * (k + 1) / tall + (0.6 if k % 3 == 2 else 0)))
            x0, x1 = max(0, x - r), min(w, x + r + 1)
            rgb[yy, x0:x1] = body
            rgb[yy, x0:x] = lit
            rgb[yy, min(x + 1, x1):x1] = dark
            if k == 0 and x < w:
                rgb[yy, x] = tip
        if y + 1 < h:
            rgb[y + 1, max(0, x - half + 1):min(w, x + half + 3)] = scale(col, 0.6)


def stonework(rgb, rock, rng) -> None:
    """Joints, ledges and grain on the rock."""
    h, w = rock.shape
    area = int(rock.sum())
    if not area:
        return
    pts = np.argwhere(rock)
    base = rgb.copy()
    # weathering: broad drifts a shade lighter or darker, with 1 px edges
    drift = noise(h, w, 11, 19, rng) + noise(h, w, 4, 6, rng) * 0.45
    for m, f in ((rock & (drift > 0.55), 1.07), (rock & (drift < -0.55), 0.92)):
        rgb[m] = scale(base[m], f)
    base = rgb.copy()
    # joints: near plumb, broken, lit on the right lip
    for _ in range(area // 700 + 1):
        y, x = pts[rng.integers(len(pts))].astype(float)
        lean = rng.normal(0, 0.25)
        for _ in range(int(rng.integers(5, 26))):
            x += lean + rng.normal(0, 0.3)
            y += 1
            xi, yi = int(x), int(y)
            if not (0 <= yi < h and 0 <= xi < w - 1 and rock[yi, xi]):
                break
            rgb[yi, xi] = scale(base[yi, xi], 0.76)
            rgb[yi, xi + 1] = scale(base[yi, xi + 1], 1.12)
    # ledges: short shelves, lit on top and shaded under
    for _ in range(area // 900 + 1):
        y, x = pts[rng.integers(len(pts))]
        length = int(rng.integers(4, 16))
        for i in range(length):
            xi = x + i
            yi = y + (i // 6)
            if 0 <= yi < h - 1 and xi < w and rock[yi, xi] and rock[yi + 1, xi]:
                rgb[yi, xi] = scale(base[yi, xi], 1.09)
                rgb[yi + 1, xi] = scale(base[yi + 1, xi], 0.8)
    # grain: short flecks
    g = rng.random((h, w))
    for lo, f in ((0.0, 0.89), (0.5, 1.06)):
        m = rock & (g >= lo) & (g < lo + 0.009)
        m |= shifted(m, 0, 1) & rock
        rgb[m] = scale(rgb[m], f)


def glints(rgb, water, rng) -> None:
    h, w = water.shape
    pts = np.argwhere(water)
    for _ in range(len(pts) // 260 + 1 if len(pts) else 0):
        y, x = pts[rng.integers(len(pts))]
        length = int(rng.integers(3, 11))
        run = water[y, x:x + length]
        rgb[y, x:x + len(run)][run] = scale(rgb[y, x], 1.22 if rng.random() < 0.65 else 0.86)


def epx(a: np.ndarray) -> np.ndarray:
    """Twice the size with stair steps cut into true 1 px diagonals."""
    p = np.pad(a, ((1, 1), (1, 1), (0, 0)), mode="edge")
    e = p[1:-1, 1:-1]
    up, down, left, right = p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]

    def same(x, y):
        return (x == y).all(axis=2)

    out = np.repeat(np.repeat(e, 2, axis=0), 2, axis=1)
    for oy, ox, v, h_, ov, oh in ((0, 0, up, left, down, right), (0, 1, up, right, down, left),
                                  (1, 0, down, left, up, right), (1, 1, down, right, up, left)):
        m = same(v, h_) & ~same(v, oh) & ~same(h_, ov)
        out[oy::2, ox::2][m] = v[m]
    return out


def paint_prop(rel: str) -> np.ndarray:
    """Built stone, snow and small props: their shapes stay crisp, and each
    face gets 1 px arrises, chips and grain."""
    a = original(rel)
    rng = np.random.default_rng(zlib.crc32(rel.encode()))
    small = a[::2, ::2].copy()
    small[small[..., 3] == 0] = 0
    clean = settle(small)
    out = epx(clean)[:a.shape[0], :a.shape[1]].copy()
    plain = np.repeat(np.repeat(clean, 2, axis=0), 2, axis=1)[:a.shape[0], :a.shape[1]]
    # lettering keeps its square strokes: diagonal cuts turn an H into an M
    cream = np.zeros(out.shape[:2], bool)
    if "entrance" in rel:
        text = (plain[..., 0] > 225) & (plain[..., 2] > 170)
        cream = ndi.binary_dilation(text, iterations=2)
        out[cream] = plain[cream]
    h, w = out.shape[:2]
    solid = out[..., 3] > 0
    rgb = out[..., :3].copy()
    base = rgb.copy()
    lum = base.astype(np.int32) @ np.array([3, 6, 1]) // 10
    face = solid & (lum > 60) & ~cream
    snow = "snow" in rel
    # lit upper arris and shaded lower one wherever a face meets darker
    # mortar, outline or air
    top = face & ((lum - shifted(lum, 1, 0) > 20) | ~shifted(solid, 1, 0))
    foot = face & ((lum - shifted(lum, -1, 0) > 20) | ~shifted(solid, -1, 0))
    rgb[top] = scale(base[top], 1.1)
    rgb[foot] = scale(base[foot], 0.83)
    drift = noise(h, w, 5, 3, rng)
    for m, f in ((face & (drift > 0.4), 1.04 if snow else 1.07), (face & (drift < -0.4), 0.95 if snow else 0.9)):
        rgb[m] = scale(rgb[m], f)
    g = rng.random((h, w))
    for lo, f, n in ((0.0, 0.95 if snow else 0.82, 0.03), (0.5, 1.04 if snow else 1.14, 0.025)):
        m = face & (g >= lo) & (g < lo + n)
        rgb[m] = scale(rgb[m], f)
    # chips out of the edges of the stones
    if not snow:
        chip = face & (top | foot) & (rng.random((h, w)) < 0.12)
        rgb[chip] = scale(rgb[chip], 0.72)
    out[..., :3] = rgb
    out[~solid] = 0
    return out


HAZE = (35, 86, 121)
# The rim of a drop: the tops of its blocks (joint, weathered, plain, bright),
# the rock turning away under them into shade, and the line where the air
# starts.
LIP = ((112, 108, 112), (170, 165, 158), (199, 192, 178), (224, 217, 200))
TURN = ((134, 131, 138), (108, 107, 120), (84, 86, 105))
EDGE = (62, 65, 88)
# A face seen from in front, from its lit lip down into the haze.
FACE = ((188, 182, 171), (166, 161, 155), (143, 140, 142), (119, 118, 128), (94, 95, 111))
AIR = (136, 158, 182)
# How thick the mist lies next the rim, in steps out from it. It is told to
# the vista shader in the marker's alpha: 255 is clear air, and each step
# under it hides that much more of the view (vista.gdshader's "mist").
MIST = (0.62, 0.52, 0.42, 0.33, 0.24, 0.16, 0.08)
MIST_STEP = 15.0
# How far down the face of a rim seen from in front shows.
FACE_DEEP = 52


def blocks(where: np.ndarray, size: float, rng) -> tuple[np.ndarray, int]:
    """Breaks the pixels of [where] into angular blocks about size px across:
    the number of the block each is in (-1 outside), and how many there are."""
    ys, xs = np.nonzero(where)
    ids = np.full(where.shape, -1)
    if not len(ys):
        return ids, 0
    pick = rng.integers(0, len(ys), max(1, int(len(ys) / size ** 2)))
    seeds = np.stack([ys[pick], xs[pick]], axis=1) + rng.random((len(pick), 2))
    ids[ys, xs] = cKDTree(seeds).query(np.stack([ys, xs], axis=1), workers=1)[1]
    return ids, len(pick)


def paint_face(out: np.ndarray, front: np.ndarray, run: np.ndarray, rng) -> None:
    """The cliff under a rim whose land stands over the drop: upright blocks,
    lit on their left edges, broken across, going off into the haze."""
    h, w = front.shape
    ids, x = np.zeros(w, int), 0
    while x < w:
        step = int(rng.integers(6, 18))
        ids[x:x + step] = ids[x - 1] + 1 if x else 0
        x += step
    n = ids[-1] + 1
    deep = (FACE_DEEP + rng.integers(-14, 15, n))[ids] + np.round(noise(1, w, 5, 1, rng)[0] * 4).astype(int)
    front &= run <= deep[None, :]
    t = run / np.maximum(deep[None, :], 1)
    k = np.clip((t * 3.0 + rng.integers(0, 3, n)[ids][None, :] * 0.6 + noise(h, w, 3.5, 5, rng) * 0.35).astype(int), 0, 4)
    out[front, :3] = np.array(FACE, np.uint8)[k][front]
    out[front, 3] = 255
    side = np.zeros(w, bool)
    side[1:] = ids[1:] != ids[:-1]
    side = side[None, :] & front
    out[side, :3] = FACE[4]
    lit = shifted(side, 0, 1) & front
    out[lit, :3] = scale(out[lit, :3], 1.13)
    for i in range(n):
        for _ in range(int(rng.integers(1, 4))):
            crack = front & (run == int(rng.integers(9, FACE_DEEP))) & (ids == i)[None, :]
            out[crack, :3] = FACE[4]
            crack = shifted(crack, 1, 0) & front
            out[crack, :3] = scale(out[crack, :3], 1.12)
    for f, c in ((0.62, 0.25), (0.76, 0.5), (0.9, 0.75)):
        m = front & (t > f)
        out[m, :3] = np.round(out[m, :3] * (1 - c) + np.array(AIR) * c).astype(np.uint8)


def paint_drop(rel: str, a: np.ndarray) -> np.ndarray:
    """The sheet past an overlook's rim: the vista shader shows the painting
    through every HAZE pixel, so those must stay that exact colour (their
    alpha says how much mist hangs there). Painted on it: a lip of broken
    granite and its turn into shade, narrow where the drop is beyond the rim;
    and where the land stands over the drop (it is up the screen) the cliff's
    own face going down into the mist."""
    rng = np.random.default_rng(zlib.crc32(rel.encode()))
    ys, xs = np.nonzero(a[..., 3])
    y0, x0 = max(ys.min() - 8, 0), max(xs.min() - 8, 0)
    box = (slice(y0, ys.max() + 9), slice(x0, xs.max() + 9))
    whole = np.zeros_like(a)
    a = a[box]
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    wx = np.round(noise(h, w, 7, 5, rng) * 2.2).astype(int)
    wy = np.round(noise(h, w, 9, 6, rng) * 2.4).astype(int)
    solid = a[np.clip(yy + wy, 0, h - 1), np.clip(xx + wx, 0, w - 1), 3] > 0
    out = np.zeros_like(a)
    out[solid] = (*HAZE, 255)
    d = ndi.distance_transform_edt(solid)
    near = solid & (d < 34)
    ids, n = blocks(near, 15.0, rng)
    wide = np.append(5.0 + rng.random(n) ** 1.4 * 8.0, 0.0)[ids]
    turn = wide + np.append(3.5 + rng.random(n) * 5.0, 0.0)[ids]
    lip = near & (d <= wide)
    # (no slivers of a far block left hanging in the air)
    rock = ndi.binary_opening(near & (d <= turn) | ~solid, np.ones((4, 4), bool)) & solid | near & (d <= 4)
    lip &= rock
    # how far straight down from the land above: under it stands the face
    run = yy - np.maximum.accumulate(np.where(solid, -10 ** 6, yy), axis=0)
    front = solid & (run < FACE_DEEP + 20) & ndi.binary_opening(solid & (run < FACE_DEEP + 20) & (run > 14), np.ones((9, 9), bool))
    front = solid & (run < FACE_DEEP + 20) & np.maximum.accumulate(front[::-1], axis=0)[::-1] if front.any() else front
    if front.any():
        paint_face(out, front, run, rng)
    # the mist, from the rock's own outer edge: ragged steps of it, lying
    # further out in some places than in others
    off = ndi.distance_transform_edt(solid & ~rock & ~front)
    lie = np.clip(0.95 + noise(h, w, 130, 90, rng) * 0.6 + noise(h, w, 44, 30, rng) * 0.25, 0.4, 1.7)
    level = (off + noise(h, w, 22, 9, rng) * 7 + noise(h, w, 6, 4, rng) * 2.5) / (MIST_STEP * lie)
    thick = np.array((*MIST, 0.0))[np.clip(level.astype(int), 0, len(MIST))]
    air = solid & ~front
    out[air, 3] = np.round(255 * (1.0 - thick * 0.5)).astype(np.uint8)[air]

    def lay(m: np.ndarray, col) -> None:
        out[m, :3] = col
        out[m, 3] = 255

    lay(solid & ~front & ~rock & ndi.binary_dilation(rock), EDGE)
    tone = np.append(rng.random(n), 0.0)[ids]
    turning = rock & ~front
    lay(turning, TURN[1])
    lay(turning & (tone > 0.66), TURN[0])
    lay(turning & (tone < 0.3), TURN[2])
    lay(turning & (d > turn - 1.5), TURN[2])
    grain = noise(h, w, 5, 3.5, rng)
    lay(lip, LIP[2])
    lay(lip & (tone > 0.6) & (grain > -0.5), LIP[3])
    lay(lip & ((tone < 0.25) | (grain < -0.62)), LIP[1])
    # the joints between the blocks, each with its lit edge below and right
    joint = lip & ((shifted(ids, 0, 1) != ids) | (shifted(ids, 1, 0) != ids)) & (shifted(ids, 0, 1) >= 0) & (shifted(ids, 1, 0) >= 0)
    lay(joint, LIP[0])
    lay(lip & ~joint & (shifted(joint, 0, 1) | shifted(joint, 1, 0)), LIP[3])
    whole[box] = out
    return whole


# Where two overlooks' sheets lie over each other at an open seam: the sheet
# whose rim gives way, the other one, where that one lies on it, and how far
# above it the rim bends across to meet it. Over the overlap the first is the
# second, so the rim is one line whichever lies on top.
MEETS = {"glacier/view_below": ("glacier/illilouette_view", (2496, 2368), 110)}
MEET_UNDER = 160


def meet(rel: str, a: np.ndarray) -> np.ndarray:
    """The sheet's drop, with its left rim bent to meet the next one's, and
    the next one's drop under it for as far as the mist off that rim reaches."""
    other, (ox, oy), bend = MEETS[rel]
    b = original(other)
    a = a.copy()
    theirs = ox + int(np.nonzero(b[:12, :, 3].min(axis=0))[0].min())
    for y in range(oy - bend, oy):
        ours = int(np.nonzero(a[y, :, 3])[0].max(initial=0)) and int(np.nonzero(a[y, ox:, 3])[0].min()) + ox
        t = (y - oy + bend) / bend
        t = t * t * (3.0 - 2.0 * t)
        a[y, ox:int(round(ours + max(theirs - ours, 0) * t))] = 0
    wide = min(a.shape[1] - ox, b.shape[1])
    a[oy:, ox:ox + wide] = b[:a.shape[0] - oy, :wide]
    under = np.zeros((MEET_UNDER,) + a.shape[1:], a.dtype)
    under[:, ox:ox + wide] = b[a.shape[0] - oy:a.shape[0] - oy + MEET_UNDER, :wide]
    return np.concatenate([a, under])


PROPS = ("garden_wall", "road_wall", "rim_wall", "tailings", "leaching_basin", "hetch_hetchy_entrance")


def paint(rel: str) -> np.ndarray:
    if any(k in rel for k in PROPS):
        return paint_prop(rel)
    a = original(rel)
    h, w = a.shape[:2]
    if ((a[..., :3] == HAZE).all(axis=2) & (a[..., 3] > 0)).mean() > 0.01:
        if rel not in MEETS:
            return paint_drop(rel, a)
        out = paint_drop(rel, meet(rel, a))[:h]
        other, (ox, oy), _bend = MEETS[rel]
        there = paint(other)[:h - oy, :w - ox]
        ours = out[oy:, ox:ox + there.shape[1]]
        # its rim, and the mist passing from ours into its own
        air = (there[..., :3] == HAZE).all(axis=2) & (ours[..., :3] == HAZE).all(axis=2) & (there[..., 3] > 0) & (ours[..., 3] > 0)
        t = (np.arange(h - oy) / (h - oy))[:, None]
        mist = np.round(ours[..., 3] * (1 - t) + there[..., 3] * t).astype(np.uint8)
        ours[:] = there
        ours[..., 3] = np.where(air, mist, there[..., 3])
        return out
    rng = np.random.default_rng(zlib.crc32(rel.encode()))
    small = settle(a[::2, ::2])
    sk = kinds(small[..., :3])
    # sample the old picture through a fine wobble, so every edge is re-cut
    # ragged at 1 px: crowns round the forest, blocks on the rock
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    wx = noise(h, w, 3.2, 3.2, rng) * 2.6 + noise(h, w, 1.6, 1.6, rng) * 0.9
    wy = noise(h, w, 3.2, 3.2, rng) * 2.2 + noise(h, w, 1.6, 1.6, rng) * 0.8
    if min(h, w) < 70:
        wx, wy = wx * 0.4, wy * 0.4
    ky = np.clip(((yy + wy) // 2).astype(int), 0, small.shape[0] - 1)
    kx = np.clip(((xx + wx) // 2).astype(int), 0, small.shape[1] - 1)
    out = small[ky, kx].copy()
    # sky keeps level bands
    level = sk[np.clip(yy.astype(int) // 2, 0, small.shape[0] - 1), np.clip(xx.astype(int) // 2, 0, small.shape[1] - 1)]
    sky = (level == SKY) & (sk[ky, kx] == SKY)
    out[sky] = small[np.clip((yy.astype(int) // 16) * 8 + 4, 0, small.shape[0] - 1), kx][sky]
    kind = sk[ky, kx]
    solid = out[..., 3] > 0
    rgb = out[..., :3].copy()
    stonework(rgb, solid & (kind == ROCK), rng)
    # a lit edge where a paler face stands over a darker one, a shade under it
    lum = rgb.astype(np.int32) @ np.array([3, 6, 1]) // 10
    hard = solid & (kind == ROCK)
    rim = hard & (lum - shifted(lum, -1, 0) > 26)
    foot = hard & (shifted(lum, 1, 0) - lum > 26)
    rgb[rim] = scale(rgb[rim], 1.12)
    rgb[foot] = scale(rgb[foot], 0.86)
    snow = solid & (kind == SNOW)
    rgb[snow & (noise(h, w, 9, 3, rng) > 0.45)] = scale(np.array([220, 228, 240]), 1.0)
    rgb[snow & (rng.random((h, w)) < 0.01)] = (252, 252, 248)
    if "crow_overhang" not in rel:  # its green streaks are moss, not woods
        conifers(rgb, solid & (kind == FOREST), rng)
    glints(rgb, solid & (kind == WATER), rng)
    if rel == "curry/curry_wall":  # OutdoorSky knows its sky by these blues
        blues = np.array(((86, 147, 188), (98, 156, 195), (112, 165, 200), (124, 173, 205), (135, 182, 208)))
        c = rgb.astype(np.int32)
        sky = solid & (c[..., 2] > c[..., 0] + 25) & (c[..., 2] > c[..., 1]) & (c[..., 2] > 153)
        rgb[sky] = blues[np.abs(c[sky][:, None, :] - blues[None]).sum(axis=2).argmin(axis=1)]
    out[..., :3] = rgb
    out[~solid] = 0
    return out


def main() -> None:
    args = sys.argv[1:]
    dest = None
    if args[:1] == ["--out"]:
        dest, args = args[1], args[2:]
        os.makedirs(dest, exist_ok=True)
    for rel in args or FILES:
        im = Image.fromarray(paint(rel), "RGBA")
        path = os.path.join(dest, rel.replace("/", "_") + ".png") if dest else os.path.join(ROOT, S, rel + ".png")
        im.save(path)
        print("painted", rel)


if __name__ == "__main__":
    main()
