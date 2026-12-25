#!/usr/bin/env python3
"""Builds the game's buildings in Blender and writes them as pixel art.

  python tools/blender/buildings/paint.py [name ...] [--out DIR] [--jobs N] [--snow]

With --snow it writes only the pictures under snow.

Needs a Python with `pip install bpy numpy pillow`. See README.md here.
"""
from __future__ import annotations

import argparse
import os
import subprocess
import sys
import time
import zlib

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import parts  # noqa: E402

parts.install()
import light  # noqa: E402
import pixels  # noqa: E402
import shapes  # noqa: E402
import own  # noqa: E402,F401
import odd  # noqa: E402,F401
import home  # noqa: E402,F401
import camp  # noqa: E402,F401
import homestead_yard  # noqa: E402,F401

SPRITES = os.path.join(parts.solid.ROOT, "assets", "sprites")


def write(name: str, root: str, only_snow=False) -> None:
    """Paints one building's pictures: by day, what its panes add at night, and
    under snow."""
    at = lambda leaf: os.path.join(SPRITES, leaf)
    folder, leaf = os.path.split(name)
    glows, snows = name + "_glow.png", os.path.join(folder, "seasons", leaf + "_snow.png")
    if name in shapes.MORE:
        w, h, _, kinds = shapes.MORE[name]
    else:
        w, h = Image.open(at(name + ".png")).size
        kinds = "glow" * os.path.exists(at(glows)) + "snow" * os.path.exists(at(snows))
    cv = shapes.build(name, w, h, zlib.crc32(name.encode()) % 9973)
    cv.finish()
    os.makedirs(os.path.join(root, folder, "seasons" if "snow" in kinds else ""), exist_ok=True)

    def save(pic, rel):
        for paste, x, y in cv.pasted:                   # a picture in a frame, kept as it was
            k = pic[y:y + paste.shape[0], x:x + paste.shape[1]]
            k[paste[..., 3] > 0] = paste[paste[..., 3] > 0]
        Image.fromarray(pic, "RGBA").save(os.path.join(root, rel))
    if not only_snow:
        day, painted = pixels.picture(cv, *light.render(cv))
        save(day, name + ".png")
        if "glow" in kinds:
            Image.fromarray(pixels.glow(cv, day, painted), "RGBA").save(os.path.join(root, glows))
        if "lit" in kinds:
            Image.fromarray(pixels.lit(cv, painted), "RGBA").save(os.path.join(root, name + "_lit.png"))
    if "snow" in kinds and not light.DRAFT:
        save(pixels.picture(cv, *light.render(cv, snow=True))[0], snows)


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("names", nargs="*")
    ap.add_argument("--out")
    ap.add_argument("--jobs", type=int, default=1)
    ap.add_argument("--snow", action="store_true")
    a = ap.parse_args()
    names = [n for n in (*shapes.NAMES, *shapes.MORE) if not a.names or n in a.names or n.split("/")[-1] in a.names
             or any(q.endswith("*") and n.startswith(q[:-1]) for q in a.names)]
    if a.jobs > 1:
        extra = [*(["--out", a.out] if a.out else []), *(["--snow"] if a.snow else [])]
        env = {**os.environ, "ONE_THREAD": "1"}
        kids = [subprocess.Popen([sys.executable, __file__, *names[i::a.jobs], *extra], env=env) for i in range(min(a.jobs, len(names)))]
        sys.exit(max(k.wait() for k in kids))
    for name in names:
        t = time.time()
        write(name, a.out or SPRITES, a.snow)
        print(f"{name}  {time.time() - t:.1f}s", flush=True)


if __name__ == "__main__":
    main()
