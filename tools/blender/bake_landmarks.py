"""Bakes three rocks people come to see close to, which the lidar, looking down
from above, doesn't show:

  arch_rock         the two great boulders Highway 140 squeezes between at the
                    Arch Rock Entrance, with the road and the woods past them
  indian_rock_arch  the natural arch on Indian Ridge, about 15 feet high
  overhanging_rock  Glacier Point's slab over the Valley

  python tools/blender/bake_landmarks.py [--out DIR] [name ...]
  godot --headless --path . --import

Each is built in the round: blocks of granite with flat, worn faces, chipped,
split along their joints and, for the arches, cut through. Blender lights them
like the other formations (formation_model.py) and formation_pixels.py paints
them, summer and winter, with their light maps. The feet stay where the maps'
collision has them. The Python is bake_formations.py's.
"""

import argparse
import math
import os
import tempfile
from dataclasses import dataclass, field

import numpy as np
from scipy import ndimage as ndi
from scipy.spatial import cKDTree

import bake_formations as B
import calm
import formation_model as model
import formation_pixels as pixels
import normals
from formation_shape import fold

SKY = (143, 187, 211)
SPRITES = os.path.join(B.ROOT, "assets", "sprites")
FACES = (0.03, 0.14)  # what model.tags() paints the faces: formation_pixels.Light takes these for rock


def turning(yaw, pitch, roll):
    """The turn round the upright, the crosswise and the sight axis (degrees)."""
    a, b, c = (math.radians(v) for v in (yaw, pitch, roll))
    y = np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]])
    x = np.array([[1, 0, 0], [0, math.cos(b), -math.sin(b)], [0, math.sin(b), math.cos(b)]])
    z = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    return z @ x @ y


@dataclass
class Block:
    """A block of granite: the space inside some flat faces. Px: x right, y up
    from the ground, z toward the viewer."""
    at: tuple
    size: tuple  # half its width, height and depth
    turn: tuple = (0, 0, 0)
    sides: int = 24
    square: float = 1.35  # 1 a brick, 2 an egg

    def planes(self, rng):
        k = np.arange(self.sides) + 0.5
        lift, round_ = np.arccos(1 - 2 * k / self.sides), np.pi * (1 + 5 ** 0.5) * k + rng.uniform(0, 6.28)
        n = np.stack([np.cos(round_) * np.sin(lift), np.cos(lift), np.sin(round_) * np.sin(lift)], 1) + rng.normal(0, 0.16, (self.sides, 3))
        n /= np.linalg.norm(n, axis=1, keepdims=True)
        out = ((np.abs(n) * self.size) ** self.square).sum(1) ** (1 / self.square) * rng.uniform(0.86, 1.02, self.sides)
        return n @ turning(*self.turn).T, out


@dataclass
class Joint:
    """A crack: in the plane through [at] that faces [way], [long] px each way
    from there and closing toward its ends, [wide] px across, [deep] px into
    the rock."""
    at: tuple
    way: tuple
    long: float
    wide: float = 1.2
    deep: float = 6.0


@dataclass
class Landmark:
    sprite: str
    size: tuple
    ground: float  # rows from the picture's bottom up to the ground under the rock's middle
    look: float  # degrees the view looks down on it
    deep: float  # how far the rock reaches toward us and away
    blocks: list
    hole: list = None  # an arch's opening: its outline, (x, y)
    flare: float = 0.0  # how much wider it is in front than behind (a share of its width)
    joints: list = field(default_factory=list)
    chips: float = 30.0  # the faces' own smaller planes, px across
    rough: float = 1.6  # and how far those stand in and out
    gold: float = 0.05
    snows: bool = True  # not at Arch Rock, 2,900 feet up: its storms are rain (Climate.RAIN_BELOW_FT)
    streaks: float = 0.5
    moss: float = 0.0  # share of its upward faces with moss on
    seed: int = 1


ROCKS = {
    # the left one leans on the right one, and the seam between them runs up from the opening
    "arch_rock": Landmark(
        "el_portal/arch_rock", (344, 232), 12, 10, 84,
        [Block((-90, 86, 0), (78, 112, 60), (16, -9, -14), 34, 1.55), Block((91, 74, -4), (69, 100, 58), (-16, -10, 13), 32, 1.55),
         Block((-8, 152, -20), (54, 32, 36), (12, -6, -16), 24, 1.5), Block((-141, 20, 44), (25, 24, 20), (30, -10, 6), 16),
         Block((-88, 8, 58), (34, 15, 16), (10, -10, -5), 18), Block((140, 18, 42), (26, 24, 20), (-20, -10, -5), 16),
         Block((84, 8, 54), (34, 14, 16), (15, -10, 6), 18), Block((112, 5, 68), (12, 9, 9), (40, -5, 0), 14), Block((-118, 5, 70), (11, 8, 8), (10, -5, 0), 14)],
        hole=[(-45, -30), (-43, 26), (-37, 60), (-27, 94), (-13, 122), (-3, 129), (6, 121), (19, 91), (32, 56), (41, 20), (45, -30)], flare=0.22,
        joints=[Joint((4, 158, 20), (1.0, 0.22, 0.1), 46, 2.6, 16), Joint((-112, 118, 40), (0.34, 1.0, 0.2), 44), Joint((-70, 62, 50), (1.0, -0.36, 0.2), 40),
                Joint((104, 104, 40), (0.46, 1.0, -0.1), 40), Joint((84, 46, 50), (1.0, 0.42, 0.1), 34)],
        chips=34, rough=1.5, gold=0.03, streaks=1.2, moss=0.12, seed=140, snows=False),
    "indian_rock_arch": Landmark(
        "north_rim/indian_rock_arch", (152, 100), 5, 10, 40,
        [Block((-54, 30, 0), (21, 38, 20), (12, -9, 4), 20), Block((-41, 60, -3), (29, 18, 17), (0, -8, -26), 18),
         Block((1, 67, -3), (45, 11.5, 14), (4, -6, 3), 22, 1.25), Block((52, 29, 0), (19, 38, 20), (-14, -9, -4), 20), Block((41, 60, -2), (25, 15, 16), (10, -8, 24), 18),
         Block((-64, 6, 14), (9, 9, 9), (20, -5, 0), 14), Block((63, 6, 15), (9, 8, 9), (-20, -5, 0), 14), Block((-13, 75, -6), (17, 5.5, 10), (0, -6, -5), 14)],
        hole=[(-36, -20), (-38, 16), (-35, 34), (-25, 49), (-7, 57), (12, 58), (27, 50), (36, 35), (39, 16), (37, -20)], flare=0.20,
        joints=[Joint((-25, 66, 8), (1.0, 0.45, 0.1), 16, 1.0, 5), Joint((24, 70, 8), (1.0, -0.6, 0.0), 16, 1.0, 5), Joint((-58, 34, 14), (0.22, 1.0, 0.1), 16, 1.0, 4),
                Joint((56, 24, 14), (-0.26, 1.0, 0.0), 15, 1.0, 4)],
        chips=17, rough=1.2, gold=0.03, streaks=0.0, moss=0.05, seed=152),
    "overhanging_rock": Landmark(
        "glacier/overhanging_rock", (100, 60), 5, 20, 34,
        [Block((14, 32, 0), (64, 6.0, 15), (4, -4, 2.0), 26, 1.12), Block((32, 24, -1), (52, 5.5, 14), (-3, -4, 3), 22, 1.12), Block((46, 15, 0), (44, 7.5, 17), (6, -6, 2), 20, 1.15),
         Block((56, 4, 2), (38, 9.5, 19), (-8, -6, 0), 20, 1.2), Block((42, 39, -7), (10, 3.5, 7), (20, -4, 3), 14)],
        chips=13, rough=0.8, gold=0.0, streaks=0.0, moss=0.0, seed=163),
}


# --------------------------------------------------------------- the shape

def outline(points, x, y):
    """How far inside the outline [points] each (x, y) lies (below 0: out),
    and which of its sides is nearest."""
    a = np.array(points, np.float32)
    b = np.roll(a, -1, axis=0)
    best, side, inside = np.full(x.shape, 1e9, np.float32), np.zeros(x.shape, np.int32), np.zeros(x.shape, bool)
    for k, ((x0, y0), (x1, y1)) in enumerate(zip(a, b)):
        t = np.clip(((x - x0) * (x1 - x0) + (y - y0) * (y1 - y0)) / max((x1 - x0) ** 2 + (y1 - y0) ** 2, 1e-6), 0, 1)
        d = np.hypot(x - x0 - t * (x1 - x0), y - y0 - t * (y1 - y0))
        side = np.where(d < best, k, side)
        best = np.minimum(best, d)
        if y0 != y1:
            inside ^= ((y0 > y) != (y1 > y)) & (x < (x1 - x0) * (y - y0) / (y1 - y0) + x0)
    return np.where(inside, best, -best), side


def shape_of(lm):
    """How far outside the rock every point of the space the picture looks
    into lies (below 0: in it), and which of its faces is nearest. Axes: up
    the picture from its bottom, across, toward us."""
    rng = np.random.default_rng(lm.seed)
    W, H = lm.size
    up, x, near = np.meshgrid(np.arange(-3, H + 3, dtype=np.float32), np.arange(-3, W + 3, dtype=np.float32) - W / 2,
                              np.arange(-lm.deep, lm.deep + 1, dtype=np.float32), indexing="ij")
    c, s = math.cos(math.radians(lm.look)), math.sin(math.radians(lm.look))
    y, z = (up - lm.ground) * c + near * s, -(up - lm.ground) * s + near * c
    d, face = np.full(x.shape, 1e3, np.float32), np.zeros(x.shape, np.int32)
    count = 1
    for b in lm.blocks:
        ways, outs = b.planes(rng)
        far, own = np.full(x.shape, -1e3, np.float32), np.zeros(x.shape, np.int32)
        for k, (w, o) in enumerate(zip(ways, outs)):
            v = ((x - b.at[0]) * w[0] + (y - b.at[1]) * w[1] + (z - b.at[2]) * w[2] - o).astype(np.float32)
            own[v > far] = count + k
            far = np.maximum(far, v)
        far = ndi.gaussian_filter(far, 1.0)  # its edges are worn
        face = np.where(far < d, own, face)
        d = np.minimum(d, far)
        count += b.sides
    # chips: smaller planes, each leaning its own way
    skin = np.abs(d) < 9
    p = np.stack([x[skin], y[skin], z[skin]], 1)
    lo, hi = p.min(0) - lm.chips, p.max(0) + lm.chips
    n = int(np.prod((hi - lo) / lm.chips) * 1.2)
    sites = rng.uniform(lo, hi, (n, 3)).astype(np.float32)
    stretch = np.array([1.0, 0.62, 1.0], np.float32)  # granite's joints stand upright, so its chips are taller than wide
    _, k = cKDTree(sites * stretch).query(p * stretch, workers=-1)
    lean, step = rng.normal(0, 0.08, (n, 3)), rng.normal(0, lm.rough, n)
    d[skin] += np.clip(step[k] + ((p - sites[k]) * lean[k]).sum(1), -2.6 * lm.rough, 2.6 * lm.rough)
    face[skin] = face[skin] * n + k
    face[~skin] *= n
    count = (count + 1) * n
    if lm.hole:
        flare = 1 + lm.flare * near / lm.deep
        into, side = outline(lm.hole, x / flare, y / np.sqrt(flare))
        into -= fold3(x, y, z, lm.chips * 0.7, rng) * lm.rough * 1.4
        cut = into > d
        face = np.where(cut, count + side * 7 + np.floor((z + 200) / (lm.chips * 1.1)).astype(np.int32) % 7, face)
        d = np.maximum(d, into)
        count += (len(lm.hole) + 1) * 7
    for j in lm.joints:
        w = np.array(j.way) / np.linalg.norm(j.way)
        p, q, r = x - j.at[0], y - j.at[1], z - j.at[2]
        k = np.sqrt(p * p + q * q + r * r) / j.long
        off = np.abs(p * w[0] + q * w[1] + r * w[2] + fold3(x, y, z, j.long * 0.55, rng) * j.long * 0.12 + fold3(x, y, z, 7, rng) * 1.3)
        d = np.maximum(d, np.where(k < 1, np.minimum(j.wide * (1.1 - k) - off, d + j.deep), d))
    d = np.maximum(d, -(y + 6))  # it stands in the ground
    return d.astype(np.float32), face


def fold3(x, y, z, size, rng):
    """Smooth noise through space, about -1..1."""
    p = [(a - a.min()) / size for a in (x, y, z)]
    grid = rng.normal(0, 0.5, [int(a.max()) + 4 for a in p]).astype(np.float32)
    return ndi.map_coordinates(grid, [a + 1 for a in p], order=1, mode="nearest")


def skin_of(d):
    """The surface where [d] passes 0: its corners, in [d]'s own steps, and
    its faces of four, each with the cell it stands by."""
    into = d < 0
    cells = np.zeros([n - 1 for n in d.shape], np.uint8)
    for i in range(8):
        a, b, c = i >> 2, i >> 1 & 1, i & 1
        cells += into[a:a + cells.shape[0], b:b + cells.shape[1], c:c + cells.shape[2]]
    at = np.argwhere((cells > 0) & (cells < 8))
    index = np.full(cells.shape, -1, np.int32)
    index[tuple(at.T)] = np.arange(len(at), dtype=np.int32)
    total, hits = np.zeros((len(at), 3), np.float32), np.zeros(len(at), np.float32)
    for axis in range(3):
        u, v = (k for k in range(3) if k != axis)
        for i in range(4):  # the cell's four edges along [axis]
            a = at.copy()
            a[:, u] += i >> 1
            a[:, v] += i & 1
            b = a.copy()
            b[:, axis] += 1
            p, q = d[tuple(a.T)], d[tuple(b.T)]
            on = (p < 0) != (q < 0)
            point = a.astype(np.float32)
            point[on, axis] += p[on] / (p[on] - q[on])
            total[on] += point[on]
            hits += on
    faces = []
    for axis in range(3):
        u, v = (axis + 1) % 3, (axis + 2) % 3
        here = np.moveaxis(into, axis, 0)
        e = np.argwhere(here[:-1] != here[1:])
        out = here[tuple(e.T)]
        g = np.empty_like(e)
        order = [axis] + [k for k in range(3) if k != axis]
        g[:, order] = e
        ok = (g[:, u] > 0) & (g[:, v] > 0) & (g[:, u] < cells.shape[u]) & (g[:, v] < cells.shape[v])
        g, out = g[ok], out[ok]
        ring = []
        for du, dv in ((1, 1), (0, 1), (0, 0), (1, 0)):
            q = g.copy()
            q[:, u] -= du
            q[:, v] -= dv
            ring.append(index[tuple(q.T)])
        ring = np.stack(ring, 1)
        faces.append(np.where(out[:, None], ring, ring[:, ::-1]))
    return total / np.maximum(hits, 1)[:, None], np.concatenate(faces)


# -------------------------------------------------------------- the picture

def shoot(lm, folder):
    """The rock's renders: its light, its faces, and how they stand."""
    W, H = lm.size
    d, face = shape_of(lm)
    v, f = skin_of(d)
    mid = v[f].mean(1)
    own = face[tuple(np.clip(np.round(mid).astype(int), 0, np.array(d.shape) - 1).T)]
    corners = np.stack([v[:, 1] - 3 + 0.5, v[:, 0] - 3 - H + 0.5, v[:, 2] - lm.deep], 1)
    a, b, c = (corners[f[:, k]] for k in (0, 1, 3))
    way = np.cross(b - a, c - a)
    way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-6)
    rng = np.random.default_rng(lm.seed + 1)
    kinds, own = np.unique(own, return_inverse=True)
    model.start(W, H)
    ob = model.mesh("rock", corners, f, rng.permutation(np.linspace(*FACES, len(kinds)))[own])
    # the ground: unseen, but it keeps the sky off the rock's foot
    s, c = math.sin(math.radians(lm.look)), math.cos(math.radians(lm.look))
    far = 400
    ground = [(x, lm.ground - H - q * s, q * c) for x, q in ((-far, -far), (W + far, -far), (W + far, far), (-far, far))]
    model.mesh("ground", np.array(ground), np.array([[0, 3, 2, 1]]), 0.0)
    at = os.path.join(folder, "rock")
    out = {"tag": model.tags(at + "_tag.png"), "sun": model.render(at + "_sun.png", sun=B.SUN, samples=24),
           "sky": model.render(at + "_sky.png", sky=1.0, samples=48)}
    for name, value in (("across", way[:, 0] * 0.4 + 0.5), ("up", way[:, 1] * 0.4 + 0.5), ("z", mid[:, 2] / d.shape[2] * 0.8 + 0.1)):
        ob.data.attributes["tag"].data.foreach_set("value", value.astype(np.float32))
        ob.data.update()
        out[name] = model.tags(at + "_%s.png" % name)
    out["across"], out["up"] = (out["across"] - 0.5) / 0.4, (out["up"] - 0.5) / 0.4
    out["z"] = (out["z"] - 0.1) / 0.8 * d.shape[2]
    return out


def picture(lm, a):
    """The renders cut into tones and coloured."""
    W, H = lm.size
    rock = a["tag"] > 0.02
    lab = pixels.each(a["tag"], rock)
    # bare rock is seen through its cracks' stray pixels
    facing = np.where(rock, np.clip(a["sun"] / max(float(np.quantile(a["sun"][rock], 0.97)), 0.05), 0, 1), 0)
    steep = np.where(rock, np.clip(1.25 - 1.3 * np.maximum(a["up"], 0), 0, 1), 0)
    light = pixels.Light(a["sun"], a["sky"], a["tag"], lab, rock, facing, flat=0.6)
    pic = pixels.Picture(light, "granite", steep, lm.seed)
    pic.warmth(lm.gold, lm.seed + 20)
    rim = rock & ~np.vstack([np.zeros((1, W), bool), rock[:-1]])
    pic.streaks(ndi.binary_dilation(rim, iterations=6) & rock, lm.streaks, lm.seed + 21, long=(24, 90))
    if lm.moss:
        # on what faces up, most of all in the corners little sky gets into
        lies = np.clip(a["up"], 0, 0.7) - ndi.gaussian_filter(a["sky"], 2.0) * 0.8 + fold(W, H, 11, 6, lm.seed + 31) * 0.25
        level = rock & (ndi.median_filter(a["up"], 5) > 0.2)
        pic.dye(calm.tidy(level & (lies > np.quantile(lies[level], 1 - lm.moss)), 12), "meadow", less=3)
    return pic


# ------------------------------------------------ the road under Arch Rock

# the ground painter's (tools/art32/ground32)
ASPHALT = ["2e3035", "373a3f", "42454a", "4e5155"]
GRAVEL = ["76543c", "8f6c47", "a68656", "bd9d69"]


def beyond(lm, folder):
    """What shows through Arch Rock, summer and winter: the road bending away
    up the canyon, oaks and pines beside it, the canyon's far side."""
    W, H = lm.size
    rng = np.random.default_rng(lm.seed + 60)
    level = H - 38  # the row the road goes out of sight on
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
    mid = W / 2
    # the far side, in haze, under a scrap of sky
    ridge = level - 78 + fold(W, 1, 26, 1, lm.seed + 62)[0] * 7 - (xs[0] - mid) * 0.32
    far = calm.hexes(["7690a4", "869eb0", "97aebd"])[np.clip(((fold(W, H, 16, 20, lm.seed + 63) + 1) * 1.5).astype(int), 0, 2)]
    out = np.where((ys > ridge[None])[..., None], far, np.array(SKY))
    snowy = np.where((ys > ridge[None])[..., None], calm.hexes(["9db4cc", "b3c8da", "c9d9e6"])[np.clip(((fold(W, H, 16, 20, lm.seed + 63) + 1) * 1.5).astype(int), 0, 2)], np.array(SKY))
    # the ground, and the road over it
    k = np.clip((ys - level) / (H - level), 0, 1)
    ground = ys > level + fold(W, H, 14, 200, lm.seed + 64) * 1.5 - 2
    dirt = calm.hexes(GRAVEL)[np.clip((1.6 + fold(W, H, 9, 3, lm.seed + 65) * 1.8).astype(int), 0, 3)]
    at, half = mid - 4 + 30 * (1 - k) ** 2, 9 + 23 * k ** 1.1  # it meets the map's road along the bottom row
    road = np.abs(xs - at) < half
    tone = 1 + (np.abs(xs - at) > half * 0.68) + (k < 0.42)  # out in the sun past the arch
    grey = calm.hexes(ASPHALT)[np.clip(tone, 0, 3)]
    low = np.where(road[..., None], grey, np.where((k > 0.42)[..., None], dirt * np.array([0.72, 0.76, 0.88]), dirt))
    out = np.where(ground[..., None], low, out)
    snowy = np.where(ground[..., None], np.where(road[..., None], low, calm.hexes(calm.SNOW)[np.where(k > 0.42, 1, 3)]), snowy)
    # the trees, three depths of them, and how much air stands before each
    for n, (rows, sizes, tight, air) in enumerate((((-58, -20), (9, 17), 5.0, 0.34), ((-26, -3), (20, 34), 7.0, 0.14), ((0, 9), (32, 54), 10.0, 0.0))):
        spots = []
        for row in np.linspace(*rows, 5):
            for x in np.arange(mid - 66, mid + 66, tight):
                x, y = x + rng.uniform(-0.5, 0.5) * tight, level + row + rng.uniform(-2, 2)
                if y > ridge[int(x)] and (n < 2 or abs(x - mid - 23) > 15):
                    spots.append((x, y, 50.0 + row, rng.uniform(*sizes), rng.integers(0, 30), rng.uniform(0, 6.28)))
        model.start(W, H)
        model.trees(spots, lm.seed + 61 + n, (0.35, 0.3, 0.35))
        to = os.path.join(folder, "beyond%d" % n)
        tag, sun, sky = model.tags(to + "_tag.png"), model.render(to + "_sun.png", sun=B.SUN, samples=16), model.render(to + "_sky.png", sky=1.0, samples=16)
        tone, which = pixels.leaves(sun, sky, tag, lm.seed + n, 0.35)
        for img, white in ((out, False), (snowy, True)):
            leaf = np.stack([calm.hexes(r) for r in pixels.WOODS["conifer"]])[which, tone].astype(np.float32)
            if white:
                leaf = np.where((tone >= 3)[..., None], calm.hexes(calm.SNOW)[np.clip(tone, 0, 4)], leaf)
            m = tag >= 0.45
            img[m] = np.round(leaf * (1 - air) + pixels.HAZE * air)[m]
    return [np.dstack([np.clip(v, 0, 255), np.full((H, W), 255)]).astype(np.uint8) for v in (out, snowy)]


def bake(name, out):
    lm = ROCKS[name]
    W, H = lm.size
    with tempfile.TemporaryDirectory() as folder:
        a = shoot(lm, folder)
        through = beyond(lm, folder) if name == "arch_rock" else None
    pic = picture(lm, a)
    rock = pic.light.stone
    imgs = [pic.summer(), pic.winter(a["z"], level=np.maximum(a["up"], 0))]
    tilts = pic.tilts(a["z"], a["across"])
    if through:
        opening = ndi.binary_fill_holes(np.vstack([rock, np.ones((1, W), bool)]))[:-1] & ~rock
        for img, view in zip(imgs, through):
            img[opening] = view[opening]
        tilts[opening] = (128, 128, 255, 255)
    pixels.edged(imgs[1])
    folder, file = os.path.split(lm.sprite)
    for img, tail in zip(imgs, (file + ".png", "seasons/" + file + "_snow.png")[:1 + lm.snows]):
        img[img[..., 3] == 0] = 0
        path = os.path.join(out, tail) if out else os.path.join(SPRITES, folder, tail)
        B.write(path, img, ("rich_rock", "blender"))
    tilts[imgs[0][..., 3] == 0] = 0
    path = os.path.join(out, "normals", file + ".png") if out else normals.normal_path(os.path.join(SPRITES, lm.sprite + ".png"))
    B.write(path, tilts, ())
    if not out:
        normals.write_import(path)
    print("baked", name, flush=True)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("only", nargs="*", choices=[[], *ROCKS])
    p.add_argument("--out", default="")
    a = p.parse_args()
    for name in a.only or ROCKS:
        bake(name, a.out)


if __name__ == "__main__":
    main()
