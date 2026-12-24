"""Sunlight in moving water, worked out once and played back by the game.

    python tools/blender/water_light.py

A patch of small waves runs over a flat bed. Each ray of sun bends where it
goes in (Snell's law) and lands somewhere else on the bed: where many land
together there is a bright thread, the net of light on the floor of a clear
river. The patch wraps at its edges and its waves come round again after
FRAMES pictures, so it can be laid over any lake for as long as one likes.

Writes assets/sprites/valley/water_light.png, 4 x 4 pictures of 256 px:
  R  the light on the bed: 0 plain, then three steps up to the bright threads
  G  the surface itself: how far it leans to the sky, in five steps, 2/4 flat
"""

import math
import os

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "../../assets/sprites/valley/water_light.png")
SIZE = 256
FRAMES = 16
# The ground is seen from above at a slant: what lies flat looks squashed.
SQUASH = 0.62
FINE = 3
BED = 90.0
BEND = 0.25


def waves(rng):
    """(kx, ky, turns, height, phase): waves a whole number of which fit the
    patch, each going round a whole number of times in the loop. As at sea,
    the short ones beat faster (in deep water by the root of the length)."""
    out = []
    while len(out) < 46:
        turns = int(rng.choice([1, 1, 2, 2, 3]))
        long = 33.0 / turns ** 2 * rng.uniform(0.75, 1.35)
        if long < 7:
            long = rng.uniform(7, 10)
        a = rng.normal(0.5, 0.95)
        kx = round(SIZE / long * math.cos(a))
        ky = round(SIZE / long * math.sin(a) / SQUASH)
        if kx == 0 and ky == 0:
            continue
        out.append((kx, ky, turns, long * 0.0052 * rng.uniform(0.6, 1.2), rng.uniform(0, 2 * math.pi)))
    return out


def main():
    rng = np.random.default_rng(11)
    n = SIZE * FINE
    ys, xs = np.mgrid[0:n, 0:n] * (2 * math.pi / n)
    bed, lean = [], []
    ws = waves(rng)
    for f in range(FRAMES):
        gx = np.zeros((n, n))
        gy = np.zeros((n, n))
        # (the smallest ripples only blur the net, so the bed doesn't see them)
        bx = np.zeros((n, n))
        by = np.zeros((n, n))
        for kx, ky, turns, high, phase in ws:
            slope = high * np.cos(kx * xs + ky * ys - 2 * math.pi * turns * f / FRAMES + phase) * 2 * math.pi / SIZE
            gx += slope * kx
            gy += slope * ky * SQUASH
            if turns == 1:
                bx += slope * kx
                by += slope * ky * SQUASH
        at_x = np.arange(n)[None, :] - bx * BED * BEND * FINE
        at_y = np.arange(n)[:, None] - by * BED * BEND * FINE * SQUASH
        i = (np.floor(at_y).astype(int) % n) * n + np.floor(at_x).astype(int) % n
        light = np.bincount(i.ravel(), minlength=n * n).reshape(n, n).astype(float)
        light = gaussian_filter(light, FINE * 0.9, mode="wrap")
        bed.append(light.reshape(SIZE, FINE, SIZE, FINE).mean((1, 3)))
        lean.append((gy * 0.8 + gx * 0.5).reshape(SIZE, FINE, SIZE, FINE).mean((1, 3)))
    bed, lean = np.stack(bed), np.stack(lean)
    r = np.searchsorted(np.quantile(bed, (0.70, 0.86, 0.95)), bed)
    g = np.searchsorted(np.quantile(lean, (0.05, 0.22, 0.78, 0.94)), lean)
    out = np.zeros((SIZE * 4, SIZE * 4, 3), np.uint8)
    for f in range(FRAMES):
        y, x = f // 4 * SIZE, f % 4 * SIZE
        out[y:y + SIZE, x:x + SIZE, 0] = r[f] * 85
        out[y:y + SIZE, x:x + SIZE, 1] = np.array([0, 64, 128, 191, 255])[g[f]]
    Image.fromarray(out).save(OUT, optimize=True)
    print("water_light.png", out.shape, os.path.getsize(OUT))


if __name__ == "__main__":
    main()
