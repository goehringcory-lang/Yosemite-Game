"""Bakes Yosemite's formations: the cliff walls over the maps and the peaks
and domes standing in them, modelled and lit in Blender, painted as the
game's pixel art (see FORMATIONS.md).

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
    ramp: str = "granite"
    gold: float = 0.14  # share of the cliffs iron-stained
    streaks: float = 0.8  # how water-streaked


ROCKS = {
    "wall": Rock(),
    "elcap": Rock(corners=0.7, roofs=0.6, joints=0.6, gold=0.15, streaks=0.7),
    # smooth: broad sheets that peel like an onion
    "dome": Rock(big=5200, tall=1.5, lean=0.13, dip=0.08, proud=3.0, small=900, small_tall=1.4, small_lean=0.07, plain=0.6,
                 corners=0.25, roofs=0.9, joints=0.3, gold=0.06, streaks=0.8),
    # shattered crests: fins and towers
    "crest": Rock(big=1100, tall=3.0, lean=0.42, dip=0.16, proud=5.0, small=190, small_tall=2.2, small_lean=0.24, plain=0.2,
                  corners=1.2, roofs=0.5, joints=1.0, gold=0.08, streaks=0.2),
    # the old sea floor's slates on Dana and Gibbs: ribs and scree
    "slate": Rock(big=1500, tall=1.7, lean=0.30, dip=0.16, proud=4.0, small=240, small_tall=1.4, small_lean=0.2, plain=0.3,
                  corners=0.6, roofs=0.2, joints=0.4, ramp="rust", gold=0.0, streaks=0.0),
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
    marks: tuple
    woods: np.ndarray = None  # 0..1, where trees stand
    rim_trees: np.ndarray = None  # 0..1 for every column
    tree: float = 17.0  # px
    yellow: float = 0.35  # how many trees are pines
    snow: float = 0.0  # last winter's, in the high hollows
    dark: np.ndarray = None  # rock of the darker kind
    falls: list = field(default_factory=list)  # (x, bottom row) of the waterfalls hung on it
    after: callable = None


# --------------------------------------------------------------- the walls

ROCK_OF = {"el_capitan_meadow": "elcap", "little_yosemite_valley": "dome", "glen_aulin": "dome", "cathedral_lakes": "wall"}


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
        for look in wall.looks:
            look = WC.fine(look)
            look.res = res
            v, f = PT._look_view(look, wall, W, H, soft, falls)
            frame = frame or f
            if view is None:
                view = v
            else:
                edge = calm.fold(W, H, 40, 30, wall.seed)
                view.take(v, xs[None, :] > look.x0 + (edge - 0.5) * wall.blend * 2)
        out = {k: getattr(view, k) for k in EV.View.FIELDS}
        out.update(scale_v=view.scale_v, m=float(view.m_across))
        if frame is not None:
            out.update(ea=frame.ea, na=frame.na, right=np.array(frame.right))
        return out
    k = _kept(repr((rid, wall, res, W, H, float(soft.sum()), falls)), make)
    none = np.zeros(W, np.float32)
    return EV.View(*[k[f] for f in EV.View.FIELDS], none, k["scale_v"]), k


def wall_job(rid, dumps):
    wall = WC.walls()[rid]
    dump = PT.load_dump(dumps, rid)
    old = np.array(Image.open(os.path.join(ROOT, wall.sprite)).convert("RGBA"))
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
    keep = (ys < soft[None] - 2) & ~WC.is_sky(old)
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
    job = Job(rid, wall.sprite, keep, view, m_px, tall, soft - 3, ROCKS[ROCK_OF.get(rid, "wall")], wall.seed, old,
              ("rich_rock", "granite_streaks", "wall_polish", "wall_tone", "walls_calm", "blender"), woods=woods.astype(np.float32))
    job.tree = float(np.clip(26.0 / m_px * min(1.7, tall), 13, 26))
    job.falls = [(a["x"] + a["w"] / 2.0, a["y"] + a["h"]) for a in hung]
    # trees along the rim where forest really stands behind it
    top = np.where(keep.any(axis=0), keep.argmax(axis=0), H - 1)
    behind = np.array([real[t:t + 26, c].mean() if t > 2 else 0.0 for c, t in enumerate(top)], np.float32)
    job.rim_trees = np.where(top > 2, np.clip(0.10 + ndi.gaussian_filter1d(behind, 30) * 1.3, 0, 1), 0)
    for kind, data in wall.features:
        if kind == "diorite":
            u = (view.e - float(k["ea"])) * k["right"][0] + (view.n - float(k["na"])) * k["right"][1]
            job.dark = PT.inside(u, view.z, data) & keep
    return job


# --------------------------------------------------------------- the peaks

PEAK_ROCK = {**{n: "slate" for n in ("mount_dana", "mount_gibbs", "mount_lewis", "gaylor_peak")},
             **{n: "crest" for n in ("cathedral_peak", "echo_peaks", "matthes_crest", "matthes_south", "columbia_finger", "tresidder_peak",
                                     "unicorn_peak", "clark_range", "vogelsang_peak", "mount_hoffmann", "tuolumne_peak", "mount_lyell",
                                     "mount_maclure", "amelia_earhart_peak", "fletcher_peak")},
             **{n: "dome" for n in ("lembert_dome", "fairview_dome", "pothole_dome", "sunrise_dome_south", "sunrise_dome_west", "polly_dome",
                                    "mcgee_dome", "fletcher_dome", "moraine_dome", "sugarloaf_dome")}}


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
        woods = (WC._forest(view) & (view.slope < 48) & keep).astype(np.float32) * pk.trees
    job = Job(name, sprite, keep, view, m_px, ex, np.full(W, foot, np.float32), kind, pk.seed, np.zeros_like(old),
              ("rich_rock", "massif", "blender"), woods=woods, snow=pk.snow)
    job.tree = float(np.clip(15.0 / m_px * min(1.7, ex), 11, 24))
    job.rim_trees = np.zeros(W)
    return job


# ---------------------------------------------------------------- the bake

def model_of(job, folder):
    """Builds the job's scene and renders it: the arrays the painter needs."""
    H, W = job.keep.shape
    r, s = job.rock, job.seed
    g = shape.Ground(job.view, job.keep, job.m_px, job.tall)
    big = shape.split(g, r.big, r.tall, s)
    small = shape.split(g, r.small, r.small_tall, s + 10, alike=9.0, inside=big, plain=r.plain)
    z = shape.tilt(g.z, big, g, r.lean, r.dip, r.proud, 26.0, s + 1)
    z = shape.tilt(z, small, g, r.small_lean, r.dip, 1.6, 9.0, s + 2)
    shape.corners(z, g, r.corners, s + 3)
    shape.roofs(z, g, r.roofs, s + 4)
    shape.joints(z, g, r.joints, s + 5)
    for x, bottom in job.falls:
        shape.gully(z, x, bottom, s + 8)
    rocks = shape.talus(g, z, job.foot, s + 6)
    firs = shape.grove(g, z, job.woods, job.foot, job.tree, s + 7, 1.8)
    if job.rim_trees is not None and job.rim_trees.any():
        firs += shape.skyline(g, z, job.rim_trees, job.tree * 0.9, s + 9)
    model.start(W, H)
    model.rock(z, ndi.binary_dilation(job.keep, iterations=1))
    model.boulders(rocks, s)
    model.trees(firs, s)
    at = os.path.join(folder, job.name)
    return {"tag": model.tags(at + "_tag.png"), "sun": model.render(at + "_sun.png", sun=SUN, samples=8),
            "sky": model.render(at + "_sky.png", sky=1.0, samples=16), "z": z, "small": small, "steep": g.steep, "keep": job.keep}


def paint(job, a):
    """The picture and its winter one."""
    H, W = job.keep.shape
    r, s = job.rock, job.seed
    light = pixels.Light(a["sun"], a["sky"], a["tag"], a["small"], a["steep"] > 0.4)
    pic = pixels.Picture(light, r.ramp, a["steep"], s)
    pic.scree()
    if job.dark is not None:
        part = pixels.share_of(job.dark, a["small"])
        pic.dye(calm.tidy(part * 0.75 + job.dark * 0.25 > 0.5, 40), "diorite", less=1)
    pic.warmth(r.gold, s + 20)
    # water starts at the rim and under the lips of roofs
    keep = job.keep
    rim = ndi.binary_dilation(keep & ~np.vstack([np.zeros((1, W), bool), keep[:-1]]), iterations=3) & keep
    step = np.vstack([np.zeros((1, W)), np.diff(a["z"], axis=0)])
    pic.streaks((rim | (step < -4)) & (a["steep"] > 0.7), r.streaks, s + 21)
    for x, bottom in job.falls:
        pic.wet(x, bottom, s + 22)
    out = []
    for img in (pic.summer(job.yellow), pic.winter(a["z"], job.yellow)):
        gap = (img[..., 3] == 0) & (job.old[..., 3] > 0) & (np.arange(H)[:, None] < job.foot[None])
        img[gap] = job.old[gap]
        out.append(img)
    return out


def write(path, img, marks):
    info = PngImagePlugin.PngInfo()
    for m in marks:  # the older finishing passes skip a picture that carries their mark
        info.add_text(m, "1")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    Image.fromarray(img, "RGBA").save(path, optimize=True, pnginfo=info)


def bake(name, dumps, out, keep_renders):
    job = wall_job(name, dumps) if name in WC.walls() else peak_job(name, dumps)
    kept = os.path.join(keep_renders, name + ".npz") if keep_renders else ""
    with tempfile.TemporaryDirectory() as folder:
        arrays = model_of(job, folder)
    if kept:
        os.makedirs(keep_renders, exist_ok=True)
        np.savez(kept, **arrays)
    summer, winter = paint(job, arrays)
    at = os.path.join(out, name + ".png") if out else os.path.join(ROOT, job.sprite)
    write(at, summer, job.marks)
    write(os.path.join(os.path.dirname(at), "seasons", os.path.basename(at)[:-4] + "_snow.png"), winter, job.marks)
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
    p.add_argument("--renders", default="", help="keep the renders here, to paint from again")
    a = p.parse_args()
    for name in a.only or names(a.dumps):
        bake(name, a.dumps, a.out, a.renders)


if __name__ == "__main__":
    main()
