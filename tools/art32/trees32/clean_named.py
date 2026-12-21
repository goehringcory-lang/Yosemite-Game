#!/usr/bin/env python3
"""The clean look (kit.CLEAN) for trees that only exist as finished pictures.

    python3 tools/art32/trees32/clean_named.py            # every one, in place
    python3 tools/art32/trees32/clean_named.py --out DIR  # write elsewhere, to look first

The Mariposa Grove's named sequoias (the Faithful Couple, the Clothespin Tree,
the Telescope Tree) and the Village's sequoia have shapes of their own that
no painter here draws (tools/hubs/mariposa_grove_art.gd). Their foliage was a dither of single light and dark
pixels; this reads the light back out of it as a few big planes, as Art.planes()
does for the painted trees. Trunks, snags, tunnels and outlines aren't touched.
Run it once on a freshly drawn picture.
"""
from __future__ import annotations

import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)

import kit  # noqa: E402

S = "assets/sprites/"
FILES = [S + "mariposa_grove/tree_faithful_couple.png", S + "mariposa_grove/tree_clothespin.png",
         S + "mariposa_grove/tree_telescope.png", S + "buildings/tree_sequoia.png"]


def clean(img: np.ndarray) -> np.ndarray:
    art = img[0::2, 0::2].astype(np.int32)
    r, g, b, a = np.moveaxis(art, -1, 0)
    lum = (r * 0.299 + g * 0.587 + b * 0.114) / 255.0
    # needles are green; the straw-coloured glints among them count too
    green = (a > 0) & (g > r * 1.08) & (g >= b)
    straw = (a > 0) & (r > 120) & (g > 110) & (b < g) & (g > r * 0.78)
    leaf = green
    for _ in range(4):  # a glint can be a few pixels across
        p = np.pad(leaf, 1).astype(int)
        around = sum(p[1 + dy:p.shape[0] - 1 + dy, 1 + dx:p.shape[1] - 1 + dx] for dy in (-1, 0, 1) for dx in (-1, 0, 1))
        leaf = leaf | (straw & (around >= 2))
    inner = np.pad(a > 0, 1)
    inner = inner[:-2, 1:-1] & inner[2:, 1:-1] & inner[1:-1, :-2] & inner[1:-1, 2:]
    body = leaf & (inner | (lum > 0.2))
    if not body.any():
        return img
    broad = kit.masked_blur(np.minimum(lum, np.percentile(lum[green], 97)), body, 0.95)
    lo, hi = np.percentile(broad[body], 3), np.percentile(broad[body], 98)
    t = np.clip((broad - lo) / max(1e-3, hi - lo), 0, 1)
    step = np.clip(np.floor(t * kit.PLANE_STEPS), 0, kit.PLANE_STEPS - 1).astype(int)
    # each plane takes the middle colour the picture itself had at that light
    order = np.argsort(lum[green & body])
    own = art[green & body][order][:, :3]
    out = art.copy()
    for k in range(kit.PLANE_STEPS):
        at = int(np.clip((0.1 + 0.2 * k) * len(own), 0, len(own) - 1))
        out[body & (step == k), :3] = own[at]
    return kit.scale2x(out.astype(np.uint8))


def main() -> None:
    args = sys.argv[1:]
    out_dir = args[1] if args[:1] == ["--out"] else None
    for path in FILES:
        src = np.array(Image.open(os.path.join(ROOT, path)).convert("RGBA"))
        dest = os.path.join(out_dir, path.replace("/", "_")) if out_dir else os.path.join(ROOT, path)
        Image.fromarray(clean(src), "RGBA").save(dest, optimize=True)
    print("cleaned", len(FILES), "pictures")


if __name__ == "__main__":
    main()
