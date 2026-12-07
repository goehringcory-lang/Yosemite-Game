#!/usr/bin/env python3
"""One-off recolour (2026-12-06): the Valley grass ramp, the camp dirt ramp
and the duff ramp were too saturated (neon lime lawns, orange Camp 4). This
swaps the colours of the old ramps for those now in ramps.py on every
committed ground, step for step (same hues family, less chroma), so nothing
else about the ground changes:

    python3 tools/art32/ground32/retone.py [PNG ...]

OLD holds the ramps as they were before. Run it once; a second run finds no
old colours and changes nothing.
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
from ramps import RAMPS  # noqa: E402

OLD = {
    "grass": ["093626", "08472f", "155b32", "286e2f", "408028", "5d921f", "7ea31a", "9fb229", "bac752", "d0de78"],
    "camp": ["493226", "60422f", "765437", "8b6b42", "9f8153", "b49669", "c5ab82"],
    "duff": ["291c19", "3c2a21", "523929", "684a30", "7c5c38", "8e6e44", "a18353", "b59768"],
}


def main() -> None:
    paths = sys.argv[1:] or sorted(glob.glob(os.path.join(ROOT, "assets/sprites/ahwahnee/ground_*.png")))
    pairs = {}
    for n, olds in OLD.items():
        for o, nw in zip(olds, RAMPS[n]):
            pairs[int(o, 16)] = int(nw, 16)
    keys = np.array(sorted(pairs))
    vals = np.array([pairs[k] for k in keys])
    for p in paths:
        im = np.array(Image.open(p).convert("RGBA"))
        pk = (im[..., 0].astype(np.int64) << 16) | (im[..., 1].astype(np.int64) << 8) | im[..., 2]
        idx = np.searchsorted(keys, pk)
        idx = np.clip(idx, 0, len(keys) - 1)
        hit = keys[idx] == pk
        if not hit.any():
            continue
        c = vals[idx][hit]
        im[..., 0][hit] = (c >> 16) & 255
        im[..., 1][hit] = (c >> 8) & 255
        im[..., 2][hit] = c & 255
        Image.fromarray(im, "RGBA").save(p)
        print("wrote", os.path.basename(p), int(hit.sum()))


if __name__ == "__main__":
    main()
