#!/usr/bin/env python3
"""Paints Glen Aulin's two cascades from above, natively at 32px.

White Cascade: the Tuolumne fanning down a slanting face of polished granite,
north-west into the pool below the High Sierra Camp, narrow and fast where
the river comes in and spreading into a broad apron of foam where it lands.
Tuolumne Falls: the river breaking white down a long run of granite steps,
flowing west.

Each is a loop of frames whose white streaks run a little further downhill
every frame, with bright lips on the steps, green troughs below them, wet
rock showing through the thin water at the edges, spray beyond, and a foot
that fades into the water below. Written to assets/sprites/tuolumne/
(white_cascade_N.png, tuolumne_falls_N.png) at the 32px art's size; the
region builder (tools/hubs/build_glen_aulin.gd) lays them over the river.
Run by tools/hubs/rebuild_glen_aulin.sh before the builder.

    python3 tools/hubs/glen_aulin_cascades.py
"""
import os

import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
OUT = os.path.join(ROOT, "assets", "sprites", "tuolumne")
FRAMES = 4

# Dark to light: deep pool, green water, pale water, foam, white.
WATER = ["2f6f6a", "3f8f88", "6fb3ad", "b8dcd8", "dcefec", "f6fbfa"]
WET_ROCK = "6f6c66"
LIT_ROCK = "8f8a80"
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0

CASCADES = {
    # name: size, where the river comes in, where it lands, half-width in
    # and out, the steps (share of the way down), seed
    "white_cascade": dict(size=(384, 336), p_in=(368, 322), p_out=(40, 36), half=(16, 74),
                          ledges=[0.16, 0.3, 0.43, 0.57, 0.7], seed=1910),
    "tuolumne_falls": dict(size=(224, 120), p_in=(214, 60), p_out=(10, 60), half=(28, 40),
                           ledges=[0.15, 0.31, 0.44, 0.62, 0.77], seed=1911),
}


def hexrgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.float32)


def noise1(x, seed):
    """Smooth value noise along one axis, -1..1."""
    rng = np.random.default_rng(seed)
    pts = rng.uniform(-1, 1, 512)
    i = np.floor(x).astype(int) % 511
    f = x - np.floor(x)
    f = f * f * (3 - 2 * f)
    return pts[i] * (1 - f) + pts[i + 1] * f


def hash2(a, b, seed):
    v = np.sin(a * 12.9898 + b * 78.233 + seed * 37.719) * 43758.5453
    return v - np.floor(v)


def frame(spec, k):
    w, h = spec["size"]
    seed = spec["seed"]
    p_in = np.array(spec["p_in"], np.float32)
    p_out = np.array(spec["p_out"], np.float32)
    axis = p_out - p_in
    length = float(np.linalg.norm(axis))
    d = axis / length
    n = np.array([-d[1], d[0]])
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    px = xs + 0.5 - p_in[0]
    py = ys + 0.5 - p_in[1]
    u = (px * d[0] + py * d[1]) / length
    v = px * n[0] + py * n[1]
    uc = np.clip(u, 0, 1)
    h0, h1 = spec["half"]
    half = h0 + (h1 - h0) * uc ** 1.2
    side = np.where(v < 0, 0, 7)
    half = half + noise1(uc * length / 9.0 + side * 13, seed) * 4.0 + noise1(uc * length / 3.0 + side * 5, seed + 1) * 1.5
    av = np.abs(v)
    inside = (av < half) & (u > -0.03) & (u < 1.06)
    # the water's brightness
    t = np.full((h, w), 0.8, np.float32)
    lane = np.floor((v + 200) / 2.0)
    run = 4.0 + hash2(lane, 1, seed) * 5.0
    phase = (u * length * 0.5 - k * 3.0 + hash2(lane, 0, seed) * 20.0) % 10.0
    t += np.where(phase < run, 0.12, -0.14)
    t -= (av / np.maximum(half, 1)) ** 2 * 0.32
    for j, l in enumerate(spec["ledges"]):
        bow = 0.02 + hash2(j, 5, seed) * 0.05
        tilt = (hash2(j, 6, seed) - 0.5) * 0.06
        ul = l - (av / np.maximum(half, 1)) ** 2 * bow + tilt * v / np.maximum(half, 1) + noise1((v + 200) / 5.0 + j * 31, seed + j) * 0.012
        du = (u - ul) * length
        lip = (du > -5.0) & (du < 0.0)
        trough = (du >= 0.0) & (du < 7.0)
        t = np.where(lip, 1.05 - (du + 5.0) * 0.02, t)
        t = np.where(trough, t - 0.42 * (1.0 - du / 7.0), t)
    # foam boils where it lands
    foot = np.clip((u - 0.8) / 0.2, 0, 1)
    t = t + foot * 0.15 * np.where(hash2(xs // 2, ys // 2, seed + k) > 0.5, 1, -1)
    idx = np.clip(np.round(t * (len(WATER) - 1)), 0, len(WATER) - 1).astype(int)
    pal = np.stack([hexrgb(c) for c in WATER])
    rgb = pal[idx]
    # wet granite through the thin water at the edges
    rock = inside & (av > half * 0.72) & (hash2(np.floor(u * length / 4), np.floor(v / 4), seed + 3) > 0.72)
    rgb[rock] = hexrgb(WET_ROCK)
    lit = rock & (hash2(np.floor(u * length / 4), np.floor(v / 4) + 9, seed + 4) > 0.6)
    rgb[lit] = hexrgb(LIT_ROCK)
    # alpha: dithered soft edges, a dithered fade at the foot and the top
    edge = np.clip((half - av) / 4.0, 0, 1)
    ends = np.clip((u + 0.03) / 0.06, 0, 1) * np.clip((1.06 - u) / 0.22, 0, 1)
    a = edge * ends
    thresh = BAYER[(ys.astype(int) % 4), (xs.astype(int) % 4)]
    alpha = (inside & (a > thresh)).astype(np.float32)
    # spray specks just outside the water, shifting each frame
    near = (av >= half) & (av < half + 7) & (u > 0.05) & (u < 1.0)
    speck = near & (hash2(xs, ys, seed * 7 + k * 101) > 0.93)
    rgb[speck] = hexrgb(WATER[5])
    alpha = np.maximum(alpha, speck * 0.85)
    out = np.dstack([rgb, alpha * 255]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, spec in CASCADES.items():
        for k in range(FRAMES):
            path = os.path.join(OUT, "%s_%d.png" % (name, k))
            frame(spec, k).save(path)
            print("wrote", os.path.relpath(path, ROOT))


if __name__ == "__main__":
    main()
