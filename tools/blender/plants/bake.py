"""Grows the park's trees and plants in Blender and bakes them to pixel art.

  python tools/blender/plants/bake.py [NAME ...]          # these, or them all, in place
  python tools/blender/plants/bake.py --out DIR [NAME ...] # elsewhere, to look first
  python tools/blender/plants/bake.py --list

Needs a Python with bpy, numpy, scipy and Pillow (see README.md). One process
a core; a tree's seasons share one skeleton, so it stands still as it turns.
"""
from __future__ import annotations

import argparse
import math
import multiprocessing as mp
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "../../.."))
sys.path.insert(0, HERE)

# how much of the sun each kind of foliage lets through to what is behind it
AIRY = 0.62


def fit(m, w: int, h: int, foot: int, pitch: float) -> None:
    """Shrinks a crown that would be cut off by the picture's edge. Only for
    plants that keep one shape all year, or a tree would move as it turns."""
    up = max(float((v[..., 2] + v[..., 1] * math.sin(pitch)).max()) for v in m.v)
    out = max(float(np.abs(v[..., 0]).max()) for v in m.v)
    tall, wide = min(1.0, ((h - foot) / 2 - 1.2) / up), min(1.0, (w / 2 / 2 - 0.8) / out)
    if tall < 1 or wide < 1:
        for v in m.v:
            v *= np.array([wide, 1, tall], v.dtype)


def bake(job: tuple[str, str, str]) -> str:
    name, season, dest = job
    # Blender talks a lot
    quiet = os.open(os.devnull, os.O_WRONLY)
    keep = os.dup(1)
    os.dup2(quiet, 1)
    try:
        from PIL import Image

        import pixels
        import scene
        from species import KINDS
        k = KINDS[name]
        m = k.grow(k.rng(), season)
        w, h = k.size
        if k.snow or not k.extra:
            fit(m, w, h, k.foot, math.radians(k.pitch))
        s = scene.Scene(m, w, h, k.foot, math.radians(k.pitch), {n: AIRY for n in m.mats if pixels.soft(n)})
        light, what = s.light(), s.material()
        what[(h - k.foot) * scene.FINE:, :, 0] = -1
        snow = s.snowfall() if season == "winter" else None
        look = dict(k.look)
        if snow is not None and not k.snow:
            look.setdefault("bare_snow", 0.62)
        img = pixels.draw(m.mats, light, what, snow, **look)
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        Image.fromarray(img, "RGBA").save(dest, optimize=True)
    finally:
        os.dup2(keep, 1)
        os.close(quiet)
        os.close(keep)
    return "%s %s" % (name, season)


def oak_sheet() -> None:
    """The one tree kept as a strip of its four seasons."""
    from PIL import Image

    from species import KINDS
    k = KINDS["tree_black_oak_c"]
    w, h = k.size
    strip = Image.new("RGBA", (w * 4, h))
    for i, season in enumerate(("spring", "summer", "fall", "winter")):
        strip.paste(Image.open(os.path.join(ROOT, k.path(season))), (i * w, 0))
    strip.save(os.path.join(ROOT, "assets/sprites/ahwahnee/tree_oak_seasons.png"), optimize=True)


def main() -> None:
    from species import KINDS
    p = argparse.ArgumentParser()
    p.add_argument("names", nargs="*", help="NAME or NAME:SEASON")
    p.add_argument("--out", default="")
    p.add_argument("--list", action="store_true")
    a = p.parse_args()
    jobs = []
    for k in KINDS.values():
        for season in (k.base,) + k.extra:
            if a.names and k.name not in a.names and "%s:%s" % (k.name, season) not in a.names:
                continue
            path = k.path(season)
            jobs.append((k.name, season, os.path.join(a.out, os.path.basename(path)) if a.out else os.path.join(ROOT, path)))
    if a.list:
        for name, season, path in jobs:
            print(name, season, os.path.relpath(path, ROOT))
        return
    # the biggest first, so no core is left with a giant at the end
    jobs.sort(key=lambda j: -KINDS[j[0]].size[0] * KINDS[j[0]].size[1])
    with mp.get_context("spawn").Pool(max(1, os.cpu_count() or 1), maxtasksperchild=12) as pool:
        for done in pool.imap_unordered(bake, jobs):
            print("baked", done, flush=True)
    if not a.out and any(j[0] == "tree_black_oak_c" for j in jobs):
        oak_sheet()


if __name__ == "__main__":
    main()
