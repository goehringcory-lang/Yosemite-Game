"""Turns a Blender render of a climbing wall into the tones ClimbWall paints in.

The output is an 8-bit grey PNG the size of the pitch picture where every
pixel's value is a tone number on the rock's ramp (1 darkest .. 20 lightest,
see ClimbWall: SEAM 1, DEEP 3, DARK 5, SHADE 7, DIM 9, BASE 12, FACE 14,
LIT 16, HI 18). The game colours it with the rock's ramp for the hour, so
the same bake works for golden, apron or dark granite and at any time of day.

Pixel-art clean-up, so the render reads as painted and not as a photo:
- each plane is cut into a handful of flat tones (no gradients, no dither);
- cast shadows get their own two dark tones, a lit edge steps one tone up;
- lone pixels and one-pixel slivers take the tone of their neighbours.

Run with Blender's Python (it has numpy) or any Python with numpy + Pillow:
  python tools/blender/climb_wall_pixels.py /tmp/nut_1.png \
      assets/climb/blender/nutcracker_1.png [--preview /tmp/nut_1_tones.png]
"""

import argparse

import numpy as np
from PIL import Image, ImageFilter

DEEP, DARK, SHADE = 3, 5, 7
# tones the lit planes are cut into, shade to light (golden granite's planes)
LIT_TONES = [9, 11, 12, 13, 14, 15, 16, 18]
# how much of the lit stone falls in each tone (adds to 1)
LIT_SHARE = [0.08, 0.13, 0.16, 0.18, 0.17, 0.14, 0.10, 0.04]


def quantize(lum):
    # a 5 px median first: the stone's grain shouldn't flicker between tones
    lum = np.asarray(Image.fromarray(lum).filter(ImageFilter.MedianFilter(5)), np.float32)
    ref = np.percentile(lum, 90)
    v = lum / max(ref, 1.0)
    out = np.zeros(v.shape, np.uint8)
    shadow = v < 0.5
    # cast shadows stay light enough that the holds in them still read
    out[shadow] = np.where(v[shadow] < 0.25, DARK, SHADE)
    lit = v[~shadow]
    cuts = np.quantile(lit, np.cumsum(LIT_SHARE)[:-1])
    out[~shadow] = np.array(LIT_TONES, np.uint8)[np.searchsorted(cuts, lit)]
    return out


def clean(t, passes=3):
    """Lone pixels and 1 px slivers take the most common tone around them."""
    h, w = t.shape
    for _ in range(passes):
        p = np.pad(t, 1, mode="edge")
        n = [p[1 + dy:h + 1 + dy, 1 + dx:w + 1 + dx] for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx]
        n = np.stack(n)
        same = (n == t).sum(0)
        # the tone most of the 8 neighbours have
        vals = np.sort(n, 0)
        runs = np.stack([(n == vals[k]).sum(0) for k in range(8)])
        mode = np.take_along_axis(vals, runs.argmax(0)[None], 0)[0]
        t = np.where(same <= 1, mode, t)
    return t


def lit_lips(t):
    """Where a cast shadow ends below a lit plane, the edge catches the sun."""
    up = np.roll(t, 1, 0)
    lip = (up <= SHADE) & (t > SHADE) & (t < 18)
    left = np.roll(t, 1, 1)
    lip |= (left <= SHADE) & (t > SHADE) & (t < 18)
    t = t.copy()
    t[lip] = np.minimum(t[lip] + 2, 18)
    return t


def main():
    p = argparse.ArgumentParser()
    p.add_argument("render")
    p.add_argument("out")
    p.add_argument("--preview", default="")
    a = p.parse_args()
    im = Image.open(a.render)
    lum = np.asarray(im, np.float32)
    if lum.ndim == 3:
        lum = lum[..., :3].mean(2)
    lum = (lum / lum.max() * 255.0).astype(np.uint8)
    t = clean(quantize(lum))
    t = lit_lips(t)
    t = clean(t, 1)
    Image.fromarray(t.astype(np.uint8), "L").save(a.out)
    if a.preview:
        Image.fromarray((t.astype(np.float32) * 12.5).clip(0, 255).astype(np.uint8), "L").save(a.preview)
    print("tones", a.out, dict(zip(*np.unique(t, return_counts=True))))


if __name__ == "__main__":
    main()
