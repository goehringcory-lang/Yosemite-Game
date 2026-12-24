"""Bakes the squares of ground: Blender models and lights each kind
(ground_kinds.py) and the renders become pixel-art tones the ground painter
(tools/art32/ground32) lays down. See README.md.

    python tools/blender/ground_tiles.py [kind ...] [--keep DIR] [--again DIR]

Each picture in tools/art32/ground32/tiles/ holds two numbers a pixel: red is
what lies there (ground_model.CLASSES; 0 is the ground itself), green is its
tone. The ground's own tone is steps up or down its ramp from MIDDLE; a cone's
or a pebble's is a place on its short ramp of its own.

--keep saves the raw renders and --again cuts them into tones without
rendering, for tuning the numbers here. Needs bpy, numpy, scipy and Pillow.
"""

import argparse
import os
import sys
import tempfile
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import numpy as np
from PIL import Image
from scipy.ndimage import median_filter

import ground_kinds as kinds
import ground_model as model

OUT = os.path.join(HERE, "../art32/ground32/tiles")
MIDDLE = 8
# How much of a kind of ground falls in each step from its middle tone, dark
# to light, starting at the step named. Most of it is the middle tone and the
# ones beside it, so the ground stays calm behind people and signs.
CALM = (-3, (0.02, 0.05, 0.19, 0.46, 0.20, 0.06, 0.02))
SHARES = {
    "meadow": (-3, (0.015, 0.05, 0.20, 0.47, 0.17, 0.065, 0.03)),
    "lawn": (-1, (0.12, 0.70, 0.16, 0.02)),
    "sedge": (-3, (0.02, 0.07, 0.22, 0.43, 0.17, 0.09)),
    "granite": (-4, (0.012, 0.022, 0.055, 0.17, 0.42, 0.24, 0.07, 0.011)),
    "talus": (-4, (0.12, 0.11, 0.13, 0.17, 0.19, 0.15, 0.09, 0.04)),
    "fellfield": (-3, (0.07, 0.07, 0.16, 0.38, 0.17, 0.10, 0.05)),
    "cobbles": (-3, (0.07, 0.12, 0.20, 0.26, 0.20, 0.11, 0.04)),
    "trail": (-2, (0.02, 0.08, 0.74, 0.13, 0.03)),
    "camp": (-2, (0.02, 0.09, 0.74, 0.12, 0.03)),
    "soil": (-2, (0.03, 0.10, 0.68, 0.15, 0.04)),
    "grus": (-2, (0.03, 0.12, 0.64, 0.17, 0.04)),
    "sand": (-2, (0.03, 0.14, 0.60, 0.19, 0.04)),
}
# How many tones each thing lying on the ground is painted in.
STEPS = {"cone": 3, "twig": 3, "pebble": 5, "leaf": 3, "manz": 2, "wolf": 2, "seed": 2, "grus": 3, "lichen": 2}


def cut(v, shares):
    """[v] sorted into steps so each holds its share of the pixels."""
    return np.searchsorted(np.quantile(v, np.cumsum(shares)[:-1] / np.sum(shares)), v)


def clean(t, passes=1):
    """Lone pixels take the commonest tone among their neighbours; it wraps."""
    for _ in range(passes):
        n = np.stack([np.roll(t, (dy, dx), (0, 1)) for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx])
        most = np.stack([(n == n[k]).sum(0) for k in range(8)]).argmax(0)
        t = np.where((n == t).sum(0) == 0, np.take_along_axis(n, most[None], 0)[0], t)
    return t


def tones(name, lum, ids):
    start, shares = SHARES.get(name, CALM)
    ids = clean(ids)
    if name in ("talus", "cobbles", "granite"):
        # deep shade has few rays to go by and comes out speckled
        lum = np.where(lum < np.quantile(lum, 0.35), median_filter(lum, 5, mode="wrap"), lum)
    out = np.full(lum.shape, MIDDLE, np.int32)
    own = ids == 0
    out[own] = cut(lum[own], shares) + start + MIDDLE
    for i, kind in enumerate(model.CLASSES[1:], 1):
        sel = ids == i
        if sel.sum() > 40:
            k = STEPS[kind]
            out[sel] = cut(lum[sel], [1.0] * k)
    both = clean(ids * 64 + out, 2)
    return (both // 64).astype(np.uint8), (both % 64).astype(np.uint8)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("only", nargs="*")
    p.add_argument("--keep", default="")
    p.add_argument("--again", default="")
    a = p.parse_args()
    os.makedirs(OUT, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        for name in a.only or kinds.KINDS:
            raw = os.path.join(a.again or a.keep or tmp, name + "%s.png")
            if not a.again:
                model.begin(kinds.GRANITE if name == "granite" else kinds.N, 24)
                kinds.KINDS[name](np.random.default_rng(zlib.crc32(name.encode())))
                model.render(raw % "")
                model.render(raw % "_id", ids=True)
            lum = np.asarray(Image.open(raw % "")).astype(np.float32)
            ids = np.rint(np.asarray(Image.open(raw % "_id")).astype(np.float32) / 65535 * 16).astype(np.int32)
            c, t = tones(name, lum, ids)
            Image.fromarray(np.stack([c, t, np.zeros_like(c)], -1), "RGB").save(os.path.join(OUT, name + ".png"), optimize=True)
            print("baked", name, "%dx%d" % lum.shape, "classes", sorted(set(c.ravel().tolist())), flush=True)


if __name__ == "__main__":
    main()
