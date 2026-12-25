"""Turns Blender's light into 32px pixel art.

Each game pixel takes one thing (what fills most of it), that thing's ramp,
and a tone: the one it is painted in, moved by the light on it and cut into
flat half steps. Then lone pixels are tidied and a thin dark line is put
round the whole, in the colour of what it goes round.
"""
from __future__ import annotations

import os
import sys

import numpy as np

import solid  # noqa: F401
from solid import CARD, RAMPS
from light import OVER
import kit as T

STEP = 0.5                      # tones between a ramp's own colours
SPAN = 9                        # 0 .. 4 (or 5) in half steps, and to spare
LUT = np.zeros((len(RAMPS) + 1, SPAN + 4, 3), np.uint8)
TOP = np.zeros(len(RAMPS) + 1, np.float32)
for _i, _r in enumerate(RAMPS):
    _c = np.array([[int(h[k:k + 2], 16) for k in (0, 2, 4)] for h in T.RAMPS[_r]], np.float32)
    TOP[_i + 1] = len(_c) - 1
    for _k in range(SPAN + 4):
        t = min(_k * STEP, len(_c) - 1)
        a = int(t)
        b = min(a + 1, len(_c) - 1)
        LUT[_i + 1, _k] = np.round(_c[a] + (_c[b] - _c[a]) * (t - a))
ID_RAMP = np.array([0] + [RAMPS.index(r) + 1 for r, _ in T.IDS])
ID_TONE = np.array([0] + [i for _, i in T.IDS], np.float32)


def cells(a):
    h, w = a.shape[0] // OVER, a.shape[1] // OVER
    return a.reshape(h, OVER, w, OVER).transpose(0, 2, 1, 3).reshape(h, w, OVER * OVER)


def shade(light):
    """How many tones the light moves a thing: a sunlit wall 0, its deep
    shadow about -2, what faces the sun up to +1.2."""
    s = np.log2(np.maximum(light, 0.02))
    return np.where(s < 0, s * 1.25, s * 2.0).clip(-3.0, 1.4)


def common(v, solid):
    """The commonest value among each pixel's samples."""
    best, count = np.zeros(v.shape[:2], v.dtype), np.zeros(v.shape[:2], np.int32)
    for k in range(v.shape[2]):
        n = ((v == v[..., k:k + 1]) & solid).sum(-1) * solid[..., k]
        up = n > count
        best[up], count[up] = v[..., k][up], n[up]
    return best


def tidy(ramp, tone, keep, passes=2):
    """Lone pixels take the tone most of their neighbours of the same stuff
    have; painted ones and thin lines stay."""
    h, w = tone.shape
    code = ramp * 32 + tone
    around = [(-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (-1, 1), (1, -1), (1, 1)]
    for _ in range(passes):
        p = np.pad(code, 1, constant_values=-1)
        n = np.stack([p[1 + a:h + 1 + a, 1 + b:w + 1 + b] for a, b in around])
        same = (n == code).sum(0)
        kin = n // 32 == ramp
        votes = np.stack([((n == n[k]) & kin).sum(0) * kin[k] for k in range(8)])
        k = votes.argmax(0)
        new = np.take_along_axis(n, k[None], 0)[0]
        code = np.where((same == 0) & (votes.max(0) >= 2) & ~keep, new, code)
    return code % 32


def picture(cv, light, name, dark=None):
    """RGBA, and which painted card pixels came through (for the glow)."""
    solid_ = cells(name[..., 3]) > 0.5
    full = solid_.sum(-1) * 2 >= OVER * OVER
    r = np.round(cells(name[..., 0]) * 64).astype(np.int32)
    g = cells(name[..., 1]) * 8 - 1
    ramp = common(r, solid_)
    mine = (r == ramp[..., None]) & solid_
    n = np.maximum(mine.sum(-1), 1)
    base = (g * mine).sum(-1) / n
    lum = (cells(light) * mine).sum(-1) / n
    card = (ramp == CARD) & full
    a = cv.A
    painted = card & (a > 0)
    s = shade(lum)
    worn = np.where((np.abs(cv.D - cv.MD) < 0.01) & (ramp != RAMPS.index("snow") + 1), cv.M, 0)
    tone = base + s + worn
    ramp = np.where(painted, ID_RAMP[a], np.where(ramp == CARD, RAMPS.index("ink") + 1, ramp))
    # paint keeps the tone it was given, but a shadow still falls on it
    tone = np.where(painted, ID_TONE[a] + np.where(s < -1.1, -1.0, np.where(s < -0.55, -0.5, 0.0)), tone)
    top = TOP[ramp]
    t = np.clip(np.round(np.clip(tone, 0, top) / STEP), 0, SPAN + 3).astype(np.int32)
    t = tidy(np.where(full, ramp, 0), t, painted)
    rgb = LUT[ramp, t]
    out = np.zeros(full.shape + (4,), np.uint8)
    out[full, :3], out[full, 3] = rgb[full], 255
    # the line round it: the darkest of what it touches, well toward ink
    ink = np.array(T.RGB[T.INK], np.float32)
    p = np.pad(full, 1)
    pr = np.pad(ramp, 1)
    h, w = full.shape
    edge = np.zeros(full.shape, bool)
    for a_, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        near = p[1 + a_:h + 1 + a_, 1 + b:w + 1 + b] & ~full & ~edge
        c = LUT[pr[1 + a_:h + 1 + a_, 1 + b:w + 1 + b], 0].astype(np.float32) * 0.45 + ink * 0.45
        out[near, :3], out[near, 3] = c[near].astype(np.uint8), 255
        edge |= near
    return out, painted


def _rim(m):
    """The outermost pixels of what's marked."""
    p = np.pad(m, 1)
    return m & ~(p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:])


def lit(cv, painted):
    """Only the lit panes, as they look with a lamp behind them."""
    g = cv.G.copy()
    g[~((g[..., 3] > 0) & painted)] = 0
    on = g[..., 3] > 0
    g[on, 3] = 255
    rim = _rim(on)                                      # dimmer against the frame
    g[rim, :3] = g[rim, :3].astype(np.int16) * 7 // 8
    return g


def glow(cv, day, painted):
    """What the lit panes add after dark (see kit.GLOW)."""
    g = cv.G.astype(np.int16).copy()
    lit = (g[..., 3] > 0) & painted
    g[~lit] = 0
    under = (day[..., :3].astype(np.float32) * T.NIGHT).astype(np.int16)
    g[lit, :3] = np.clip(g[lit, :3] - under[lit], 0, 255)
    rim = _rim(lit)
    g[rim, :3] = g[rim, :3] * 3 // 4
    return g.astype(np.uint8)
