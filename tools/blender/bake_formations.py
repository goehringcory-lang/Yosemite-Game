"""Bakes Yosemite's formations: the cliff walls over the maps and the peaks
and domes standing in them, modelled and lit in Blender, painted as the
game's pixel art (see README.md).

  godot --headless --path . res://tools/art32/ground32/dump.tscn -- DUMP_DIR
  python tools/blender/bake_formations.py DUMP_DIR [name ...]             # in place
  python tools/blender/bake_formations.py DUMP_DIR --out DIR [name ...]   # to look first
  godot --headless --path . --import

A name is a wall's map (el_capitan_meadow) or a peak (cathedral_peak); with
none, bakes them all. Writes each picture, its winter one and its light map.
The Python needs bpy, numpy, scipy, numba, rasterio and Pillow.
"""

import argparse
import copy
import hashlib
import json
import math
import os
import sys
import tempfile
from dataclasses import dataclass, field

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
for p in ("tools/vistas", "tools/normals", "tools/art32/walls32"):
    sys.path.insert(0, os.path.join(ROOT, p))
sys.path.insert(0, HERE)

import numpy as np  # noqa: E402
from PIL import Image, PngImagePlugin  # noqa: E402
from scipy import ndimage as ndi  # noqa: E402

import calm  # noqa: E402
import dem as D  # noqa: E402
import elevation as EV  # noqa: E402
import paint as PT  # noqa: E402  (walls32's: before massif, which puts the vistas' own first)
import walls_calm as WC  # noqa: E402
import massif  # noqa: E402
import normals  # noqa: E402
import formation_model as model  # noqa: E402
import formation_pixels as pixels  # noqa: E402
import formation_shape as shape  # noqa: E402

SUN = (-0.62, 0.60, 0.50)  # the game's light: from the upper left, a little in front
CACHE = os.path.join(ROOT, "tools", "vistas", "cache", "formations")


@dataclass
class Rock:
    """How a formation's rock breaks (see formation_shape.py)."""
    big: float = 2600  # a big plane's area, px
    tall: float = 3.4  # how much taller than wide
    lean: float = 0.30  # how far planes lean across and down, and stand out (px)
    dip: float = 0.07
    proud: float = 5.0
    small: float = 420  # the planes let into them
    small_tall: float = 2.4
    small_lean: float = 0.15
    plain: float = 0.35  # how many big planes have none
    corners: float = 0.8
    roofs: float = 0.8
    joints: float = 0.8
    sheets: float = 0.0  # how much it peels
    litter: float = 0.5  # blocks lying on its slopes
    ramp: str = "granite"
    gold: float = 0.14  # share of the cliffs iron-stained
    streaks: float = 0.8  # how water-streaked
    broken: float = 0.62  # how much of it is broken, and not one clean sweep
    loose: bool = True  # its gentler slopes are rubble, not clean slabs
    judge: float = 0.4  # rock this upright (0..1) and more sets how bright a tone is


ROCKS = {
    "wall": Rock(),
    "elcap": Rock(corners=0.7, roofs=0.6, joints=0.6, gold=0.15, streaks=0.7, broken=0.42),
    # smooth: broad sheets that peel like an onion
    "dome": Rock(big=5200, tall=1.5, lean=0.13, dip=0.08, proud=3.0, small=900, small_tall=1.4, small_lean=0.07, plain=0.6,
                 corners=0.25, roofs=0.9, joints=0.3, sheets=1.0, litter=0.3, gold=0.06, streaks=0.9, broken=0.45, loose=False),
    # shattered crests: fins and towers
    "crest": Rock(big=1100, tall=3.0, lean=0.42, dip=0.16, proud=5.0, small=190, small_tall=2.2, small_lean=0.24, plain=0.2,
                  corners=1.2, roofs=0.5, joints=1.0, gold=0.08, streaks=0.2, broken=0.9),
    # the old sea floor's slates on Dana and Gibbs: ribs and scree
    "slate": Rock(big=1500, tall=1.7, lean=0.30, dip=0.16, proud=4.0, small=240, small_tall=1.4, small_lean=0.2, plain=0.3,
                  corners=0.6, roofs=0.2, joints=0.4, litter=1.0, ramp="rust", gold=0.0, streaks=0.0, broken=0.8),
}


@dataclass
class Job:
    """One picture to bake."""
    name: str
    sprite: str  # under the project
    keep: np.ndarray  # the pixels that are rock
    view: EV.View
    m_px: float  # metres a pixel across
    tall: float  # how much taller than life it is drawn
    foot: np.ndarray  # the ground line, a row for every column
    rock: Rock
    seed: int
    old: np.ndarray  # the picture as it was: its sky stays
    marks: tuple  # the older finishing passes skip a picture that carries their mark
    sky: np.ndarray = None  # rows of sky over each column
    woods: np.ndarray = None  # 0..1, where trees stand
    rim_trees: np.ndarray = None  # 0..1 for every column
    tree: float = 17.0  # px
    kinds: tuple = (0.6, 0.4, 0.0)  # how many are firs, pines and brush (and, fourth, oaks)
    flora: str = "conifer"
    grass: bool = True  # dry grass on the foothills' slopes
    yellow: float = 0.35  # how many trees have the pines' warmer green
    snow: float = 0.0  # last winter's, in the high hollows
    dark: np.ndarray = None  # rock of the darker kind
    falls: list = field(default_factory=list)  # (x, bottom row) of the waterfalls hung on it
    arcs: list = field(default_factory=list)  # great arches (see formation_shape.py)
    far: np.ndarray = None  # 0 (near) to 3, how much air there is in front
    more: np.ndarray = False  # where the old picture goes on below the ground line
    sun: tuple = SUN
    seen: EV.View = None  # the view turned to the picture's own right, up and toward us, where that isn't the world's
    talus: bool = True  # blocks at the foot
    hem: float = 0.0  # px the nearest of them lie out over the ground
    fade: tuple = pixels.FADE
    stands: list = None  # (woods, px) for each size of tree, where one won't do
    gaps: float = 0.24  # how readily its woods leave clearings
    front: list = field(default_factory=list)  # trees nearer than the rock (spots: formation_shape.grove())
    floor: np.ndarray = None  # ground under far woods, dark between the trees
    dyes: list = field(default_factory=list)  # (mask, ramp) of rock in another colour
    edit: object = None  # changes the relief and its planes first (see model_of())
    blocks: list = field(default_factory=list)  # more blocks (spots: formation_shape.talus())
    tip: float = 0.0  # how far the view looks down on its blocks, in radians


# --------------------------------------------------------------- the walls

FRESH = {"leidig_meadow"}  # walls that got a new skyline
ROCK_OF = {"el_capitan_meadow": "elcap", "little_yosemite_valley": "dome", "glen_aulin": "dome", "cathedral_lakes": "wall"}


# The lips of the Royal Arches, traced on the lidar: metres east and north of
# Washington Column's foot, and height; then how far the face stands back under
# each, and how soon it comes out again (m)
ARCHES = [
    ([(-857, -161, 1254), (-833, -125, 1321), (-801, -88, 1390), (-763, -52, 1458), (-724, -34, 1507), (-677, -18, 1546),
      (-623, 2, 1592), (-567, 4, 1624), (-499, -5, 1647), (-426, -14, 1656), (-353, -34, 1650), (-292, -61, 1632),
      (-256, -80, 1589), (-237, -90, 1534)], 19.0, 62.0),
    ([(-601, -227, 1251), (-576, -181, 1317), (-548, -140, 1389), (-521, -94, 1444), (-490, -61, 1495), (-453, -30, 1539),
      (-411, -23, 1566), (-359, -36, 1565), (-313, -54, 1545), (-278, -82, 1497), (-262, -115, 1441)], 15.0, 40.0),
    ([(-508, -110, 1399), (-485, -80, 1442), (-440, -63, 1475), (-382, -62, 1491), (-325, -75, 1485), (-284, -99, 1456),
      (-265, -128, 1418)], 8.0, 20.0),
    ([(-528, -151, 1308), (-502, -132, 1343), (-460, -121, 1368), (-396, -119, 1386), (-329, -132, 1393), (-277, -142, 1381),
      (-249, -171, 1353)], 13.0, 34.0)]


def arches_on(view, keep, k, cx):
    """ARCHES as lines in a wall's picture."""
    e0, n0 = D.utm(*PT.WASHINGTON_COLUMN)
    m_px, W = float(k["m"]), keep.shape[1]
    out = []
    for points, deep, reach in ARCHES:
        line = []
        for de, dn, z in points:
            u = (e0 + de - float(k["ea"])) * k["right"][0] + (n0 + dn - float(k["na"])) * k["right"][1]
            x = cx + u / m_px
            col = int(np.clip(x, 0, W - 1))
            rows = np.nonzero(keep[:, col] & view.hit[:, col])[0]
            if 0 <= x < W and len(rows):
                line.append((x, float(rows[np.abs(view.z[rows, col] - z).argmin()])))
        if len(line) > 3:
            out.append((line, max(6.0, deep / m_px), max(9.0, reach / m_px)))
    return out


def _heights(res):
    def get(e0, n0, e1, n1, _res):
        e0, e1 = math.floor(e0 / 100) * 100 - 100, math.ceil(e1 / 100) * 100 + 100
        n0, n1 = math.floor(n0 / 100) * 100 - 100, math.ceil(n1 / 100) * 100 + 100
        dm = D.fetch(e0, n0, e1, n1, res)
        raw = np.degrees(np.arctan(np.hypot(dm.dzde, dm.dzdn)))
        return D.DEM(ndi.gaussian_filter(dm.z, 0.8 if res < 2 else 0.6), dm.e0, dm.n1, dm.res), raw
    return get


def _kept(key, make):
    """[make]()'s arrays, worked out once."""
    os.makedirs(CACHE, exist_ok=True)
    path = os.path.join(CACHE, hashlib.md5(key.encode()).hexdigest()[:16] + ".npz")
    if not os.path.exists(path):
        np.savez(path, **make())
    return dict(np.load(path))


def wall_view(rid, wall, W, H, soft, falls):
    """What stands behind each pixel of a wall (walls_calm.py's views, from
    finer heights), as arrays."""
    res = 1.0 if max(l.scale or 2.0 for l in wall.looks) < 1.15 or rid == "el_capitan_meadow" else 2.0
    PT._heights = _heights(res)

    def make():
        view, frame, xs = None, None, np.arange(W) + 0.5
        for one in wall.looks:
            look = WC.fine(one)
            look.res = res
            v, f = PT._look_view(look, wall, W, H, soft, falls)
            frame = frame or f
            if view is None:
                view = v
            else:
                edge = calm.fold(W, H, 40, 30, wall.seed)
                view.take(v, xs[None, :] > one.x0 + (edge - 0.5) * wall.blend * 2)
        out = {k: getattr(view, k) for k in EV.View.FIELDS}
        out.update(scale_v=view.scale_v, m=float(view.m_across))
        if frame is not None:
            out.update(ea=frame.ea, na=frame.na, right=np.array(frame.right))
        return out
    k = _kept(repr((rid, wall, res, W, H, float(soft.sum()), falls)), make)
    none = np.zeros(W, np.float32)
    return EV.View(*[k[f] for f in EV.View.FIELDS], none, k["scale_v"]), k


def read_wall(path):
    """A wall's picture, and how many rows of sky stand over each column. A
    picture baked here has trees on its rim, so it carries that with it."""
    with Image.open(path) as im:
        im.load()
        line = im.text.get("skyline")
        a = np.array(im.convert("RGBA"))
    if line:
        n, times = zip(*(map(int, run.split("x")) for run in line.split()))
        return a, np.repeat(n, times)
    line = WC.is_sky(a).sum(axis=0)
    # the trees painted along its old rim are not rock: it runs on under them
    H, W = a.shape[:2]
    r, g, b = a[np.minimum(line, H - 1), np.arange(W), :3].astype(int).T
    tree = ndi.binary_dilation((line > 0) & (g > r + 14) & (g >= b), iterations=2)
    runs, n = ndi.label(tree)
    few = tree & (np.bincount(runs)[runs] < 70)
    cols = np.arange(W)
    if few.any() and not few.all():
        line = np.where(few, np.interp(cols, cols[~few], line[~few]), line)
    return a, np.where(tree & ~few, ndi.grey_closing(line, 15), line).astype(int)


def new_skyline(view, soft):
    """Where the rock of a wall seen from a new side meets the sky."""
    H = view.hit.shape[0]
    top = np.where(view.hit.any(axis=0), view.hit.argmax(axis=0), H).astype(np.float32)
    top = ndi.median_filter(top, 9, mode="nearest")  # a sight line that just slips past the rim leaves a slot
    return np.minimum(top, soft * 0.62).astype(int)


def only_sky(old, line):
    """[old]'s sky by itself, run on behind whatever stood in front of it down
    to row [line]. It repeats every 8 px, so each pixel takes the nearest
    painted bit of it on its own row."""
    H, W = old.shape[:2]
    have, out = WC.is_sky(old), old.copy()
    for y in range(int(line.max())):
        cols = np.nonzero(have[y])[0]
        if len(cols):
            for k in range(8):
                same = cols[cols % 8 == k]
                x = np.arange(k, W, 8)
                if len(same):
                    out[y, x] = old[y, same[np.abs(x[:, None] - same[None]).argmin(axis=1)]]
        elif y >= 8:
            out[y] = out[y - 8]
    return np.where((np.arange(H)[:, None] < line[None])[..., None], out, old)


def air(view, keep, m_px, steps=(1100.0, 2600.0, 5500.0)):
    """0 to 3: how far each pixel's rock is behind the front of the wall."""
    ok = view.hit & keep
    dist = ndi.median_filter(shape.fill(view.dist, ok), 7)
    front = np.where(ok, dist, 1e9).min(axis=0)
    front = ndi.gaussian_filter1d(ndi.minimum_filter1d(np.minimum(front, np.median(front[front < 1e8]) * 3), 121), 40)
    back = ndi.gaussian_filter(dist - front[None], 1.0)
    far = np.zeros(keep.shape, np.int8)
    for s in steps:
        far += calm.tidy(back > s, 60)
    return far


def wall_job(rid, dumps):
    wall = WC.walls()[rid]
    dump = PT.load_dump(dumps, rid)
    old, sky = read_wall(os.path.join(ROOT, wall.sprite))
    H, W = old.shape[:2]
    T = dump["tile"]
    line = np.repeat(PT.cliff_rows(dump) * T, T)[:W].astype(np.float32)
    line = np.pad(line, (0, W - len(line)), mode="edge")
    if rid in WC.RIBS:
        a, b = (c * T for c in WC.RIBS[rid])
        line[a:b] = np.linspace(line[a - 1], line[b], b - a)
    soft = PT.soften(line, 40)
    hung = [a for a in dump.get("anims", []) if a["name"] == wall.fall] if wall.fall else []
    falls = [a["x"] + a["w"] / 2.0 for a in hung if a["y"] < 24]
    view, k = wall_view(rid, wall, W, H, soft, [x * 2 for x in falls])
    ys = np.arange(H, dtype=np.float32)[:, None]
    if rid in FRESH:
        sky = new_skyline(view, soft)
    old = only_sky(old, sky)
    keep = (ys < soft[None] - 2) & (ys >= sky[None])
    m_px = float(k["m"])
    tall = max(1.0, m_px / max(0.2, float(np.median(view.scale_v))))
    # forest: on the benches and the talus, thick along the foot
    ok = view.hit & keep
    slope = ndi.gaussian_filter(shape.fill(view.slope, ok), 2.0)
    n = calm.fold(W, H, 14, 10, wall.seed + 1)
    grow = 33.0 if wall.flora != "foothill" else 45.0
    up = (soft[None] - ys) / np.maximum(60.0, soft[None])
    woods = keep & (slope + (n - 0.5) * 12 < grow)
    real = WC._forest(view)
    if rid in WC.PLACES:
        woods &= real
    woods |= keep & (up < 0.05 + 0.20 * calm.fold(W, H, 80, 400, wall.seed + 2) ** 1.4)
    if rid == "yosemite_village":  # the ledge under the Upper Fall: the picture over the map goes on from it
        woods |= keep & (ys < 9) & (np.abs(np.arange(W) - falls[0]) > 34)
    job = Job(rid, wall.sprite, keep, view, m_px, tall, soft - 3, ROCKS[ROCK_OF.get(rid, "wall")], wall.seed, old,
              ("rich_rock", "granite_streaks", "wall_polish", "wall_tone", "walls_calm", "blender"), sky, woods=woods.astype(np.float32))
    job.tree = float(np.clip(26.0 / m_px * min(1.7, tall), 13, 26))
    if wall.flora == "foothill":  # live oak, gray pine and brush, over grass cured gold
        job.flora, job.kinds, job.tree = "foothill", (0.0, 0.16, 0.84), job.tree * 0.78
    job.falls = [(a["x"] + a["w"] / 2.0, a["y"] + a["h"]) for a in hung]
    job.far = np.where(soft[None] - ys < 80, 0, air(view, keep, m_px))  # what stands at the foot is near
    # trees along the rim where forest really stands behind it
    top = np.where(keep.any(axis=0), keep.argmax(axis=0), H - 1)
    behind = np.array([real[t:t + 26, c].mean() if t > 2 else 0.0 for c, t in enumerate(top)], np.float32)
    job.rim_trees = np.where(top > 2, np.clip(0.10 + ndi.gaussian_filter1d(behind, 30) * 1.3, 0, 1), 0)
    for kind, data in wall.features:
        if kind == "diorite":
            u = (view.e - float(k["ea"])) * k["right"][0] + (view.n - float(k["na"])) * k["right"][1]
            job.dark = PT.inside(u, view.z, data) & keep
        elif kind == "arches":
            job.arcs = arches_on(view, keep, k, wall.looks[0].anchor[2])
    return job


# --------------------------------------------------------------- the peaks

TREELINE = 3180.0  # m
PEAK_ROCK = {**{n: "slate" for n in ("mount_dana", "mount_gibbs", "mount_lewis", "gaylor_peak")},
             **{n: "crest" for n in ("cathedral_peak", "echo_peaks", "matthes_crest", "matthes_south", "columbia_finger", "tresidder_peak",
                                     "unicorn_peak", "clark_range", "vogelsang_peak", "mount_hoffmann", "tuolumne_peak", "mount_lyell",
                                     "mount_maclure", "amelia_earhart_peak", "fletcher_peak")},
             **{n: "dome" for n in ("lembert_dome", "fairview_dome", "pothole_dome", "sunrise_dome_south", "sunrise_dome_west", "polly_dome",
                                    "mcgee_dome", "fletcher_dome", "moraine_dome", "sugarloaf_dome")}}

PEAK_SUN = {"lembert_dome": (-0.36, 0.58, 0.74)}  # farther round to the front: its big face looks away from the game's


def peak_job(name, dumps):
    pk = massif.PEAKS[name]
    sprite = "assets/sprites/" + pk.sprite + ".png"
    old = np.array(Image.open(os.path.join(ROOT, sprite)).convert("RGBA"))
    H, W = old.shape[:2]

    def make():
        v, ex, foot, _dm = massif.view_of(pk, W, H)
        return {**{k: getattr(v, k) for k in EV.View.FIELDS}, "scale_v": v.scale_v, "ex": ex, "foot": foot}
    k = _kept(repr((name, pk, W, H)), make)
    none = np.zeros(W, np.float32)
    view = EV.View(*[k[f] for f in EV.View.FIELDS], none, k["scale_v"])
    foot, ex = float(k["foot"]), float(k["ex"])
    dump = PT.load_dump(dumps, pk.region) if pk.region else {}
    line = massif.outline_of(pk, view, massif.footprint(pk, dump, W, H), foot)
    ys = np.arange(H, dtype=np.float32)[:, None]
    keep = (ys >= line[None]) & (ys <= foot)
    kind = ROCKS[PEAK_ROCK.get(name, "wall")]
    if pk.rock != kind.ramp:
        kind = copy.copy(kind)
        kind.ramp = pk.rock
    m_px = pk.width / W
    woods = np.zeros((H, W), np.float32)
    if pk.trees > 0:
        woods = (WC._forest(view) & (view.slope < 48) & (view.z < TREELINE) & keep).astype(np.float32) * pk.trees
    job = Job(name, sprite, keep, view, m_px, ex, np.full(W, foot, np.float32), kind, pk.seed, np.zeros_like(old),
              ("rich_rock", "massif", "blender"), woods=woods, snow=pk.snow)
    job.tree = float(np.clip(15.0 / m_px * min(1.7, ex), 11, 24))
    job.rim_trees = np.zeros(W)
    job.sun = PEAK_SUN.get(name, SUN)
    job.hem = min(6.0, H - foot - 2)  # (a wall's foot lies behind the talus of the map, a peak's on open ground)
    return job


# ---------------------------------------------------------------- the bake

def from_above(v, off, across, up, away, proud):
    """For a picture that looks down on its rock: [v] turned to the picture's
    own right, up and toward us, in px (Job.seen), and SUN as it falls there.
    [off]: metres each pixel lies away; [across], [up], [away]: px a metre
    across, a metre of height and a metre farther off; [proud]: px a metre
    toward us."""
    fine = math.hypot(up, away)
    c, s = up / fine, away / fine
    nx, ny, nz = v.nx / across, (c * v.ny - s * v.nz) / fine, (s * v.ny + c * v.nz) / proud
    ln = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-9
    toward = proud * (s * v.z - c * off)
    f = np.float32
    seen = EV.View(v.hit, v.e, v.n, v.z, (3000 + toward.max() - toward).astype(f), (nx / ln).astype(f), (ny / ln).astype(f), (nz / ln).astype(f),
                   v.slope, v.eye_z, v.scale_v)
    x, y, t = SUN
    return seen, (x, c * y - s * t, s * y + c * t)


def model_of(job, folder):
    """Builds the job's scene and renders it: the arrays the painter needs.
    job.edit(relief, planes) may put something of its own in the rock."""
    H, W = job.keep.shape
    r, s = job.rock, job.seed
    g = shape.Ground(job.seen or job.view, job.keep, job.m_px, job.tall)
    g.patches(r.broken, s + 40)
    big = shape.split(g, r.big, r.tall, s)
    small = shape.split(g, r.small, r.small_tall, s + 10, alike=9.0, inside=big, plain=r.plain)
    z = shape.tilt(g.z, big, g, r.lean, r.dip, r.proud, 26.0, s + 1)
    z = shape.tilt(z, small, g, r.small_lean, r.dip, 1.6, 9.0, s + 2, patchy=True)
    shape.corners(z, g, r.corners, s + 3)
    shape.roofs(z, g, r.roofs, s + 4)
    shape.joints(z, g, r.joints, s + 5)
    shape.sheets(z, g, r.sheets, s + 11)
    shape.arches(z, job.arcs)
    for x, bottom in job.falls:
        shape.gully(z, x, bottom, s + 8)
    if job.edit:
        job.edit(z, small)
    ice = np.zeros((H, W), bool)
    if job.snow > 0:
        ice = shape.old_snow(job.view, g, job.snow, s + 45)
        z = np.where(ice, ndi.gaussian_filter(z, 2.0), z)
    rocks = shape.talus(g, z, job.foot, s + 6, hem=job.hem) if job.talus else []
    rocks += shape.litter(g, z, r.litter, s + 12) + job.blocks
    firs, clear = [], ~ndi.binary_dilation(ice, iterations=3)
    for i, (woods, size) in enumerate(job.stands or [(job.woods, job.tree)]):
        firs += shape.grove(g, z, woods * clear, job.foot, size, s + 7 + 100 * i, 1.8, job.gaps)
    if job.rim_trees is not None and job.rim_trees.any():
        firs += shape.skyline(g, z, job.rim_trees, job.tree * 0.9, s + 9)
    lit = shoot(job, z, rocks, firs, folder)
    return {**lit, "z": z, "small": small, "steep": g.steep, "keep": job.keep, "ice": ice}


THAW = 0.40  # how much of the winter's snow is left in a thawing picture
BARE = ("el_portal",)  # 2,000 feet up, where the winter's storms are rain (Climate.RAIN_BELOW_FT)
NEAR = 0.92  # tags from here up are a job's front trees
WIDEST, LAP = 4200, 90  # a wider picture is rendered in pieces, each this far past its ends for the shadows


def shoot(job, z, rocks, firs, folder):
    """The scene's three renders (formation_model.py)."""
    H, W = z.shape
    ok, at = ndi.binary_dilation(job.keep, iterations=1), os.path.join(folder, job.name)
    ends = np.linspace(0, W, math.ceil(W / WIDEST) + 1).astype(int)
    got = {"tag": [], "sun": [], "sky": []}
    for x0, x1 in zip(ends[:-1], ends[1:]):
        a, b = max(0, x0 - LAP), min(W, x1 + LAP)
        model.start(b - a, H)
        model.rock(z[:, a:b], ok[:, a:b])
        model.boulders(rocks, job.seed, (a, b), job.tip)
        if job.hem > 0:
            model.ground(b - a, float(job.foot[0]) + job.hem + 0.5)
        model.trees(firs, job.seed, job.kinds, (a, b), (model.TREE[0], NEAR) if job.front else model.TREE)
        model.trees([(x, y, z.max() + up, *how) for x, y, up, *how in job.front], job.seed + 1, job.kinds, (a, b), (NEAR, model.TREE[1]))
        for name, img in (("tag", model.tags(at + "_tag.png")), ("sun", model.render(at + "_sun.png", sun=job.sun, samples=8)),
                          ("sky", model.render(at + "_sky.png", sky=1.0, samples=16))):
            got[name].append(img[:, x0 - a:x1 - a])
    return {name: np.hstack(parts) for name, parts in got.items()}


def picture(job, a):
    """The renders cut into tones and coloured."""
    H, W = job.keep.shape
    r, s = job.rock, job.seed
    sun = np.array(SUN if job.seen else job.sun)
    sun = sun / np.linalg.norm(sun)
    facing = sum(n * k for n, k in zip(shape.normals(job.view, job.keep, job.tall, 2.5), sun))
    light = pixels.Light(a["sun"], a["sky"], a["tag"], a["small"], a["steep"] >= r.judge, facing)
    far = np.where(a["tag"] > NEAR, 0, job.far) if job.front else job.far
    pic = pixels.Picture(light, r.ramp, a["steep"], s, far, job.flora, job.fade)
    if r.loose:
        pic.scree()
    pic.slopes(shape.slope_marks(job.view, job.keep, job.tall, sun, s + 30))
    if job.flora == "foothill" and job.grass:
        pic.grass(s + 24)
    if job.dark is not None:
        part = pixels.share_of(job.dark, a["small"])
        pic.dye(calm.tidy(part * 0.75 + job.dark * 0.25 > 0.5, 40), "diorite", less=1)
    for mask, ramp in job.dyes:
        pic.dye(mask, ramp)
    pic.warmth(r.gold, s + 20)
    if job.floor is not None:
        close = ndi.gaussian_filter(light.tree.astype(np.float32), 5.0) > 0.22 + shape.fold(W, H, 13, 7, s + 25) * 0.10
        pic.dye(calm.tidy((ndi.gaussian_filter(job.floor.astype(np.float32), 1.5) > 0.5) & close, 30), "duff")
    if a["ice"].any():
        pic.dye(a["ice"], "snow")
    # water starts at the rim and under the lips of roofs
    keep = job.keep
    rim = ndi.binary_dilation(keep & ~np.vstack([np.zeros((1, W), bool), keep[:-1]]), iterations=3) & keep
    step = np.vstack([np.zeros((1, W)), np.diff(a["z"], axis=0)])
    pic.streaks((rim | (step < -4)) & (a["steep"] > 0.7), r.streaks, s + 21)
    if job.arcs:  # the black headwalls under the great arches
        lips = np.zeros((H, W), bool)
        for line, _deep, _reach in job.arcs:
            x, y = np.array(line).T
            col = np.arange(int(max(0, x.min())), int(min(W, x.max())))
            lips[np.clip(np.interp(col, x, y) + 3, 0, H - 1).astype(int), col] = True
        pic.streaks(lips & keep, 1.1, s + 23, long=(30, 95))
    for x, bottom in job.falls:
        pic.wet(x, bottom, s + 22)
    return pic


def paint(job, a):
    """The picture, its winter one, the one for when that snow is melting
    (SeasonalDressing.DEEP_SNOW), and its light map."""
    H = job.keep.shape[0]
    pic, out = picture(job, a), []
    for img in (pic.summer(job.yellow), pic.winter(a["z"], job.yellow), pic.winter(a["z"], job.yellow, left=THAW)):
        if out:
            pixels.edged(img)
        img[img[..., 3] == 0] = 0
        gap = (img[..., 3] == 0) & (job.old[..., 3] > 0) & ((np.arange(H)[:, None] < job.foot[None]) | job.more)
        img[gap] = job.old[gap]
        out.append(img)
    return out + [pic.tilts(a["z"], shape.normals(job.view, job.keep, job.tall, 2.5)[0])]


def write(path, img, marks, sky=None):
    info = PngImagePlugin.PngInfo()
    for m in marks:
        info.add_text(m, "1")
    if sky is not None and sky.any():  # see read_wall()
        at = np.flatnonzero(np.r_[True, sky[1:] != sky[:-1]])
        info.add_text("skyline", " ".join("%dx%d" % run for run in zip(sky[at], np.diff(np.r_[at, len(sky)]))), zip=True)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    Image.fromarray(img, "RGBA").save(path, optimize=True, pnginfo=info)


def bake(name, dumps, out, keep_renders, again=False):
    job = wall_job(name, dumps) if name in WC.walls() else peak_job(name, dumps)
    kept = os.path.join(keep_renders, name + ".npz") if keep_renders else ""
    if again and kept and os.path.exists(kept):
        arrays = dict(np.load(kept))
    else:
        with tempfile.TemporaryDirectory() as folder:
            arrays = model_of(job, folder)
        if kept:
            os.makedirs(keep_renders, exist_ok=True)
            np.savez(kept, **arrays)
    summer, winter, thaw, tilts = paint(job, arrays)
    at = os.path.join(out, name + ".png") if out else os.path.join(ROOT, job.sprite)
    write(at, summer, job.marks, job.sky)
    for img, tail in ((winter, "_snow.png"), (thaw, "_thaw.png")) if name not in BARE else ():
        write(os.path.join(os.path.dirname(at), "seasons", os.path.basename(at)[:-4] + tail), img, job.marks)
    lit = os.path.join(out, "normals", name + ".png") if out else normals.normal_path(at)
    write(lit, tilts, ())
    if not out:
        normals.write_import(lit)
    print("baked", name, flush=True)


def names(dumps):
    """The walls a scene hangs, and the peaks."""
    got = []
    for rid, wall in WC.walls().items():
        if any(sp["tex"] == "res://" + wall.sprite for sp in PT.load_dump(dumps, rid)["sprites"]):
            got.append(rid)
    return got + list(massif.PEAKS)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("dumps")
    p.add_argument("only", nargs="*")
    p.add_argument("--out", default="")
    p.add_argument("--renders", default="", help="keep the renders here")
    p.add_argument("--again", action="store_true", help="only paint, from the renders kept before")
    a = p.parse_args()
    for name in a.only or names(a.dumps):
        bake(name, a.dumps, a.out, a.renders, a.again)


if __name__ == "__main__":
    main()
