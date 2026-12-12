#!/usr/bin/env python3
"""Puts the two grounds that keep a painter of their own on the ground ramps.

Tuolumne Meadows (tools/hubs/tuolumne_ground.gd) and Tenaya Lake (its 16px
builder) are painted in the game's 42-colour palette and Scale2x'd, while
every area around them is painted by paint.py in the ground ramps
(ramps.py). Their meadow came out the Valley's lime green and their sand a
yellower tan than the sand and turf of Lyell Canyon, Cathedral Lakes, Glen
Aulin, Tioga Pass and May Lake beside them, so walking over the seam the
ground changed character.

This swaps each of their turf and dirt colours for the nearest colour (in
OKLab) of the high-country ramps:

- greens (turf, sedge) -> the alpine and sedge ramps;
- warm sand and dirt -> the sand, trail and needle-litter ramps.

Water, granite and asphalt greys, wood, the road's paint and the flower
colours are left as they are (the shader's water look and RoadClear read
them). Per colour, so the painter's patterns and detail stay as painted.

    python3 tools/art32/ground32/own_palette.py [PNG ...]

Idempotent: ramp colours map to themselves. Run after each repaint of these
grounds (repaint_tuolumne_ground.sh and rebuild_tenaya_lake.sh call it), then
tools/normals/normals.py on them.
"""
from __future__ import annotations

import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)
from ramps import RAMPS  # noqa: E402

GROUNDS = ["ground_tuolumne_meadows.png", "ground_tenaya_lake.png"]
TURF = ["alpine", "sedge"]
DIRT = ["sand", "trail", "needles"]


def _lin(c: np.ndarray) -> np.ndarray:
    c = c / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def oklab(rgb: np.ndarray) -> np.ndarray:
    m1 = np.array([[0.4122214708, 0.5363325363, 0.0514459929],
                   [0.2119034982, 0.6806995451, 0.1073969566],
                   [0.0883024619, 0.2817188376, 0.6299787005]])
    m2 = np.array([[0.2104542553, 0.7936177850, -0.0040720468],
                   [1.9779984951, -2.4285922050, 0.4505937099],
                   [0.0259040371, 0.7827717662, -0.8086757660]])
    return np.cbrt(_lin(np.asarray(rgb, float)) @ m1.T) @ m2.T


def _hex(s: str) -> np.ndarray:
    return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], float)


def kind(rgb: np.ndarray) -> str:
    """turf, dirt or keep, for one colour."""
    lab = oklab(rgb)
    c = float(np.hypot(lab[1], lab[2]))
    h = float(np.degrees(np.arctan2(lab[2], lab[1])) % 360.0)
    r, g, b = rgb
    if 105.0 <= h <= 165.0 and c >= 0.045 and g > max(r, b):
        return "turf"
    # sand, grus and worn dirt: warm, middling chroma (the road's yellow
    # line and the flowers are richer, greys and wood are left alone)
    if 62.0 <= h <= 95.0 and 0.035 <= c <= 0.09 and lab[0] >= 0.5:
        return "dirt"
    return "keep"


def table_for(colors: np.ndarray) -> dict[int, int]:
    pools = {}
    for k, names in (("turf", TURF), ("dirt", DIRT)):
        hexes = [c for n in names for c in RAMPS[n]]
        pools[k] = (np.array([int(c, 16) for c in hexes]), oklab(np.array([_hex(c) for c in hexes])))
    out = {}
    for p in colors:
        rgb = np.array([(p >> 16) & 255, (p >> 8) & 255, p & 255], float)
        k = kind(rgb)
        if k == "keep":
            continue
        ids, labs = pools[k]
        lab = oklab(rgb)
        # lightness weighs double: the painter's shading must read the same
        d = ((labs - lab) * np.array([2.0, 1.0, 1.0])) ** 2
        out[int(p)] = int(ids[int(np.argmin(d.sum(axis=1)))])
    return out


def remap(path: str) -> int:
    im = np.array(Image.open(path).convert("RGBA"))
    pk = (im[..., 0].astype(np.int64) << 16) | (im[..., 1].astype(np.int64) << 8) | im[..., 2]
    table = {k: v for k, v in table_for(np.unique(pk[im[..., 3] > 0])).items() if k != v}
    if not table:
        return 0
    keys = np.array(sorted(table))
    vals = np.array([table[k] for k in keys])
    idx = np.clip(np.searchsorted(keys, pk), 0, len(keys) - 1)
    hit = (keys[idx] == pk) & (im[..., 3] > 0)
    c = vals[idx][hit]
    im[..., 0][hit] = (c >> 16) & 255
    im[..., 1][hit] = (c >> 8) & 255
    im[..., 2][hit] = c & 255
    Image.fromarray(im, "RGBA").save(path)
    return int(hit.sum())


def main() -> None:
    paths = sys.argv[1:] or [os.path.join(ROOT, "assets/sprites/ahwahnee", g) for g in GROUNDS]
    for p in paths:
        print("wrote" if (n := remap(p)) else "kept", os.path.basename(p), n)


if __name__ == "__main__":
    main()
