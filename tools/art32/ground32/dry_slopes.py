#!/usr/bin/env python3
"""Turns Badger Pass's ski runs from lawn green to a summer slope's dry
grass.

The ground painter gives every MEADOW tile at Badger Pass the same lush
green as a wet Valley meadow, so the open runs under the lifts read as a
golf course. By July the runs are dry bunchgrass and mule's ears, olive and
gold, with green kept for the wet ground by the creek (WET_MEADOW is left
alone). This swaps the painter's meadow greens for dry-grass colours, one
for one, so the pattern and shading stay; the edge with the forest floor
is dithered over a tile.

    python3 tools/art32/ground32/dry_slopes.py DUMP_DIR

DUMP_DIR is a ground dump (tools/art32/ground32/dump.tscn). Run after
painting the ground (it only changes the painter's exact greens, so it is
safe to run twice).
"""
import json
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
MEADOW = 1
SWAP = {
    "325a30": "3e5230", "3f6b33": "4e6034", "4d7c36": "61703a", "5e8d3b": "788443",
    "729e43": "8f964c", "88ae4f": "a6a759", "a2c160": "bfba68",
}
# each area and the first tile row of its runs (Summit Meadow, by the road,
# is a wet meadow and stays green)
AREAS = {"badger_pass": 30}


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def main(dump_dir):
    for area, first_row in AREAS.items():
        d = json.load(open(os.path.join(dump_dir, area + ".json")))
        t = d["tile"]
        kinds = np.array(d["kinds"]).reshape(d["h"], d["w"])
        path = os.path.join(ROOT, d["ground"].replace("res://", ""))
        im = np.array(Image.open(path).convert("RGBA"))
        h, w = im.shape[:2]
        cell = (kinds == MEADOW).astype(np.float32)
        cell[:first_row] = 0.0
        # how far into the run each pixel is: blurred over about a tile
        m = np.kron(cell, np.ones((t, t), np.float32))[:h, :w]
        for _ in range(2):
            p = np.pad(m, t // 2, mode="edge")
            acc = np.zeros_like(m)
            for dy in range(0, t + 1, t // 4):
                for dx in range(0, t + 1, t // 4):
                    acc += p[dy:dy + h, dx:dx + w]
            m = acc / 25.0
        ys, xs = np.mgrid[0:h, 0:w]
        noise = ((xs * 73856093) ^ (ys * 19349663)) % 1024 / 1024.0
        take = m > 0.25 + noise * 0.5
        changed = 0
        for a, b in SWAP.items():
            hit = take & np.all(im[..., :3] == rgb(a), axis=-1)
            im[hit, :3] = rgb(b)
            changed += int(hit.sum())
        Image.fromarray(im, "RGBA").save(path)
        print(area, "recoloured", changed, "px")


if __name__ == "__main__":
    main(sys.argv[1])
