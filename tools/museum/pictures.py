#!/usr/bin/env python3
"""Polished samples of four of the park's rocks (assets/sprites/museum/), for
the faces of the blocks in the museum (tools/blender/rooms/museum_displays.py)
and the hand lens over them (MuseumDisplay).

    python3 tools/museum/pictures.py     # numpy, scipy, pillow
"""
import os

import numpy as np
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "assets", "sprites", "museum")
W, H = 416, 312


def hexa(s):
    return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], np.float64)


def noise(h, w, scale, seed):
    rng = np.random.default_rng(seed)
    g = rng.random((int(h / scale) + 4, int(w / scale) + 4))
    z = ndimage.zoom(g, scale, order=3)[:h, :w]
    return (z - z.min()) / (z.max() - z.min())


def save(name, rgb, colors=40):
    q = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)).quantize(colors, dither=Image.Dither.NONE).convert("RGB")
    im = np.asarray(q)
    Image.fromarray(im).save(os.path.join(OUT, name + ".png"), optimize=True)


# feldspar, pink feldspar, quartz, dark (biotite), dark (hornblende): shares, and the size of a grain
ROCKS = {
    "el_capitan": ([.50, .12, .30, .07, .01], 7.0, 0),
    "half_dome": ([.50, .06, .24, .12, .08], 6.0, 0),
    "cathedral_peak": ([.46, .10, .28, .11, .05], 5.0, 13),
    "diorite": ([.36, .00, .08, .28, .28], 4.6, 0),
}
STUFF = [("e6e0d4", "fbf7ec"), ("dcc0ac", "efd8c6"), ("a3a09f", "c2c0be"), ("332c2e", "54484a"), ("27302f", "414e4b")]


def rock(name):
    """A polished face: each grain its own tone, flecks of mica long and thin."""
    shares, grain, giants = ROCKS[name]
    rng = np.random.default_rng(sum(map(ord, name)))
    n = int(W * H / grain ** 2)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float64)
    warp = (noise(H, W, 9, 3) - 0.5) * grain * 1.3, (noise(H, W, 9, 4) - 0.5) * grain * 1.3
    tree = cKDTree(rng.random((n, 2)) * (H, W))
    dist, who = tree.query(np.dstack([yy + warp[0], xx + warp[1]]), k=2)
    kind = rng.choice(5, n, p=shares)
    tone = rng.random(n)
    lo, hi = np.array([hexa(a) for a, _ in STUFF]), np.array([hexa(b) for _, b in STUFF])
    w = who[..., 0]
    col = lo[kind[w]] + (hi - lo)[kind[w]] * np.round(tone[w] * 3)[..., None] / 3
    seam = (dist[..., 1] - dist[..., 0] < 0.55) & (kind[w] != kind[who[..., 1]])
    col[seam] *= 0.86
    # a cleavage glint across some of the feldspar
    glint = (kind[w] < 2) & (tone[w] > 0.8) & ((xx + yy).astype(int) % 5 == 0)
    col[glint] = np.minimum(col[glint] + 12, 255)
    for _ in range(giants):
        cy, cx, a = rng.uniform(20, H - 20), rng.uniform(25, W - 25), rng.uniform(0, np.pi)
        ln, wd = rng.uniform(26, 46), rng.uniform(13, 21)
        u = (xx - cx) * np.cos(a) + (yy - cy) * np.sin(a)
        v = -(xx - cx) * np.sin(a) + (yy - cy) * np.cos(a)
        rag = (noise(H, W, 5, int(cx)) - 0.5) * 3
        inside = (np.abs(u) + rag < ln) & (np.abs(v) + rag < wd) & (np.abs(u) + np.abs(v) * 0.8 + rag < ln + wd * 0.42)
        rim = inside & ~ndimage.binary_erosion(inside, iterations=2)
        col[inside] = hexa("ecd9c6")
        col[inside & (v > 0)] = hexa("f6e8d8")   # the crystal's twin halves
        col[inside & (np.sin(v * 0.9 + rag) > 0.92)] = hexa("e4cdb9")   # cleavage
        col[rim] = hexa("a98f80")
    light = 1.05 - 0.13 * ((xx / W) * 0.6 + (yy / H) * 0.8)
    save("rock_" + name, col * light[..., None])


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name in ROCKS:
        rock(name)
