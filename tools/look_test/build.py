#!/usr/bin/env python3
"""Builds a look-test candidate's art into tools/look_test/out/<candidate>/,
a mirror of res:// that look_shot.gd lays over the game's own pictures for
one screenshot run. Nothing under assets/ or scenes/ is written.

    python3 tools/look_test/build.py A        # palette only
    python3 tools/look_test/build.py B        # A + quiet ground, tidy flowers and grass
    python3 tools/look_test/build.py C        # B + native 32px people, harmonized props, lighter HUD
    python3 tools/look_test/build.py C --only assets/sprites/player.png   # one picture

Every candidate builds on the one before it, picture by picture:
B's ground is quieted first and then coloured by A's rule, so the three
differ only in what each adds. See docs/LOOK_TEST.md.
"""
from __future__ import annotations

import argparse
import os
import sys
from multiprocessing import Pool

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(HERE, "out")
sys.path.insert(0, HERE)

import vivid  # noqa: E402

# Pictures that are not colour (normal maps) or that the game reads as data.
SKIP_DIRS = ("assets/normals/", "assets/map/relief", "assets/audio/")


def _all_pngs() -> list[str]:
    found = []
    for base, _dirs, files in os.walk(os.path.join(ROOT, "assets")):
        rel_base = os.path.relpath(base, ROOT).replace(os.sep, "/") + "/"
        if any(rel_base.startswith(s) for s in SKIP_DIRS):
            continue
        for f in files:
            if f.endswith(".png"):
                found.append(rel_base + f)
    return sorted(found)


def _stages(cand: str) -> list[str]:
    return {"A": ["A"], "B": ["B", "A"], "C": ["C", "B", "A"]}[cand]


def process(args: tuple[str, str]) -> str | None:
    rel, cand = args
    src = os.path.join(ROOT, rel)
    try:
        im = Image.open(src)
    except OSError:
        return None
    arr = np.array(im.convert("RGBA"))
    stages = _stages(cand)
    changed = False
    # shape passes run before the colour rule, on the game's own colours
    if "C" in stages:
        import harmonize
        res = harmonize.apply(rel, arr)
        if res is not None:
            arr, changed = res, True
    if "B" in stages:
        import quiet_ground
        res = quiet_ground.apply(rel, arr)
        if res is not None:
            arr, changed = res, True
    if "A" in stages:
        arr = vivid.vivid_rgba_image(arr)
        changed = True
    if "C" in stages:
        import harmonize
        res = harmonize.after_colour(rel, arr)
        if res is not None:
            arr = res
    if not changed:
        return None
    dst = os.path.join(OUT, cand, rel)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    Image.fromarray(arr, "RGBA").save(dst)
    return rel


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("candidate", choices=["A", "B", "C"])
    ap.add_argument("--only", nargs="*")
    ap.add_argument("--jobs", type=int, default=4)
    a = ap.parse_args()
    os.makedirs(OUT, exist_ok=True)
    open(os.path.join(OUT, ".gdignore"), "w").close()
    files = a.only if a.only else _all_pngs()
    with Pool(a.jobs) as pool:
        done = [r for r in pool.imap_unordered(process, [(f, a.candidate) for f in files], chunksize=8) if r]
    if a.candidate == "C":
        import people32
        import hud
        people32.write_all(os.path.join(OUT, "C"))
        hud.write_all(os.path.join(OUT, "C"))
    print("%s: %d pictures" % (a.candidate, len(done)))


if __name__ == "__main__":
    main()
