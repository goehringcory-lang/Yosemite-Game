#!/usr/bin/env python3
"""Repaints the trails of the areas that keep their own high-country ground
(Tuolumne Meadows and Tenaya Lake, painted by tools/hubs/tuolumne_ground.gd),
the way every other area's trails are painted (paint.py, trails.py), and
keeps the rest of their ground as it is: own_roads.py's way, for trails.

Their painter laid the trail tile by tile, so a slanting trail was a broken
string of cream blocks. Here:

  * the trail is traced and painted by the native painter (one steady
    width, smooth bends, a worn rim), and taken from its picture there;
  * where the old trail tiles were painted past that, the ground comes from
    the area's own painter run with no trails at all (paint_bare.tscn
    --untrail), so the meadow and the granite sand carry on to the new tread;
  * everything else is left exactly as it was (the roads own_roads.py
    painted included).

    godot --headless --path . res://tools/art32/ground32/dump.tscn -- DUMP tuolumne_meadows tenaya_lake
    godot --headless --path . res://tools/art32/ground32/paint_bare.tscn -- BARE --untrail
    godot --headless --path . res://tools/art32/ground32/paint_bare.tscn -- KEEP --keep
    python3 tools/art32/ground32/own_trails.py DUMP BARE KEEP [region ids]

Then normals.py on the grounds and `godot --headless --path . --import`.
Run it on the committed grounds once (git checkout them first to rerun).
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
from own_roads import AREAS, REACH, up2, upgrade  # noqa: E402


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

        painter = P.Painter(dump)
        native = painter.paint()
        K = painter.K
        # the new tread, where nothing the native painter puts on top of it
        # (roads, walks, bridges, water) has taken it over
        new = up2(K == P.TRAIL)
        # Where the old trails changed the ground: the old painter with and
        # without them differ there. Not on the roads (own_roads.py's).
        old = (keep != bare).any(axis=2)
        old = F.box_blur(old.astype(np.float32), REACH) > 0
        g = np.array(dump["kinds"], np.int32).reshape(dump["h"], dump["w"])
        hard = np.isin(g, (P.ROAD, P.PARKING, P.PAVED, P.BUILT, P.BRIDGE) + P.WATER_SET)
        hard_px = F.upsample(hard.astype(np.uint8), dump["tile"]).astype(bool)
        hard_px = F.box_blur(hard_px.astype(np.float32), 2) > 0
        old &= ~hard_px
        # and never over the asphalt own_roads.py painted
        new &= ~F.upsample((g == P.ROAD).astype(np.uint8), dump["tile"]).astype(bool)
        c = cur[..., :3].astype(np.float32) / 255.0
        lum = c @ np.array([0.299, 0.587, 0.114], np.float32)
        asphalt = (lum < 0.34) & (c.max(axis=2) - c.min(axis=2) < 0.08)
        near_road = F.box_blur(asphalt.astype(np.float32), 9) > 0.05
        new &= ~near_road
        # (the bare painter's own old road is lumpier than the one there now)
        old &= ~near_road
        out = cur.copy()
        swap = old & ~new
        out[swap] = bare[swap]
        out[new] = native[new]
        Image.fromarray(out, "RGBA").save(path)
        print(f"  {rid}: {int(new.sum())} trail pixels painted, {int(swap.sum())} given back to the ground -> {rel}")


if __name__ == "__main__":
    main()
