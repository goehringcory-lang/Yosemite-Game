#!/usr/bin/env python3
"""Finishes the Badger Pass base area on its ground picture.

The ground painter leaves the paved apron round the lodge as grey
flagstones. This paints the lodge's sun deck instead: weathered plank decking
over the PAVED tiles, the deck the lodge is known for, facing the runs. Then
run dry_slopes.py for the runs' summer grass. (The lot's stall lines are the
painter's own: paint.py's _parking_lines, round the ParkedCar nodes in
scenes/regions/badger_pass.tscn.)

    python3 tools/art32/ground32/badger_base.py DUMP_DIR

DUMP_DIR is a ground dump (tools/art32/ground32/dump.tscn). It only paints
over the painter's own flagstone colours, so it is safe to run twice.
"""
import json
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
PAVED = 25
TRAIL = 19
FLAGSTONES = [(0x9e, 0x99, 0x8d), (0xb0, 0xaa, 0x9c), (0x7a, 0x76, 0x6e), (0xc1, 0xbb, 0xac),
              (0x8c, 0x88, 0x7e), (0x9d, 0x98, 0x8c)]
PLANKS = [np.array(c) for c in ([0x8a, 0x6c, 0x50], [0x7e, 0x62, 0x48], [0x94, 0x76, 0x58])]
PLANK_SEAM = np.array([0x4e, 0x3c, 0x2c])
PLANK_LIT = np.array([0xa8, 0x8a, 0x66])


def cells(kinds, kind, t, shape):
    m = np.kron((kinds == kind).astype(np.uint8), np.ones((t, t), np.uint8)).astype(bool)
    return m[:shape[0], :shape[1]]


def main(dump_dir):
    d = json.load(open(os.path.join(dump_dir, "badger_pass.json")))
    t = d["tile"]
    kinds = np.array(d["kinds"]).reshape(d["h"], d["w"])
    path = os.path.join(ROOT, d["ground"].replace("res://", ""))
    im = np.array(Image.open(path).convert("RGBA"))
    h, w = im.shape[:2]
    rgb = im[..., :3]
    ys, xs = np.mgrid[0:h, 0:w]

    # the sun deck
    deck = cells(kinds, PAVED, t, (h, w))
    # (and the flagstones left on the trail tile notched into its east edge)
    trail_on_deck = np.zeros_like(kinds, bool)
    trail_on_deck[31:38, 44:63] = kinds[31:38, 44:63] == TRAIL
    notch = np.kron(trail_on_deck.astype(np.uint8), np.ones((t, t), np.uint8)).astype(bool)[:h, :w]
    stone = np.zeros((h, w), bool)
    for c in FLAGSTONES:
        stone |= np.all(rgb == c, axis=-1)
    sel = (deck & stone) | notch
    row = ys // 6
    plank = (row * 7 + ((xs + row * 37) // 96) * 3) % 3
    out = np.zeros((h, w, 3), np.uint8)
    for i in range(3):
        out[plank == i] = PLANKS[i]
    out[(ys % 6) == 0] = PLANK_LIT
    out[(ys % 6) == 5] = PLANK_SEAM
    out[((xs + row * 37) % 96) == 0] = PLANK_SEAM
    grain = ((xs * 13 + ys * 7) % 29 == 0) & ((ys % 6) > 0) & ((ys % 6) < 5)
    out[grain] = PLANK_SEAM
    rgb[sel] = out[sel]
    im[..., :3] = rgb
    Image.fromarray(im, "RGBA").save(path)
    print("badger_pass: %d deck px" % int(sel.sum()))


if __name__ == "__main__":
    main(sys.argv[1])
