#!/usr/bin/env python3
"""Paints the small ground pictures that lie on top of the painted grounds:
the summer snow patches of the high country and the lawns' worn bare patches.
One painted pixel is one game pixel; each keeps the size of the picture it
replaces, so nothing placed in a scene moves.

    python3 tools/art32/ground32/patches.py
"""
from __future__ import annotations

import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)
import field as F  # noqa: E402
from ramps import COLORS, RAMPS  # noqa: E402

SPRITES = os.path.join(ROOT, "assets", "sprites")


def rgb(h: str) -> tuple[int, int, int, int]:
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


def blob(w: int, h: int, seed: int, rough: float):
    """A ragged oval filling a w x h picture: (mask, how far out 0..1, dx, dy)."""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    dx = (xx + 0.5 - w / 2.0) / (w / 2.0 - 1.0)
    dy = (yy + 0.5 - h / 2.0) / (h / 2.0 - 1.0)
    d = dx * dx + dy * dy
    d += (F.value_noise(h, w, 16, seed) - 0.5) * rough + (F.value_noise(h, w, 5, seed + 1) - 0.5) * rough * 0.4
    mask = d < 0.92
    mask[[0, -1], :] = False
    mask[:, [0, -1]] = False
    return mask, d, dx, dy


def shifted(mask: np.ndarray, dy: int, dx: int) -> np.ndarray:
    out = np.zeros_like(mask)
    h, w = mask.shape
    out[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = mask[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return out


def snow(w: int, h: int, seed: int) -> Image.Image:
    """Old June snow: firn gone cream in the sun, cool in its shade, pitted
    with sun cups, dirt and fallen needles on it, a thin wet foot."""
    mask, d, dx, dy = blob(w, h, seed, 0.55)
    out = np.zeros((h, w, 4), np.uint8)
    top, lit, shade, deep, dark = rgb("faefdc"), rgb("e7dfc7"), rgb("c5beb2"), rgb("a29f9d"), rgb("797980")
    out[mask] = top
    lee = dx * 0.35 + dy + (F.value_noise(h, w, 9, seed + 2) - 0.5) * 0.45
    out[mask & (lee > 0.18)] = lit
    out[mask & (lee > 0.45)] = shade
    # sun cups: a small crescent of shade with a bright lip under it
    ys, xs, pick = F.scatter(h, w, 9, 0.55, seed + 3, mask & (d < 0.6))
    for y, x, p in zip(ys, xs, pick):
        n = 3 + int(p * 4)
        for i in range(n):
            px = x + i - n // 2
            py = y + (1 if i in (0, n - 1) else 0)
            if 1 <= px < w - 1 and 1 <= py < h - 2 and mask[py + 1, px]:
                under = tuple(out[py, px])
                out[py, px] = deep if under == shade else shade
                out[py + 1, px] = top if under != shade else lit
    # grit and needles the melt leaves on top
    ys, xs, pick = F.scatter(h, w, 7, 0.28, seed + 4, mask & (d < 0.75))
    for y, x, p in zip(ys, xs, pick):
        col = dark if p < 0.6 else rgb("957f62")
        out[y, x] = col
        if p > 0.7 and x + 1 < w and mask[y, x + 1]:
            out[y, x + 1] = col
    # the rim: lit on the far edge, a wet foot along the near one
    above = mask & ~shifted(mask, 1, 0)
    below = mask & ~shifted(mask, -1, 0)
    out[above] = lit
    out[below | (mask & ~shifted(mask, -2, 0) & (dx > 0.2))] = deep
    out[below & (dx > 0.3)] = dark
    return Image.fromarray(out, "RGBA")


def worn(w: int, h: int, seed: int) -> Image.Image:
    """A patch of lawn worn to bare earth where people cut across: soft-edged,
    no outline, grit and pebbles in it, blades of turf still holding on."""
    mask, d, dx, dy = blob(w, h, seed, 0.6)
    ramp = [rgb(c) for c in RAMPS["camp"]]
    grass = [rgb(c) for c in RAMPS["grass"]]
    out = np.zeros((h, w, 4), np.uint8)
    roll = F.hash2(*np.mgrid[0:h, 0:w][::-1], seed + 2)
    core = mask & (d < 0.6)
    out[core] = ramp[3]
    out[core & (F.value_noise(h, w, 8, seed + 3) > 0.62)] = ramp[4]
    out[core & (roll > 0.92)] = ramp[2]
    out[core & (roll < 0.05)] = ramp[5]
    # the earth breaks up toward the edge
    fringe = mask & ~core & (roll < np.clip((0.92 - d) * 2.6 + 0.2, 0.0, 1.0))
    out[fringe] = ramp[3]
    ys, xs, pick = F.scatter(h, w, 9, 0.45, seed + 4, core)
    for y, x, p in zip(ys, xs, pick):
        if x + 2 < w and y + 1 < h:
            out[y, x], out[y, x + 1] = rgb(COLORS["peb_a"]), rgb(COLORS["peb_b"])
            out[y + 1, x], out[y + 1, x + 1] = rgb(COLORS["peb_sh"]), rgb(COLORS["peb_sh"])
    ys, xs, pick = F.scatter(h, w, 5, 0.6, seed + 5, mask & (d > 0.45))
    for y, x, p in zip(ys, xs, pick):
        lean = -1 if p < 0.5 else 1
        for px, py, col in ((x, y, grass[3]), (x, y - 1, grass[5]), (x + lean, y - 2, grass[6])):
            if 0 <= px < w and 0 <= py < h:
                out[py, px] = col
    return Image.fromarray(out, "RGBA")


def main() -> None:
    made = []
    for folder in ("lyell", "vogelsang"):
        for i in range(3):
            made.append((os.path.join(folder, "snow_patch_%d.png" % i), snow, 40 + i * 7))
    made.append((os.path.join("clutter", "worn_patch_a.png"), worn, 11))
    made.append((os.path.join("clutter", "worn_patch_b.png"), worn, 12))
    for rel, make, seed in made:
        path = os.path.join(SPRITES, rel)
        with Image.open(path) as old:
            size = old.size
        make(size[0], size[1], seed).save(path)
        print("wrote", rel, size)


if __name__ == "__main__":
    main()
