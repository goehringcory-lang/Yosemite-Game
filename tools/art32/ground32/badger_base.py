#!/usr/bin/env python3
"""Finishes the Badger Pass base area on its ground picture.

The ground painter leaves the ski area's parking lot a bare dark slab
(with two darker square stains) and the paved apron round the lodge as
grey flagstones. This paints
  - the lot's stall lines: two rows of stalls, 64 px apart, in the same
    faded cream as Glacier Point's lot, leaving the road's way in clear,
    and wipes out the two square stains;
  - the lodge's sun deck: weathered plank decking over the PAVED tiles,
    the deck the lodge is known for, facing the runs.
Then run dry_slopes.py for the runs' summer grass. The stall positions
match the ParkedCar nodes in scenes/regions/badger_pass.tscn.

    python3 tools/art32/ground32/badger_base.py DUMP_DIR

DUMP_DIR is a ground dump (tools/art32/ground32/dump.tscn). It only paints
over the painter's own lot and flagstone colours, so it is safe to run
twice.
"""
import json
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
PARKING = 17
PAVED = 25
TRAIL = 19
ASPHALT = (66, 69, 74)
STAIN = (55, 58, 63)
RIM = (46, 48, 53)
STAIN_BOXES = ((1608, 812, 1652, 872), (1782, 886, 1838, 938))
LINE = np.array([0xe4, 0xdd, 0xcc])
WORN = np.array([0xbd, 0xb8, 0xae])
FLAGSTONES = [(0x9e, 0x99, 0x8d), (0xb0, 0xaa, 0x9c), (0x7a, 0x76, 0x6e), (0xc1, 0xbb, 0xac),
              (0x8c, 0x88, 0x7e), (0x9d, 0x98, 0x8c)]
PLANKS = [np.array(c) for c in ([0x8a, 0x6c, 0x50], [0x7e, 0x62, 0x48], [0x94, 0x76, 0x58])]
PLANK_SEAM = np.array([0x4e, 0x3c, 0x2c])
PLANK_LIT = np.array([0xa8, 0x8a, 0x66])
# the two rows of stalls (top and bottom of each stripe), and the gap left
# for the drive in from the road
ROWS = ((776, 860), (900, 984))
DRIVE = (1640, 1780)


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
    lot = cells(kinds, PARKING, t, (h, w))

    # the square stains: where the darker asphalt is solid, not speckle
    stain = np.all(rgb == STAIN, axis=-1) & lot
    k = 4
    sp = np.pad(stain.astype(np.float32), k)
    dense = sum(sp[k + dy:k + dy + h, k + dx:k + dx + w] for dy in range(-k, k + 1) for dx in range(-k, k + 1)) / (2 * k + 1) ** 2
    ys, xs = np.mgrid[0:h, 0:w]
    keep = ((xs * 73856093) ^ (ys * 19349663)) % 13 == 0
    wipe = stain & (dense > 0.6) & ~keep
    # (their darker rims too)
    rim = np.all(rgb == RIM, axis=-1) & lot
    wipe |= rim
    rgb[wipe] = ASPHALT
    # what is left of the stains' rims: patched from the lot two stalls
    # west (128 px, so the stall lines line up)
    for x0, y0, x1, y1 in STAIN_BOXES:
        rgb[y0:y1, x0:x1] = rgb[y0:y1, x0 - 128:x1 - 128]

    # the stall lines
    lines = 0
    for y0, y1 in ROWS:
        for x in range(1248, 2176, 64):
            if y0 == ROWS[0][0] and DRIVE[0] < x < DRIVE[1]:
                continue
            if not lot[y0:y1, x:x + 2].all():
                continue
            for y in range(y0, y1):
                for dx in (0, 1):
                    n = (x * 31 + y * 17 + dx * 7) % 23
                    if n:
                        rgb[y, x + dx] = WORN if n < 4 else LINE
                        lines += 1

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
    print("badger_pass: wiped %d stain px, %d line px, %d deck px" % (int(wipe.sum()), lines, int(sel.sum())))


if __name__ == "__main__":
    main(sys.argv[1])
