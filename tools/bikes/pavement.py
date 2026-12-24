#!/usr/bin/env python3
"""Works out where a bike can ride in each Valley area: the pavement as it's
painted, not as the tile grid has it. The ground painter traces each road,
lot, plaza and path and draws it smooth, up to a tile from the grid's steps,
so a bike kept to whole tiles would cut over painted lawn at one corner and
stop short of the kerb at the next.

    godot --headless --path . res://tools/art32/ground32/dump.tscn -- DUMP_DIR [area ...]
    python3 tools/bikes/pavement.py DUMP_DIR [area ...] [--look DIR]

writes data/park/pavement.json (read by scripts/bike/pavement.gd): for each
area of the Valley atlas, whether each CELL x CELL square of its ground is
asphalt, paving or a bridge's deck, packed a bit a square. The areas not
named keep what the file has. Boardwalks for walking only
(data/park/bike_paths.json, "foot") are left out. Run it again when a Valley
area's roads or paths change; tests/bikes_test.gd says when it's out of date.
--look also saves a picture of each area's pavement.
"""
from __future__ import annotations

import base64
import json
import os
import sys
import zlib
from multiprocessing import Pool

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "..", "art32"))
sys.path.insert(0, os.path.join(HERE, "..", "art32", "ground32"))

import lines as L  # noqa: E402
import paint as P  # noqa: E402

OUT = os.path.join(L.ROOT, "data", "park", "pavement.json")
ATLAS = os.path.join(L.ROOT, "data", "park", "valley_atlas.json")
CELL = 4
# (the ground under and round the buildings is painted as their plaza's paving)
PAVEMENT = (P.ROAD, P.PARKING, P.PAVED, P.BUILT, P.BRIDGE, P.BIKE)


def pavement(dump: dict) -> np.ndarray:
    """Which squares of an area are pavement (rows of booleans)."""
    painter = P.Painter(dump)
    h, w = painter.H // CELL, painter.W // CELL
    if not np.isin(painter.grid, PAVEMENT).any():
        return np.zeros((h, w), bool)
    painter.layout()
    paved = np.isin(painter.K, PAVEMENT)
    for x0, y0, x1, y1 in L.load()["areas"].get(dump["id"], {}).get("foot", []):
        paved[y0 * painter.T:y1 * painter.T, x0 * painter.T:x1 * painter.T] = False
    # a square is paved when most of it is
    squares = paved[:h * CELL, :w * CELL].reshape(h, CELL, w, CELL).mean(axis=(1, 3))
    return squares >= 0.5


def _one(path: str) -> tuple[str, np.ndarray]:
    with open(path, encoding="utf-8") as f:
        dump = json.load(f)
    return dump["id"], pavement(dump)


def main() -> None:
    args = sys.argv[1:]
    look = None
    if "--look" in args:
        i = args.index("--look")
        look = args[i + 1]
        del args[i:i + 2]
    with open(ATLAS, encoding="utf-8") as f:
        valley = list(json.load(f)["regions"])
    names = args[1:] or valley
    paths = [os.path.join(args[0], name + ".json") for name in names]
    missing = [p for p in paths if not os.path.exists(p)]
    for p in missing:
        print("no dump of", os.path.basename(p)[:-5], "(no pavement there)")
    data = {"areas": {}}
    if os.path.exists(OUT):
        with open(OUT, encoding="utf-8") as f:
            data = json.load(f)
    with Pool(4) as pool:
        for area, squares in pool.imap_unordered(_one, [p for p in paths if os.path.exists(p)]):
            if look:
                Image.fromarray(squares.astype(np.uint8) * 255).save(os.path.join(look, area + ".png"))
            if not squares.any():
                data["areas"].pop(area, None)
                print(f"{area}: no pavement")
                continue
            bits = np.packbits(squares.ravel(), bitorder="little").tobytes()
            data["areas"][area] = {"w": squares.shape[1], "h": squares.shape[0],
                                   "bits": base64.b64encode(zlib.compress(bits, 9)).decode()}
            print(f"{area}: {int(squares.sum())} of {squares.size} squares paved")
    out = ["{", ' "_note": "Written by tools/bikes/pavement.py: the painted pavement of each Valley area, a bit a square'
           ' (cell px), row by row, zlib-compressed. Run it again when an area\'s roads or paths change.",',
           f' "cell": {CELL},', ' "areas": {']
    areas = sorted(data["areas"].items())
    for i, (area, entry) in enumerate(areas):
        out.append(f'  "{area}": {json.dumps(entry)}' + ("," if i < len(areas) - 1 else ""))
    with open(OUT, "w", encoding="utf-8") as f:
        f.write("\n".join(out + [" }", "}", ""]))


if __name__ == "__main__":
    main()
