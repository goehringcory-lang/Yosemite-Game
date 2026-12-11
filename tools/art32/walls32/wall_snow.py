#!/usr/bin/env python3
"""Winter drawings of the cliff wall paintings ("...Wall" sprites across the
top of a map): the conifers along the walls' feet and ledges, and the rims
against the sky, hold snow as the trees on the maps do in winter, so a
snowy Valley no longer stands under summer-green cliffs.

For each wall it writes <dir>/seasons/<name>_snow.png beside it, which
SeasonalDressing swaps in once the day's snow lies deep enough (ROOF_SNOW,
as for the roofs). Only colours change: the outline, the sky (which
tools/seams/wall_skies.py reads) and every transparent pixel stay as they
are, so the edge woods and the skies data still fit the snowy picture.

What gets snow, on the walls' two-pixel art grain:
- forest (green) pixels: the top art pixel of each crown run white, the
  next lit snow, and tiers further down (every third row, on a hash) shaded
  snow, as the trees' own winter drawings (tools/art32/trees32 EVERGREEN_SNOW)
  and the needles left showing go a deeper, cooler green
- granite under open sky (the rim) or under a transparent pixel (a ledge
  top on a cut-out wall): one art pixel of snow.

  python3 tools/art32/walls32/wall_snow.py              # every wall
  python3 tools/art32/walls32/wall_snow.py FILE.png ...  # just these
  python3 tools/art32/walls32/wall_snow.py --preview DIR [FILE ...]
Then `godot --headless --path . --import`.
"""
import glob
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
# the snow on the evergreens' winter drawings: brightest, lit, shaded
SNOW_TOP = (249, 253, 255)
SNOW_LIT = (222, 232, 241)
SNOW_SHADE = (181, 198, 216)
TIER = 3
TIER_SHARE = 0.4


def targets() -> list[str]:
    files = sorted(glob.glob(os.path.join(ROOT, "assets/sprites/valley/*_wall.png")))
    for extra in ("ahwahnee/royal_arches_wall", "curry/curry_wall", "buildings/village_wall", "merced_river/canyon_wall"):
        path = os.path.join(ROOT, "assets/sprites", extra + ".png")
        if os.path.exists(path):
            files.append(path)
    return files


def _hash(x: np.ndarray, y: np.ndarray, seed: int) -> np.ndarray:
    h = (x.astype(np.int64) * 374761393 + y.astype(np.int64) * 668265263 + seed * 2147483647) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return (h & 0xFFFF) / 65535.0


def snow(px: np.ndarray, seed: int) -> np.ndarray:
    h, w = px.shape[:2]
    a = px[::2, ::2]  # one sample per art pixel
    r, g, b = (a[..., i].astype(int) for i in range(3))
    solid = a[..., 3] > 200
    sky = solid & (b > r + 20) & (b > g)
    forest = solid & ~sky & (g > r + 6) & (g >= b)
    rock = solid & ~sky & ~forest & (np.abs(r - g) < 30) & (r > 50)
    above = np.zeros_like(solid)
    above[1:] = solid[:-1] & ~sky[:-1]  # something solid (not sky) above
    open_above = ~above
    above_forest = np.zeros_like(forest)
    above_forest[1:] = forest[:-1]
    above2_forest = np.zeros_like(forest)
    above2_forest[2:] = forest[:-2] & forest[1:-1]
    yy, xx = np.indices(forest.shape)
    out = a[..., :3].copy()
    crown_top = forest & ~above_forest
    second = forest & above_forest & ~above2_forest
    tier = forest & above2_forest & (yy % TIER == (xx // 3) % TIER) & (_hash(xx // 2, yy, seed) < TIER_SHARE)
    rim = rock & open_above
    # the needles left showing go the deep winter green of the trees' own
    # winter drawings, not summer's
    dull = forest & ~(crown_top | second | tier)
    out[dull] = np.clip(out[dull].astype(float) * np.array([0.82, 0.88, 0.96]), 0, 255).astype(np.uint8)
    out[tier] = SNOW_SHADE
    out[second] = SNOW_LIT
    out[crown_top | rim] = SNOW_TOP
    changed = crown_top | second | tier | rim | dull
    big = np.repeat(np.repeat(changed, 2, axis=0), 2, axis=1)[:h, :w]
    col = np.repeat(np.repeat(out, 2, axis=0), 2, axis=1)[:h, :w]
    res = px.copy()
    keep = big & (px[..., 3] > 200)
    res[..., :3][keep] = col[keep]
    return res


def main(argv: list[str]) -> None:
    out_dir = None
    if argv[:1] == ["--preview"]:
        out_dir = argv[1]
        argv = argv[2:]
        os.makedirs(out_dir, exist_ok=True)
    files = [os.path.abspath(f) for f in argv] or targets()
    for path in files:
        px = np.array(Image.open(path).convert("RGBA"))
        name = os.path.basename(path)[:-4]
        seed = sum(ord(c) * (i + 1) for i, c in enumerate(name))
        res = snow(px, seed)
        dest = os.path.join(out_dir, name + "_snow.png") if out_dir else os.path.join(os.path.dirname(path), "seasons", name + "_snow.png")
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        Image.fromarray(res, "RGBA").save(dest, optimize=True)
        print("snowed", os.path.relpath(dest, ROOT), int((res != px).any(axis=2).sum()), "px")


if __name__ == "__main__":
    main(sys.argv[1:])
