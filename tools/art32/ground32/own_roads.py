#!/usr/bin/env python3
"""Repaints the roads of the areas that keep their own high-country ground
(Tuolumne Meadows and Tenaya Lake, painted by tools/hubs/tuolumne_ground.gd),
the way every other area's roads are painted (paint.py, roads.py), and keeps
the rest of their ground as it is.

Their painter blurred the stair-stepped road tiles into a lumpy strip that
pinched at every bend and bulged at every pull-out, and drew the double
yellow line a column at a time down the middle of each run of road pixels,
so the line jumped up and down at every step and broke into stray dashes.
Here:

  * the road is traced and painted by the native painter (one steady width,
    smooth bends, a continuous double yellow line, fog lines, a gravel
    shoulder), and taken from its picture where the traced road and its
    shoulder are;
  * where the old blurred road bulged past that, the ground comes from the
    area's own painter run with no road at all (paint_bare.tscn), so the
    meadow and the granite sand carry on to the new shoulder;
  * everything else (the meadow, the river, the lots, the lake bed) is left
    exactly as it was.

    godot --headless --path . res://tools/art32/ground32/dump.tscn -- DUMP tuolumne_meadows tenaya_lake
    godot --headless --path . res://tools/art32/ground32/paint_bare.tscn -- BARE
    godot --headless --path . res://tools/art32/ground32/paint_bare.tscn -- KEEP --keep
    python3 tools/art32/ground32/own_roads.py DUMP BARE KEEP [region ids]

Then normals.py on the grounds and `godot --headless --path . --import`.
Run it on the committed grounds once: it reads the old road from them.
Needs Pillow and numpy.
"""
from __future__ import annotations

import json
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, ".."))

import field as F  # noqa: E402
import paint as P  # noqa: E402
import build  # noqa: E402
import passes  # noqa: E402

AREAS = ("tuolumne_meadows", "tenaya_lake")
# How far (world pixels) past the new shoulder the bare ground is feathered
# in where the old road changed the ground.
REACH = 6


def upgrade(path_in_assets: str, small: np.ndarray) -> np.ndarray:
    """The 32px pass the area's ground went through (tools/art32/upgrade.py)."""
    return passes.run(build.category_of(path_in_assets), path_in_assets, small)


def up2(mask: np.ndarray) -> np.ndarray:
    return np.repeat(np.repeat(mask, 2, axis=0), 2, axis=1)


def main() -> None:
    args = sys.argv[1:]
    if len(args) < 3:
        print(__doc__)
        sys.exit(1)
    dump_dir, bare_dir, keep_dir = args[:3]
    wanted = args[3:] or list(AREAS)
    for rid in wanted:
        dump = json.load(open(os.path.join(dump_dir, rid + ".json")))
        rel = dump["ground"].replace("res://", "")
        path = os.path.join(ROOT, rel)
        cur = np.array(Image.open(path).convert("RGBA"))
        name = os.path.basename(rel)
        bare = upgrade(rel, np.array(Image.open(os.path.join(bare_dir, name)).convert("RGBA")))
        keep = upgrade(rel, np.array(Image.open(os.path.join(keep_dir, name)).convert("RGBA")))
        same = (keep == cur).all(axis=2).mean()
        print(f"  {rid}: its painter reproduces {same:.1%} of the committed ground")

        painter = P.Painter(dump)
        native = painter.paint()
        K = painter.K
        road = K == P.ROAD
        rd = road.astype(np.float32)
        # paint.py's shoulder: gravel a few art pixels out from the asphalt
        shoulder = (F.box_blur(rd, 5) > 0) & ~road & ~np.isin(K, P.WATER_SET + P.PAVE_SET)
        new = up2(road | shoulder)
        # Where the old road changed the ground: the old painter with and
        # without its road differ there.
        old = (keep != bare).any(axis=2)
        old = F.box_blur(old.astype(np.float32), REACH) > 0
        out = cur.copy()
        swap = old & ~new
        out[swap] = bare[swap]
        out[new] = native[new]
        Image.fromarray(out, "RGBA").save(path)
        print(f"  {rid}: {int(new.sum())} road pixels painted, {int(swap.sum())} given back to the ground -> {rel}")


if __name__ == "__main__":
    main()
