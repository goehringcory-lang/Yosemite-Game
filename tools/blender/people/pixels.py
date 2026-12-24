"""Turns Blender's pictures into pixel art: each art pixel is one part of the
person in one flat tone, tones gather in clean patches, and no pixel stands
alone. A tone is a half step on the part's color ramp; 5 is the color itself.
"""
from __future__ import annotations

import numpy as np
from scipy.ndimage import median_filter

from parts import *

## Light (as rendered) and the tone it becomes.
LIGHT = [0.10, 0.28, 0.42, 0.56, 0.72, 0.90, 1.05, 1.22]
TONE = [0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.3, 8.0]
## Small things that are kept if they fill this share of a pixel.
THIN = {PUPIL: 0.3, IRIS: 0.34, LASH: 0.42, WIRE: 0.34, BUTTON: 0.4, TEETH: 0.4, BROW: 0.42, INK: 0.4}
BUSY = (HAIR, BEARD)
MAX = 10
## Under a hat a face still shows: skin and eyes go no darker than this.
FLOOR = {SKIN: 2, LIP: 2, ROSE: 2, WHITE: 3, IRIS: 3, TEETH: 4}


def blocks(a, n):
    h, w = a.shape[0] // n, a.shape[1] // n
    return a[:h * n, :w * n].reshape(h, n, w, n).swapaxes(1, 2).reshape(h, w, n * n)


def reduce(part, lum, near, n, cover=0.5, light=LIGHT, tone=TONE, thin=THIN, depth=False):
    """(part, tone) at one n-th the size; with [param depth] how near too."""
    p, l, z = blocks(part, n), blocks(lum, n), blocks(near, n)
    h, w, m = p.shape
    count = np.zeros((h, w, 64), np.int16)
    for k in range(m):
        np.add.at(count, (np.arange(h)[:, None], np.arange(w)[None], p[..., k]), 1)
    full = m - count[..., 0]
    count[..., 0] = 0
    best = count.argmax(-1)
    for q, share in thin.items():
        best = np.where(count[..., q] >= share * m, q, best)
    best = np.where(full >= cover * m, best, 0)
    mine = p == best[..., None]
    mean = np.where(mine, l, 0).sum(-1) / np.maximum(mine.sum(-1), 1)
    t = np.interp(mean, light, tone)
    t = _calm(best, t)
    out = np.clip(np.rint(t), 0, MAX).astype(int)
    for _ in range(2):
        out = _lone(best, out)
    for q, low in FLOOR.items():
        out[(best == q) & (out < low)] = low
    if depth:
        nz = np.where(mine, z, -99).max(-1)
        return best, out, np.where(best > 0, nz, -99.0)
    return best, out


def _calm(part, t):
    """Smooths light inside each part, but for hair, whose locks are drawn."""
    out = t.copy()
    for q in np.unique(part):
        if q == 0 or q in BUSY:
            continue
        m = part == q
        if m.sum() < 30:
            continue
        a = np.where(m, t, np.nan)
        pad = np.pad(a, 1, constant_values=np.nan)
        st = np.stack([pad[1 + y:pad.shape[0] - 1 + y, 1 + x:pad.shape[1] - 1 + x] for y in (-1, 0, 1) for x in (-1, 0, 1)])
        with np.errstate(all="ignore"):
            import warnings
            with warnings.catch_warnings():
                warnings.simplefilter("ignore")
                med = np.nanmedian(st, 0)
        out[m] = med[m]
    return out


def _lone(part, t):
    """A pixel whose tone none of its neighbours share takes theirs."""
    h, w = t.shape
    P, T = np.pad(part, 1), np.pad(t, 1, constant_values=-9)
    near = [(-1, 0), (1, 0), (0, -1), (0, 1)]
    same = np.stack([(P[1 + y:h + 1 + y, 1 + x:w + 1 + x] == part) for y, x in near])
    tone = np.stack([T[1 + y:h + 1 + y, 1 + x:w + 1 + x] for y, x in near])
    kin = (same & (tone == t)).any(0)
    n = same.sum(0)
    mean = np.where(same, tone, 0).sum(0) / np.maximum(n, 1)
    return np.where((n >= 2) & ~kin, np.rint(mean).astype(int), t)
