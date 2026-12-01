#!/usr/bin/env python3
"""Takes the paved plaza out from under the Ostrander Lake ski hut.

The ground painter lays the hut's BUILT tiles as grey concrete flagstones, a
rounded slab with joints, in the middle of the granite and sand. A stone
hut at 8,500 ft stands on the ground itself. This fills the slab with the
ground round it: granite sand to the north, warm sand to the south, one
blotchy transition between them, with grit, running out ragged past the slab's edge. The hut's soft
shadow, baked into the ground, is kept.

    python3 tools/art32/ground32/ostrander_apron.py DUMP_DIR

DUMP_DIR is a ground dump (tools/art32/ground32/dump.tscn). It only touches
the BUILT cells' flagstone colours, so it is safe to run twice.
"""
import json
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
BUILT = 25
FLAGSTONES = [0x9e998d, 0xb0aa9c, 0x7a766e, 0x8c887e, 0xc1bbac, 0xc9c3b4, 0x5f5b55, 0x9d988c, 0x68655e, 0xd1cbbc,
              0x57544f, 0x504d49]


def blur(a, r):
    k = np.ones(2 * r + 1) / (2 * r + 1)
    a = np.apply_along_axis(lambda v: np.convolve(np.pad(v, r, mode="edge"), k, "valid"), 0, a)
    return np.apply_along_axis(lambda v: np.convolve(np.pad(v, r, mode="edge"), k, "valid"), 1, a)


def main(dump_dir):
    d = json.load(open(os.path.join(dump_dir, "ostrander_lake.json")))
    t = d["tile"]
    kinds = np.array(d["kinds"]).reshape(d["h"], d["w"])
    path = os.path.join(ROOT, d["ground"].replace("res://", ""))
    im = np.array(Image.open(path).convert("RGBA"))
    h, w = im.shape[:2]
    rgb = im[..., :3].astype(np.int32)
    code = (rgb[..., 0] << 16) | (rgb[..., 1] << 8) | rgb[..., 2]
    slab = np.kron((kinds == BUILT).astype(np.uint8), np.ones((t, t), np.uint8)).astype(bool)[:h, :w]
    ys, xs = np.where(slab)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    stone = slab & np.isin(code, FLAGSTONES)
    if not stone.any():
        print("ostrander_lake: no flagstones left")
        return
    # ground of the place: granite above, sand below, one blotchy transition
    rng = np.random.default_rng(8500)

    def noise(scale):
        small = rng.random((h // scale + 2, w // scale + 2)).astype(np.float32)
        big = np.kron(small, np.ones((scale, scale), np.float32))[:h, :w]
        return blur(big, scale // 2)

    n = 0.55 * noise(48) + 0.3 * noise(16) + 0.15 * noise(6)
    n = (n - n.mean()) / n.std()
    yy = (np.arange(h, dtype=np.float32)[:, None] - y0) / (y1 - y0)
    rock = (yy * 2.2 - 1.1 + n * 0.55) < 0.0
    patch = noise(20) + 0.5 * noise(7)
    patch = (patch - patch.mean()) / patch.std()
    pale = patch > 0.5
    granite = np.where(pale[..., None], np.array([0xae, 0xa9, 0x9f]), np.array([0x99, 0x95, 0x90]))
    sand = np.where((patch < -0.6)[..., None], np.array([0xac, 0x9a, 0x7c]), np.array([0xc1, 0xb0, 0x90]))
    src = np.where(rock[..., None], granite, sand).astype(np.int32)
    grit = rng.random((h, w))
    src[grit > 0.996] = (0x6e, 0x6d, 0x6f)
    src[(grit > 0.992) & (grit <= 0.996)] = (0xd7, 0xd1, 0xc2)
    # the hut's shadow: how much darker the slab is than its own flagstones
    lum = rgb.sum(-1).astype(np.float32)
    body = np.median(lum[stone])
    ratio = np.clip(blur(np.where(stone, lum / body, 1.0), 7), 0.5, 1.2)
    dark = np.where(ratio < 0.93, ratio / 0.93, 1.0)[..., None]
    # the new ground runs a little way out past the slab's edge, ragged, so
    # the slab leaves no straight outline
    near = blur(slab.astype(np.float32), 12)
    stone = stone | ((near > 0.02) & ~slab & (rng.random((h, w)) < np.minimum(1.0, near * 2.0))
                     & np.isin(code, [0x999590, 0xaea99f, 0xc1b090, 0xac9a7c, 0x838180, 0xc3bdb0]))
    out = np.where(stone[..., None], np.clip(src * dark, 0, 255), rgb).astype(np.uint8)
    im[..., :3] = out
    Image.fromarray(im, "RGBA").save(path)
    print("ostrander_lake: replaced %d flagstone px" % int(stone.sum()))


if __name__ == "__main__":
    main(sys.argv[1])
