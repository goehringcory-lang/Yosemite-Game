#!/usr/bin/env python3
"""Evens out the paving: paint.py lays concrete in 32 art px (64 px) slabs of
which about 28% are a step lighter, and the result reads as a regular
checkerboard. This drops about two thirds of those light slabs a step (the
slab's bevel goes with it), keeping the saw-cut joints as they are.

    python3 tools/art32/ground32/slabs.py [PNG ...]   # default: every ground with concrete

Run once. A second run would drop more slabs. Joints are found as the rows and
columns with the most darkest-concrete pixels, so a ground whose slabs sit at
another offset still lines up.
"""
from __future__ import annotations

import glob
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)
import finish as FN  # noqa: E402
from ramps import RAMPS  # noqa: E402

SLAB = 64
KEEP = 0.34


def main() -> None:
    paths = sys.argv[1:] or sorted(glob.glob(os.path.join(ROOT, "assets/sprites/ahwahnee/ground_*.png")))
    ci = FN.NAMES.index("concrete")
    cols = np.array([int(c, 16) for c in RAMPS["concrete"]])
    for p in paths:
        im = np.array(Image.open(p).convert("RGBA"))
        mat, step = FN.classify(im[..., :3])
        co = mat == ci
        if co.sum() < 5000:
            continue
        h, w = co.shape
        joint = co & (step <= 2)
        ox = int(np.argmax([joint[:, (np.arange(w) % SLAB) == k].sum() for k in range(SLAB)]))
        oy = int(np.argmax([joint[(np.arange(h) % SLAB) == k, :].sum() for k in range(SLAB)]))
        yy, xx = np.mgrid[0:h, 0:w]
        cx, cy = (xx - ox) // SLAB, (yy - oy) // SLAB
        ncx = int(cx.max() - cx.min() + 1)
        key = (cy - cy.min()) * ncx + (cx - cx.min())
        nk = int(key.max()) + 1
        tot = np.bincount(key[co], minlength=nk).astype(np.float32)
        light = np.bincount(key[co & (step == 5)], minlength=nk).astype(np.float32)
        isl = (tot > 200) & (light / np.maximum(tot, 1) > 0.5)
        v = np.sin(np.arange(nk) * 12.9898 + 4.1414) * 43758.5453
        drop = isl & ((v - np.floor(v)) >= KEEP)
        sel = co & drop[key] & (step >= 5)
        if not sel.any():
            continue
        c = cols[np.clip(step[sel] - 1, 0, len(cols) - 1)]
        im[..., 0][sel] = (c >> 16) & 255
        im[..., 1][sel] = (c >> 8) & 255
        im[..., 2][sel] = c & 255
        Image.fromarray(im, "RGBA").save(p)
        print("wrote", os.path.basename(p), int(isl.sum()), "light slabs,", int(drop.sum()), "evened; offset", ox, oy)


if __name__ == "__main__":
    main()
