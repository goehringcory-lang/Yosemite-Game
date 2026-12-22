#!/usr/bin/env python3
"""Redraws the waterfall, cascade and mist pictures a pixel at a time.

They were painted at half size and doubled. The shaders draw the water on
screen (the pictures give them its shape), so what matters is a silhouette cut
pixel by pixel, and a still picture that reads as falling water on its own:
thin strands down a fall, soft broken edges on the mist. Each picture keeps
its size, its place and its own colours. Seeded by the file name, so a rerun
on the same input gives the same output; run it on freshly built art only.

    python3 tools/art32/falls_grain.py            # every picture still doubled
    python3 tools/art32/falls_grain.py FILE...
"""
from __future__ import annotations

import glob
import os
import re
import sys
import zlib

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
NAME = re.compile(r"(fall|cascade|mist)[_0-9x]*_\d+\.png$")


def doubled(a: np.ndarray) -> bool:
    """Whether most 2x2 blocks are one colour, over the blocks with any paint."""
    best = 0.0
    for oy in (0, 1):
        for ox in (0, 1):
            s = a[oy:, ox:]
            h, w = s.shape[0] // 2 * 2, s.shape[1] // 2 * 2
            b = s[:h, :w].reshape(h // 2, 2, w // 2, 2, 4).transpose(0, 2, 1, 3, 4).reshape(-1, 4, 4)
            painted = b[..., 3].max(axis=1) > 0
            if painted.any():
                best = max(best, float((b[painted] == b[painted][:, :1]).all(axis=(1, 2)).mean()))
    return best > 0.7


def soften(mask: np.ndarray, rng: np.random.Generator) -> np.ndarray:
    """The silhouette cut again a pixel at a time: the steps of the doubled
    blocks are cut across, and the edge breaks by a pixel here and there."""
    m = np.pad(mask.astype(np.float32), 2)
    blur = sum(np.roll(np.roll(m, dy, 0), dx, 1) for dy in range(-1, 2) for dx in range(-1, 2)) / 9.0
    blur = blur[2:-2, 2:-2]
    jitter = rng.uniform(-0.14, 0.14, mask.shape)
    return blur + jitter > 0.5


def redraw(path: str) -> bool:
    a = np.array(Image.open(path).convert("RGBA"))
    if not doubled(a):
        return False
    rng = np.random.default_rng(zlib.crc32(os.path.basename(path).encode()))
    mist = "mist" in os.path.basename(path)
    h, w = a.shape[:2]
    old = a[..., 3] > 0
    new = soften(old, rng)
    out = a.copy()
    # a pixel newly inside the shape takes its neighbour's paint
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
        near = np.roll(np.roll(a, dy, 0), dx, 1)
        take = new & (out[..., 3] == 0) & (near[..., 3] > 0)
        out[take] = near[take]
    out[~new] = 0
    # the picture's own tones, darkest first
    tones = np.unique(out[out[..., 3] > 0][:, :3], axis=0)
    tones = tones[np.argsort(tones @ np.array([0.299, 0.587, 0.114]))]
    if len(tones) < 2:
        Image.fromarray(out).save(path)
        return True
    rank = np.zeros((h, w), int)
    for i, tone in enumerate(tones):
        rank[(out[..., :3] == tone).all(axis=2) & (out[..., 3] > 0)] = i
    step = max(1, len(tones) // 5)
    painted = out[..., 3] > 0
    shift = np.zeros((h, w), int)
    # strands one pixel wide: long down a fall, short flecks in the mist
    count = int(painted.sum() / (14 if mist else 22))
    ys, xs = np.nonzero(painted)
    for k in rng.integers(0, len(ys), count):
        length = int(rng.integers(1, 3)) if mist else int(rng.integers(4, 15))
        lit = 1 if rng.random() < 0.55 else -1
        shift[ys[k]:ys[k] + length, xs[k]] = lit * step
    hit = painted & (shift != 0)
    out[..., :3][hit] = tones[np.clip(rank + shift, 0, len(tones) - 1)][hit]
    Image.fromarray(out).save(path)
    return True


def main() -> None:
    files = sys.argv[1:] or [p for p in glob.glob(os.path.join(ROOT, "assets/sprites/**/*.png"), recursive=True)
                             if NAME.search(os.path.basename(p))]
    done = sum(redraw(p) for p in sorted(files))
    print(f"redrew {done} of {len(files)}")


if __name__ == "__main__":
    main()
