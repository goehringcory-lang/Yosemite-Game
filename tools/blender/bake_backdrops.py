"""Bakes the far scenery that hangs over the top of four maps, from where the
mountains really are (the USGS's lidar), modelled and lit in Blender like the
other formations (bake_formations.py):

  tuolumne     the High Sierra from Tuolumne Meadows, Mount Hoffmann round by
               the north to Mount Dana and Mount Gibbs
  sunrise      up Long Meadow from Sunrise High Sierra Camp: Columbia Finger,
               Cathedral and Tresidder Peaks, the Echo Peaks, Matthes Crest
  upper_falls  the cliff Upper Yosemite Fall comes over, from the Village:
               Eagle Peak, the Lost Arrow, Yosemite Point, the Royal Arches
  hoffmann     Mount Hoffmann over May Lake, and what the lake mirrors of it

  python tools/blender/bake_backdrops.py [--out DIR] [--renders DIR [--again]] [name ...]
  godot --headless --path . --import

Writes each in summer, under deep snow and while it melts. Their sky is flat blues
OutdoorSky knows and repaints by the hour: after a change, set how many rows
down it goes (printed) in scripts/world/outdoor_sky.gd's SKY_ART. The Python
is bake_formations.py's.
"""

import argparse
import math
import os
import sys
import tempfile
from dataclasses import replace

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

import bake_formations as B
import dem as D
import elevation as EV
import formation_shape as shape
import massif
import walls_calm as WC

sys.path.insert(0, os.path.join(B.ROOT, "tools", "hubs"))
import may_lake_hoffmann as MH  # noqa: E402

SPRITES = os.path.join(B.ROOT, "assets", "sprites")
# blues OutdoorSky knows, from high up down to the horizon
SKY = [(86, 147, 188), (98, 156, 195), (112, 165, 200), (124, 173, 205), (135, 182, 208)]
BELOW = 26  # rows rendered under the picture's own, for the trees that stand there

# mountains miles off: whole faces, a few gullies, no small stuff
RANGE = B.Rock(big=900, tall=1.6, lean=0.24, dip=0.12, proud=2.6, small=170, small_tall=1.5, small_lean=0.14, plain=0.45, corners=0.35, roofs=0.15,
               joints=0.25, litter=0.0, gold=0.05, streaks=0.15, broken=0.7, judge=0.0)
AIR = ((0, 0.0), (1900, 0.07), (3400, 0.14), (5200, 0.21), (7600, 0.28), (10500, 0.35), (14000, 0.42))  # by m off, how much air


def sky(w, h, rows, seed=1):
    """A clear sky, [rows] of it down to its palest."""
    wave = shape.fold(w, 1, 90, 1, seed) * 6.0
    band = np.clip(((np.arange(h)[:, None] + wave) / rows * (len(SKY) - 1)).astype(int), 0, len(SKY) - 1)
    return np.dstack([np.array(SKY, np.uint8)[band], np.full((h, w), 255, np.uint8)])


def panorama(at, eye, az, W, H, row, tall, reaches):
    """All round from one spot: columns are even steps of the compass from
    az[0] to az[1], the horizon lies on [row], heights are drawn [tall] times
    life. [reaches]: (from, to, m a survey cell), near to far. Gives the
    view, with its distances in px (each its own scale's, so a ridge stands
    before the next as it does close by), and how far off things are in m."""
    e, n = D.utm(*at)
    step = math.radians(az[1] - az[0]) / W

    def make():
        out = None
        for near, far, res in reversed(reaches):
            r = math.ceil((far + 200) / 400) * 400
            e0, n0 = round(e / 100) * 100, round(n / 100) * 100
            dm = D.fetch(e0 - r, n0 - r, e0 + r, n0 + r, res)
            dm = D.DEM(ndi.gaussian_filter(dm.z, 0.7), dm.e0, dm.n1, dm.res)
            v = EV.camera(dm, e=e, n=n, eye=0, eye_abs=eye, W=W, H=H, az_at=lambda c: az[0] + math.degrees(step) * c, base_z=eye,
                          base_row=np.full(W, row, np.float32), d0=1000.0, fit=[], depth=far, near=near, squash=1000.0 * step / tall)
            if out is None:
                out = v
            else:
                out.take(v, v.hit)
        return {**{k: getattr(out, k) for k in EV.View.FIELDS}, "scale_v": out.scale_v}
    k = B._kept(repr(("panorama", at, eye, az, W, H, row, tall, reaches)), make)
    off = k["dist"].copy()
    k["dist"] = (np.log(np.maximum(off, 1.0)) / step).astype(np.float32)
    return EV.View(*[k[f] for f in EV.View.FIELDS], np.zeros(W, np.float32), k["scale_v"]), off


def stands(woods, off, sizes):
    """[woods] (0..1) by how tall its trees look: [sizes] are (to m off, px)."""
    out, near = [], 0.0
    for far, px in sizes:
        out.append((woods * ((off >= near) & (off < far)), px))
        near = far
    return out


def crowns(w, h, rows, seed, gaps=()):
    """The nearest trees, along the bottom edge. [rows]: (how far above the
    edge they stand, px tall from, to); none within gaps' (x, px)."""
    rng = np.random.default_rng(seed)
    out = []
    for k, (up, small, tall) in enumerate(rows):
        swell, close = shape.fold(w, 1, 120, 1, seed + 1 + k)[0] * 9, 0.5 + shape.fold(w, 1, 46, 1, seed + 11 + k)[0] * 0.7
        x = rng.uniform(0, 5)
        while x < w:
            s = rng.uniform(small, tall)
            if rng.random() < 0.35 + close[int(x)] and not any(abs(x - at) < wide for at, wide in gaps):
                out.append((x, h - up - swell[int(x)] + rng.uniform(-3, 3), 60.0 + k * 12, s, rng.integers(0, 30), rng.uniform(0, 6.28)))
            x += s * rng.uniform(0.16, 0.42)
    return out


def range_job(name, view, off, tall, row, snow, seed, rust=None):
    """A panorama's job."""
    H, W = view.hit.shape
    keep = np.logical_or.accumulate(view.hit, axis=0)
    treeline = B.TREELINE + shape.fold(W, H, 70, 30, seed + 50) * 70 + shape.fold(W, H, 16, 10, seed + 51) * 35
    grows = (view.slope < 50) & (view.z < treeline) & keep
    woods = WC._forest(view) & grows
    # lone pines on the open granite, a few here and none there
    thin = np.clip(shape.fold(W, H, 50, 24, seed + 52) * 0.8 - 0.1, 0, 0.3) * (grows & ~woods & (view.slope < 38) & (off < 5200))
    job = B.Job(name, "", keep, view, 1.0, tall, np.full(W, 1e6), RANGE, seed, sky(W, H, row), (), snow=snow, talus=False)
    job.far = np.searchsorted([m for m, _ in AIR[1:]], off)
    job.fade = tuple(k for _, k in AIR)
    job.stands = stands(woods + thin, off, ((2600, 13.0), (4200, 10.0), (6500, 7.5), (10000, 5.5)))
    job.floor, job.gaps = woods, -0.4  # no clearings: from this far they look like holes
    job.front = crowns(W, H, ((BELOW + 20, 14, 24), (BELOW + 4, 20, 32), (BELOW - 14, 26, 42)), seed + 60)
    if rust is not None:
        job.dyes = [(rust, "rust")]
    return job


def inside(view, south, north, west, east, over):
    """The ground between those bearings, higher than [over] m."""
    e0, n0 = D.utm(south, west)
    e1, n1 = D.utm(north, east)
    return (view.e > e0) & (view.e < e1) & (view.n > n0) & (view.n < n1) & (view.z > over)


def tuolumne():
    W, H = 4480, 360 + BELOW
    view, off = panorama((37.8780, -119.3620), 2950.0, (250.0, 460.0), W, H, 258.0, 1.9, ((600, 7600, 4), (7600, 19000, 8), (19000, 47000, 30)))
    # the old sea floor's red rock: Dana and Gibbs, and Gaylor Peak
    rust = inside(view, 37.860, 37.936, -119.262, -119.190, 2950) | inside(view, 37.911, 37.931, -119.286, -119.262, 3050)
    return range_job("tuolumne", view, off, 1.9, 258.0, 0.25, 71, rust)


def sunrise():
    W, H = 3072, 360 + BELOW
    view, off = panorama((37.7980, -119.4310), 2985.0, (325.0, 425.0), W, H, 262.0, 1.5, ((500, 7000, 3), (7000, 24000, 8)))
    job = range_job("sunrise", view, off, 1.5, 262.0, 0.12, 72)
    job.sun = (-0.52, 0.60, 0.61)  # a little farther round, or the long slopes on the left lie in the shade
    job.rock = replace(RANGE, loose=False)  # they are bare slabs
    return job


FALL_X, FALL_LIP = 1404, 55  # where the Upper Fall's sprite hangs in the picture (yosemite_village.tscn's UpperYosemiteFall)


ARROW = (1586, 2067.0)  # the Lost Arrow's tip in the picture: its column, and its height in m


def spire(z, small, x, top, tall=96):
    """Stands the Lost Arrow out in front of the wall [z], which the lidar
    all but loses it in: a slim tower with a flat face to the sun and one
    away from it. [small] takes its planes."""
    cols, n, foot = np.arange(z.shape[1]), int(small.max()) + 1, float(z[top + tall, x])
    ragged = np.repeat(np.random.default_rng(75).uniform(-1.0, 1.0, tall // 7 + 1), 7)
    for y in range(tall):
        k = y / tall
        west, east = 3.0 + 9.0 * k ** 1.3 + ragged[y] + 2 * (y > 34), 3.0 + 11.0 * k + ragged[(y + 4) % tall] + 2 * (y > 52)
        on = (cols >= x - west) & (cols <= x + east) & (y >= (cols - x + 2) * 0.8)
        off = cols - x - 0.25 * east
        z[top + y, on] = np.maximum(foot + 15 + np.where(off < 0, 0.5, -1.5) * off, z[top + y] + 3)[on]
        small[top + y, on] = (n + 2 * ((y > 34) + (y > 52) + (y > 74)) + (off > 0))[on]


def upper_falls():
    """As if walking along the Valley floor: the same scale across as the
    Village's wall under it, square to the brink."""
    W, H, wide = 3840, 204 + BELOW, 1.25
    e, n = D.utm(37.75665, -119.59680)
    # how far below the picture's top the rim stands, along it
    fits = ((0, 260, 42), (420, 620, 34), (800, 960, 24), (1120, 1220, 44), (1385, 1425, FALL_LIP - 3), (1560, 1660, 26), (1740, 1900, 16),
            (2100, 2300, 26), (2600, 2800, 24), (3000, 3200, 26), (3500, 3800, 34))

    def make():
        dm = D.fetch(math.floor(e / 100) * 100 - 2400, math.floor(n / 100) * 100 - 3600, math.floor(e / 100) * 100 + 3800, math.floor(n / 100) * 100 + 3000, 2.0)
        dm = D.DEM(ndi.gaussian_filter(dm.z, 0.6), dm.e0, dm.n1, dm.res)
        v = EV.walk(dm, e=e, n=n, azimuth=2.0, W=W, H=H, cx=FALL_X, scale_h=wide, base_z=1215.0, base_row=np.full(W, 330, np.float32), eye=25.0,
                    d0=1900.0, fit=list(fits), start=2800.0, depth=4400.0, near=150.0)
        return {**{k: getattr(v, k) for k in EV.View.FIELDS}, "scale_v": v.scale_v}
    k = B._kept(repr(("upper_falls", W, H, wide, fits)), make)
    view = EV.View(*[k[f] for f in EV.View.FIELDS], np.zeros(W, np.float32), k["scale_v"])
    keep = np.logical_or.accumulate(view.hit, axis=0)
    job = B.Job("upper_falls", "", keep, view, wide, 1.0, np.full(W, 1e6), B.ROCKS["wall"], 73, sky(W, H, 110), (), talus=False)
    real = WC._forest(view)
    job.stands = [(real & (view.slope < 46), 15.0)]
    top = np.where(keep.any(axis=0), keep.argmax(axis=0), H - 1)
    behind = np.array([real[t:t + 20, c].mean() for c, t in enumerate(top)], np.float32)
    job.rim_trees, job.tree = np.clip(0.15 + ndi.gaussian_filter1d(behind, 30) * 1.3, 0, 1), 13.0
    job.falls = [(FALL_X, H)]
    job.far = 1 + B.air(view, keep, wide)
    job.fade = (0.0, 0.10, 0.17, 0.25, 0.33)
    x, height = ARROW
    top = int(np.nonzero(keep[:, x] & (view.z[:, x] < height) & (view.dist[:, x] < view.dist[keep[:, x].argmax() + 1, x] + 30))[0][0])
    job.edit = lambda z, small: spire(z, small, x, top)
    # the ledge between the two falls, which runs on into the wall below
    job.front = crowns(W, H, ((BELOW + 7, 14, 21), (BELOW - 5, 17, 25)), 74, ((FALL_X + 6, 30),))
    return job


def hoffmann():
    """The mountain, over the sky and the far ridge the old tool still
    paints, down to the cliff tiles along the top of May Lake's map."""
    back, foot = MH.behind()
    H, W = back.shape[:2]
    pk = massif.Peak("may_lake/backdrop/hoffmann", "", "", (37.8468, -119.5095), 275, 2300, 2830, dist=2200, reach=700, apron=700, shift=250, snow=0.35,
                     trees=0.8, flank=0.03, seed=30)

    def make():
        v, ex, _foot, _dm = massif.view_of(pk, W, H)
        return {**{k: getattr(v, k) for k in EV.View.FIELDS}, "scale_v": v.scale_v, "ex": ex}
    k = B._kept(repr(("hoffmann", pk, W, H)), make)
    view = EV.View(*[k[f] for f in EV.View.FIELDS], np.zeros(W, np.float32), k["scale_v"])
    line = massif.outline_of(pk, view, np.full(W, float(H), np.float32), H - 10.0)
    ys = np.arange(H, dtype=np.float32)[:, None]
    keep = (ys >= line[None]) & (ys <= foot[None])
    job = B.Job("hoffmann", "", keep, view, pk.width / W, float(k["ex"]), (foot - 3).astype(np.float32), B.ROCKS["crest"], pk.seed, back, (), snow=pk.snow)
    # the dark band of hemlock and whitebark along the water, and stands up the slopes
    up = foot[None] - ys
    woods = keep & (view.slope < 48) & WC._forest(view)
    woods |= keep & (up < 14 + 46 * np.clip(0.5 + shape.fold(W, H, 70, 200, 71) * 0.7, 0, 1) ** 2)
    thin = np.clip(1.2 - up / 170.0, 0, 1) * np.clip(shape.fold(W, H, 60, 40, 72) * 1.5, 0, 0.6) * (keep & (view.slope < 40))
    job.stands = [(np.maximum(woods, thin), 18.0)]
    job.more = True
    return job


# its job, and the pictures' names: in summer, under deep snow and while it melts (SeasonalBackdrop)
JOBS = {"tuolumne": (tuolumne, "tuolumne/skyline_summer", "tuolumne/skyline_winter", "tuolumne/skyline_thaw"),
        "sunrise": (sunrise, "tuolumne/sunrise_skyline_summer", "tuolumne/sunrise_skyline_winter", "tuolumne/sunrise_skyline_thaw"),
        "upper_falls": (upper_falls, "buildings/upper_falls_backdrop", "buildings/seasons/upper_falls_backdrop_snow",
                        "buildings/seasons/upper_falls_backdrop_thaw"),
        "hoffmann": (hoffmann, "may_lake/backdrop/hoffmann", "may_lake/backdrop/hoffmann_winter", "may_lake/backdrop/hoffmann_thaw")}


def bake(name, out, renders, again):
    make, *files = JOBS[name]
    job = make()
    kept = os.path.join(renders, name + ".npz") if renders else ""
    if again and kept and os.path.exists(kept):
        a = dict(np.load(kept))
    else:
        with tempfile.TemporaryDirectory() as folder:
            a = B.model_of(job, folder)
        if kept:
            os.makedirs(renders, exist_ok=True)
            np.savez(kept, **a)
    *looks, tilts = B.paint(job, a)
    rows = job.keep.shape[0] - (BELOW if name != "hoffmann" else 0)
    blues = {c for c in map(tuple, SKY + list(MH.SKY_BANDS))}
    for img, file in zip(looks, files):
        img = img[:rows]
        path = os.path.join(out, os.path.basename(file) + ".png") if out else os.path.join(SPRITES, file + ".png")
        B.write(path, img, ("rich_rock", "blender"))
        clear = np.isin(img[..., :3].astype(np.int32) @ (65536, 256, 1), [r * 65536 + g * 256 + b for r, g, b in blues]) & (img[..., 3] > 0)
        print("baked", path, "- its sky goes %d rows down" % (np.nonzero(clear.any(axis=1))[0].max() + 1), flush=True)
    if name == "hoffmann":
        for img, tail in zip(looks, ("", "_snow")):
            path = os.path.join(out, "may_lake_wall%s.png" % tail) if out else MH.WALL
            if out or not tail:
                x0, y0, x1, y1 = MH.MIRRORED
                Image.fromarray(img[y0:y1, x0:x1], "RGBA").save(path, optimize=True)
    if name == "upper_falls":
        path = os.path.join(out, "normals", "upper_falls_backdrop.png") if out else B.normals.normal_path(os.path.join(SPRITES, files[0] + ".png"))
        B.write(path, tilts[:rows], ())
        if not out:
            B.normals.write_import(path)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("only", nargs="*", choices=[[], *JOBS])
    p.add_argument("--out", default="")
    p.add_argument("--renders", default="", help="keep the renders here")
    p.add_argument("--again", action="store_true", help="only paint, from the renders kept before")
    a = p.parse_args()
    for name in a.only or JOBS:
        bake(name, a.out, a.renders, a.again)


if __name__ == "__main__":
    main()
