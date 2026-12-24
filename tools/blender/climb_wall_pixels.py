"""Turns a Blender render of a climbing wall into the tones ClimbWall paints in.

Every pixel of the result is a tone number on the rock's ramp (1 darkest .. 20
lightest, see ClimbWall), plus 24 (ClimbWall.WARM) where the stone is stained
peach. The game colours it with the rock's ramp for the hour and the weather.

So the render reads as painted and not as a photo:
- each plane is cut into a handful of flat tones, no gradients and no dither;
- cast shadows get two dark tones of their own, and the edge past one is lit;
- lone pixels and one-pixel slivers take the tone round them.
"""

from statistics import NormalDist

import numpy as np
from PIL import Image, ImageFilter

DARK, SHADE, WARM, STEPS = 5, 7, 24, 20
# The tones golden granite's lit planes are cut into, shade to light, and how
# much of a well broken face falls in each. Other rocks slide up or down.
LIT_TONES = np.array([9, 11, 12, 13, 14, 15, 16, 18])
LIT_SHARE = [0.08, 0.13, 0.16, 0.18, 0.17, 0.14, 0.10, 0.04]
GOLDEN = 12.14  # the mean of ClimbWall.FACES.golden.tones
# A smooth slab's planes differ less than this (part of its brightness), and
# are not stretched to the full range: they stay quiet.
QUIET = 0.075


def quantize(lum, tones):
    slide = round(float(np.mean(tones)) - GOLDEN)
    lum = np.asarray(Image.fromarray(lum).filter(ImageFilter.MedianFilter(5)), np.float32)
    v = lum / max(np.percentile(lum, 90), 1.0)
    shadow = v < 0.5
    out = np.where(v < 0.25, DARK, SHADE)
    lit = v[~shadow]
    cuts = np.quantile(lit, np.cumsum(LIT_SHARE)[:-1])
    mid = np.median(lit)
    spread = (np.quantile(lit, 0.84) - np.quantile(lit, 0.16)) / 2
    if spread < QUIET:
        z = np.array([NormalDist().inv_cdf(c) for c in np.cumsum(LIT_SHARE)[:-1]])
        cuts = mid + z * QUIET
    out[~shadow] = np.clip(LIT_TONES + slide, SHADE + 1, STEPS)[np.searchsorted(cuts, lit)]
    return out.astype(np.uint8)


def clean(t, passes):
    """Lone pixels and slivers take the commonest tone among their neighbours."""
    h, w = t.shape
    for _ in range(passes):
        p = np.pad(t, 1, mode="edge")
        n = np.stack([p[1 + dy:h + 1 + dy, 1 + dx:w + 1 + dx] for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx])
        most = np.stack([(n == n[k]).sum(0) for k in range(8)]).argmax(0)
        t = np.where((n == t).sum(0) <= 1, np.take_along_axis(n, most[None], 0)[0], t)
    return t


def lit_lips(t, from_right):
    """The first pixels past a shadow, on its sunny side, catch the light."""
    dark = np.pad(t <= SHADE, 1, mode="edge")
    lip = (dark[:-2, 1:-1] | (dark[1:-1, 2:] if from_right else dark[1:-1, :-2])) & (t > SHADE)
    return np.where(lip, np.minimum(t + 2, 19), t)


def tones(render, pitch, from_right, stain):
    """[stain]: smooth noise the size of the picture, for where it's peach."""
    lum = np.asarray(Image.open(render), np.float32)
    lum = (lum / lum.max() * 255.0).astype(np.uint8)
    t = clean(lit_lips(clean(quantize(lum, pitch["tones"]), 3), from_right), 1)
    if pitch["warm"] > 0:
        t = np.where(stain > np.quantile(stain, 1 - pitch["warm"]), t + WARM, t)
    return Image.fromarray(t.astype(np.uint8), "L")
