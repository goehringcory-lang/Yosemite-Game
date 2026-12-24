#!/usr/bin/env python3
"""Paints the high country's freestanding peaks and domes as they really are:
each one is drawn from the USGS's lidar heights of that mountain, seen from
the side people know it by, in the calm, clear style of docs/LOOK_TEST.md
(Look Test C).

They used to be stand-ins built from cones (tools/hubs/*_art.gd's _massif), so
Mount Hoffmann, the Clark Range and Echo Peaks all had one shape. Here:

- the shape is the mountain's own: its summit, ridges, gullies and shoulders;
- the light is the game's, from the upper left, laid on in a few flat tones
  with clean edges: warm where the sun strikes, slate blue in the shade. No
  dither and no speckle: a patch of tone smaller than a few pixels is dropped;
- gullies are drawn as dark seams and the sunny side of a ridge gets a lit
  edge, only where the real ground has them;
- glaciers and old snow lie where they do (ESA WorldCover, and the shaded
  high cirques), trees stand where WorldCover has forest;
- the foot is broken into boulders and scree, so it sits on the painted
  ground.

Each picture keeps its canvas, and covers the solid cliff tiles the scene was
built with under it, so nothing about walking round it changes.

    godot --headless --path . res://tools/art32/ground32/dump.tscn -- DUMP_DIR
    python3 tools/art32/walls32/massif.py DUMP_DIR [names]            # in place
    python3 tools/art32/walls32/massif.py --out DIR DUMP_DIR [names]  # to look first
    python3 tools/normals/normals.py assets/sprites/.../NAME.png
    godot --headless --path . --import

Needs numpy, scipy, pillow and rasterio. The heights are cached in
tools/vistas/cache/ (git-ignored).
"""
from __future__ import annotations

import json
import math
import os
import sys
from dataclasses import dataclass

import numpy as np
from PIL import Image, PngImagePlugin
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "..", "..", "vistas"))

import dem as D  # noqa: E402
import elevation as EV  # noqa: E402
import calm  # noqa: E402

TILE = 32
CLIFF = 8


@dataclass
class Peak:
    sprite: str  # under assets/sprites/
    region: str  # a scene it stands in, and its node there: for the solid tiles under it
    node: str
    at: tuple[float, float]  # lat, lon of the middle of the picture (the summit)
    look: float  # which way you look at it, degrees east of north
    width: float  # metres across the picture, at the summit
    floor: float  # the height of the ground at the picture's foot
    dist: float = 4000.0  # metres from the eye to the summit
    reach: float = 900.0  # metres before and behind the summit that belong to it
    apron: float = 900.0  # metres in front of that over which its lower slopes ease down to [floor]
    shift: float = 0.0  # moves the picture's middle this many metres to the right
    rock: str = "granite"
    snow: float = 0.0  # 0: none; higher: more old snow in the shaded cirques
    trees: float = 1.0
    eye_up: float = 250.0  # the eye's height above [floor]: a little up, as if from the next rise
    flank: float = 0.10  # share of the width at either end over which the outline runs down to the ground
    flare: float = 0.0  # 0: that run is steep at the foot, a dome's; 1 and up: it spreads out there, a peak's
    most: float = 9.0  # never drawn more than this many times taller than life
    seed: int = 1


def _p(*a, **k):
    return Peak(*a, **k)


PEAKS: dict[str, Peak] = {
    # the highest peak in the park over its glacier, from the north
    "mount_lyell": _p("lyell/mount_lyell", "donohue_pass", "MountLyell", (37.7393, -119.2712), 185, 2100, 3330, snow=0.8, trees=0, reach=1100, most=1.8, seed=11),
    "mount_maclure": _p("lyell/mount_maclure", "donohue_pass", "MountMaclure", (37.7437, -119.2804), 200, 1300, 3380, snow=0.7, trees=0, most=1.8, seed=12),
    "donohue_peak": _p("lyell/donohue_peak", "donohue_pass", "DonohuePeak", (37.7749, -119.2327), 60, 1150, 3330, rock="tawny", snow=0.25, trees=0.3, flank=0.13, most=2.2, seed=13),
    "amelia_earhart_peak": _p("lyell/amelia_earhart_peak", "lyell_canyon", "AmeliaEarhartPeak", (37.7862, -119.2882), 240, 1400, 3100, snow=0.3, most=2.0, seed=14),
    "kuna_crest": _p("lyell/kuna_crest", "lyell_canyon", "KunaCrest", (37.8130, -119.2110), 70, 2800, 3200, rock="tawny", snow=0.4, reach=1100, most=1.8, seed=15),
    "lyell_mammoth_peak": _p("lyell/mammoth_peak", "lyell_canyon", "MammothPeak", (37.8556, -119.2635), 60, 2100, 3000, rock="tawny", snow=0.2, most=1.8, seed=16),
    "tioga_mammoth_peak": _p("tioga/mammoth_peak", "tioga_pass", "MammothPeak", (37.8556, -119.2635), 170, 2300, 3050, snow=0.4, most=1.8, seed=17),
    "mount_dana": _p("tioga/mount_dana", "tioga_pass", "MountDana", (37.8990, -119.2235), 100, 3300, 3100, rock="rust", snow=0.35, reach=1300, dist=5000, most=1.8, seed=18),
    "mount_gibbs": _p("tioga/mount_gibbs", "tioga_pass", "MountGibbs", (37.8771, -119.2135), 85, 3000, 3100, rock="rust", snow=0.3, reach=1200, dist=5000, most=1.8, seed=19),
    "mount_lewis": _p("tioga/mount_lewis", "mono_pass", "MountLewis", (37.8426, -119.1915), 110, 2000, 3250, rock="rust", snow=0.3, trees=0.4, most=1.8, seed=20),
    "gaylor_peak": _p("tioga/gaylor_peak", "gaylor_lakes", "GaylorPeak", (37.9187, -119.2654), 60, 1200, 3060, rock="rust", trees=0.7, most=2.2, seed=21),
    # the climbers' teeth above Cathedral Lakes and Long Meadow
    "echo_peaks": _p("long_meadow/echo_peaks", "upper_long_meadow", "EchoPeaks", (37.8345, -119.3975), 20, 1300, 3050, reach=600, most=2.0, seed=22),
    "matthes_crest": _p("long_meadow/matthes_crest", "upper_long_meadow", "MatthesCrest", (37.8215, -119.3985), 110, 1900, 3020, reach=420, most=1.8, seed=23),
    "tresidder_peak": _p("long_meadow/tresidder_peak", "upper_long_meadow", "TresidderPeak", (37.8299, -119.4223), 300, 1000, 2930, reach=600, most=2.0, seed=24),
    "columbia_finger": _p("long_meadow/columbia_finger", "upper_long_meadow", "ColumbiaFinger", (37.8198, -119.4234), 20, 450, 2950, reach=300, most=1.9, seed=25),
    "clark_range": _p("echo_creek/clark_range", "echo_creek", "ClarkRange", (37.6800, -119.4210), 190, 5600, 2700, dist=9000, reach=4200, snow=0.6, most=2.0, seed=26),
    "sugarloaf_dome": _p("echo_creek/sugarloaf_dome", "echo_creek", "SugarloafDome", (37.7411, -119.4793), 330, 900, 2000, dist=2200, reach=450, most=1.8, seed=27),
    "vogelsang_peak": _p("vogelsang/vogelsang_peak", "vogelsang", "VogelsangPeak", (37.7772, -119.3497), 200, 1200, 3080, snow=0.4, trees=0.5, reach=700, most=2.0, seed=28),
    "fletcher_peak": _p("vogelsang/fletcher_peak", "vogelsang", "FletcherPeak", (37.7915, -119.3345), 140, 1700, 3090, snow=0.3, trees=0.5, reach=1000, most=1.8, seed=29),
    "mount_hoffmann": _p("mcgee_lake/mount_hoffmann", "mcgee_lake", "MountHoffmann", (37.8468, -119.5095), 200, 2000, 2800, snow=0.35, reach=800, most=1.8, seed=30),
    "tuolumne_peak": _p("mcgee_lake/tuolumne_peak", "mcgee_lake", "TuolumnePeak", (37.8751, -119.4849), 235, 1900, 2800, snow=0.2, reach=800, most=1.8, seed=31),
    "polly_dome": _p("mcgee_lake/polly_dome", "mcgee_lake", "PollyDome", (37.8545, -119.4500), 340, 1900, 2560, reach=800, most=1.8, seed=32),
    "mcgee_dome": _p("mcgee_lake/mcgee_dome", "mcgee_lake", "McgeeDome", (37.8475, -119.4527), 240, 800, 2720, dist=2500, reach=350, most=1.8, seed=33),
    "fletcher_dome": _p("fletcher_creek/fletcher_dome", "fletcher_creek", "FletcherDome", (37.7739, -119.4132), 300, 900, 2570, dist=2500, reach=450, most=1.8, seed=34),
    "moraine_dome": _p("merced_river/moraine_dome", "merced_river", "MoraineDome", (37.7432, -119.4899), 350, 1400, 2130, dist=2800, reach=600, most=1.8, seed=35),
    # round Tuolumne Meadows: Cathedral Peak from the lakes, its spire at the
    # end of the long ridge, and the domes from the road
    "cathedral_peak": _p("tuolumne/cathedral_peak", "tuolumne_meadows", "CathedralPeak", (37.8479, -119.4056), 60, 760, 2930, reach=350, apron=600, dist=2500, most=1.8, seed=36),
    "lembert_dome": _p("tuolumne/lembert_dome", "tuolumne_meadows", "LembertDome", (37.8815, -119.3470), 30, 1000, 2640, reach=600, most=1.7, seed=37),
    "fairview_dome": _p("tuolumne/fairview_dome", "tuolumne_meadows", "FairviewDome", (37.8713, -119.4040), 160, 850, 2650, dist=2600, reach=500, most=2.0, seed=38),
    # Unicorn Peak's horn over the meadows, from the north
    "unicorn_peak": _p("tuolumne/unicorn_peak", "", "", (37.8497, -119.3813), 215, 800, 3040, reach=350, apron=500, dist=2500, trees=1.0, flank=0.08, most=2.0, seed=40),
    # the granite domes south and west of Sunrise High Sierra Camp
    "sunrise_dome_south": _p("tuolumne/sunrise_dome_south", "sunrise_camp", "SunriseDomeSouth", (37.7826, -119.4370), 165, 500, 2850, dist=1800, reach=300, apron=400, trees=0.4, most=2.0, seed=41),
    "sunrise_dome_west": _p("tuolumne/sunrise_dome_west", "sunrise_camp", "SunriseDomeWest", (37.7932, -119.4466), 290, 600, 2820, dist=1800, reach=300, apron=400, trees=0.4, most=1.8, seed=42),
    # the headwall over the Sunrise Lakes, under Sunrise Mountain
    "lake_cliffs": _p("sunrise_lakes/lake_cliffs", "sunrise_lakes", "LakeCliffs", (37.7925, -119.4468), 160, 800, 2850, dist=2000, reach=350, apron=400, trees=0.5, most=1.8, seed=43),
    # the north wall of the Merced's canyon above Little Yosemite Valley
    "canyon_wall": _p("merced_river/canyon_wall", "merced_river", "CanyonWall", (37.7420, -119.4700), 20, 1500, 2000, dist=2800, reach=500, apron=600, most=1.8, seed=44),
    # over the Sunrise Lakes, from their shore
    "sunrise_mountain": _p("sunrise_lakes/sunrise_mountain", "sunrise_lakes", "SunriseMountain", (37.8002, -119.4380), 75, 1900, 2830, dist=3000, reach=500, apron=700, snow=0.2, trees=0.7, most=2.2, seed=45),
    # on the west side of Lyell Canyon, where Ireland Creek comes in
    "potter_point": _p("lyell/potter_point", "lyell_canyon", "PotterPoint", (37.8109, -119.2803), 235, 1250, 2760, dist=3000, reach=600, apron=700, snow=0.15, most=1.8, seed=46),
    # the south wall of the Merced's canyon above Merced Lake, from the north
    "bunnell_point": _p("echo_creek/bunnell_point", "echo_creek", "BunnellPoint", (37.7390, -119.4674), 195, 1300, 2050, dist=3000, reach=500, apron=700, most=1.8, seed=47),
    # Matthes Crest end on, from the head of Echo Creek
    "matthes_south": _p("echo_creek/matthes_south", "echo_creek", "MatthesSouth", (37.8215, -119.3985), 350, 900, 2980, dist=2600, reach=500, apron=600, trees=0.6, most=1.8, seed=48),
    "pothole_dome": _p("tuolumne/pothole_dome", "tuolumne_meadows", "PotholeDome", (37.8806, -119.3940), 20, 600, 2610, dist=2000, reach=350, most=2.2, seed=39),
}


def footprint(pk: Peak, dump: dict, W: int, H: int) -> np.ndarray:
    """The row (per column) of the top of the solid cliff under the picture,
    H where there is none: the outline has to stand above it."""
    if not pk.region:
        return np.full(W, float(H), np.float32)
    s = next(sp for sp in dump["sprites"] if sp["parent"] == pk.node and sp["tex"].endswith(pk.sprite + ".png"))
    x0 = s["x"] + s["ox"] - W / 2.0
    y0 = s["y"] + s["oy"] - H / 2.0
    kinds = np.array(dump["kinds"], np.int32).reshape(dump["h"], dump["w"])
    t = dump["tile"]
    old = np.array(Image.open(os.path.join(ROOT, "assets/sprites", pk.sprite + ".png")).convert("RGBA"))[..., 3] > 0
    out = np.full(W, float(H), np.float32)
    for c in range(W):
        tx = int((x0 + c + 0.5) // t)
        if not 0 <= tx < dump["w"]:
            continue
        rows = np.nonzero(kinds[:, tx] == CLIFF)[0]
        ys = rows * t - y0
        ys = ys[(ys > H * 0.5) & (ys < H)]
        have = np.nonzero(old[:, c])[0]
        # the old picture didn't cover the tiles' far corners either: only
        # what it hid needs hiding
        if len(ys) and len(have):
            out[c] = max(float(ys.min()), float(have[0]))
    return out


def view_of(pk: Peak, W: int, H: int):
    e, n = D.utm(*pk.at)
    a = math.radians(pk.look)
    fwd = (math.sin(a), math.cos(a))
    right = (fwd[1], -fwd[0])
    e += right[0] * pk.shift
    n += right[1] * pk.shift
    ee, en = e - fwd[0] * pk.dist, n - fwd[1] * pk.dist
    front = pk.reach + pk.apron
    half = pk.width / 2.0 + 300.0
    pts = [(e + right[0] * u + fwd[0] * v, n + right[1] * u + fwd[1] * v) for u in (-half, half) for v in (-front - 200, pk.reach + 200)]
    q = 400.0
    box = (math.floor(min(p[0] for p in pts) / q) * q, math.floor(min(p[1] for p in pts) / q) * q,
           math.ceil(max(p[0] for p in pts) / q) * q, math.ceil(max(p[1] for p in pts) / q) * q)
    res = 2.0 if pk.width / W < 3.0 else 4.0
    dm = D.fetch(*box, res)
    raw = np.degrees(np.arctan(np.hypot(dm.dzde, dm.dzdn)))
    # the lidar's own roughness would show as grain: smooth it to about what
    # a pixel can hold
    sig = max(1.0, 1.3 * pk.width / W / res)
    dm = D.DEM(ndi.gaussian_filter(dm.z, sig), dm.e0, dm.n1, dm.res)
    # only the mountain itself: behind and beside it the ground drops away;
    # in front its slopes run on down, eased to the ground at the picture's
    # foot, so the mountain stands on its own skirts and isn't cut off
    rr, cc = np.mgrid[0:dm.z.shape[0], 0:dm.z.shape[1]]
    ce = dm.e0 + (cc + 0.5) * dm.res - e
    cn = dm.n1 - (rr + 0.5) * dm.res - n
    along = ce * fwd[0] + cn * fwd[1]
    across = np.abs(ce * right[0] + cn * right[1])
    mine = (along < pk.reach) & (along > -front) & (across < pk.width * 0.62)
    peak = float(dm.z[(np.abs(along) < pk.reach) & (across < pk.width * 0.5)].max())
    out = np.clip((-along - pk.reach * 0.55) / (pk.apron + pk.reach * 0.45), 0, 1)
    out = out * out * (3 - 2 * out)
    broad = ndi.gaussian_filter(dm.z, 90.0 / dm.res)
    low = pk.floor - 60.0 + 0.8 * (dm.z - broad)
    z = dm.z * (1 - out) + np.minimum(low, dm.z) * out
    dm = D.DEM(ndi.gaussian_filter(np.where(mine, z, np.minimum(z, pk.floor - 400.0)), 0.6), dm.e0, dm.n1, dm.res)
    pad, foot = 7.0, H - 10.0
    base_row = np.full(W, foot, np.float32)
    eye = pk.floor + pk.eye_up
    # the row a height stands at runs with its sight line: scale so the
    # highest thing in the picture stands [pad] rows down
    per = math.degrees(pk.width / W / pk.dist)
    az_at = lambda c: pk.look + (c - W / 2.0) * per  # noqa: E731
    least = pk.width / W / pk.most
    sq = max(least, (peak - pk.floor) / (foot - pad))
    for _ in range(4):
        v = EV.camera(dm, e=ee, n=en, eye=0.0, eye_abs=eye, W=W, H=H, az_at=az_at, base_z=pk.floor, base_row=base_row,
                      d0=pk.dist, fit=[], depth=pk.dist + pk.reach + 50.0, near=pk.dist - front - 50.0, curve=False, squash=sq)
        v.hit &= v.z > pk.floor - 60.0
        top = np.nonzero(v.hit.any(axis=1))[0][0]
        err = (foot - top) / (foot - pad)
        if (abs(err - 1) < 0.006 and top > 1) or (sq <= least and err < 1):
            break
        sq = max(least, sq * (err if top > 1 else 1.12))
    ex = pk.width / W / sq
    v.slope = np.maximum(v.slope, dm.sample(v.e, v.n, raw) * 0.8)
    return v, ex, foot, dm


def outline_of(pk: Peak, v, fp: np.ndarray, foot: float) -> np.ndarray:
    """The top row of the picture's rock, per column: the real skyline, run
    down to the ground at either end, and never under the solid tiles."""
    H, W = v.hit.shape
    top = np.where(v.hit.any(axis=0), v.hit.argmax(axis=0), H).astype(np.float32)
    x = np.arange(W) + 0.5
    edge = np.minimum(x, W - x)
    # a real shoulder's fall: steep high up, easing out at the foot, ragged
    rag = ndi.gaussian_filter1d(np.random.default_rng(pk.seed).normal(size=W), 5.0) * 9.0
    t = np.clip((edge + rag * np.clip(edge / 20.0, 0, 1)) / (W * pk.flank * 2.6), 0, 1)
    ease = t ** pk.flare if pk.flare > 0 else 1.0 - (1.0 - t) ** 1.5
    line = foot - (foot - np.minimum(top, foot)) * ease
    need = np.where(fp < H, fp, 1e6)
    # come down off the tiles at a slope, not a step
    env = need.copy()
    for c in np.nonzero(fp < H)[0][::4]:
        env = np.minimum(env, need[c] + 0.8 * np.abs(np.arange(W) - c))
    # (as knolls and shoulders of rock, not a ruled bench)
    lump = calm.fold(W, 1, 70, 1, pk.seed + 7)[0] * 0.7 + calm.fold(W, 1, 23, 1, pk.seed + 8)[0] * 0.3
    env = ndi.minimum_filter1d(env, 9) - 3.0 - (H - env) * 0.42 * np.clip(lump, 0, 1) ** 1.3
    # its sides come down in steps and lumps too, where the tiles leave no
    # room for a slope
    lump = (calm.fold(W, 1, 17, 1, pk.seed + 9)[0] - 0.5) * 30 + (calm.fold(W, 1, 6, 1, pk.seed + 10)[0] - 0.5) * 12
    env = np.maximum(env, foot - np.maximum(edge + lump * np.clip(edge / 24.0, 0, 1), 0) * 3.0)
    out = np.clip(np.minimum(line, env), 2, H - 2)
    # below its shoulders, the slot between the mountain and a far ridge, or a
    # knoll over the tiles, would leave that standing up as a horn
    high = foot - out
    filled = ndi.grey_closing(np.pad(high, 60), 60)[60:-60] - 4.0 * calm.fold(W, 1, 19, 1, pk.seed + 11)[0]
    return np.where(high < 0.66 * high.max(), foot - np.maximum(high, filled), out)


def paint(pk: Peak, dump: dict) -> np.ndarray:
    path = os.path.join(ROOT, "assets/sprites", pk.sprite + ".png")
    W, H = Image.open(path).size
    v, ex, foot, _dm = view_of(pk, W, H)
    fp = footprint(pk, dump, W, H)
    line = outline_of(pk, v, fp, foot)
    print(f"  {pk.sprite}: {pk.width / W:.2f} m a pixel, drawn x{ex:.1f} tall")
    ys = np.arange(H, dtype=np.float32)[:, None]
    keep = (ys >= line[None, :]) & (ys <= foot)
    lit = calm.relief(v, ex, keep)
    m_px = pk.width / W
    img = calm.rock(lit, keep, pk.rock, pk.seed)
    steep = keep & (v.slope > 50)
    calm.stains(img, steep, 0.5, pk.seed)
    calm.joints(img, lit, steep, 0.8, pk.seed)
    if pk.snow > 0:
        calm.snow(img, lit, v, keep, pk.snow, pk.seed)
    calm.edges(img, lit, v, keep)
    calm.foot(img, keep, foot, pk.rock, pk.seed)
    if pk.trees > 0:
        import geo
        x0, x1 = float(v.e[v.hit].min()), float(v.e[v.hit].max())
        y0, y1 = float(v.n[v.hit].min()), float(v.n[v.hit].max())
        cov = geo.cover(x0 - 20, y0 - 20, x1 + 20, y1 + 20)
        ox, oy = math.floor((x0 - 20) / 10) * 10, math.floor((y1 + 20) / 10) * 10
        r = np.clip(((oy - v.n) / 10).astype(int), 0, cov.shape[0] - 1)
        c = np.clip(((v.e - ox) / 10).astype(int), 0, cov.shape[1] - 1)
        woods = v.hit & (cov[r, c] == 10) & (v.slope < 48)
        calm.trees(img, lit, woods, keep, m_px, ex, pk.trees, foot, pk.seed)
    return img.out()


def main() -> None:
    args = sys.argv[1:]
    out = None
    if args[:1] == ["--out"]:
        out = args[1]
        os.makedirs(out, exist_ok=True)
        args = args[2:]
    if not args:
        sys.exit(__doc__)
    dumps: dict[str, dict] = {}
    for name in args[1:] or list(PEAKS):
        pk = PEAKS[name]
        if not pk.region:
            dumps[pk.region] = {}
        if pk.region not in dumps:
            with open(os.path.join(args[0], pk.region + ".json")) as f:
                dumps[pk.region] = json.load(f)
        a = paint(pk, dumps[pk.region])
        dest = os.path.join(out, name + ".png") if out else os.path.join(ROOT, "assets/sprites", pk.sprite + ".png")
        info = PngImagePlugin.PngInfo()
        # the older finishing passes skip a picture that carries their mark
        for mark in ("rich_rock", "massif"):
            info.add_text(mark, "1")
        Image.fromarray(a, "RGBA").save(dest, optimize=True, pnginfo=info)


if __name__ == "__main__":
    main()
