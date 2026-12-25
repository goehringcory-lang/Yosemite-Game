#!/usr/bin/env python3
"""Charts the Merced from Stoneman Bridge to Sentinel Beach for the raft
(scripts/raft/river_chart.gd): where the painted water ends, which way it
runs and how fast, and what the bank is made of.

The river the player sees is the one painted on the Valley's grounds, a few
pixels off the 32 px terrain cells it was painted from, so the raft reads
this chart instead of the cells and floats right up to the painted shore.

  python3 tools/raft/river_chart.py            # writes the chart
  python3 tools/raft/river_chart.py look.png   # and a picture of it to check

Run it again whenever one of the GROUNDS below is painted again. It writes
data/raft/river_chart.png, one texel for every CELL px of the
Valley's one map (ValleyAtlas), its top-left corner at ORIGIN, in two halves,
one above the other:

  top     R, G  the current: 128 + PACE * v, v = 1 the river's usual pace
          B     how far to the bank in px: 128 + distance on the water,
                128 - distance on land
  bottom  R     what the nearest bank is: 0 grass and brush, 1 sand, 2 rock
          G     how much of the bank within reach is sand, 0 to 255
          B     how wide the river is here, in px

The current is worked out the way water really finds its way: as much runs
through every part of the river as through any other, so it quickens where
the banks close in and slows where they open out (a potential flow between
the two ends, with the banks as walls).
"""
import json
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "data", "raft", "river_chart.png")
ATLAS = os.path.join(ROOT, "data", "park", "valley_atlas.json")
CELL = 4
## The chart's corners on the Valley's one map.
X0, Y0, X1, Y1 = -2096, 1440, 6880, 1984
## The areas the river runs through, the ones on top last.
GROUNDS = ["southside_woods", "four_mile_trailhead", "el_capitan_meadow", "leidig_meadow",
           "housekeeping_camp", "ahwahnee_meadow", "yosemite_village", "curry_village"]
## The bridge decks painted over the river (their two sides, x): the water
## runs on under them.
DECKS = [("Swinging Bridge", 658, 752), ("Sentinel Bridge", 2664, 2744)]
## A side stream narrower than this (px) is not the river.
NARROW = 26
## Somewhere out in the river (y, x), to tell it from the ponds.
MIDSTREAM = (1760 - Y0, 6222 - X0)
## What the river's usual pace is in the chart (up to 2.5 times it fits).
PACE = 50
GRASS, SAND, ROCK = 0, 1, 2


def valley():
    """The painted Valley floor along the river, as one picture."""
    at = json.load(open(ATLAS))["regions"]
    out = np.zeros((Y1 - Y0, X1 - X0, 3), dtype=np.uint8)
    for region in GROUNDS:
        ax, ay = (int(v) for v in at[region]["at"])
        im = np.asarray(Image.open(os.path.join(ROOT, "assets/sprites/ahwahnee/ground_%s.png" % region)).convert("RGB"))
        h, w = im.shape[:2]
        x0, y0 = max(ax, X0), max(ay, Y0)
        x1, y1 = min(ax + w, X1), min(ay + h, Y1)
        if x1 > x0 and y1 > y0:
            out[y0 - Y0:y1 - Y0, x0 - X0:x1 - X0] = im[y0 - ay:y1 - ay, x0 - ax:x1 - ax]
    return out


def waterness(rgb):
    """The same test as waterness() in assets/shaders/painted_water.gdshaderinc."""
    c = rgb.astype(np.float32) / 255.0
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    a = np.clip((b - g) * 10.0, 0, 1) * (g >= r)
    d = np.clip((b / np.maximum(g, 0.001) - 0.8) * 8.0, 0, 1) * (g >= r + 0.06) * (b >= r + 0.04)
    return np.maximum(a, d) > 0.5


def spread(mask, r):
    """[mask] grown by [r] px, all the way round (a circle, near enough)."""
    out = mask.copy()
    for i in range(r):
        n = out.copy()
        n[1:] |= out[:-1]
        n[:-1] |= out[1:]
        n[:, 1:] |= out[:, :-1]
        n[:, :-1] |= out[:, 1:]
        if i % 2:  # the corners every other step: an octagon
            n[1:, 1:] |= out[:-1, :-1]
            n[1:, :-1] |= out[:-1, 1:]
            n[:-1, 1:] |= out[1:, :-1]
            n[:-1, :-1] |= out[1:, 1:]
        out = n
    return out


def under_decks(wet):
    """The river carried on under each deck, from bank to bank either side."""
    for name, x0, x1 in DECKS:
        ends = []
        for x in (x0, x1):
            ys = np.flatnonzero(wet[:, x - X0])
            # the longest unbroken stretch of water there
            runs = np.split(ys, np.flatnonzero(np.diff(ys) > 1) + 1)
            run = max(runs, key=len)
            ends.append((run[0], run[-1]))
        for x in range(x0, x1 + 1):
            t = (x - x0) / float(x1 - x0)
            top = round(ends[0][0] * (1 - t) + ends[1][0] * t)
            low = round(ends[0][1] * (1 - t) + ends[1][1] * t)
            wet[top:low + 1, x - X0] = True
        print("%s: the river runs under it at y %d to %d" % (name, Y0 + ends[0][0], Y0 + ends[0][1]))
    return wet


def shrink(mask, r):
    return ~spread(~mask, r)


def body(mask, seed):
    """The one piece of [mask] that holds [seed] (y, x)."""
    out = np.zeros_like(mask)
    out[seed] = mask[seed]
    last = 0
    while True:
        for _ in range(64):
            out = spread(out, 1) & mask
        n = int(out.sum())
        if n == last:
            return out
        last = n


def reach_of(mask):
    """How far each cell of [mask] is from the nearest cell outside it, in
    cells (steps of 1 and 1.414, as the raft would measure it)."""
    d = np.where(mask, 1e6, 0.0).astype(np.float32)
    for _ in range(64):
        p = np.pad(d, 1, mode="edge")
        s = np.minimum.reduce([p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]]) + 1.0
        k = np.minimum.reduce([p[:-2, :-2], p[:-2, 2:], p[2:, :-2], p[2:, 2:]]) + 1.4142
        n = np.minimum(d, np.minimum(s, k))
        if np.array_equal(n, d):
            break
        d = n
    return d


def level(water):
    """The river's level in each water cell, falling from the right edge to
    the left (conjugate gradients on the water's own Laplacian). It is worked
    out on a grid twice as coarse first, which is close already."""
    h, w = water.shape
    if w > 200:
        half = water[:h // 2 * 2, :w // 2 * 2].reshape(h // 2, 2, w // 2, 2).max(axis=(1, 3))
        rough = level(half)
        rough = fill_out(rough, half, 4)
        p = np.repeat(np.repeat(rough, 2, 0), 2, 1)
        p = np.pad(p, ((0, h - p.shape[0]), (0, w - p.shape[1])), mode="edge")
        p = blur(p, water, 2)
    else:
        p = np.broadcast_to(np.linspace(0.0, 1.0, w)[None, :], (h, w))
    p = np.where(water, p, 0.0).astype(np.float64)
    p[:, 0] = 0.0
    p[:, -1] = np.where(water[:, -1], 1.0, 0.0)
    up = np.zeros_like(water)
    up[1:] = water[1:] & water[:-1]
    left = np.zeros_like(water)
    left[:, 1:] = water[:, 1:] & water[:, :-1]
    fixed = np.zeros_like(water)
    fixed[:, 0] = water[:, 0]
    fixed[:, -1] = water[:, -1]

    def lap(p):
        dv = np.zeros_like(p)
        dv[1:] = (p[1:] - p[:-1]) * up[1:]
        dh = np.zeros_like(p)
        dh[:, 1:] = (p[:, 1:] - p[:, :-1]) * left[:, 1:]
        out = dv + dh
        out[:-1] -= dv[1:]
        out[:, :-1] -= dh[:, 1:]
        return out

    free = water & ~fixed
    r = np.where(free, -lap(p), 0.0)
    d = r.copy()
    rr = float((r * r).sum())
    # near enough: a two-thousandth of the river's mean fall in each cell
    near = (0.0005 / w) ** 2 * int(free.sum())
    for i in range(12000):
        ad = np.where(free, lap(d), 0.0)
        a = rr / max(float((d * ad).sum()), 1e-30)
        p += a * d
        r -= a * ad
        new = float((r * r).sum())
        if new < near:
            break
        d = r + (new / rr) * d
        rr = new
    print("level at %d x %d: %d steps" % (w, h, i + 1))
    return p


def current(water):
    """The current in each water cell: down the river's level."""
    p = level(water)
    up = np.zeros_like(water)
    up[1:] = water[1:] & water[:-1]
    left = np.zeros_like(water)
    left[:, 1:] = water[:, 1:] & water[:, :-1]
    gx = np.zeros_like(p)
    gy = np.zeros_like(p)
    nx = np.zeros_like(p)
    ny = np.zeros_like(p)
    dh = (p[:, 1:] - p[:, :-1]) * left[:, 1:]
    gx[:, 1:] += dh
    gx[:, :-1] += dh
    nx[:, 1:] += left[:, 1:]
    nx[:, :-1] += left[:, 1:]
    dv = (p[1:] - p[:-1]) * up[1:]
    gy[1:] += dv
    gy[:-1] += dv
    ny[1:] += up[1:]
    ny[:-1] += up[1:]
    # half for a cell against a bank: nothing runs through the bank's side
    return -gx / np.maximum(nx, 2.0), -gy / np.maximum(ny, 2.0)


def blur(a, mask, times):
    """[a] smoothed over the cells of [mask] around each."""
    m = mask.astype(np.float32)
    for _ in range(times):
        s = np.zeros_like(a)
        n = np.zeros_like(m)
        for dy, dx in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
            s += np.roll(np.roll(a * m, dy, 0), dx, 1)
            n += np.roll(np.roll(m, dy, 0), dx, 1)
        a = np.where(mask, s / np.maximum(n, 1), a)
    return a


def fill_out(a, known, times):
    """[a] carried out past [known], so the raft can read it on the bank."""
    a = a.copy()
    known = known.copy()
    for _ in range(times):
        s = np.zeros_like(a)
        n = np.zeros_like(a)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            k = np.roll(np.roll(known, dy, 0), dx, 1)
            s += np.where(k, np.roll(np.roll(a, dy, 0), dx, 1), 0)
            n += k
        take = ~known & (n > 0)
        a[take] = (s / np.maximum(n, 1))[take]
        known |= take
    return a


def main():
    rgb = valley()
    wet = waterness(rgb)
    # the painting's glints, foam and pebbles are still the river
    wet = under_decks(shrink(spread(wet, 4), 4))
    # leave out the creeks that come in
    wide = spread(shrink(wet, NARROW // 2), NARROW // 2 + 2) & wet
    wide = body(wide, MIDSTREAM)
    h, w = wide.shape
    cells = wide.reshape(h // CELL, CELL, w // CELL, CELL).mean(axis=(1, 3))
    water = cells > 0.5
    d_in = reach_of(water) * CELL
    d_out = reach_of(~water) * CELL
    dist = np.where(water, d_in - CELL * 0.5, -(d_out - CELL * 0.5))

    vx, vy = current(water)
    speed = np.hypot(vx, vy)
    mid = np.median(speed[water & (d_in > 24)])
    vx, vy = vx / mid, vy / mid
    vx = blur(vx.astype(np.float32), water, 3)
    vy = blur(vy.astype(np.float32), water, 3)
    vx = fill_out(vx, water, 24)
    vy = fill_out(vy, water, 24)

    # what the banks are: the painting's color a few px in from the water
    c = rgb.astype(np.float32)
    lum = c @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    sand = (r > g + 4) & (g > b + 14) & (lum > 140) & ~wet
    rock = (np.abs(r - g) < 14) & (np.abs(g - b) < 24) & (lum > 95) & ~wet & ~sand
    pool = lambda m: m.reshape(h // CELL, CELL, w // CELL, CELL).mean(axis=(1, 3)).astype(np.float32)
    near = (~water) & (d_out * 1.0 <= 28)
    ps, pr = pool(sand), pool(rock)
    box = lambda a, k: _box(a, k)
    k = 9
    land = box(near.astype(np.float32), k)
    s_near = box(np.where(near, ps, 0), k) / np.maximum(land, 1e-3)
    r_near = box(np.where(near, pr, 0), k) / np.maximum(land, 1e-3)
    s_near = np.where(land > 1e-3, s_near, 0)
    r_near = np.where(land > 1e-3, r_near, 0)
    kind = np.where(s_near > 0.45, SAND, np.where(r_near > 0.4, ROCK, GRASS))

    # how wide the river is, straight across the way it runs
    width = np.zeros((h // CELL, w // CELL), dtype=np.float32)
    count = water.sum(axis=0) * CELL
    width[:] = count[None, :]

    q = lambda v: np.clip(np.round(v), 0, 255).astype(np.uint8)
    top = np.dstack([q(128 + PACE * vx), q(128 + PACE * vy), q(128 + dist)])
    bottom = np.dstack([q(kind), q(s_near * 255), q(width)])
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    Image.fromarray(np.vstack([top, bottom])).save(OUT)
    print("%s: %d x %d cells, usual pace 1 = %.3f" % (os.path.relpath(OUT, ROOT), w // CELL, h // CELL, mid))
    if len(sys.argv) > 1:
        look(rgb, water, dist, vx, vy, kind, sys.argv[1])


def _box(a, k):
    p = np.pad(a, k, mode="constant")
    s = p.cumsum(0).cumsum(1)
    s = np.pad(s, ((1, 0), (1, 0)))
    n = 2 * k + 1
    return s[n:, n:][:a.shape[0], :a.shape[1]] - s[:-n, n:][:a.shape[0], :a.shape[1]] \
        - s[n:, :-n][:a.shape[0], :a.shape[1]] + s[:-n, :-n][:a.shape[0], :a.shape[1]]


def look(rgb, water, dist, vx, vy, kind, path):
    """The chart over the painting, to check it by eye."""
    im = rgb.copy()
    big = lambda a: np.repeat(np.repeat(a, CELL, 0), CELL, 1)
    speed = np.hypot(vx, vy)
    heat = np.zeros(im.shape, np.float32)
    s = np.clip(big(speed) / 2.0, 0, 1)
    heat[..., 0] = s * 255
    heat[..., 2] = (1 - s) * 255
    w = big(water)
    im = np.where(w[..., None], im * 0.6 + heat * 0.4, im).astype(np.uint8)
    edge = big(np.abs(dist) < CELL)
    tint = np.array([[60, 220, 60], [255, 230, 60], [255, 60, 200]], np.uint8)
    im[edge] = tint[big(kind)[edge]]
    Image.fromarray(im).save(path)


if __name__ == "__main__":
    main()
