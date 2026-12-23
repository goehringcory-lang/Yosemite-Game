#!/usr/bin/env python3
"""Paints what falls away below the north rim: the Valley's own north wall, from
El Capitan and the Three Brothers past Yosemite Falls to the Royal Arches and
Washington Column, with the talus, the woods, the meadows and the Merced at its
foot. It is one picture, cut into the drops of the Eagle Peak, Yosemite Point
and North Dome maps (so it runs on over their seams), and the walls either side
of the Upper Falls trail go on down from it.

They used to be grey planks: a striped texture with no cliff in it. Here each
column of the picture looks north at the real place it stands for (MARKS ties
the maps' own landmarks to the ground they are named for; between them the wall
is stretched to fit), from the USGS's lidar heights, the land cover map and
where the water runs, painted in the calm style of docs/LOOK_TEST.md
(calm.py). The rims themselves are the maps' own: only what is drawn past them
changes, never where the drop starts.

    python3 tools/art32/walls32/north_rim.py            # in place
    python3 tools/art32/walls32/north_rim.py --out DIR  # to look first
    godot --headless --path . --import

Writes assets/sprites/north_rim/{eagle_peak,yosemite_point,north_dome}_drop.png
and falls_trail_walls.png, and their winter drawings in seasons/, which
SeasonalDressing swaps in when the snow lies deep. Needs numpy, scipy, pillow,
rasterio and numba; the heights are cached in tools/vistas/cache/ (git-ignored).
"""
from __future__ import annotations

import math
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi
from scipy.interpolate import PchipInterpolator

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)
sys.path.insert(1, os.path.join(HERE, ".."))
sys.path.insert(2, os.path.join(HERE, "..", "..", "vistas"))

import calm  # noqa: E402
import dem as D  # noqa: E402
import views32 as V  # noqa: E402
from elevation import View  # noqa: E402

SPRITES = os.path.join(ROOT, "assets", "sprites", "north_rim")
# the three maps side by side, as they meet: where each starts, and its height
MAPS = {"eagle_peak": (0, 1792), "yosemite_point": (3840, 1792), "north_dome": (7360, 2048)}
WIDE = 11200
TOP, BOTTOM = 1340, 2048  # the rows of the maps that are painted
# where the maps' landmarks stand along the three, and the easting (UTM 11N,
# metres) of each one's own ground
MARKS = [
    (0, 266790), (592, 267562),  # El Capitan's summit
    (2128, 269740),  # Eagle Peak, over the Three Brothers
    (5680, 271237), (6672, 271600),  # the Upper Fall's brink, the Lost Arrow
    (6864, 271760),  # Yosemite Point
    (8336, 272803), (9296, 273754),  # Indian Canyon, the Royal Arches
    (9936, 274442), (10448, 274800),  # North Dome, Washington Column
    (11200, 275700),
]
# the falls trail's map hangs from Yosemite Point's bottom edge
TRAIL_AT, TRAIL_SIZE = 3840 + 448, (1536, 3072)
TRAIL_FOOT = ((4288, 3660), (4500, 3660), (5500, 3330), (5830, 3330))

# pixels on the screen for each metre down, and each metre north
DOWN, NORTH = 0.245, 0.17
UNDER = 26  # how far below the real brink the maps' rims cut the picture
FLOOR = 1262.0  # the Valley floor lies below this
BOX = (266000.0, 4178400.0, 276800.0, 4184000.0)
SEED = 71

DUFF = calm.hexes(["1f4140", "2a5147", "37644e", "467a56"])
GRASS = calm.hexes(["4f8a54", "69a35c", "88b968", "a5c979"])
RIVER = calm.hexes(["2b6f86", "3a8b9d", "63b0b4", "d9cfa6"])
AIR = np.array([158, 190, 204], np.float32)
AIR_MOST = 0.46
SNOWED = calm.hexes(["8fa9c6", "aec5dc", "cddde9", "e6eff4", "f7fafa"])


def smooth(a: np.ndarray, s: float) -> np.ndarray:
    return ndi.gaussian_filter1d(np.asarray(a, np.float64), s, mode="nearest")


def drop_of(name: str) -> np.ndarray:
    """Where a picture is drawn (its rim is the map's, and stays)."""
    return np.array(Image.open(os.path.join(SPRITES, name + ".png")).convert("RGBA"))[..., 3] > 0


class Land:
    """The ground along the wall, sampled column by column."""

    def __init__(self) -> None:
        self.dm = D.fetch(*BOX, 2.0)
        self.soft = D.DEM(ndi.gaussian_filter(self.dm.z, 1.2), self.dm.e0, self.dm.n1, self.dm.res)
        self.e = PchipInterpolator(*zip(*MARKS))(np.arange(WIDE) + 0.5)
        self.ns = np.arange(BOX[1] + 1, 4183800, 2.0)
        self.z = self.dm.sample(self.e[:, None], self.ns[None, :])
        # the Valley floor's two edges
        cols = np.arange(WIDE)
        north = len(self.ns) - 1 - np.argmax((self.z < FLOOR)[:, ::-1], axis=1)
        north = smooth(ndi.median_filter(north.astype(np.float32), 201), 40)
        south = np.zeros(WIDE)
        for c in cols:
            k = int(north[c]) - 60
            while k > 0 and self.z[c, k] < FLOOR + 13:
                k -= 3
            south[c] = k
        south = smooth(ndi.median_filter(south, 301), 60)
        self.foot = self.ns[0] + north * 2.0
        self.near = np.maximum(self.ns[0] + south * 2.0, self.foot - 1100)

    def river(self, e: np.ndarray, n: np.ndarray) -> np.ndarray:
        """Metres inside the Merced's bank (less than nothing on land)."""
        import cast
        import scene
        kept = os.path.join(HERE, "..", "..", "vistas", "cache", "north_rim_river.npz")
        if not os.path.exists(kept):
            fl = scene.local_flow(cast.Terrain(270900.0, 4180700.0), 1)
            np.savez(kept, f=scene._river_field(fl), x0=fl["x0"], yt=fl["yt"], res=fl["res"])
        k = np.load(kept)
        return D.DEM(k["f"], float(k["x0"]), float(k["yt"]), float(k["res"])).sample(e, n)

    def view(self, c0: int, c1: int, hn: np.ndarray, deep: np.ndarray, level: np.ndarray | None = None) -> View:
        """What each pixel of columns c0 to c1 shows, from the northing it
        looks at ([hn], a column a row) and how far off that is."""
        he = np.broadcast_to(self.e[c0:c1, None], hn.shape)
        gx, gy = self.soft.sample(he, hn, self.soft.dzde), self.soft.sample(he, hn, self.soft.dzdn)
        z = self.dm.sample(he, hn)
        if level is not None:
            gx, gy, z = np.where(level, 0, gx), np.where(level, 0, gy), np.where(level, 1215.0, z)
        ln = np.sqrt(gx * gx + gy * gy + 1)

        def T(a: np.ndarray) -> np.ndarray:
            return np.ascontiguousarray(a.T).astype(np.float32)
        none = np.zeros(c1 - c0, np.float32)
        return View(np.ones(hn.T.shape, bool), np.ascontiguousarray(he.T), np.ascontiguousarray(hn.T), T(z), T(deep), T(-gx / ln),
                    T(1 / ln), T(gy / ln), T(np.degrees(np.arctan(np.hypot(gx, gy)))), none, none)


def rims() -> np.ndarray:
    """The row each column's drop starts at along the three maps."""
    top = np.full(WIDE, -1.0)
    for name, (x, _h) in MAPS.items():
        a = drop_of(name + "_drop")
        top[x:x + a.shape[1]] = np.where(a.any(axis=0), a.argmax(axis=0), -1)
    ok = top >= 0
    return np.interp(np.arange(WIDE), np.nonzero(ok)[0], top[ok])


def from_above(land: Land, rim: np.ndarray) -> View:
    """The whole wall and the floor below it, seen from the south and well
    above, its real brink held near the maps' rims."""
    cols = np.arange(WIDE)
    # the brink: the last ground in sight from the floor below it
    ts = np.arange(-20, 2200, 2.0)
    up = land.dm.sample(land.e[:, None], land.foot[:, None] + ts[None, :])
    b = np.argmax(up - ts[None, :] * math.tan(math.radians(26)), axis=1)
    brink = -up[cols, b] * DOWN - (land.foot + ts[b]) * NORTH
    shift = smooth(np.minimum(rim, 1700), 260) - smooth(ndi.median_filter(brink, 81), 260) - UNDER
    row = shift[:, None] - land.z * DOWN - land.ns[None, :] * NORTH
    row = np.where(land.ns[None, :] < land.near[:, None], 1e9, row)
    seen = np.minimum.accumulate(row, axis=1)
    rows = np.arange(TOP, BOTTOM) + 0.5
    i = np.empty((WIDE, len(rows)), np.int64)
    for c in cols:
        i[c] = np.searchsorted(-seen[c], -rows, side="left")
    i = np.minimum(i, len(land.ns) - 1)
    j = np.maximum(i - 1, 0)
    at = cols[:, None]
    g0, g1 = seen[at, j], seen[at, i]
    part = np.where((g0 < 1e8) & (g0 - g1 > 1e-4), np.clip((g0 - rows) / (g0 - g1 + 1e-9), 0, 1), 1.0)
    hn = land.ns[j] + (land.ns[i] - land.ns[j]) * part
    # past the floor's far side: more of the same woods, on the level
    k = np.clip(((land.near - land.ns[0]) / 2.0).astype(int) + 1, 0, len(land.ns) - 1)
    last = shift - land.z[cols, k] * DOWN - land.near * NORTH
    level = rows[None, :] > last[:, None]
    hn = np.where(level, land.near[:, None] - (rows[None, :] - last[:, None]) / NORTH, hn)
    return land.view(0, WIDE, hn, hn - land.foot[:, None] + 2000, level)


def face_on(land: Land, rim: np.ndarray, c0: int, c1: int, r0: int, r1: int) -> View:
    """The sheer wall beside the falls trail, straight on."""
    cols = np.arange(c0, c1)
    ts = np.arange(-20, 1200, 1.0)
    lean = math.tan(math.radians(10))
    up = land.dm.sample(land.e[c0:c1, None], land.foot[c0:c1, None] + ts[None, :]) - ts[None, :] * lean
    high = smooth(ndi.minimum_filter1d(up[:, ts < 700].max(axis=1), 61), 40)
    low = np.full(len(cols), FLOOR + 90)
    head = smooth(rim, 40)[c0:c1] - 16
    foot = np.interp(cols, *zip(*TRAIL_FOOT))
    rows = np.arange(r0, r1) + 0.5
    want = low[:, None] + (foot[:, None] - rows[None, :]) * ((high - low) / (foot - head))[:, None]
    run = np.maximum.accumulate(up, axis=1)
    i = np.empty((len(cols), len(rows)), np.int64)
    for c in range(len(cols)):
        i[c] = np.searchsorted(run[c], want[c], side="left")
    i = np.minimum(i, len(ts) - 1)
    j = np.maximum(i - 1, 0)
    at = np.arange(len(cols))[:, None]
    g0, g1 = up[at, j] - want, up[at, i] - want
    part = np.where(np.abs(g1 - g0) > 1e-4, np.clip(-g0 / (g1 - g0 + 1e-9), 0, 1), 0.0)
    t = ts[j] + (ts[i] - ts[j]) * part
    return land.view(c0, c1, land.foot[c0:c1, None] + t, t + 2000)


_STAMPS: dict = {}


def pine(h: int, tone: int, snowy: bool) -> tuple[np.ndarray, np.ndarray]:
    """One of calm.py's conifers as a stamp."""
    key = (h, tone, snowy)
    if key not in _STAMPS:
        w = h + 4
        im = calm.Canvas(h, w)
        calm.pine(im, w // 2, h - 1, h, tone, None)
        if snowy:  # snow lies on the lit side, the lee stays green
            side = np.arange(w) - w // 2
            much = np.broadcast_to(np.where(side < 0, 0.72, np.where(side == 0, 0.45, 0.08)), (h, w)).copy()
            much[:2] = 0.9
            much[-1] *= 0.4
            laden = im.rgb + (SNOWED[3] - im.rgb.astype(np.float32)) * much[..., None]
            im.rgb[im.a] = np.round(laden).astype(np.uint8)[im.a]
        _STAMPS[key] = (im.rgb, im.a)
    return _STAMPS[key]


def plant(im: calm.Canvas, lit: dict, dens: np.ndarray, size: np.ndarray, seed: int, snowy: bool) -> None:
    """Conifers standing [dens] thick, [size] pixels tall."""
    H, W = dens.shape
    rng = np.random.default_rng(seed + 60)
    gy, gx = np.meshgrid(np.arange(4, H + 8, 2.1), np.arange(1, W - 1, 3.4), indexing="ij")
    y = (gy + rng.uniform(-1.1, 1.1, gy.shape)).astype(int).ravel()
    x = np.clip((gx + rng.uniform(-1.7, 1.7, gx.shape)).astype(int), 0, W - 1).ravel()
    p = dens[np.minimum(y, H - 1), x]
    go = rng.random(len(y)) < p
    y, x = y[go], x[go]
    turn = np.argsort(y, kind="stable")
    y, x = y[turn], x[turn]
    yy = np.minimum(y, H - 1)
    hs = np.clip(np.round(size[yy, x] * rng.uniform(0.75, 1.25, len(y))), 5, 16).astype(int)
    tones = np.where(lit["lam"][yy, x] > 0.35, 0, -1) + (rng.random(len(y)) < 0.12)
    for yi, xi, h, tone in zip(y.tolist(), x.tolist(), hs.tolist(), tones.tolist()):
        rgb, a = pine(h, tone, snowy)
        r0, c0 = yi - h + 1, xi - rgb.shape[1] // 2
        t, l = max(0, -r0), max(0, -c0)
        b, r = min(h, H - r0), min(rgb.shape[1], W - c0)
        if b <= t or r <= l:
            continue
        m = a[t:b, l:r]
        im.rgb[r0 + t:r0 + b, c0 + l:c0 + r][m] = rgb[t:b, l:r][m]


def paint(land: Land, v: View, norm: dict | None, seed: int, snowy: bool, tree: float = 9.5,
          wept: np.ndarray | None = None) -> tuple[calm.Canvas, dict]:
    """The rock, the woods on its ledges and talus, and the floor. Water has
    stained the steep rock where it is [wept]."""
    import geo
    H, W = v.z.shape
    keep = np.ones((H, W), bool)
    lit = calm.relief(v, 1.0, keep, norm)
    im = calm.rock(lit, keep, "granite", seed)
    steep = v.slope > 50
    calm.stains(im, steep if wept is None else steep & wept, 0.7, seed)
    calm.joints(im, lit, steep, 0.8, seed)
    calm.edges(im, lit, v, keep)
    cov = geo.cover(*BOX)
    r = np.clip(((BOX[3] - v.n) / 10).astype(int), 0, cov.shape[0] - 1)
    c = np.clip(((v.e - BOX[0]) / 10).astype(int), 0, cov.shape[1] - 1)
    kind = cov[r, c]
    flat = (v.z < FLOOR + 12) & (v.slope < 16)
    woods = (kind == 10) & (v.slope < 50)
    open_ = flat & ~woods
    patch = calm.fold(W, H, 60, 16, seed + 2)
    # moss and duff under the trees, grass in the open
    bed = calm.tidy(ndi.gaussian_filter((woods | flat).astype(np.float32), 2.0) > 0.5, 60) & (v.slope < 52)
    tone = np.clip((lit["tone"] * 3.0 + patch * 1.6 - 0.4).astype(int), 0, 3)
    if snowy:
        lies = calm.tidy(ndi.gaussian_filter((v.slope < 43).astype(np.float32), 1.6) > 0.55, 40)
        im.rgb[lies] = SNOWED[np.clip((lit["tone"] * 3.6 + 0.9).astype(int), 0, 4)][lies]
        im.is_rock &= ~lies
    else:
        im.rgb[bed] = DUFF[tone][bed]
        grass = calm.tidy(ndi.gaussian_filter(open_.astype(np.float32), 3.0) > 0.5, 120)
        im.rgb[grass] = GRASS[np.clip((patch * 4.4).astype(int), 0, 3)][grass]
        im.is_rock &= ~(bed | grass)
    wet = np.where(flat, land.river(v.e.astype(np.float64), v.n.astype(np.float64)), -99.0)
    if not snowy:
        im.rgb[(wet > -9) & flat] = RIVER[3]
    river = wet > -3
    im.rgb[river] = RIVER[1]
    im.rgb[river & (patch > 0.55)] = RIVER[0]
    im.rgb[river & (ndi.gaussian_filter(wet, 1.0) < 1.5)] = RIVER[2]
    dens = ndi.gaussian_filter(woods.astype(np.float32), 3.0)
    stand = np.clip(1.9 * (calm.fold(W, H, 30, 18, seed + 61) - 0.18), 0, 1)
    dens = np.where(flat, dens ** 1.5, dens * stand) * 0.95
    dens[ndi.binary_dilation(wet > -9, iterations=2)] = 0
    plant(im, lit, dens, np.full((H, W), tree, np.float32), seed, snowy)
    # a mile of summer air between here and the floor
    deep = np.clip((2060.0 - v.z) / 840.0, 0, 1) ** 1.15 * AIR_MOST
    im.rgb = np.round(im.rgb * (1 - deep[..., None]) + AIR * deep[..., None]).astype(np.uint8)
    return im, lit


# the Lost Arrow Spire: its tip on the three maps, how tall it stands over the
# ledge at its foot, and how far its two sides are from its middle on the way
# down: shoulders, not a church steeple
ARROW_AT, ARROW_TALL = (3840 + 2768, 1534), 176
ARROW_WEST = ((0, 4.5), (5, 8), (36, 9.5), (39, 13), (86, 14), (91, 18.5), (138, 20), (176, 27))
ARROW_EAST = ((0, 4), (9, 9), (55, 11.5), (60, 16), (112, 18), (119, 24), (176, 30))
# joints across it: how far down, from where to where (0 its west side, 1 the
# corner, 2 its east side), and whether it leaves a ledge
ARROW_JOINTS = ((21, 0.0, 2.0, False), (39, 0.0, 0.7, True), (61, 0.8, 2.0, False), (91, 0.0, 1.3, True),
                (120, 0.6, 2.0, True), (147, 0.0, 0.9, False))


def arrow(rgb: np.ndarray, snowy: bool) -> None:
    """The Lost Arrow, standing clear of the wall under Yosemite Point: a
    finger of gold granite, its west side in the sun, with its shadow on the
    rock behind and a ledge of trees at its foot. [rgb] is the wall, from row
    TOP down."""
    pad = 70
    x0, y0 = ARROW_AT[0] - pad, ARROW_AT[1] - TOP - 8
    H, W = ARROW_TALL + 60, pad * 2 + 50
    back = rgb[y0:y0 + H, x0:x0 + W]
    rng = np.random.default_rng(SEED + 50)
    ys = np.arange(H) - 8.0
    west, east = np.interp(ys, *zip(*ARROW_WEST)), np.interp(ys, *zip(*ARROW_EAST))

    def chipped(tall: float, by: float) -> np.ndarray:
        """An edge broken into blocks about [tall] high."""
        out, y = np.zeros(H), 0
        while y < H:
            n = int(tall * rng.uniform(0.4, 1.7))
            out[y:y + n] = rng.uniform(-by, by)
            y += n
        return out
    mid = pad + ys * 0.05
    left, right = np.round(mid - west + chipped(9, 1.3)), np.round(mid + east + chipped(8, 1.5))
    corner = np.round(mid + east * np.interp(ys, (0, 60, 176), (-0.05, 0.25, 0.10)) + chipped(15, 2.2))
    turn = corner + np.round(east * 0.30) + chipped(8, 1.6)
    xx, yy = np.meshgrid(np.arange(W), ys)
    row = lambda a: a[:, None]  # noqa: E731
    top = np.maximum(0, (xx - (pad - 5)) * 0.55)  # the summit slopes off east
    foot = ARROW_TALL - 14 + (xx - pad) * 0.36 + (calm.fold(W, H, 7, 200, SEED + 55) - 0.5) * 7
    body = (xx >= row(left)) & (xx <= row(right)) & (yy >= top) & (yy <= foot)
    # what it throws on the wall behind
    ragged = calm.fold(W, H, 9, 13, SEED + 51) * 7
    cast = ~body & (xx > row(mid)) & (yy > 14 + (xx - row(right)) * 0.9 + ragged) & (yy < foot + 3) \
        & (xx < row(right + 9 + np.minimum(ys * 0.13, 17)) + ragged)
    back[cast] = np.round(back[cast] * np.array([0.70, 0.74, 0.84])).astype(np.uint8)
    gold = np.round(calm.hexes(calm.ROCK["granite"]) * 0.45 + calm.hexes(calm.ROCK["tawny"]) * 0.55).astype(np.uint8)
    worn, dim = calm.fold(W, H, 10, 34, SEED + 52), calm.fold(W, H, 7, 22, SEED + 56)
    sunny, shade = body & (xx <= row(corner)), body & (xx > row(turn))
    level = np.where(sunny, np.where(worn > 0.60, 8, np.where(worn < 0.30, 6, 7)), np.where(shade, np.where(dim > 0.58, 3, 2), np.where(dim > 0.5, 5, 4)))
    # the long cracks, then the joints across
    for at, y1, y2 in ((0.45, 24, 88), (0.72, 95, 170), (0.30, 104, 150)):
        for r in range(y1 + 8, y2 + 8):
            x = int(round(left[r] + (corner[r] - left[r]) * at + math.sin(r * 0.09 + at * 9) * 1.3))
            level[r, x], level[r, x + 1] = 4, 8
    for y, f0, f1, _ledge in ARROW_JOINTS:
        k = y + 8
        a, b, c = left[k], corner[k], right[k]
        for x in range(int(np.interp(f0, (0, 1, 2), (a, b, c))), int(np.interp(f1, (0, 1, 2), (a, b, c))) + 1):
            r = k + int(round((x - b) * (0.20 if x <= b else -0.34) + math.sin(x * 0.9)))
            level[r, x] = 3 if x <= b else 1
            if x <= b:
                level[r + 1, x] = 8
    level[body & ~np.roll(body, 1, axis=1)] = 8  # the lit edge
    level[body & ~np.roll(body, -1, axis=1)] = 1
    level[body & np.roll(~body, 1, axis=0) & sunny] = 8
    back[body] = gold[np.clip(level, 0, 8)][body]
    if snowy:
        cap = body & (yy < top + 4 + calm.fold(W, H, 5, 5, SEED + 53) * 3)
        back[cap] = SNOWED[4]
        back[cap & (xx > row(corner))] = SNOWED[2]
        for y, _f0, _f1, ledge in ARROW_JOINTS:
            for x in range(int(left[y + 8]), int(corner[y + 8]) + 1) if ledge else ():
                r = y + 8 + int(round((x - corner[y + 8]) * 0.20))
                if body[r, x]:
                    back[r - 1 - int(3 * worn[r, x]):r, x] = SNOWED[4]
    # the same air as the wall's
    deep = row(np.floor(np.clip(ys / ARROW_TALL, 0, 1) * 5) / 5 * 0.20)[..., None]
    back[body] = np.round(back * (1 - deep) + AIR * deep).astype(np.uint8)[body]
    # its foot stands in the trees of the ledge below it
    thick = 9 * np.clip(1 - np.abs(xx - pad - 14) / 62, 0, 1) ** 0.6
    shelf = (yy > foot - 1) & (yy <= foot + thick) & (thick > 3)
    ground = (SNOWED if snowy else DUFF)[np.where(calm.fold(W, H, 14, 6, SEED + 57) > 0.5, 2, 1)]
    back[shelf] = np.round(ground * 0.78 + AIR * 0.22).astype(np.uint8)[shelf]
    for x in sorted(rng.uniform(pad - 40, pad + 66, 34).astype(int).tolist(), key=lambda q: rng.random()):
        r = int(foot[0, x] + 8 + rng.uniform(0, max(1.0, thick[0, x])))
        stamp, a = pine(int(rng.integers(7, 13)), 0 if x < pad + 20 else -1, snowy)
        l = x - a.shape[1] // 2
        part = back[r - a.shape[0]:r, l:l + a.shape[1]]
        part[a] = np.round(stamp * 0.80 + AIR * 0.20).astype(np.uint8)[a]


def lip(rgb: np.ndarray, solid: np.ndarray, seed: int, snowy: bool) -> None:
    """The broken edge of the land above, lit (or under its snow), and the
    shade under it, as round the other overlooks (views32.paint_drop)."""
    top = [SNOWED[1], SNOWED[3], SNOWED[4], SNOWED[4]] if snowy else V.LIP
    rng = np.random.default_rng(seed)
    d = ndi.distance_transform_edt(np.pad(solid, ((1, 0), (0, 0)), constant_values=False))[1:]
    near = solid & (d < 40)
    ids, n = V.blocks(near, 15.0, rng)
    wide = np.append(3.5 + rng.random(n) ** 1.4 * 6.5, 0.0)[ids]
    turn = wide + np.append(3.0 + rng.random(n) * 4.5, 0.0)[ids]
    tops = near & (d <= wide)
    rock = ndi.binary_opening(near & (d <= turn) | ~solid, np.ones((4, 4), bool)) & solid | near & (d <= 4)
    tops &= rock
    # its shadow on the wall
    for far, f in ((turn + 26, 0.90), (turn + 14, 0.84), (turn + 5, 0.80)):
        m = near & ~rock & (d <= far + V.noise(*solid.shape, 16, 9, rng) * 4)
        rgb[m] = np.round(rgb[m] * np.array([f * 0.985, f, min(1.0, f * 1.035)])).astype(np.uint8)
    rgb[solid & ~rock & ndi.binary_dilation(rock)] = V.EDGE
    tone = np.append(rng.random(n), 0.0)[ids]
    rgb[rock] = V.TURN[1]
    rgb[rock & (tone > 0.66)] = V.TURN[0]
    rgb[rock & (tone < 0.3) | rock & (d > turn - 1.5)] = V.TURN[2]
    grain = V.noise(*solid.shape, 5, 3.5, rng)
    rgb[tops] = top[2]
    rgb[tops & (tone > 0.6) & (grain > -0.5)] = top[3]
    rgb[tops & ((tone < 0.25) | (grain < -0.62))] = top[1]
    across, down = V.shifted(ids, 0, 1), V.shifted(ids, 1, 0)
    joint = tops & ((across != ids) | (down != ids)) & (across >= 0) & (down >= 0)
    if snowy:  # drifted over: only here and there does a joint show
        joint &= grain > 0.35
    rgb[joint] = top[0]
    rgb[tops & ~joint & (V.shifted(joint, 0, 1) | V.shifted(joint, 1, 0))] = top[3]


def save(rgb: np.ndarray, solid: np.ndarray, name: str, out: str | None, snowy: bool) -> None:
    a = np.dstack([rgb, np.where(solid, 255, 0).astype(np.uint8)])
    a[~solid] = 0
    if out:
        path = os.path.join(out, name + ("_snow" if snowy else "") + ".png")
    else:
        path = os.path.join(SPRITES, "seasons", name + "_snow.png") if snowy else os.path.join(SPRITES, name + ".png")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    Image.fromarray(a, "RGBA").save(path, optimize=out is None)
    print("  " + os.path.relpath(path, ROOT))


def main() -> None:
    args = sys.argv[1:]
    out = args[1] if args[:1] == ["--out"] else None
    land = Land()
    rim = rims()
    above = from_above(land, rim)
    c0, c1, r1 = TRAIL_AT - 130, TRAIL_AT + TRAIL_SIZE[0] + 130, 1792 + 2000
    beside = face_on(land, rim, c0, c1, TOP, r1)
    # two thousand feet of rock: the stains come and go down it
    wept = calm.fold(c1 - c0, r1 - TOP, 70, 260, SEED + 7) > 0.56
    for snowy in (False, True):
        wall, lit = paint(land, above, None, SEED, snowy)
        sheer, _ = paint(land, beside, lit["norm"], SEED + 9, snowy, wept=wept)
        # the walls beside the trail stand out in front of the rest
        rows = np.arange(BOTTOM - TOP)[:, None]
        x = np.arange(WIDE)[None, :]
        rag = (calm.fold(1, BOTTOM - TOP, 1, 26, SEED + 5) - 0.5) * 34 + (calm.fold(1, BOTTOM - TOP, 1, 7, SEED + 6) - 0.5) * 12
        left, right = TRAIL_AT - 44 - rows * 0.12 + rag, TRAIL_AT + TRAIL_SIZE[0] + 44 + rows * 0.12 + rag
        front = (x > left) & (x < right)
        front[:, :c0] = front[:, c1:] = False
        wall.rgb[:, c0:c1][front[:, c0:c1]] = sheer.rgb[:BOTTOM - TOP][front[:, c0:c1]]
        for side, f in ((x > right - 3) & front, 0.74), ((x < left + 2) & front, 1.12), ((x >= right) & (x < right + 7), 0.82):
            wall.rgb[side] = np.clip(np.round(wall.rgb[side] * f), 0, 255).astype(np.uint8)
        arrow(wall.rgb, snowy)
        for name, (x0, h) in MAPS.items():
            solid = drop_of(name + "_drop")
            rgb = np.zeros((*solid.shape, 3), np.uint8)
            rgb[TOP:h] = wall.rgb[:h - TOP, x0:x0 + solid.shape[1]]
            lip(rgb, solid, SEED + x0, snowy)
            save(rgb, solid, name + "_drop", out, snowy)
        solid = drop_of("falls_trail_walls")
        rgb = np.zeros((*solid.shape, 3), np.uint8)
        part = sheer.rgb[1792 - TOP:, TRAIL_AT - c0:TRAIL_AT - c0 + TRAIL_SIZE[0]]
        rgb[:len(part)] = part
        save(rgb, solid, "falls_trail_walls", out, snowy)


if __name__ == "__main__":
    main()
