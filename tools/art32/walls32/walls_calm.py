#!/usr/bin/env python3
"""Paints the cliff walls across the tops of the maps in the calm, clear style
of docs/LOOK_TEST.md (Look Test C), from the USGS's lidar heights of the cliff
that really stands there.

paint.py drew the Valley's walls from the lidar in the first 32 px style; its
views (where each wall is seen from, and what stands where) are used again
here. The walls of the canyons and the high country had been stand-ins with
no real place behind them, one grey rough face repeated: PLACES gives each
the cliff it stands for.

- El Capitan, the Three Brothers, Half Dome and the rest keep the skyline and
  the sky they had, pixel for pixel, so nothing hung on them moves;
- a stand-in gets the real skyline, except where another map lies over its
  top (NO_SKY), where the rock runs on up out of the picture;
- every wall still comes down exactly to the scene's solid cliff tiles, and
  the gully behind each waterfall is left as it was.

    godot --headless --path . res://tools/art32/ground32/dump.tscn -- DUMP_DIR
    python3 tools/art32/walls32/walls_calm.py DUMP_DIR [regions]            # in place
    python3 tools/art32/walls32/walls_calm.py --out DIR DUMP_DIR [regions]  # to look first
    python3 tools/art32/walls32/wall_snow.py assets/sprites/.../NAME.png    # its winter drawing
    godot --headless --path . --import

In place it also updates the walls' lines in data/park/wall_skies.json.
"""
from __future__ import annotations

import copy
import json
import os
import sys

import numpy as np
from PIL import Image, PngImagePlugin
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import calm  # noqa: E402
import dem as D  # noqa: E402
import paint as PT  # noqa: E402
from paint import Look, Wall  # noqa: E402

ROOT = PT.ROOT
V = "assets/sprites/valley/"

# The canyon and high-country walls, each at its own real cliff.
PLACES: dict[str, Wall] = {
    # the north shore of Hetch Hetchy: Wapama Fall in its cleft, Hetch
    # Hetchy Dome rising to the right of it
    "hetch_hetchy": Wall(V + "hetch_hetchy_wall.png", [Look((37.9663, -119.7655, 2368.0), azimuth=5.0, scale=1.15, back=1000.0, fit=6.0, fits=[(300.0, 40.0), (1456.0, -10.0), (1900.0, 24.0), (3400.0, 8.0), (4500.0, 60.0)])],
                         base_z=1165.0, seed=121, fall="WapamaFall"),
    # Little Yosemite Valley: the round back of Half Dome, and the
    # Quarter Domes behind it
    "little_yosemite_valley": Wall(V + "little_yosemite_wall.png", [Look((37.7450, -119.5325, 760.0), azimuth=345.0, scale=2.1, back=1500.0, fit=8.0, fit_span=500.0, fits=[(1700.0, 60.0)])],
                                   base_z=1860.0, seed=122, streaks=0.7),
    # Cathedral Peak and the ridge to the Echo Peaks, east over the lakes
    "cathedral_lakes": Wall(V + "cathedral_lakes_wall.png", [Look((37.8477, -119.4055, 1150.0), azimuth=85.0, scale=0.9, back=700.0, start=700.0, depth=1600.0, fit=-10.0, fits=[(x, -10.0) for x in range(100, 3500, 420)])],
                            base_z=2935.0, seed=124, streaks=0.5),
    # Glen Aulin, under Wildcat Point
    "glen_aulin": Wall(V + "glen_aulin_wall.png", [Look((37.9180, -119.4230, 1600.0), azimuth=350.0, scale=1.2, back=800.0, fit=8.0, fit_span=2000.0)],
                       base_z=2390.0, seed=125, streaks=0.8),
    # the north wall of the Grand Canyon of the Tuolumne
    "grand_canyon_tuolumne": Wall(V + "grand_canyon_tuolumne_wall.png", [Look((37.9340, -119.4950, 2400.0), azimuth=350.0, scale=1.5, back=900.0, fit=8.0, fit_span=3000.0)],
                                  base_z=1800.0, seed=126, warm=0.3),
    "pate_valley": Wall(V + "pate_valley_wall.png", [Look((37.9400, -119.5950, 1344.0), azimuth=345.0, scale=1.5, back=900.0, fit=8.0, fit_span=1600.0)],
                        base_z=1350.0, seed=127, warm=0.35),
    # the wall north of Merced Lake
    "merced_lake": Wall(V + "merced_lake_wall.png", [Look((37.7480, -119.4080, 1984.0), azimuth=5.0, scale=0.75, back=700.0, fit=-10.0, fits=[(x, -10.0) for x in range(100, 4000, 420)])],
                        base_z=2205.0, seed=128, streaks=1.2),
    # the Merced's gorge below the Valley
    "big_oak_flat_junction": Wall(V + "merced_canyon_wall.png", [Look((37.7270, -119.7050, 1024.0), azimuth=350.0, scale=0.9, back=600.0, squash=1.0)],
                                  base_z=1130.0, seed=129, warm=0.35),
    # Horse Ridge over Ostrander Lake
    "ostrander_lake": Wall(V + "ostrander_lake_wall.png", [Look((37.6200, -119.5493, 1152.0), azimuth=200.0, scale=0.5, facing="south", back=400.0, start=600.0, depth=800.0, fit=24.0, fit_span=1100.0)],
                           base_z=2600.0, seed=130, streaks=0.6),
    # the cliffs under Taft Point and Profile Cliff
    "taft_point": Wall(V + "taft_point_wall.png", [Look((37.7128, -119.6050, 1536.0), azimuth=170.0, scale=0.7, facing="south", back=700.0, squash=0.9)],
                       base_z=1750.0, seed=131, streaks=1.3),
    # Tenaya Creek, under Washington Column and North Dome
    "tenaya_creek": Wall(V + "tenaya_wall.png", [Look(PT.WASHINGTON_COLUMN + (700.0,), azimuth=15.0, scale=0.85, squash=1.05)],
                         base_z=1330.0, seed=111, streaks=1.2),
}
# another map lies over the top of these: no sky may show
NO_SKY = {"cathedral_lakes", "merced_lake", "big_oak_flat_junction", "taft_point", "tenaya_creek"}
NEW_SKY = set(PLACES) - NO_SKY
# where a rib of rock comes down over the map in front of its wall (tile
# columns): the wall runs on behind it, and tools/blender/bake_hetch_hetchy.py
# paints the rib
RIBS = {"hetch_hetchy": (21, 31)}


def walls() -> dict[str, Wall]:
    out = dict(PT.WALLS)
    out.update(PLACES)
    return out


def fine(look: Look) -> Look:
    """paint.py works at half the sprite's size: the same view twice as fine."""
    k = copy.deepcopy(look)
    k.anchor = (look.anchor[0], look.anchor[1], look.anchor[2] * 2)
    if look.toward is not None:
        k.toward = (look.toward[0], look.toward[1], look.toward[2] * 2)
    if look.scale is not None:
        k.scale = look.scale / 2.0
    if look.per_px is not None:
        k.per_px = look.per_px / 2.0
    k.fit, k.fit_span = look.fit * 2, look.fit_span * 2
    k.fits = [(x * 2, y * 2) for x, y in look.fits]
    k.x0, k.x1 = look.x0 * 2, look.x1 * 2
    return k


def is_sky(a: np.ndarray) -> np.ndarray:
    """The painted sky, from the top of each column down."""
    r, g, b = (a[..., i].astype(int) for i in range(3))
    blue = (a[..., 3] > 230) & (b > r + 34) & (b > g) & (g > r)
    return np.logical_and.accumulate(blue, axis=0)


def paint(rid: str, wall: Wall, dump: dict) -> tuple[np.ndarray, np.ndarray]:
    old = np.array(Image.open(os.path.join(ROOT, wall.sprite)).convert("RGBA"))
    H, W = old.shape[:2]
    T = dump["tile"]
    line = np.repeat(PT.cliff_rows(dump) * T, T)[:W].astype(np.float32)
    line = np.pad(line, (0, W - len(line)), mode="edge")
    if rid in RIBS:
        a, b = (c * T for c in RIBS[rid])
        line[a:b] = np.linspace(line[a - 1], line[b], b - a)
    soft = PT.soften(line, 40)
    falls = [(a["x"] + a["w"] / 2.0) for a in dump.get("anims", []) if a["name"] == wall.fall and a["y"] < 24]
    view, frame = None, None
    xs = np.arange(W) + 0.5
    for look in wall.looks:
        v, f = PT._look_view(fine(look), wall, W, H, soft, [x * 2 for x in falls])
        if frame is None:
            frame = f
        if view is None:
            view = v
            continue
        edge = calm.fold(W, H, 40, 30, wall.seed)
        view.take(v, xs[None, :] > look.x0 + (edge - 0.5) * wall.blend * 2)
    sky_old = is_sky(old)
    # what is wall: above the cliff line, and not sky
    ground = np.arange(H, dtype=np.float32)[:, None] < soft[None, :] - 2
    if rid in NEW_SKY:
        top = np.where(view.hit.any(axis=0), view.hit.argmax(axis=0), H).astype(np.float32)
        # a sight line that just slips past the rim leaves a slot of sky
        top = ndi.median_filter(top, 9, mode="nearest")
        sky = ground & (np.arange(H)[:, None] < top[None, :])
        # never lower than leaves a wall to stand under it
        sky &= np.arange(H)[:, None] < (soft * 0.62)[None, :]
    elif rid in NO_SKY:
        sky = np.zeros((H, W), bool)
    else:
        sky = ground & sky_old
    keep = ground & ~sky
    m_px = float(view.m_across)
    tall = m_px / max(0.2, float(np.median(view.scale_v)))
    lit = calm.relief(view, max(1.0, tall), keep)
    im = calm.rock(lit, keep, "granite", wall.seed, speck=30)
    slope = calm._fill(view.slope, lit["ok"])
    steep = keep & (slope > 50)
    for kind, data in wall.features:
        if kind == "diorite" and frame is not None:
            u = (view.e - frame.ea) * frame.right[0] + (view.n - frame.na) * frame.right[1]
            m = PT.inside(u, view.z, data) & keep
            # dark rock let into pale, not a map drawn on it
            soften = ndi.gaussian_filter(m.astype(np.float32), 4.0) + (calm.fold(W, H, 16, 26, wall.seed + 7) - 0.5) * 0.75
            m = calm.tidy(soften > 0.5, 60) & keep
            im.level[m] = np.maximum(im.level[m] - 2, 1)
            im.repaint(m)
        elif kind == "arches" and frame is not None:
            _arches(im, view, frame, data, keep, wall.seed)
    calm.stains(im, steep, wall.streaks, wall.seed)
    calm.joints(im, lit, steep, 1.0, wall.seed)
    # a warm stain on the sunniest faces, in broad drifts
    warm = calm.tidy((calm.fold(W, H, 60, 110, wall.seed + 4) < wall.warm) & steep & (im.level >= 5), 120)
    tan = calm.hexes(calm.ROCK["tawny"])
    im.rgb[warm & im.is_rock] = tan[np.clip(im.level, 0, 8)][warm & im.is_rock]
    calm.edges(im, lit, view, keep)
    calm.foot(im, keep, soft - 3, "granite", wall.seed, height=min(float(np.median(soft)), 420.0), much=0.55)
    # forest on the benches and the talus, thick at the foot
    n = calm.fold(W, H, 14, 10, wall.seed + 1)
    up = (soft[None, :] - np.arange(H)[:, None]) / np.maximum(60.0, soft[None, :])
    grow = 33.0 if wall.flora != "foothill" else 45.0
    woods = keep & (slope + (n - 0.5) * 12 < grow)
    if rid in PLACES:
        woods &= _forest(view)
    woods |= keep & (up < 0.05 + 0.20 * calm.fold(W, H, 80, 400, wall.seed + 2) ** 1.4)
    woods = calm.tidy(woods, 90)
    calm.trees(im, lit, woods, keep, m_px, tall, 1.25, soft - 3, wall.seed, tree_m=26.0)
    out = im.out()
    # the sky
    if rid in NEW_SKY:
        cap = np.array(Image.open(os.path.join(ROOT, PT.WALLS["el_capitan_meadow"].sprite)).convert("RGBA"))
        strip = np.tile(cap[:, :64], (1, W // 64 + 1, 1))[:, :W]
        rows = np.minimum(np.arange(H), 111)
        m = sky & (out[..., 3] == 0)
        out[m] = strip[rows][m]
    else:
        m = sky & (out[..., 3] == 0)
        out[m] = old[m]
    # the gully behind each fall stays as it was
    for a in dump.get("anims", []):
        if wall.fall and a["name"] == wall.fall and rid not in PLACES:
            cx, bot = a["x"] + a["w"] / 2.0, a["y"] + a["h"]
            wob = (calm.fold(1, H, 1, 18, wall.seed + 9)[:, 0] - 0.5) * 14
            half = 26 + wob
            m = (np.abs(xs[None, :] - cx) < half[:, None]) & (np.arange(H)[:, None] < bot + 6) & (old[..., 3] > 0) & ground
            out[m] = old[m]
    if rid in RIBS:  # the rib in front of it stays as it was
        m = (out[..., 3] == 0) & (old[..., 3] > 0) & (np.arange(W) // T >= RIBS[rid][0] - 1) & (np.arange(W) // T <= RIBS[rid][1])
        out[m] = old[m]
    skyline = np.where(sky.any(axis=0), sky.sum(axis=0), 0)
    return out, skyline


def _forest(view) -> np.ndarray:
    """Where WorldCover has trees."""
    import geo
    ok = view.hit
    x0, y0 = float(view.e[ok].min()) - 20, float(view.n[ok].min()) - 20
    x1, y1 = float(view.e[ok].max()) + 20, float(view.n[ok].max()) + 20
    cov = geo.cover(x0, y0, x1, y1)
    r = np.clip(((np.floor(y1 / 10) * 10 - view.n) / 10).astype(int), 0, cov.shape[0] - 1)
    c = np.clip(((view.e - np.floor(x0 / 10) * 10) / 10).astype(int), 0, cov.shape[1] - 1)
    return ok & (cov[r, c] == 10)


def _arches(im, view, fr, data: dict, keep: np.ndarray, seed: int) -> None:
    """The Royal Arches: great shells of granite fallen away under curved
    roofs, each a band of shade under a lit lip."""
    H, W = keep.shape
    u = (view.e - fr.ea) * fr.right[0] + (view.n - fr.na) * fr.right[1]
    ce, cn = D.utm(*data["at"])
    du = u - ((ce - fr.ea) * fr.right[0] + (cn - fr.na) * fr.right[1])
    dz = view.z - data["z"]
    wob = (calm.fold(W, H, 40, 40, seed + 50) - 0.5) * 16.0
    for a, b in data["arcs"]:
        r = np.sqrt((du / a) ** 2 + (dz / b) ** 2)
        d = (1.0 - r) * b + wob
        legs = keep & view.hit & (dz / b > 0.30 + 0.25 * np.abs(du / a))
        for near, drop in ((data["depth"] * 1.5, 1), (data["depth"] * 0.7, 2)):
            m = calm.tidy(legs & (d > 0) & (d < near), 30)
            im.level[m] = np.maximum(im.level[m] - drop, 0)
            im.repaint(m)
        lip = calm.tidy(legs & (d <= 0) & (d > -5.0), 12)
        im.level[lip] = np.minimum(im.level[lip] + 1, 8)
        im.repaint(lip)


def spans(rows: np.ndarray) -> list[list[int]]:
    """[from x, to x, rows of sky] for wall_skies.json."""
    out: list[list[int]] = []
    for x, d in enumerate(rows.tolist()):
        if d == 0:
            continue
        if out and out[-1][1] == x and out[-1][2] == d:
            out[-1][1] = x + 1
        else:
            out.append([x, x + 1, int(d)])
    return out


def main() -> None:
    args = sys.argv[1:]
    dest_dir = None
    if args[:1] == ["--out"]:
        dest_dir = args[1]
        os.makedirs(dest_dir, exist_ok=True)
        args = args[2:]
    if not args:
        sys.exit(__doc__)
    all_walls = walls()
    skies = {}
    for rid in args[1:] or list(all_walls):
        wall = all_walls[rid]
        dump = PT.load_dump(args[0], rid)
        if not args[1:] and not any(sp["tex"] == "res://" + wall.sprite for sp in dump["sprites"]):
            continue  # an older map's wall that no scene hangs any more
        img, rows = paint(rid, wall, dump)
        dest = os.path.join(dest_dir, rid + ".png") if dest_dir else os.path.join(ROOT, wall.sprite)
        info = PngImagePlugin.PngInfo()
        # the older finishing passes skip a picture that carries their mark
        for mark in ("rich_rock", "granite_streaks", "wall_polish", "wall_tone", "walls_calm"):
            info.add_text(mark, "1")
        Image.fromarray(img, "RGBA").save(dest, optimize=True, pnginfo=info)
        if rid in PLACES:
            skies["res://" + wall.sprite] = spans(rows)
        print("painted", rid, flush=True)
    if dest_dir is None and skies:
        path = os.path.join(ROOT, "data", "park", "wall_skies.json")
        with open(path) as f:
            data = json.load(f)
        for k, v in skies.items():
            data.pop(k, None)
            if v:
                data[k] = v
        with open(path, "w") as f:  # as tools/seams/wall_skies.py lays it out
            f.write("{\n" + ",\n".join("\t%s: %s" % (json.dumps(k), json.dumps(v, separators=(",", ":"))) for k, v in data.items()) + "\n}\n")


if __name__ == "__main__":
    main()
