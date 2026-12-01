#!/usr/bin/env python3
"""Draws the winter look of a finished sprite: snow lying along the tops of
its shapes, one to three art pixels deep (the art is drawn at 2x).

    python3 tools/art32/snow_top.py [--bury 0.4] SRC.png DEST.png [SRC DEST ...]

For pictures no painter of ours can redraw with snow, such as the high
country's krummholz that SeamBackdrop sets along the maps' edges
(assets/sprites/vogelsang/seasons/krummholz_N_winter.png).
"""
from __future__ import annotations

import sys
import zlib

import numpy as np
from PIL import Image

SNOW = np.array([[0x9a, 0xae, 0xc4], [0xbc, 0xcb, 0xdb], [0xdb, 0xe5, 0xee], [0xf2, 0xf6, 0xf8]], np.float32)


def _noise(h: int, w: int, seed: int) -> np.ndarray:
    return np.random.default_rng(seed).random((h, w))


def snow_top(src: np.ndarray, seed: int, bury: float = 0.0) -> np.ndarray:
    """[param bury]: the share of each column's height (from its top) that
    lies under snow as well, for low shrubs the drifts cover."""
    # work on the 2x art grid
    art = src[::2, ::2].astype(np.float32)
    solid = art[..., 3] > 127
    above = np.roll(solid, 1, axis=0)
    above[0] = False
    edge = solid & ~above
    n = _noise(*solid.shape, seed)
    deep = solid & np.roll(edge, 1, axis=0) & (n > 0.35)
    deeper = solid & np.roll(deep, 1, axis=0) & (np.roll(n, 3, axis=1) > 0.6)
    if bury > 0:
        h = solid.shape[0]
        top = np.where(solid.any(axis=0), solid.argmax(axis=0), h)
        bottom = h - np.where(solid.any(axis=0), solid[::-1].argmax(axis=0), h)
        depth = (bottom - top) * bury * (0.75 + 0.5 * _noise(1, solid.shape[1], seed + 1)[0])
        rows = np.arange(h)[:, None]
        deeper |= solid & (rows < top[None, :] + np.round(depth)[None, :])
    lum = (art[..., :3] @ np.array([0.3, 0.59, 0.11], np.float32)) / 255.0
    out = art.copy()
    for mask, lift in ((edge, 2.4), (deep, 1.8), (deeper, 1.2)):
        t = np.clip(lum * 3.0 + lift, 0, 3).astype(int)
        out[mask, :3] = SNOW[t[mask]]
    big = np.repeat(np.repeat(out, 2, axis=0), 2, axis=1)[: src.shape[0], : src.shape[1]]
    return big.astype(np.uint8)


def main() -> None:
    args = sys.argv[1:]
    bury = 0.0
    if args[:1] == ["--bury"]:
        bury = float(args[1])
        args = args[2:]
    for src, dest in zip(args[::2], args[1::2]):
        im = np.array(Image.open(src).convert("RGBA"))
        Image.fromarray(snow_top(im, zlib.crc32(src.encode()), bury), "RGBA").save(dest, optimize=True)
        print(dest)


if __name__ == "__main__":
    main()
