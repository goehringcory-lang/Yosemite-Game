#!/usr/bin/env python3
"""Paints the park map screen's pictures from real elevation (AWS Terrain Tiles).

    python3 tools/map/park_art.py

Writes, for each zoom the map screen shows (1x to 4x screen pixels per park
map pixel):

  assets/map/park/terrain_<z>x.png  the park in colour (the park map's own
      200x256 area times z): relief tints, granite on the steep walls, snow
      on the crest, lakes, rivers found from the lie of the land, the roads,
      and the park line. ParkMap draws the one for its zoom; MapFog keeps
      its fog per pixel of assets/map/park_map.png, which is terrain_1x.
  assets/map/park/print_<z>x.png  the brochure print the map starts as and
      that runs on past the park's edge: a sepia relief on parchment, the
      rivers and lakes faint, over a wider box (PRINT_PAD map pixels more on
      each side) so the map screen is never bare paper at the far zooms.

Every picture is snapped to the game's palette (tools/art32/valley_days.gpl)
with a 4x4 ordered dither, drawn at its own size, so each zoom is crisp
pixel art rather than a stretched smaller picture. Downloads are cached in
tools/mapgen/cache/dem (git-ignored).
"""
from __future__ import annotations

import heapq
import io
import json
import math
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
CACHE = os.path.join(ROOT, "tools", "mapgen", "cache", "dem")
OUT = os.path.join(ROOT, "assets", "map", "park")
URL = "https://s3.amazonaws.com/elevation-tiles-prod/terrarium/%d/%d/%d.png"
TILE_ZOOM = 12

# ParkAtlas.MAP_* and the park map's size in pixels.
WEST, EAST, SOUTH, NORTH = -119.92, -119.17, 37.46, 38.22
MAP_W, MAP_H = 200, 256
# How far the print runs on past the park map, in map pixels (x, y): enough
# to fill the 480x270 screen around the whole park at 1x.
PRINT_PAD = (216, 24)
ZOOMS = (1, 2, 3, 4)
# screen pixels per menu pixel (UiScale.FACTOR): what zoom z is painted at is z * FINE
FINE = 2


def palette() -> dict[str, tuple[int, int, int]]:
    out = {}
    with open(os.path.join(ROOT, "tools", "art32", "valley_days.gpl")) as f:
        for line in f:
            parts = line.split()
            if len(parts) >= 4 and parts[0].isdigit():
                out[" ".join(parts[3:])] = (int(parts[0]), int(parts[1]), int(parts[2]))
    return out


P = palette()


def c(name: str) -> np.ndarray:
    return np.array(P[name], dtype=np.float32)


# ------------------------------------------------------------------ elevation

def _tile_xy(lon: float, lat: float, z: int) -> tuple[float, float]:
    n = 2 ** z
    x = (lon + 180.0) / 360.0 * n
    r = math.radians(lat)
    y = (1.0 - math.asinh(math.tan(r)) / math.pi) / 2.0 * n
    return x, y


def _fetch(key: tuple[int, int]) -> np.ndarray:
    x, y = key
    path = os.path.join(CACHE, "%d_%d_%d.png" % (TILE_ZOOM, x, y))
    if not os.path.exists(path):
        os.makedirs(CACHE, exist_ok=True)
        subprocess.run(["curl", "-fsSL", "--retry", "4", "--retry-all-errors", "-o", path + ".part", URL % (TILE_ZOOM, x, y)], check=True)
        os.replace(path + ".part", path)
    a = np.asarray(Image.open(path).convert("RGB")).astype(np.float32)
    return a[..., 0] * 256.0 + a[..., 1] + a[..., 2] / 256.0 - 32768.0


def elevation(lons: np.ndarray, lats: np.ndarray) -> np.ndarray:
    """Heights (m) on the grid of [lats] rows by [lons] columns, bilinear."""
    n = 2 ** TILE_ZOOM
    tx = (lons + 180.0) / 360.0 * n
    ty = (1.0 - np.arcsinh(np.tan(np.radians(lats))) / np.pi) / 2.0 * n
    x0, x1 = int(math.floor(tx.min())), int(math.floor(tx.max())) + 1
    y0, y1 = int(math.floor(ty.min())), int(math.floor(ty.max())) + 1
    keys = [(x, y) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1)]
    with ThreadPoolExecutor(16) as pool:
        tiles = dict(zip(keys, pool.map(_fetch, keys)))
    big = np.zeros(((y1 - y0 + 1) * 256, (x1 - x0 + 1) * 256), dtype=np.float32)
    for (x, y), t in tiles.items():
        big[(y - y0) * 256:(y - y0 + 1) * 256, (x - x0) * 256:(x - x0 + 1) * 256] = t
    px = (tx - x0) * 256.0 - 0.5
    py = (ty - y0) * 256.0 - 0.5
    gx, gy = np.meshgrid(px, py)
    ix = np.clip(np.floor(gx).astype(int), 0, big.shape[1] - 2)
    iy = np.clip(np.floor(gy).astype(int), 0, big.shape[0] - 2)
    fx = np.clip(gx - ix, 0, 1)
    fy = np.clip(gy - iy, 0, 1)
    top = big[iy, ix] * (1 - fx) + big[iy, ix + 1] * fx
    bot = big[iy + 1, ix] * (1 - fx) + big[iy + 1, ix + 1] * fx
    return top * (1 - fy) + bot * fy


def grid(scale: int, pad: tuple[int, int]) -> tuple[np.ndarray, np.ndarray]:
    """Longitudes and latitudes of pixel centres at [scale] over the map plus [pad]."""
    w = (MAP_W + 2 * pad[0]) * scale
    h = (MAP_H + 2 * pad[1]) * scale
    xs = (np.arange(w) + 0.5) / scale - pad[0]
    ys = (np.arange(h) + 0.5) / scale - pad[1]
    lons = WEST + xs / MAP_W * (EAST - WEST)
    lats = NORTH - ys / MAP_H * (NORTH - SOUTH)
    return lons, lats


def meters_per_pixel(scale: int) -> tuple[float, float]:
    lat = math.radians((NORTH + SOUTH) / 2.0)
    mx = (EAST - WEST) / MAP_W * 111320.0 * math.cos(lat) / scale
    my = (NORTH - SOUTH) / MAP_H * 110540.0 / scale
    return mx, my


# ------------------------------------------------------------------ land shapes

def hillshade(z: np.ndarray, scale: int) -> np.ndarray:
    """0 (dark) .. 1 (lit), light from the north-west, as maps are shaded."""
    mx, my = meters_per_pixel(scale)
    gy, gx = np.gradient(z, my, mx)
    exaggerate = 1.6
    nx, ny, nz = -gx * exaggerate, gy * exaggerate, np.ones_like(z)
    norm = np.sqrt(nx * nx + ny * ny + nz * nz)
    lx, ly, lz = -1.0, 1.0, 1.4
    ln = math.sqrt(lx * lx + ly * ly + lz * lz)
    shade = (nx * lx + ny * ly + nz * lz) / (norm * ln)
    return np.clip(shade, 0.0, 1.0)


# hillshade() of level ground
FLAT_SHADE = 1.4 / math.sqrt(1.0 + 1.0 + 1.4 * 1.4)


def slope_deg(z: np.ndarray, scale: int) -> np.ndarray:
    mx, my = meters_per_pixel(scale)
    gy, gx = np.gradient(z, my, mx)
    return np.degrees(np.arctan(np.sqrt(gx * gx + gy * gy)))


def lakes(z: np.ndarray, scale: int) -> np.ndarray:
    """Still water: patches where the ground is dead level (a lake's surface
    in the elevation data), big enough not to be a flat meadow."""
    gy, gx = np.gradient(z)
    flat = (np.abs(gx) < 0.02) & (np.abs(gy) < 0.02)
    # keep only cells whose whole neighbourhood is level
    k = max(1, scale // 2)
    keep = flat.copy()
    for dy in range(-k, k + 1):
        for dx in range(-k, k + 1):
            keep &= np.roll(np.roll(flat, dy, 0), dx, 1)
    # grow back by the same amount
    out = keep.copy()
    for dy in range(-k, k + 1):
        for dx in range(-k, k + 1):
            out |= np.roll(np.roll(keep, dy, 0), dx, 1)
    return out & flat


def drainage(z: np.ndarray) -> np.ndarray:
    """Cells draining through each cell (D8 after a priority flood fills the
    pits), so rivers run down the real canyons."""
    h, w = z.shape
    filled = z.astype(np.float64).copy()
    done = np.zeros((h, w), dtype=bool)
    heap: list = []
    for x in range(w):
        for y in (0, h - 1):
            heapq.heappush(heap, (filled[y, x], y, x))
            done[y, x] = True
    for y in range(1, h - 1):
        for x in (0, w - 1):
            heapq.heappush(heap, (filled[y, x], y, x))
            done[y, x] = True
    order = []
    nbrs = ((-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1))
    down = np.full((h, w), -1, dtype=np.int64)
    eps = 1e-3
    while heap:
        e, y, x = heapq.heappop(heap)
        order.append(y * w + x)
        for dy, dx in nbrs:
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and not done[ny, nx]:
                done[ny, nx] = True
                if filled[ny, nx] <= e:
                    filled[ny, nx] = e + eps
                down[ny, nx] = y * w + x
                heapq.heappush(heap, (filled[ny, nx], ny, nx))
    # where the flood filled a basin (Mono Lake's, the Central Valley's
    # flats) the flow runs in straight lines: no river is drawn there
    depth = filled - z
    acc = np.ones(h * w, dtype=np.float64)
    flat_down = down.ravel()
    for i in reversed(order):
        d = flat_down[i]
        if d >= 0:
            acc[d] += acc[i]
    acc = acc.reshape(h, w)
    acc[depth > 3.0] = 0.0
    return acc


def blur(z: np.ndarray, scale: int) -> np.ndarray:
    """A soft copy of the heights (box blur, three passes), so flat valley
    floors still slope the way the river runs."""
    out = z.astype(np.float64)
    r = max(1, scale)
    for _ in range(3):
        acc = np.zeros_like(out)
        for d in range(-r, r + 1):
            acc += np.roll(out, d, 0)
        out = acc / (2 * r + 1)
        acc = np.zeros_like(out)
        for d in range(-r, r + 1):
            acc += np.roll(out, d, 1)
        out = acc / (2 * r + 1)
    return out


# assets/map/park_map.png's own two dark greens
PARK_LINE = [(29, 63, 43), (44, 92, 55)]


def park_inside(scale: int, pad: tuple[int, int]) -> np.ndarray:
    """Inside the park line, from the park map's own picture
    (assets/map/park_map.png), whose line is dotted in the dark greens it was
    painted with (kept here as numbers: the palette has moved since, and the
    picture stays): the dots are joined up, the outside flooded in from the corner, and the rest is the park."""
    src = np.asarray(Image.open(os.path.join(ROOT, "assets", "map", "park_map.png")).convert("RGB")).astype(int)
    dots = (src == PARK_LINE[0]).all(-1) | (src == PARK_LINE[1]).all(-1)
    big = np.zeros((MAP_H + 2 * pad[1], MAP_W + 2 * pad[0]), dtype=bool)
    big[pad[1]:pad[1] + MAP_H, pad[0]:pad[0] + MAP_W] = dots
    wall = thick(big, 4)
    outside = np.zeros_like(wall)
    stack = [(0, 0)]
    h, w = wall.shape
    while stack:
        y, x = stack.pop()
        if y < 0 or x < 0 or y >= h or x >= w or outside[y, x] or wall[y, x]:
            continue
        outside[y, x] = True
        stack.extend(((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)))
    # the line itself is the middle of the joined-up band
    inside = ~thick(outside, 4)
    im = Image.fromarray(inside.astype(np.uint8) * 255).resize((w * scale, h * scale), Image.BILINEAR)
    return np.asarray(im) > 127


# ------------------------------------------------------------------ painting

BAYER = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], dtype=np.float32) + 0.5) / 16.0


def ramp(t: np.ndarray, names: list[str]) -> np.ndarray:
    """Picks along a ramp of palette colours with an ordered dither: t in 0..1."""
    h, w = t.shape
    cols = np.stack([c(n) for n in names])
    pos = np.clip(t, 0.0, 1.0) * (len(names) - 1)
    lo = np.floor(pos).astype(int)
    frac = pos - lo
    th = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]
    # flat tones, dithered only in a narrow seam between two of them
    pick = np.clip(lo + (frac > 0.5 + (th - 0.5) * 0.3), 0, len(names) - 1)
    return cols[pick]


def thick(mask: np.ndarray, r: int) -> np.ndarray:
    out = mask.copy()
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            if dx * dx + dy * dy <= r * r + r:
                out |= np.roll(np.roll(mask, dy, 0), dx, 1)
    return out


def outline(mask: np.ndarray) -> np.ndarray:
    """Cells next to [mask] (4-way) but not in it."""
    near = np.zeros_like(mask)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        near |= np.roll(np.roll(mask, dy, 0), dx, 1)
    return near & ~mask


def road_mask(scale: int, pad: tuple[int, int], shape: tuple[int, int]) -> np.ndarray:
    data = json.load(open(os.path.join(ROOT, "data", "park", "routes.json")))
    im = Image.new("L", (shape[1], shape[0]), 0)
    from PIL import ImageDraw
    draw = ImageDraw.Draw(im)
    for route in data["routes"]:
        pts = []
        for lon, lat in route["path"]:
            x = ((lon - WEST) / (EAST - WEST) * MAP_W + pad[0]) * scale
            y = ((NORTH - lat) / (NORTH - SOUTH) * MAP_H + pad[1]) * scale
            pts.append((x, y))
        if len(pts) > 1:
            draw.line(pts, fill=255, width=2 if scale >= 4 else 1)
    return np.asarray(im) > 0


def rivers(acc: np.ndarray, scale: int) -> tuple[np.ndarray, np.ndarray]:
    """Creeks and big rivers from drainage, by catchment (km2)."""
    mx, my = meters_per_pixel(scale)
    km2 = acc * mx * my / 1e6
    creek = km2 > 40.0
    river = km2 > 150.0
    return creek, river


def contours(z: np.ndarray, step: float, scale: int) -> np.ndarray:
    """One-pixel contour lines every [step] metres of the softened ground."""
    band = np.floor(blur(z, max(1, scale // 3)) / step)
    edge = (band != np.roll(band, 1, 0)) | (band != np.roll(band, 1, 1))
    edge[0, :] = False
    edge[:, 0] = False
    return edge


def woods(mask: np.ndarray, out: np.ndarray, scale: int, seed: int) -> None:
    """Little conifers stamped on the forest, as a painted map draws it: a lit
    crown, its shaded side and the shadow it throws. Only where a whole tree
    fits inside [mask]."""
    if scale < 4:
        return
    rng = np.random.default_rng(seed)
    tree = ["..L..", ".LMD.", ".LMD.", "LLMDD", "..T.."]
    if scale < 6:
        tree = [".L.", "LMD", ".T."]
    hgt, wid = len(tree), len(tree[0])
    colours = {"L": c("pine 4"), "M": c("pine 3"), "D": c("pine 1"), "T": c("bark 1")}
    step = hgt + 4
    h, w = mask.shape
    for gy in range(0, h - hgt, step):
        for gx in range((gy // step % 2) * (step // 2), w - wid, step):
            y = gy + int(rng.integers(0, 3))
            x = gx + int(rng.integers(0, 3))
            if y + hgt >= h or x + wid >= w or rng.random() > 0.55 or not mask[y:y + hgt, x:x + wid].all():
                continue
            for dy, row in enumerate(tree):
                for dx, ch in enumerate(row):
                    if ch != ".":
                        out[y + dy, x + dx] = colours[ch]


def paint_terrain(z, shade, slope, lake, creek, river, roads, inside, scale) -> np.ndarray:
    h, w = z.shape
    # relief tints by height, with the shade worked in: lit sides a step up the ramp
    forest = ["pine 1", "pine 2", "pine 3", "pine 4", "pine 4", "meadow 1"]
    subalpine = ["pine 1", "pine 2", "pine 3", "granite 3", "granite 4", "meadow 2"]
    rock = ["granite 1", "granite 2", "granite 3", "granite 4", "granite 5", "granite 6"]
    snow = ["granite 3", "granite 4", "granite 5", "granite 6", "accent 4", "accent 4"]
    t = 0.12 + shade * 0.95
    out = ramp(t, forest)
    # level ground in the forest belt: meadows
    meadow = (slope < 4.0) & (z > 1100) & (z <= 3050)
    out[meadow] = ramp(t, ["pine 3", "meadow 1", "meadow 2", "meadow 2", "meadow 3", "meadow 3"])[meadow]
    sub = (z > 2500) & (z <= 3050)
    out[sub & ~meadow] = ramp(t, subalpine)[sub & ~meadow]
    high = z > 3050
    # Yosemite's walls and domes: bare granite wherever it's steep, any height
    walls = (slope > 34.0) | high
    out[walls] = ramp(t, rock)[walls]
    crest = z > 3700
    out[crest] = ramp(t, snow)[crest]
    # low foothills: dry grass and oak
    low = z < 900
    out[low] = ramp(t, ["bark 2", "tan 2", "tan 3", "meadow 1", "tan 4", "meadow 3"])[low]
    # contour lines: a step down the ramp on rock, faint in the woods
    lines = contours(z, 300.0 if scale < 6 else 150.0, scale)
    out[lines & walls] = c("granite 2")
    out[lines & ~walls & ~meadow] = c("pine 2")
    woods(~walls & ~meadow & ~lake & ~thick(creek | roads, 2) & (z >= 900), out, scale, 11)
    # outside the park: the same land, faded
    fade = ramp(0.25 + shade * 0.8, ["tan 2", "tan 3", "granite 4", "tan 4", "granite 5", "granite 6"])
    out[~inside] = fade[~inside]
    out[outline(lake)] = c("merced 1")
    out[lake] = ramp(0.35 + shade * 0.4, ["merced 3", "merced 3", "merced 4", "merced 4"])[lake]
    # creeks a thin line; the big rivers a band with a dark bank
    out[creek & ~lake] = c("merced 2")
    rv = thick(river, 2 if scale >= 6 else (1 if scale >= 4 else 0)) & ~lake
    out[outline(rv) & ~lake & ~rv] = c("merced 1")
    out[rv] = c("merced 3")
    # roads: a pale line on a dark edge
    out[outline(roads) & ~lake] = c("bark 2")
    out[roads] = c("oak 4")
    # the park line, dotted
    edge = outline(inside)
    yy, xx = np.mgrid[0:h, 0:w]
    dots = thick(edge, 1 if scale >= 4 else 0) & (((xx + yy) // 4) % 2 == 0)
    out[dots] = c("bark 1")
    return out


def paint_print(z, shade, lake, creek, river, roads, scale) -> np.ndarray:
    """The brochure: sepia relief on parchment, faint water and roads."""
    # level ground lands square on one colour (no dither), so flats are calm
    t = shade * (0.6 / FLAT_SHADE)
    out = ramp(t, ["tan 2", "tan 3", "tan 4", "tan 4", "granite 6", "accent 4"])
    # engraved contour lines, the brochure's fine work
    out[contours(z, 300.0 if scale < 6 else 150.0, scale)] = c("tan 3")
    out[thick(river, 1 if scale >= 6 else 0) & ~lake] = c("merced 4")
    out[lake] = c("merced 5")
    out[outline(lake)] = c("granite 4")
    out[roads] = c("tan 2")
    return out


def save(a: np.ndarray, name: str) -> None:
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGB").save(os.path.join(OUT, name), optimize=True)
    print("  wrote assets/map/park/%s %dx%d" % (name, a.shape[1], a.shape[0]))


def main() -> None:
    for zoom in ZOOMS:
        scale = zoom * FINE
        pad = PRINT_PAD
        lons, lats = grid(scale, pad)
        z = elevation(lons, lats)
        shade = hillshade(blur(z, 1) if scale >= 6 else z, scale)
        slope = slope_deg(z, scale)
        lake = lakes(z, scale)
        # rivers from drainage worked out at 2x at least, so 1x isn't all creeks
        acc = drainage(blur(z, scale))
        creek, river = rivers(acc, scale)
        roads = road_mask(scale, pad, z.shape)
        inside = park_inside(scale, pad)
        px, py = pad[0] * scale, pad[1] * scale
        crop = (slice(py, py + MAP_H * scale), slice(px, px + MAP_W * scale))
        terrain = paint_terrain(z[crop], shade[crop], slope[crop], lake[crop], creek[crop], river[crop], roads[crop], inside[crop], scale)
        save(terrain, "terrain_%dx.png" % zoom)
        save(paint_print(z, shade, lake, creek, river, roads, scale), "print_%dx.png" % zoom)


if __name__ == "__main__":
    main()
