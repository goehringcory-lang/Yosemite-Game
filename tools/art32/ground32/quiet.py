#!/usr/bin/env python3
"""Quiets the turf on the committed grounds: sweeps off most of the lone
light and dark grass specks (the "confetti" on a meadow seen from above) and
feathers the mown stripes on Curry Village's lawn into soft bands.

    python3 tools/art32/ground32/quiet.py [--out DIR] [PNG ...]   # default: every ground

A speck is a turf pixel that none of its eight neighbours match in colour
(art pixels, 2x2 px each) and that is two or more steps off the turf round it. About
two thirds go, scattered by a hash, so tufts still dot the sward. Flowers,
pebbles and every colour on no turf ramp are untouched. Idempotent in effect
(a second run only sweeps a few more of the stragglers, so run it once).
Tuolumne Meadows and Tenaya Lake have their own ground and are skipped.
After it, `normals.py` on the changed grounds if you want the relief to
follow (the specks are one pixel, so the effect on it is small).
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

TURF = ("grass", "alpine", "dryturf", "sedge")
SKIP = {"ground_tuolumne_meadows.png", "ground_tenaya_lake.png"}
KEEP = 0.34          # share of the specks left standing
# Curry Village's lawn (paint.py CONFIGS lawn, in tiles) and its mow stripe
LAWN = {"ground_curry_village.png": (26, 28, 53, 23)}
STRIPE = 24          # art px


def _hash(h: int, w: int, seed: int) -> np.ndarray:
    y, x = np.mgrid[0:h, 0:w]
    v = np.sin(x * 12.9898 + y * 78.233 + seed * 37.719) * 43758.5453
    return v - np.floor(v)


def quiet(full: np.ndarray, name: str) -> np.ndarray:
    """Works on art pixels (the ground is painted 2x2 px per art pixel), then
    writes each changed art pixel back as its 2x2 block."""
    H2, W2 = full.shape[:2]
    rgb = full[:H2 // 2 * 2:2, :W2 // 2 * 2:2]
    out = rgb.copy()
    h, w = rgb.shape[:2]
    mat, step = FN.classify(rgb[..., :3])
    turf_ids = [FN.NAMES.index(k) for k in TURF]
    is_turf = np.isin(mat, turf_ids)
    pk = FN._pack(rgb[..., :3])

    pad = np.pad(pk, 1, mode="edge")
    pmat = np.pad(mat, 1, mode="edge")
    pstep = np.pad(step, 1, mode="edge")
    offs = [(-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1)]
    same = np.zeros((h, w), np.int8)
    stack_step = []
    stack_ok = []
    for dy, dx in offs:
        n = pad[1 + dy:1 + dy + h, 1 + dx:1 + dx + w]
        same += (n == pk)
        nm = pmat[1 + dy:1 + dy + h, 1 + dx:1 + dx + w]
        ns = pstep[1 + dy:1 + dy + h, 1 + dx:1 + dx + w]
        stack_ok.append(nm == mat)
        stack_step.append(ns)
    ok = np.stack(stack_ok)
    st = np.stack(stack_step).astype(np.float32)
    n_ok = ok.sum(axis=0)
    mean = np.where(n_ok > 0, (st * ok).sum(axis=0) / np.maximum(n_ok, 1), 0.0)
    lone = is_turf & (same == 0) & (n_ok >= 6) & (np.abs(step - mean) >= 2.0)
    lone &= _hash(h, w, 7) >= KEEP
    new = np.clip(np.floor(mean + 0.5).astype(np.int16), 0, 99)
    for i in turf_ids:
        sel = lone & (mat == i)
        if sel.any():
            cols = np.array([int(c, 16) for c in RAMPS[FN.NAMES[i]]])
            k = np.minimum(new[sel], len(cols) - 1)
            c = cols[k]
            out[..., 0][sel] = (c >> 16) & 255
            out[..., 1][sel] = (c >> 8) & 255
            out[..., 2][sel] = c & 255

    lawn = LAWN.get(name)
    if lawn:
        tile = 16
        x0, y0, lw, lh = (v * tile for v in lawn)
        yy, xx = np.mgrid[0:h, 0:w]
        inside = (xx >= x0) & (xx < x0 + lw) & (yy >= y0) & (yy < y0 + lh)
        # the bright stripe is the odd one (paint.py: stripe = (xx // 24) % 2
        # added to the tone), a hard step. Take it out and put it back as a
        # smooth wave of period 48 art px, set down by a 4x4 ordered dither, so
        # each edge is a soft ramp of dither, not a cut.
        odd = ((xx // STRIPE) % 2) == 1
        wave = 0.5 - 0.5 * np.cos(2 * np.pi * ((xx % (2 * STRIPE)) - STRIPE / 2) / (2 * STRIPE))
        wave = np.clip((wave - 0.12) / 0.76, 0.0, 1.0)
        wave = wave * wave * (3 - 2 * wave)
        bayer = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], np.float32)
        thr = (bayer[yy % 4, xx % 4] + 0.5) / 16.0
        turf = np.isin(mat, turf_ids) & inside
        base = step - odd.astype(np.int16)
        want = base + (wave > thr).astype(np.int16)
        for i in turf_ids:
            s2 = turf & (mat == i) & (want != step)
            if not s2.any():
                continue
            cols = np.array([int(c, 16) for c in RAMPS[FN.NAMES[i]]])
            c = cols[np.clip(want[s2], 0, len(cols) - 1)]
            out[..., 0][s2] = (c >> 16) & 255
            out[..., 1][s2] = (c >> 8) & 255
            out[..., 2][s2] = c & 255
    res = full.copy()
    changed = (out != rgb).any(axis=2)
    big = np.repeat(np.repeat(out, 2, axis=0), 2, axis=1)
    cb = np.repeat(np.repeat(changed, 2, axis=0), 2, axis=1)
    hh, ww = cb.shape
    res[:hh, :ww][cb] = big[cb]
    return res


def main() -> None:
    args = sys.argv[1:]
    out_dir = None
    if "--out" in args:
        i = args.index("--out")
        out_dir = args[i + 1]
        del args[i:i + 2]
        os.makedirs(out_dir, exist_ok=True)
    paths = args or sorted(glob.glob(os.path.join(ROOT, "assets/sprites/ahwahnee/ground_*.png")))
    for p in paths:
        name = os.path.basename(p)
        if name in SKIP and not args:
            print("skip", name)
            continue
        im = np.array(Image.open(p).convert("RGBA"))
        res = quiet(im, name)
        n = int((res != im).any(axis=2).sum())
        dst = os.path.join(out_dir, name) if out_dir else p
        Image.fromarray(res, "RGBA").save(dst)
        print("wrote", dst, n, "pixels")


if __name__ == "__main__":
    main()
