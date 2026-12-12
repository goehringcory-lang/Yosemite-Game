#!/usr/bin/env python3
"""One palette family for the ground everywhere (2026-12-11).

Walking from one area into the next, the ground changed character: Valley
lawns read neon lime beside the high country's sedge, Camp 4's trampled dirt
went orange in the sun (the daytime grade's "warm earth" glow lifts dark,
saturated browns), and Valley duff was redder than the lodgepole litter and
fir duff it meets up the trails. ramps.py now holds calmer Valley ramps in
the same family as the high country's:

- grass, sedge: chroma capped near the alpine turf's, light steps a little
  less yellow (toward the sedge green, away from lime);
- camp: grey-brown decomposed granite like the needles and sand ramps, below
  the grade's earth-glow threshold;
- duff: a touch less red, toward the needle litter.

Lightness is unchanged step for step, so the shader's grass/water/flower
sorting, the normal maps and RoadClear's road colours read the same. This
swaps each old colour for the same step of the new ramp on every committed
ground (like retone.py):

    python3 tools/art32/ground32/unify.py [PNG ...]

Run it once; a second run finds no old colours and changes nothing.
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
    "grass": ["0e3226", "0f4230", "1c5535", "2f6736", "437832", "5d8a2e", "7b9b2d", "99ab3d", "b3c062", "cad785"],
    "sedge": ["113325", "114431", "175638", "296838", "417936", "5c8a37", "79993f", "98a84f"],
    "camp": ["44332b", "5a4436", "6f5640", "846c4e", "988260", "ad9776", "bfac8d"],
    "duff": ["271d1a", "392b24", "4e3a2e", "634b37", "765d41", "886f4e", "9b845e", "af9873"],
}


def pairs() -> dict[int, int]:
    out = {}
    for n, olds in OLD.items():
        for o, nw in zip(olds, RAMPS[n]):
            out[int(o, 16)] = int(nw, 16)
    return out


def swap(im: np.ndarray, table: dict[int, int]) -> int:
    keys = np.array(sorted(table))
    vals = np.array([table[k] for k in keys])
    pk = (im[..., 0].astype(np.int64) << 16) | (im[..., 1].astype(np.int64) << 8) | im[..., 2]
    idx = np.clip(np.searchsorted(keys, pk), 0, len(keys) - 1)
    hit = (keys[idx] == pk) & (im[..., 3] > 0)
    if not hit.any():
        return 0
    c = vals[idx][hit]
    im[..., 0][hit] = (c >> 16) & 255
    im[..., 1][hit] = (c >> 8) & 255
    im[..., 2][hit] = c & 255
    return int(hit.sum())


def main() -> None:
    paths = sys.argv[1:] or sorted(glob.glob(os.path.join(ROOT, "assets/sprites/ahwahnee/ground_*.png")))
    table = pairs()
    for p in paths:
        if p.endswith("_n.png") or "normal" in p:
            continue
        im = np.array(Image.open(p).convert("RGBA"))
        n = swap(im, table)
        if n:
            Image.fromarray(im, "RGBA").save(p)
            print("wrote", os.path.basename(p), n)


if __name__ == "__main__":
    main()
