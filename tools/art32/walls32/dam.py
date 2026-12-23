#!/usr/bin/env python3
"""Paints O'Shaughnessy Dam's pieces of Hetch Hetchy from the USGS's lidar,
which mapped the dam along with the rock it stands on:

  valley/hetch_hetchy_gorge.png  the Tuolumne's gorge under the dam, looked down
                                 into from the crest: the concrete face, the pool
                                 where the outlets come down, the river going off
                                 west between granite walls. The vista shader
                                 shows it in the drop west of the dam, with the
                                 sun and the snow in its "_sun" sheet as for the
                                 other overlooks (tools/vistas/overlooks.py)
  valley/hetch_hetchy_below.png  that drop's rim, where it runs along the dam:
                                 a concrete coping, not a broken cliff top (the
                                 rest of the sheet is views32.py's)
  valley/hetch_hetchy_tunnel_roof.png
                                 the foot of the granite rib that the Wapama
                                 trail's tunnel goes through, with a mouth at each
                                 end (scripts/world/tunnel_roof.gd thins it while
                                 you're inside). walls_calm.py paints the rest of
                                 the rib over its wall with rib()
  valley/hetch_hetchy_tunnel_floor.png
                                 what you walk on in there

They look at the real ground from the south and well above, the way the maps
do, in the calm style of docs/LOOK_TEST.md (calm.py). The map's dam runs north
and south and the real one a third of the way round from that, in an arc: the
picture is turned to match, and the arc drawn out straight.

    python3 tools/art32/walls32/dam.py            # all of it, in place
    python3 tools/art32/walls32/dam.py --out DIR  # to look first
    godot --headless --path . --import

Needs numpy, scipy, pillow, rasterio and numba; the heights are cached in
tools/vistas/cache/ (git-ignored).
"""
from __future__ import annotations

import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi
from scipy.interpolate import PchipInterpolator

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)

import calm  # noqa: E402
import dem as D  # noqa: E402
from elevation import View  # noqa: E402

VALLEY = os.path.join(ROOT, "assets", "sprites", "valley")
AT = D.utm(37.9484, -119.7868)  # just off the middle of the crest; all below in metres from here, east and north
# the crest's upstream edge from the tunnel to the parking lot, the foot of the
# concrete, and the river from the pool down
CREST = [(-198, 12), (-167, -3), (-130, -33), (-100, -70), (-80, -107), (-68, -147), (-63, -182)]
TOE = [(-194, -7), (-198, -40), (-211, -51), (-188, -50), (-174, -70), (-172, -88), (-162, -106), (-134, -113),
       (-122, -128), (-107, -144), (-91, -168), (-73, -188)]
RIVER = [(-166, -98), (-187, -111), (-220, -137), (-253, -157), (-277, -187), (-297, -213), (-317, -247), (-330, -280),
         (-348, -317), (-380, -372), (-430, -430)]

CONCRETE = calm.hexes(["4a4c5c", "666673", "838086", "a09a96", "b9b1a6", "cfc6b7", "e2dacb"])
WATER = calm.hexes(["1f5f6b", "2a7a80", "3f9a98", "8fd0c8", "e9f6f2"])
OAK = calm.hexes(["22392f", "34513a", "4f6e44", "7a9455"])
DEEP = np.array([58, 74, 104], np.float32)  # the shade down in a gorge


class Ground:
    def __init__(self, out: float = 700.0) -> None:
        self.dm = D.fetch(AT[0] - out, AT[1] - out, AT[0] + out, AT[1] + out, 1.0)
        self.soft = D.DEM(ndi.gaussian_filter(self.dm.z, 1.2), self.dm.e0, self.dm.n1, self.dm.res)


class Look:
    """Looking toward [bearing] from above: [px] pixels a metre across, [up] and
    [away] times that for a metre up and a metre farther off. Metre (0, 0) is
    [at], and stands at column [u0]; height [z0] there is at row [row0]. [bend]
    slides each row of the ground across (metres, by how far off it is)."""

    def __init__(self, at: tuple[float, float], bearing: float, px: float, up: float, away: float, u0: float,
                 row0: float, z0: float, bend=None) -> None:
        self.at, self.px, self.up, self.away, self.u0, self.row0, self.z0 = at, px, up, away, u0, row0, z0
        b = math.radians(bearing)
        self.fwd, self.right = (math.sin(b), math.cos(b)), (math.cos(b), -math.sin(b))
        self.bend = bend or (lambda v: np.zeros_like(v))

    def uv(self, dx, dn) -> tuple[np.ndarray, np.ndarray]:
        """Metres from AT as metres across and away."""
        x, y = np.asarray(dx, float) - self.at[0], np.asarray(dn, float) - self.at[1]
        v = x * self.fwd[0] + y * self.fwd[1]
        return x * self.right[0] + y * self.right[1] - self.bend(v), v

    def dot(self, dx: float, dn: float, z: float) -> tuple[float, float]:
        """The pixel that shows a point."""
        u, v = self.uv(dx, dn)
        return float(self.u0 + u * self.px), float(self.row0 - ((z - self.z0) * self.up + v * self.away) * self.px)

    def world(self, u: np.ndarray, v: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
        u = u + self.bend(v)
        return (AT[0] + self.at[0] + u * self.right[0] + v * self.fwd[0],
                AT[1] + self.at[1] + u * self.right[1] + v * self.fwd[1])

    def view(self, g: Ground, w: int, h: int, near: float, far: float, lower=None) -> tuple[View, np.ndarray, np.ndarray]:
        """What each pixel shows, and the metres across and away it lies.
        [lower](z, v): the ground's heights, let down where they'd stand in the way."""
        vs = np.arange(near, far, 0.35)
        u = (np.arange(w) + 0.5 - self.u0) / self.px
        e, n = self.world(np.broadcast_to(u[:, None], (w, len(vs))), np.broadcast_to(vs, (w, len(vs))))
        z = g.dm.sample(e, n)
        z = lower(z, vs[None, :]) if lower else z
        row = self.row0 - ((z - self.z0) * self.up + vs[None, :] * self.away) * self.px
        seen = np.minimum.accumulate(row, axis=1)
        rows = np.arange(h) + 0.5
        i = np.stack([np.searchsorted(-seen[c], -rows, side="left") for c in range(w)])
        hit = i < len(vs)
        i = np.minimum(i, len(vs) - 1)
        j, c = np.maximum(i - 1, 0), np.arange(w)[:, None]
        a, b = seen[c, j], seen[c, i]
        v = vs[j] + (vs[i] - vs[j]) * np.where(a - b > 1e-4, np.clip((a - rows) / (a - b + 1e-9), 0, 1), 1.0)
        u = np.broadcast_to(u[:, None], v.shape)
        e, n = self.world(u, v)
        gx, gy = g.soft.sample(e, n, g.soft.dzde), g.soft.sample(e, n, g.soft.dzdn)
        ln = np.sqrt(gx * gx + gy * gy + 1)
        across, off = gx * self.right[0] + gy * self.right[1], gx * self.fwd[0] + gy * self.fwd[1]

        def t(q: np.ndarray) -> np.ndarray:
            return np.ascontiguousarray(np.asarray(q).T).astype(np.float32)
        none = np.zeros(w, np.float32)
        return (View(np.ascontiguousarray(hit.T), np.ascontiguousarray(e.T), np.ascontiguousarray(n.T), t(g.dm.sample(e, n)),
                     t(v + 2000), t(-across / ln), t(1 / ln), t(off / ln), t(np.degrees(np.arctan(np.hypot(gx, gy)))), none, none),
                t(u), t(v))


def within(shape: tuple[int, int], pts: list[tuple[float, float]]) -> np.ndarray:
    im = Image.new("1", (shape[1], shape[0]), 0)
    ImageDraw.Draw(im).polygon([(float(x), float(y)) for x, y in pts], fill=1)
    return np.array(im)


def off_line(u: np.ndarray, v: np.ndarray, pts: list[tuple[float, float]]) -> tuple[np.ndarray, np.ndarray]:
    """Metres from each point to a line, and how far along it (0 to 1)."""
    best, along = np.full(u.shape, 1e9, np.float32), np.zeros(u.shape, np.float32)
    n = len(pts) - 1
    for k in range(n):
        (x0, y0), (x1, y1) = pts[k], pts[k + 1]
        dx, dy = x1 - x0, y1 - y0
        t = np.clip(((u - x0) * dx + (v - y0) * dy) / (dx * dx + dy * dy), 0, 1)
        d = np.hypot(u - x0 - t * dx, v - y0 - t * dy)
        m = d < best
        best[m], along[m] = d[m], (k + t[m]) / n
    return best, along


def oak(im: calm.Canvas, x: int, y: int, r: int, tone: int, rng: np.random.Generator) -> None:
    """A round-headed live oak seen from above and in front."""
    H, W = im.a.shape
    yy, xx = np.mgrid[-r:r + 1, -r:r + 1]
    lump = np.hypot(xx, yy * 1.2) * (1 + 0.10 * np.cos(np.arctan2(yy, xx) * int(rng.integers(4, 7)) + rng.random() * 6.28))
    for dy, dx in zip(*np.nonzero(lump <= r)):
        py, px = y - r + dy, x - r + dx
        if 0 <= py < H and 0 <= px < W:
            lit = -(dx - r) * 0.6 - (dy - r) * 0.8
            lv = 3 if lit > r * 0.55 else 2 if lit > -r * 0.15 else 1 if lit > -r * 0.75 else 0
            im.rgb[py, px] = OAK[int(np.clip(lv + tone, 0, 3))]
            im.is_rock[py, px] = False


def grow(im: calm.Canvas, lit: dict, dens: np.ndarray, seed: int, pines: float, tall: float) -> None:
    """Gray pines and oaks standing [dens] thick."""
    H, W = dens.shape
    rng = np.random.default_rng(seed)
    gy, gx = np.meshgrid(np.arange(6, H, 5.0), np.arange(3, W - 3, 6.0), indexing="ij")
    y = np.clip(gy + rng.uniform(-2.5, 2.5, gy.shape), 0, H - 1).astype(int).ravel()
    x = np.clip(gx + rng.uniform(-3, 3, gx.shape), 0, W - 1).astype(int).ravel()
    go = rng.random(len(y)) < dens[y, x]
    y, x = y[go], x[go]
    for k in np.argsort(y, kind="stable"):
        tone = 0 if lit["lam"][y[k], x[k]] > 0.35 else -1
        if rng.random() < pines:
            calm.pine(im, x[k], y[k], int(tall * rng.uniform(0.75, 1.3)), tone, rng)
        else:
            oak(im, x[k], y[k] - 2, int(rng.integers(3, 6)), tone, rng)


# ---------------------------------------------------------------------------
# the gorge

GORGE = (720, 860)  # the painting's size
CREST_AT = 578  # the column the crest's edge is drawn out along
# where the outlets let go in the dam's face, and where they come down
FALL_STEP = 41  # how the "_sun" sheet marks falling water (overlooks.py)
JETS = (((-157, -97, 1096), (-181, -113, 1066)), ((-151, -104, 1094), (-190, -119, 1066)))


def gorge_look() -> Look:
    look = Look((-135, -90), 327.0, 2.78, 0.58, 0.77, CREST_AT, 350, 1152.0)
    u, v = look.uv(*np.array(CREST, float).T)
    k = np.argsort(v)
    line = PchipInterpolator(v[k], u[k])
    lo, hi = float(v.min()), float(v.max())
    look.bend = lambda q: line(np.clip(q, lo, hi))
    return look


def gorge(g: Ground) -> tuple[np.ndarray, np.ndarray]:
    W, H = GORGE
    look = gorge_look()

    def lower(z: np.ndarray, v: np.ndarray) -> np.ndarray:
        # the hill on the near side would stand up in front of the dam
        cap = np.interp(v, (-330, -200, -118, -100), (1080, 1112, 1150, 1400))
        return np.where(z > cap, cap + (z - cap) * 0.22, z)
    view, u, v = look.view(g, W, H, -330.0, 330.0, lower)
    keep = np.ones((H, W), bool)
    lit = calm.relief(view, 1.0, keep)
    im = calm.rock(lit, keep, "granite", 401)
    steep = view.slope > 50
    calm.stains(im, steep, 0.8, 401)
    calm.joints(im, lit, steep, 1.0, 401)
    calm.edges(im, lit, view, keep)
    # the concrete, from the crest to its toe
    x, y = view.e - AT[0], view.n - AT[1]
    size = 900
    plan = within((size, size), [(px + size / 2, size / 2 - py) for px, py in CREST + [(40, -190), (40, 20)]]) \
        | within((size, size), [(px + size / 2, size / 2 - py) for px, py in CREST + TOE[::-1]])
    r = np.clip((size / 2 - y).astype(int), 0, size - 1)
    c = np.clip((x + size / 2).astype(int), 0, size - 1)
    dam = calm.tidy(ndi.gaussian_filter(plan[r, c].astype(np.float32), 1.5) > 0.5, 200)
    concrete(im, dam, view, u, v)
    # the river
    ru, rv = look.uv(*np.array(RIVER, float).T)
    d, along = off_line(u, v, list(zip(ru.tolist(), rv.tolist())))
    d = d + (calm.fold(W, H, 26, 18, 405) - 0.5) * 5.0
    wide = 7.5 + 4.0 * np.exp(-((along - 0.04) / 0.07) ** 2)
    low = view.z < 1090
    bank = low & ~dam & (d < wide + 3.0)
    wet = low & ~dam & (d < wide)
    wet, bank = calm.tidy(wet, 80), calm.tidy(bank, 80)
    # trees on the ledges and along the banks
    import geo
    cov = geo.cover(AT[0] - 700, AT[1] - 700, AT[0] + 700, AT[1] + 700)
    cr = np.clip(((AT[1] + 700 - view.n) / 10).astype(int), 0, cov.shape[0] - 1)
    cc = np.clip(((view.e - AT[0] + 700) / 10).astype(int), 0, cov.shape[1] - 1)
    woods = (cov[cr, cc] == 10) & (view.slope < 52)
    stand = np.clip(2.2 * (calm.fold(W, H, 44, 30, 406) - 0.34), 0, 1)
    dens = ndi.gaussian_filter(woods.astype(np.float32), 5.0) * stand * 0.75
    dens += 0.30 * np.clip(2.6 * (calm.fold(W, H, 30, 22, 407) - 0.60), 0, 1) * (view.slope < 45)
    dens[ndi.binary_dilation(dam | bank, iterations=5)] = 0
    im.rgb[bank] = calm.hexes(["6f7486"])[0]
    im.rgb[bank & (calm.fold(W, H, 7, 5, 408) > 0.55)] = calm.hexes(["9a9aa2"])[0]
    flow(im, wet, d, along, wide, W, H)
    lit["lam"] = np.where(dam, 1.0, lit["lam"])
    grow(im, lit, np.clip(dens, 0, 0.9), 409, 0.45, 15.0)
    # the farther down, the deeper in shade
    down = np.round(np.clip((1128.0 - view.z) / 60.0, 0, 1) * 4) / 4
    deep = (down * np.where(wet, 0.10, np.where(dam, 0.22, 0.34)))[..., None]
    im.rgb = tamed(np.round(im.rgb * (1 - deep) + DEEP * deep).astype(np.uint8))
    outlets(im, look)
    spray(im, look)
    jets = np.zeros((H, W), bool)
    for a, b in JETS:
        jets |= jet((H, W), look.dot(*a), look.dot(*b))
    # the sun gets down to the river only from mid-morning on
    sun = np.ones((H, W, 4), np.float32)
    sun[..., 0], sun[..., 3] = 1.0 - 0.8 * down, 1.0 - 0.6 * down
    sun[..., 1] = 1.0 - 0.4 * down * (down > 0.5)
    # snow lies on the flatter rock, and on the lit side of the trees
    lies = np.clip(0.62 - view.slope / 80.0 + (calm.fold(W, H, 24, 14, 420) - 0.5) * 0.25, 0, 0.6)
    lies[(view.slope > 44) & im.is_rock] = 0
    lum = im.rgb @ np.array([0.299, 0.587, 0.114])
    tree = ~im.is_rock & ~dam & ~bank & ~wet
    lies = np.where(tree, np.where(lum > np.median(lum[tree]), 0.42, 0.0), lies)
    lies[dam | ndi.binary_dilation(wet | bank, iterations=2)] = 0
    steps = np.where(lies > 0, 1 + np.floor(lies * 39 + 0.5), 0).astype(int)
    steps[jets] = FALL_STEP
    light = np.floor(sun * 5 + 0.5) / 5
    sheet = np.round(light * 255).astype(np.uint8)
    sheet[..., 0] = np.round(light[..., 0] * 5).astype(int) * (FALL_STEP + 1) + steps
    return np.dstack([im.rgb, np.full((H, W), 240, np.uint8)]), sheet


def tamed(rgb: np.ndarray) -> np.ndarray:
    """The palest rock let down a little, cooler: the world's own sun lifts it
    again, and it would burn out (as vista.gdshader does to the older views)."""
    c = rgb.astype(np.float32) / 255.0

    def ease(a: float, b: float, x: np.ndarray) -> np.ndarray:
        t = np.clip((x - a) / (b - a), 0, 1)
        return t * t * (3 - 2 * t)
    pale = ease(0.62, 0.90, c @ np.array([0.299, 0.587, 0.114], np.float32))
    pale = pale * (1 - ease(0.02, 0.12, c[..., 1] - np.maximum(c[..., 0], c[..., 2])))
    return np.round(c * (1 - pale[..., None] * (1 - np.array([0.66, 0.67, 0.74], np.float32))) * 255).astype(np.uint8)


def jet(shape: tuple[int, int], a: tuple[float, float], b: tuple[float, float]) -> np.ndarray:
    """The outlet's water: out of the dam level, then over and down."""
    H, W = shape
    out = np.zeros((H, W), bool)
    for y in range(int(a[1]), int(b[1]) + 1):
        t = (y - a[1]) / (b[1] - a[1])
        x, half = a[0] + (b[0] - a[0]) * t, 2.5 + 7.0 * t
        out[y, max(0, int(x - half)):int(x + half) + 1] = True
    return out


def outlets(im: calm.Canvas, look: Look) -> None:
    for a, _b in JETS:
        x, y = (int(round(q)) for q in look.dot(*a))
        im.rgb[y - 4:y + 4, x - 3:x + 6] = CONCRETE[1]
        im.rgb[y - 2:y + 3, x - 1:x + 4] = (22, 24, 36)
        im.rgb[y - 5, x - 3:x + 6] = CONCRETE[5]


def concrete(im: calm.Canvas, dam: np.ndarray, view: View, u: np.ndarray, v: np.ndarray) -> None:
    """The face in its lifts and blocks, streaked where water has come over."""
    H, W = dam.shape
    light = np.clip(view.nx * calm.LIGHT[0] + view.ny * calm.LIGHT[1] + view.nz * calm.LIGHT[2], 0, 1)
    tone = ndi.gaussian_filter(light, 3.0)
    lo, hi = np.percentile(tone[dam], (5, 95))
    lv = 3.0 + 2.6 * np.clip((tone - lo) / (hi - lo + 1e-6), 0, 1)
    lv += (calm.fold(W, H, 60, 26, 411) - 0.5) * 1.6
    lv = np.clip(np.round(lv), 2, 6).astype(int)
    # streaks from the crest down the face: along a line of the dam, u falls
    # as z does, so a streak keeps its v
    col = np.clip(((v + 130) * 2).astype(int), 0, 519)
    rng = np.random.default_rng(412)
    long, dark = np.zeros(520), np.zeros(520, int)
    at = 6
    while at < 514:
        run = int(rng.integers(1, 5))
        long[at:at + run] = rng.uniform(16, 78)
        dark[at:at + run] = 1 + (rng.random() < 0.35)
        at += run + int(rng.integers(3, 26))
    down = 1167.0 - view.z
    lv -= np.where((down < long[col]) & (down > 1), dark[col], 0)
    # each lift a hand's breadth of shadow, each block a joint
    lift = np.floor(view.z / 6.1)
    block = np.floor(v / 15.2)
    seam = (lift != np.roll(lift, 1, 0)) | (block != np.roll(block, 1, 0))
    lv = np.where(seam & dam, lv - 1, lv)
    im.rgb[dam] = CONCRETE[np.clip(lv, 1, 6)][dam]
    im.is_rock &= ~dam
    edge = dam & ~ndi.binary_erosion(dam, iterations=1, border_value=1)
    im.rgb[edge] = CONCRETE[0]


def flow(im: calm.Canvas, wet: np.ndarray, d: np.ndarray, along: np.ndarray, wide: np.ndarray, W: int, H: int) -> None:
    f = d / wide
    lv = np.where(f < 0.45, 0, np.where(f < 0.8, 1, 2))
    im.rgb[wet] = WATER[lv][wet]
    # threads of current, broken white where it steepens
    rough = calm.fold(W, H, 20, 4, 415)
    im.rgb[calm.tidy(wet & (rough > 0.70) & (f < 0.75), 6)] = WATER[2]
    im.rgb[calm.tidy(wet & (calm.fold(W, H, 14, 3, 416) > 0.80 - 0.10 * (along > 0.35)), 5)] = WATER[3]
    im.rgb[wet & ~ndi.binary_erosion(wet, iterations=1)] = WATER[3]


def spray(im: calm.Canvas, look: Look) -> None:
    """The pool boiling where the outlets come down in it."""
    H, W = im.a.shape
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    a = np.full((H, W), -1.0, np.float32)
    for _from, to in JETS:
        x, y = look.dot(*to)
        a = np.maximum(a, 1.15 - np.hypot((xx - x) / 40.0, (yy - y) / 24.0))
    a += (calm.fold(W, H, 12, 9, 418) - 0.5) * 0.55
    for cut, col in ((0.12, WATER[3]), (0.42, np.array([198, 232, 228], np.uint8)), (0.68, WATER[4])):
        im.rgb[calm.tidy(a > cut, 24)] = col


# the drop's rim along the dam: where the coping stands on the map, and the
# colour that shows the painting
COPING = (536, 548, 966, 1440)
MARKER = (35, 86, 121)


def coping(sheet: np.ndarray) -> None:
    """A concrete curb along the dam's edge, where the sheet had a cliff's."""
    x0, x1, y0, y1 = COPING
    rng = np.random.default_rng(425)
    out = x0 - 18
    for y in range(y0, y1):
        row = sheet[y]
        air = (row[:out, :3] == MARKER).all(axis=1) & (row[:out, 3] > 0)
        if y > 1024 or air[-6:].any():  # past the foot of the parking lot's wall
            last = int(np.nonzero(air)[0][-1])
            row[last:x1, :3], row[last:x1, 3] = MARKER, row[last, 3]
        else:
            row[out + 8:x1, :3], row[out + 8:x1, 3] = CONCRETE[1], 255
    sheet[y0:y1, x1:x1 + 20] = 0  # what the cliff's edge had on the walk
    top, face = sheet[y0:y1, x0:x1], sheet[y0:y1, x0 - 6:x0]
    top[..., 3], face[..., 3] = 255, 255
    top[..., :3] = CONCRETE[4]
    top[:, 0, :3], top[:, 1, :3] = CONCRETE[2], CONCRETE[6]
    top[:, -2, :3], top[:, -1, :3] = CONCRETE[3], CONCRETE[1]
    face[..., :3] = CONCRETE[1]
    face[:, :2, :3] = CONCRETE[0]
    worn = calm.fold(x1 - x0 - 4, y1 - y0, 5, 17, 426)
    top[:, 2:-2, :3][worn > 0.62] = CONCRETE[5]
    top[:, 2:-2, :3][worn < 0.30] = CONCRETE[3]
    for y in range(26, y1 - y0, 32):  # a joint for every slab of the walk
        top[y, :, :3], top[y + 1, 1:-1, :3] = CONCRETE[1], CONCRETE[6]
        face[y, :, :3] = CONCRETE[0]
        if rng.random() < 0.5:
            k = int(rng.integers(3, 9))
            top[y - 3:y, k:k + 2, :3] = CONCRETE[2]
    top[:2, :, :3], top[-2:, :, :3] = CONCRETE[1], CONCRETE[1]


# ---------------------------------------------------------------------------
# the granite rib over the tunnel

RIB_X, RIB_Y = 676, 176  # where the rib's picture lies on the map
RIB = (312, 516)
ROOF = (688, 556, 976, 690)  # the part of it that hangs over the tunnel (map pixels)
MOUTH = (608, 676)  # the rows the trail goes in at
TUNNEL_TOP = 598  # where its floor starts: the wall's own picture stops there


def rib(g: Ground) -> np.ndarray:
    """The rib of rock that comes down from the wall to the dam, as RGBA."""
    W, H = RIB
    look = Look((-190, 60), 288.0, 1.45, 0.95, 0.75, W / 2 - 4, H - 26, 1152.0)
    view, _u, _v = look.view(g, W, H, -90.0, 420.0)
    x, y = np.arange(W, dtype=np.float32), np.arange(H, dtype=np.float32)
    left = 26 + (calm.fold(1, H, 1, 34, 431)[:, 0] - 0.5) * 26 + (calm.fold(1, H, 1, 9, 432)[:, 0] - 0.5) * 9
    right = W - 26 + (calm.fold(1, H, 1, 34, 433)[:, 0] - 0.5) * 26 + (calm.fold(1, H, 1, 9, 434)[:, 0] - 0.5) * 9
    # it narrows a little as it goes up, and ends in a broken crest
    up = np.clip(1 - y / H, 0, 1)
    left, right = left + up * 16, right - up * 16
    # cut plumb where the tunnel's mouths are
    plumb = np.clip((y - (MOUTH[0] - RIB_Y - 34)) / 24, 0, 1)
    left, right = left + (22 - left) * plumb, right + (W - 22 - right) * plumb
    mid = (x - W / 2) / (W / 2)
    top = 34 + 60 * np.abs(mid) ** 2.2 + (calm.fold(W, 1, 26, 1, 435)[0] - 0.5) * 34 + (calm.fold(W, 1, 7, 1, 436)[0] - 0.5) * 8
    keep = (x[None, :] > left[:, None]) & (x[None, :] < right[:, None]) & (y[:, None] > top[None, :])
    foot = H - 6 + (calm.fold(W, 1, 18, 1, 437)[0] - 0.5) * 5
    keep &= y[:, None] < foot[None, :]
    keep = calm.tidy(keep, 200)
    lit = calm.relief(view, 1.0, keep)
    im = calm.rock(lit, keep, "granite", 440)
    steep = keep & (view.slope > 48)
    calm.stains(im, steep, 0.6, 440)
    calm.joints(im, lit, steep, 1.2, 440)
    calm.edges(im, lit, view, keep)
    # pines and oaks on its ledges, thicker where it leaves the wall
    high = np.clip((150 - (y[:, None] - top[None, :])) / 150, 0, 1)
    dens = np.clip(2.4 * (calm.fold(W, H, 34, 26, 441) - 0.52 + 0.30 * high), 0, 0.75) * (view.slope < 58)
    inner = ndi.binary_erosion(keep, iterations=7)
    dens = np.where(inner, dens, 0)
    dens[H - 130:] *= 0.0
    grow(im, lit, dens, 442, 0.6, 20.0)
    im.a &= keep | (im.rgb.any(axis=2) & im.a)
    # blocks fallen along both flanks, in heaps
    rng = np.random.default_rng(443)
    ramp = calm.hexes(calm.ROCK["granite"])
    heap = calm.fold(2, H, 1, 30, 444)
    fallen = []
    for side, line in ((-1, left), (1, right)):
        for _ in range(150):
            yy = rng.uniform(110, MOUTH[0] - RIB_Y - 14)
            if rng.random() < 3.0 * (heap[int(yy), max(side, 0)] - 0.46):
                s = min(2.6 * (1 + rng.pareto(2.6)), 11.0)
                fallen.append((yy, line[int(yy)] + side * rng.uniform(-9, 5), s))
    for yy, xx, s in sorted(fallen):
        if s < xx < W - s:
            calm._stone(im, xx, yy, s, s * 0.74, ramp, rng)
    out = im.out()
    mouths(out, left, right)
    return out


def mouths(out: np.ndarray, left: np.ndarray, right: np.ndarray) -> None:
    """Where the trail goes in on each side: a dark arch in a concrete collar,
    cut off by the rib's own edge."""
    H, W = out.shape[:2]
    y0, y1 = MOUTH[0] - RIB_Y, MOUTH[1] - RIB_Y
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    solid = out[..., 3] > 0
    dark = calm.hexes(["12131e", "242638"])
    for side, line in ((-1, left), (1, right)):
        into = (xx - line[:, None]) * -side  # pixels in from the rib's side
        lit = 2 if side < 0 else 0

        def arch(wide: float, high: float) -> np.ndarray:
            return solid & (into < wide) & (yy < y1) & (yy > y1 - high * np.sqrt(np.clip(1 - (into / wide) ** 2, 0, 1)) - 4)
        hole, collar = arch(26, 58), arch(32, 64)
        ring = collar & ~hole
        out[ring, :3] = CONCRETE[2 + lit]
        turn = np.floor(np.arctan2(y1 - yy, np.maximum(32 - into, 1)) * 9)
        out[ring & (turn != np.roll(turn, 1, 0)), :3] = CONCRETE[1 + lit]
        out[ring & ndi.binary_dilation(~collar & solid), :3] = CONCRETE[0]
        out[ring & ndi.binary_dilation(hole), :3] = CONCRETE[3 + lit]
        out[hole, :3] = dark[0]
        out[hole & (into < 7), :3] = dark[1]


def floor() -> np.ndarray:
    """What you walk on inside: rough granite either side of a trodden way
    with a puddle or two, daylight at both ends and a warm pool of light
    under each lamp."""
    H, W = 84, 256
    ramp = calm.hexes(["1c1d2b", "272938", "363847", "42434f", "4e4e59"]).astype(np.float32)
    lie = calm.fold(W, H, 40, 12, 610)
    side = np.minimum(np.arange(H), H - 1 - np.arange(H))[:, None] + (calm.fold(W, H, 10, 60, 612) - 0.5) * 12
    level = 2 + calm.steps(lie, 3, 40)
    level[side < 17] = 1
    level[side < 9] = 0
    rgb = ramp[level]
    xx, yy = np.meshgrid(np.arange(W) + 0.5, np.arange(H) + 0.5)
    lamps = (14, W / 2, W - 15)
    rough = (calm.fold(W, H, 14, 10, 614) - 0.5) * 0.12
    for x in lamps:
        far = np.hypot((xx - x) / 46, (yy - H / 2) / 33) + rough
        for reach, much in ((1.0, 0.13), (0.70, 0.15), (0.40, 0.17)):
            m = (far < reach)[..., None] * much
            rgb = rgb * (1 - m) + np.array([232, 170, 96]) * m
    for x, y, rx, ry in ((74, 50, 17, 5), (186, 34, 21, 6), (92, 30, 8, 3)):
        r = np.hypot((xx - x) / rx, (yy - y) / ry) + rough * 2
        rgb[r < 1.0] = (58, 70, 92)
        rgb[(r < 1.0) & (np.roll(r, 1, axis=0) >= 1.0)] = (112, 128, 148)
    out = np.minimum(xx, W - xx) + (calm.fold(1, H, 1, 16, 615) - 0.5) * 8
    for reach, much in ((30, 0.12), (17, 0.16)):
        m = (out < reach)[..., None] * much
        rgb = rgb * (1 - m) + np.array([214, 212, 206]) * m
    return np.dstack([np.round(rgb).astype(np.uint8), np.full((H, W), 255, np.uint8)])


def main() -> None:
    args = sys.argv[1:]
    dest = args[1] if args[:1] == ["--out"] else VALLEY
    os.makedirs(dest, exist_ok=True)
    keep = dest == VALLEY
    g = Ground()
    look = gorge_look()
    land, sun = gorge(g)
    Image.fromarray(land, "RGBA").save(os.path.join(dest, "hetch_hetchy_gorge.png"), optimize=keep)
    Image.fromarray(sun, "RGBA").save(os.path.join(dest, "hetch_hetchy_gorge_sun.png"), optimize=keep)
    below = np.array(Image.open(os.path.join(VALLEY, "hetch_hetchy_below.png")).convert("RGBA"))
    coping(below)
    Image.fromarray(below, "RGBA").save(os.path.join(dest, "hetch_hetchy_below.png"), optimize=keep)
    r = rib(g)
    x0, y0, x1, y1 = ROOF
    Image.fromarray(r[y0 - RIB_Y:y1 - RIB_Y, x0 - RIB_X:x1 - RIB_X], "RGBA").save(
        os.path.join(dest, "hetch_hetchy_tunnel_roof.png"), optimize=keep)
    Image.fromarray(floor(), "RGBA").save(os.path.join(dest, "hetch_hetchy_tunnel_floor.png"), optimize=keep)
    if not keep:
        Image.fromarray(r, "RGBA").save(os.path.join(dest, "hetch_hetchy_rib.png"))
    print("the outlets, for the drop's falls:", [[round(q) for p in jet for q in look.dot(*p)] for jet in JETS])


if __name__ == "__main__":
    main()
