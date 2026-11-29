#!/usr/bin/env python3
"""Carries the Mirror Lake loop on east into Tenaya Canyon.

Mirror Lake (built by tools/hubs/build_valley_floor.gd, then finished by
hand) ended its trail in the woods east of the lake. Tenaya Canyon
(tools/hubs/build_tenaya_canyon.gd) carries the loop on up the canyon, so the
two sides of the loop now run straight off Mirror Lake's east edge into it:
the north side on rows 18-19, the south side on rows 31-32 (Tenaya Canyon's
NORTH_ROW and SOUTH_ROW). This lays those two strips of trail, takes the
trees and plants standing on them out of the scene, and paints them into the
ground picture: tools/art32/ground32/paint.py paints the area afresh from
the changed grid into a scratch folder, and only the strips and a margin
round them are copied in, so everything else painted there stays as it is.
The exits and markers for the two seams are in the scene itself.

    godot --headless --path . res://tools/art32/ground32/dump.tscn -- DUMP_DIR mirror_lake
    python3 tools/seams/mirror_lake_loop.py DUMP_DIR

Then tools/normals/normals.py on the ground picture, and re-import. Run it
once: strips already laid are left alone.
"""
from __future__ import annotations

import json
import os
import re
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "fishing"))
import river_pools as rp  # noqa: E402

AREA = "mirror_lake"
TILE = 32
TERRAIN_SOURCE = 1
TRAIL = 19
MARGIN = 40
FEATHER = 16
# (x0, y0, x1, y1) tiles, inclusive.
STRIPS = [(62, 18, 71, 19), (56, 31, 71, 32)]
# What stood on the strips.
CLEAR = ["TreePonderosaB34", "TreeIncenseCedarA47", "TreePonderosaB48", "LogStump261", "RockGraniteB246",
         "PlantFernA110", "PlantFernB114", "PlantFernA117", "PlantFernA153", "PlantFernB163", "PlantShrubB218",
         "PlantFernB127", "PlantFernB138", "PlantFernA159"]
# Ground clutter (tools/hubs/dress_wilds.gd) lying on them.
WILD = "scenes/regions/dressing/wild/mirror_lake.tscn"
CLEAR_WILD = ["WildTwigs6", "WildNeedlesA5", "WildTwigs11"]


def remove_nodes(text: str, names: list[str]) -> str:
    for name in names:
        lines = text.split("\n")
        out = []
        skip = False
        for line in lines:
            if line.startswith("[node "):
                m = re.match(r'\[node name="([^"]+)"[^\]]*parent="([^"]+)"', line)
                own = "Entities/" + name
                skip = bool(m) and ((m.group(1) == name and m.group(2) == "Entities")
                                    or m.group(2) == own or m.group(2).startswith(own + "/"))
            elif line.startswith("[") and not line.startswith("[node "):
                skip = False
            if not skip:
                out.append(line)
        text = "\n".join(out)
    return re.sub(r"\n{3,}", "\n\n", text)


def main() -> None:
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    dump_dir = sys.argv[1]
    path = rp.scene_path(AREA)
    text = open(path).read()
    gm, ground = rp.read_layer(text, "Ground")
    changed = False
    for x0, y0, x1, y1 in STRIPS:
        for cy in range(y0, y1 + 1):
            for cx in range(x0, x1 + 1):
                if ground.get((cx, cy), (0, 0, 0, 0))[2] != TRAIL:
                    ground[(cx, cy)] = (TERRAIN_SOURCE, (cx * 7 + cy * 13 + (cx * cy) % 5) % 4, TRAIL, 0)
                    changed = True
    if not changed:
        print("the loop's strips are laid already")
        return
    text = text[:gm.start(2)] + rp.pack_layer(ground) + text[gm.end(2):]
    text = remove_nodes(text, CLEAR)
    open(path, "w").write(text)
    wild_path = os.path.join(ROOT, WILD)
    wild = open(wild_path).read()
    for name in CLEAR_WILD:
        wild = re.sub(r'\[node name="%s" [^\n]*\n(?:[^\[\n][^\n]*\n)*\n?' % name, "", wild)
    open(wild_path, "w").write(wild)

    with tempfile.TemporaryDirectory() as tmp:
        dumps = os.path.join(tmp, "dump")
        os.makedirs(dumps)
        d = json.load(open(os.path.join(dump_dir, AREA + ".json")))
        w = d["w"]
        for x0, y0, x1, y1 in STRIPS:
            for cy in range(y0, y1 + 1):
                for cx in range(x0, x1 + 1):
                    d["kinds"][cy * w + cx] = TRAIL
        json.dump(d, open(os.path.join(dumps, AREA + ".json"), "w"))
        out = os.path.join(tmp, "out")
        subprocess.run([sys.executable, os.path.join(ROOT, "tools", "art32", "ground32", "paint.py"),
                        "--out", out, dumps, AREA], check=True, stdout=subprocess.DEVNULL)
        art = rp.art_path(text)
        old = np.array(Image.open(art).convert("RGBA")).astype(np.float32)
        new = np.array(Image.open(os.path.join(out, os.path.basename(art))).convert("RGBA")).astype(np.float32)
        h, wpx = old.shape[:2]
        yy, xx = np.mgrid[0:h, 0:wpx]
        weight = np.zeros((h, wpx), np.float32)
        for x0, y0, x1, y1 in STRIPS:
            bx0, by0 = x0 * TILE - MARGIN, y0 * TILE - MARGIN
            bx1, by1 = (x1 + 1) * TILE + MARGIN, (y1 + 1) * TILE + MARGIN
            dx = np.maximum(np.maximum(bx0 - xx, xx - bx1), 0)
            dy = np.maximum(np.maximum(by0 - yy, yy - by1), 0)
            dist = np.maximum(dx, dy).astype(np.float32)
            weight = np.maximum(weight, np.clip(1.0 - dist / FEATHER, 0.0, 1.0))
        rng = np.random.default_rng(7)
        take = (rng.random((h, wpx)) < weight)[..., None]
        Image.fromarray(np.where(take, new, old).astype(np.uint8)).save(art)
        print("painted the loop's strips into %s" % os.path.relpath(art, ROOT))


if __name__ == "__main__":
    main()
