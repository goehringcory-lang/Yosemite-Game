#!/usr/bin/env python3
"""Repaints at full size the far views, drops and stonework that were painted
at half size and doubled: one picture pixel is one game pixel.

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

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
BASE = "5451641b"
S = "assets/sprites/"
FILES = [
    "north_rim/eagle_peak_drop", "north_rim/north_dome_drop", "north_rim/yosemite_point_drop",
    "north_rim/falls_trail_walls", "north_rim/lost_arrow",
    "glacier/view_below", "glacier/vista", "glacier/union_point_view", "glacier/dewey_point_view",
    "glacier/dewey_vista", "glacier/illilouette_view", "glacier/rim_wall_h", "glacier/rim_wall_v",
    "clouds_rest/clouds_rest_view", "clouds_rest/vista",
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


HAZE, SHADOW = (35, 86, 121), (49, 54, 93)
STONE = ((76, 76, 86), (147, 145, 143), (197, 190, 176), (228, 221, 204))


def paint_drop(rel: str, a: np.ndarray) -> np.ndarray:
    """The sheet past an overlook's rim: the vista shader shows the painting
    through every HAZE pixel, so those must stay that exact colour. Only the
    lip of rock and the shadow under it are painted."""
    rng = np.random.default_rng(zlib.crc32(rel.encode()))
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    wx = np.round(noise(h, w, 2.5, 2.5, rng) * 1.6).astype(int)
    wy = np.round(noise(h, w, 2.5, 2.5, rng) * 1.6).astype(int)
    solid = a[np.clip(yy + wy, 0, h - 1), np.clip(xx + wx, 0, w - 1), 3] > 0
    d = ndi.distance_transform_edt(solid)
    out = np.zeros_like(a)
    out[solid] = (*HAZE, 255)
    out[solid & (d + noise(h, w, 7, 7, rng) * 7 + noise(h, w, 2, 2, rng) * 2 < 18), :3] = SHADOW
    lip = solid & (d <= 5.0)
    out[lip, :3] = STONE[0]
    face = solid & (d + noise(h, w, 4, 4, rng) * 1.3 <= 3.2)
    out[face, :3] = STONE[2]
    # blocks along the lip: lit tops, weathered faces, joints between them
    block = noise(h, w, 6, 6, rng)
    out[face & (block > 0.3), :3] = STONE[3]
    out[face & (block < -0.3), :3] = STONE[1]
    out[face & (np.abs(noise(h, w, 3, 3, rng)) < 0.07), :3] = STONE[0]
    return out


# The far views with a painted sky.
SKIES = {"clouds_rest/vista", "glacier/vista", "glacier/dewey_vista"}


def sky_of(small: np.ndarray) -> np.ndarray:
    """The sky and its clouds in the half-size picture: everything in the top
    of it that isn't joined to the land."""
    r, g, b = (small[..., i].astype(np.int32) for i in range(3))
    lum = (r * 3 + g * 6 + b) // 10
    skyish = (b > r + 8) & (b >= g - 6) & (lum > 85)
    parts, _ = ndi.label(~skyish)
    sizes = np.bincount(parts.ravel())
    sizes[0] = 0
    sky = parts != sizes.argmax()
    sky[int(small.shape[0] * 0.56):] = False
    return sky


def smooth_twice(small: np.ndarray) -> np.ndarray:
    """Twice the size with round edges cut at 1 px: each pixel takes the one
    of its source neighbours' tones nearest the blend of them."""
    h, w = small.shape[:2]
    y, x = (np.arange(h * 2) - 0.5) / 2, (np.arange(w * 2) - 0.5) / 2
    y0, x0 = np.floor(y).astype(int), np.floor(x).astype(int)
    fy, fx = (y - y0)[:, None, None], (x - x0)[None, :, None]
    ys = [np.clip(y0, 0, h - 1), np.clip(y0 + 1, 0, h - 1)]
    xs = [np.clip(x0, 0, w - 1), np.clip(x0 + 1, 0, w - 1)]
    near = np.stack([small[j][:, i] for j in ys for i in xs]).astype(np.float32)
    blend = ((near[0] * (1 - fx) + near[1] * fx) * (1 - fy)
             + (near[2] * (1 - fx) + near[3] * fx) * fy)
    best = np.abs(near - blend[None]).sum(axis=3).argmin(axis=0)
    return np.take_along_axis(near, best[None, ..., None], axis=0)[0].astype(np.uint8)


PROPS = ("garden_wall", "road_wall", "rim_wall", "tailings", "leaching_basin", "hetch_hetchy_entrance")


def paint(rel: str) -> np.ndarray:
    if any(k in rel for k in PROPS):
        return paint_prop(rel)
    a = original(rel)
    h, w = a.shape[:2]
    if ((a[..., :3] == HAZE).all(axis=2) & (a[..., 3] > 0)).mean() > 0.01:
        return paint_drop(rel, a)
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
    if rel in SKIES:
        # no rock or ragged edges up there: clouds stay round
        up = np.repeat(np.repeat(sky_of(small), 2, axis=0), 2, axis=1)[:h, :w]
        rgb[up] = smooth_twice(small)[:h, :w][up][:, :3]
    out[..., :3] = rgb
    out[~solid] = 0
    if rel in SKIES:
        # a hair under solid tells the vista shader this is sky, not granite
        out[up & solid, 3] = 250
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
