"""Badger Pass: the snow under the Eagle chair, the chair itself, and the
groomed run and the powder beside it seen from above."""

import math

import numpy as np
from PIL import Image

from pixel_scene import INK, Scene, looped, swell

SNOW = ["7f9cc4", "a3bcdc", "c0d3ea", "d9e6f4", "ecf4fb", "ffffff"]
STEEL = ["2c2c34", "4a4a54", "6e6e78", "98969a", "c2beb8", "e8e4da"]
BLUE = ["10283a", "183e58", "23567a", "2f7298", "5a9cb8", "9cc8d4"]
WOOD = ["3f2c1c", "664a2c", "8a6a44", "ae8c60", "cbab7e"]
ORANGE = ["6a2c10", "a04a14", "e07a20", "f4a850"]
YELLOW = ["8a6414", "c09424", "e8c040", "f8e090"]
RUBBER = ["101014", "1c1c22", "2c2c34", "44444e"]


def slope():
    """The hillside, 960 x 540, its crest falling from right to left along
    y = 500 - 0.42 x: drifts, wind ripples, old ski tracks."""
    w, h, ppm = 960, 540, 30
    e = 24.0
    s = Scene(w, h, ppm, (0, 500), e, (-0.72, 0.42, 0.5))
    ce, se = math.cos(math.radians(e)), math.sin(math.radians(e))
    xs, ys = np.linspace(-1, 33, 1300), np.linspace(-26, 0, 1000)
    gx, gy = np.meshgrid(xs, ys)
    # the crest stands at y = 0, and the hill comes down toward you
    z = gx * 0.42 / ce + gy * 0.42
    drift = swell(xs, ys, (6.0, 2.8), 3) * 0.5 + swell(xs, ys, (2.4, 0.9), 8) * 0.08
    calm = np.clip(-gy / 1.5, 0.15, 1)
    z += drift * calm
    # sastrugi: hard little ridges the wind leaves on the swells
    ridge = np.abs(np.sin((gy * 2.6 + swell(xs, ys, (3.0, 1.5), 11) * 1.8) * math.pi)) ** 0.5
    z -= ridge * 0.045 * np.clip(swell(xs, ys, 4.0, 5) + 0.35, 0, 1)
    # somebody was here before the chair opened
    for x0, y0, run in ((26, -3.0, 2.3), (19, -9.0, 2.9)):
        for off in (-0.13, 0.13):
            path = x0 + (gy - y0) * 1.1 + 1.5 * np.sin((gy - y0) * 2 * math.pi / run) + off
            z -= 0.09 * np.exp(-((gx - path) / 0.07) ** 2) * (gy < y0)
    s.field(xs, ys, z, s.mat(SNOW, 1.6, 0.05, (3, 1, 1), lift=0.06))
    rock = s.mat(["4a4656", "6a6674", "8c8890", "b0aaa6", "ccc4b8"], 0.2, 0.12)
    rng = np.random.default_rng(4)
    for i in range(9):
        x, y = rng.uniform(4, 31), rng.uniform(-16, -3)
        r = rng.uniform(0.25, 0.6)
        zz = float(z[np.searchsorted(ys, y), np.searchsorted(xs, x)])
        s.ball((x, y, zz), (r * 1.3, r, r * 0.8), rock, 0.4, i)
        s.ball((x + 0.1, y + 0.05, zz + r * 0.5), (r * 1.2, r * 0.95, r * 0.45), s.mat(SNOW) if i == 0 else snowcap, 0.1, i) if i else None
        if i == 0:
            snowcap = s.mat(SNOW)
    return s.shot(tidy=3, gain=1.05)


def _tiled(w, h, make, sun, seed):
    """A picture w x h that repeats down the hill: [make](x, y, scene) gives
    the snow's height in metres at 12 pixels to one."""
    pad, ppm = 48, 12.0
    s = Scene(w, h + pad * 2, ppm, (0, 0), 90, sun)
    xs = np.arange(0, w + 1) / ppm
    ys = np.arange(-(h + pad * 2), 1) / ppm
    gx, gy = np.meshgrid(xs, ys)
    s.field(xs, ys, make(gx, np.mod(gy, h / ppm), h / ppm), s.mat(SNOW))
    im = s.shot(tidy=2, gain=1.12)
    return im.crop((0, pad, w, pad + h))


def _round(h, gx, gy, sizes, seed):
    """Swells that meet themselves [h] metres on."""
    rng = np.random.default_rng(seed)
    out = np.zeros(gx.shape, np.float32)
    for size, tall in sizes:
        for _ in range(9):
            turns = max(round(h / size * rng.uniform(0.4, 1.0)), 1) * rng.choice([-1, 1])
            out += tall / 3 * np.sin(gx / size * math.tau * rng.uniform(0.3, 1.0) + gy / h * turns * math.tau + rng.uniform(0, 6))
    return out


LOW = (-0.8, 0.28, 0.42)


def groomed():
    """The run, 640 x 480: corduroy a groomer has just laid, pass by pass,
    with the marks of the first skiers across it."""
    rng = np.random.default_rng(2)

    def make(x, y, h):
        z = _round(h, x, y, [(9, 0.05), (4, 0.02)], 3)
        # each pass of the tiller is four metres wide, with a lip between
        pas = np.mod(x, 4.45)
        z += 0.05 * np.exp(-((pas - 0.12) / 0.14) ** 2)
        z += 0.018 * np.sin(x / 0.42 * math.tau) * np.clip(_round(h, x, y, [(6, 1.0)], 5) + 1.1, 0.1, 1)
        for i in range(7):
            x0, turns, wide = rng.uniform(3, 50), rng.integers(2, 5), rng.uniform(1.2, 3.2)
            for off in (-0.16, 0.16):
                path = x0 + wide * np.sin(y / h * turns * math.tau + i) + off
                z = z - 0.05 * np.exp(-((x - path) / 0.075) ** 2)
        for i in range(60):
            px, py, r = rng.uniform(0, 53), rng.uniform(1, h - 1), rng.uniform(0.1, 0.24)
            z = z + r * 0.5 * np.exp(-((x - px) ** 2 + (y - py) ** 2) / r ** 2)
        return z

    return _tiled(640, 480, make, LOW, 1)


def powder():
    """The deep snow under the trees, 512 x 480: pillows, wells and hare
    tracks. It repeats sideways as well."""
    rng = np.random.default_rng(6)
    wide = 512 / 12.0

    def make(x, y, h):
        rows = 480
        n = looped(512, rows, 5, 6, 1) * 0.55 + looped(512, rows, 11, 14, 2) * 0.24 + looped(512, rows, 27, 33, 3) * 0.075
        at = (np.rint(y * 12).astype(int) % rows, np.rint(x * 12).astype(int) % 512)
        z = n[at].astype(np.float32)
        # snow dropped off the boughs, in pits
        for i in range(26):
            px, py, r = rng.uniform(1.5, wide - 1.5), rng.uniform(1, h - 1), rng.uniform(0.12, 0.3)
            z -= r * 0.7 * np.exp(-((x - px) ** 2 + (y - py) ** 2) / (r * r))
        for i in range(3):
            x0, y0, way = rng.uniform(6, 30), rng.uniform(4, h - 14), rng.uniform(0.4, 1.0)
            for k in range(16):
                cx, cy = x0 + k * 0.62 * math.cos(way), y0 + k * 0.62 * math.sin(way)
                for ox, oy in ((0, 0), (0.18, 0.06), (0.3, 0.26), (0.1, 0.34)):
                    z -= 0.10 * np.exp(-((x - cx - ox) ** 2 + (y - cy - oy) ** 2) / 0.006)
        return z

    return _tiled(512, 480, make, LOW, 1)


def berm(left):
    """The windrow the groomer leaves along the run's edge, 40 x 480."""
    def make(x, y, h):
        u = x if left else 40 / 12 - x
        # powder on the outside, the run's flat on the inside
        mid = 1.7 + 0.22 * np.sin(y / h * 5 * math.tau) + 0.12 * np.sin(y / h * 17 * math.tau + 1)
        lump = 0.30 + 0.06 * np.sin(y / h * 31 * math.tau) + 0.05 * np.sin(y / h * 53 * math.tau + 2)
        return 0.7 * lump * np.exp(-((u - mid) / 0.42) ** 2) + 0.10 / (1 + np.exp((u - mid) * 6))
    im = np.asarray(_tiled(40, 480, make, LOW, 1)).copy()
    # its edges ragged, so it lies on both without a seam
    rng = np.random.default_rng(8)
    n = np.repeat(rng.integers(0, 5, 160), 3)
    m = np.repeat(rng.integers(0, 5, 160), 3)
    for y in range(480):
        im[y, :3 + n[y]] = 0
        im[y, 40 - 3 - m[y]:] = 0
    return Image.fromarray(im, "RGBA")


def roller():
    """A mound across the run for a hop of air, 80 x 34."""
    s = Scene(80, 34, 12, (40, 20), 58, LOW)
    xs, ys = np.linspace(-3.6, 3.6, 260), np.linspace(-1.9, 1.9, 160)
    gx, gy = np.meshgrid(xs, ys)
    d = (gx / 3.0) ** 2 + (gy / 1.05) ** 2
    z = 0.75 * np.clip(1 - d, 0, 1) ** 1.2 + swell(xs, ys, 0.5, 2) * 0.03
    z += 0.02 * np.sin(gx / 0.42 * math.tau)
    ob = s.field(xs, ys, z, s.mat(SNOW))
    im = np.asarray(s.shot(tidy=2, gain=1.08)).copy()
    yy, xx = np.mgrid[0:34, 0:80]
    rag = 1.0 + 0.05 * np.sin(np.arctan2(yy - 18, xx - 40) * 13)
    im[((xx - 40) / 38) ** 2 + ((yy - 18) / 14.5) ** 2 > rag] = 0
    return Image.fromarray(im, "RGBA")


def chair(front):
    """The Eagle's three-seat chair from the side, 62 x 78, its grip at
    (31, 5). [front] is the part that goes over a rider: the bar."""
    s = Scene(62, 78, 34, (31, 5), 12)
    steel, blue = s.mat(STEEL, 0.05, 0.06), s.mat(BLUE, 0.05, 0.06)
    pad, snow = s.mat(WOOD, 0.04, 0.12, (1, 6, 1)), s.mat(SNOW)
    if front:
        s.tube([(-0.52, -0.5, -1.55), (-0.05, -0.52, -1.62), (0.42, -0.5, -1.66)], 0.028, steel, 8)
        s.tube([(0.36, -0.5, -1.66), (0.52, -0.5, -1.35), (0.46, -0.5, -0.92)], 0.024, steel, 8)
        s.tube([(0.44, -0.55, -0.92), (0.66, -0.55, -0.92)], 0.03, steel, 8)
        return s.shot(tidy=0, outline=INK)
    s.box((0, 0, 0.02), (0.26, 0.12, 0.12), steel, 0.02)
    s.tube([(0, 0, 0), (-0.02, 0, -0.35), (-0.2, 0, -0.72), (-0.56, 0, -1.0), (-0.6, 0, -1.7)], 0.042, steel, 10)
    for y in (-0.5, 0, 0.5):
        s.tube([(-0.6, y, -1.0), (-0.64, y, -1.35), (-0.56, y, -1.98), (-0.1, y, -2.02), (0.18, y, -1.98)], 0.034, blue, 8)
    s.tube([(-0.6, -0.55, -1.02), (-0.6, 0.55, -1.02)], 0.034, blue, 8)
    for z in (-1.18, -1.36, -1.54):
        s.box((-0.60, 0, z), (0.05, 1.08, 0.13), pad, 0.01)
    for x in (-0.42, -0.22, -0.02, 0.16):
        s.box((x, 0, -1.93), (0.17, 1.1, 0.055), pad, 0.01)
    s.ball((-0.2, 0.1, -1.88), (0.28, 0.42, 0.045), snow, 0.1, 2)
    return s.shot(tidy=0, outline=INK)


def legs():
    """A rider's legs, bent over the chair's edge, in plain grey for the game
    to dye: 40 x 44, the hips at (8, 8)."""
    grey = ["5a5a62", "808088", "a8a8ae", "d0d0d4", "f4f4f6"]
    s = Scene(40, 44, 34, (8, 8), 8)
    m = s.mat(grey, 0.08, 0.1)
    s.tube([(-0.1, -0.1, 0), (0.24, -0.1, 0.02), (0.44, -0.1, -0.02), (0.50, -0.1, -0.16), (0.47, -0.1, -0.5), (0.46, -0.1, -0.68)], [0.13, 0.13, 0.115, 0.115, 0.10, 0.10], m, 12)
    s.tube([(-0.1, 0.12, 0), (0.30, 0.12, 0.03), (0.50, 0.12, -0.02), (0.57, 0.12, -0.16), (0.56, 0.12, -0.62)], [0.13, 0.12, 0.11, 0.11, 0.10], m, 12)
    return s.shot(tidy=0, outline=INK)


def skis():
    """Boots and skis hanging from the chair, 70 x 26, the boots at (26, 9)."""
    s = Scene(70, 26, 34, (26, 9), 12)
    boot, ski, tip = s.mat(["1c1410", "38261a", "5a3e28", "806040"]), s.mat(BLUE), s.mat(YELLOW)
    for y, dx in ((0.16, 0.1), (-0.12, 0.0)):
        s.ball((dx + 0.05, y, -0.05), (0.17, 0.09, 0.10), boot, detail=3)
        s.tube([(dx - 0.02, y, 0.0), (dx - 0.02, y, 0.12)], 0.085, boot, 10)
        pts = [(-0.66, -0.12), (-0.2, -0.165), (0.4, -0.12), (0.84, -0.06), (0.98, 0.0), (1.06, 0.09)]
        s.tube([(dx + x, y, z) for x, z in pts], 0.075, ski, 8, squash=(1, 0.42))
        s.tube([(dx + 0.84, y, -0.058), (dx + 0.98, y, 0.003), (dx + 1.07, y, 0.1)], 0.078, tip, 8, squash=(1, 0.45))
    return s.shot(tidy=0, outline=INK)


def tower():
    """A lift tower from the side, 64 x 250, the cable's height at row 10."""
    s = Scene(64, 250, 34, (32, 10), 6)
    steel, dark, wheel = s.mat(STEEL, 0.3, 0.08, (1, 1, 5)), s.mat(RUBBER), s.mat(BLUE)
    s.tube([(0, 0, -7.6), (0, 0, -3), (0, 0, 0.0)], [0.25, 0.2, 0.165], steel, 20)
    s.box((0, 0, -0.12), (0.2, 3.4, 0.2), steel, 0.02)
    s.tube([(-0.72, -0.3, -0.06), (0.72, -0.3, -0.06)], 0.055, steel, 8)
    for x in (-0.6, -0.2, 0.2, 0.6):
        s.tube([(x, -0.36, 0.0), (x, -0.44, 0.0)], 0.13, dark, 16)
        s.tube([(x, -0.44, 0.0), (x, -0.46, 0.0)], 0.075, wheel, 12)
    for k in range(17):
        z = -0.75 - k * 0.4
        s.tube([(-0.11, -0.2, z), (-0.11, -0.3, z), (0.11, -0.3, z), (0.11, -0.2, z)], 0.022, dark, 5)
    snow = s.mat(SNOW)
    s.ball((0.0, -0.1, 0.03), (0.2, 0.3, 0.09), snow, 0.1, 1)
    s.box((0, -0.24, -2.0), (0.34, 0.03, 0.34), s.mat(YELLOW), 0.01)
    return s.shot(tidy=1, outline=INK)


def tower_above():
    """The same tower on the run, 72 x 104, seen from up the hill; its foot at
    (36, 98)."""
    s = Scene(72, 104, 24, (36, 96), 40)
    steel, dark = s.mat(STEEL, 0.3, 0.08, (1, 1, 5)), s.mat(RUBBER)
    s.tube([(0, 0, -0.1), (0, 0, 4.3)], [0.2, 0.15], steel, 16)
    s.box((0, 0, 4.3), (1.75, 0.2, 0.2), steel, 0.02)
    for x in (-0.75, 0.75):
        s.tube([(x, -0.5, 4.36), (x, 0.5, 4.36)], 0.05, steel, 8)
        for y in (-0.45, -0.15, 0.15, 0.45):
            s.tube([(x - 0.05, y, 4.42), (x + 0.05, y, 4.42)], 0.12, dark, 12)
    pad = s.mat(["1c3050", "284872", "3a6698", "5e8cb8"])
    s.tube([(0, 0, 0.1), (0, 0, 1.45)], 0.31, pad, 16)
    for z in (0.5, 1.0):
        s.tube([(0, 0, z), (0, 0, z + 0.05)], 0.325, dark, 16)
    snow = s.mat(SNOW)
    s.ball((0, 0, 4.42), (0.8, 0.12, 0.09), snow, 0.1, 1)
    s.ball((0, 0.02, 0.02), (0.72, 0.55, 0.14), snow, 0.1, 2)
    return s.shot(tidy=1, outline=None)


def flag(left):
    """A bamboo pole with the slow zone's flag, 22 x 32, foot at (11, 29)."""
    s = Scene(22, 32, 24, (11, 29), 35)
    s.tube([(0, 0, -0.05), (0, 0, 1.25)], 0.036, s.mat(YELLOW), 8)
    d = -1 if left else 1
    v = [(0, -0.03, 1.22), (0, -0.03, 0.78), (0.18 * d, -0.1, 0.80), (0.18 * d, -0.1, 1.2), (0.38 * d, 0.0, 0.79), (0.38 * d, 0.0, 1.16)]
    s.mesh(v, [[0, 1, 2, 3], [3, 2, 4, 5]], s.mat(ORANGE))
    s.ball((0, 0, 0), (0.17, 0.14, 0.05), s.mat(SNOW), 0.1, 1)
    return s.shot(tidy=0, outline=INK)


def slow_sign():
    """The SLOW board, 60 x 46, blank for the word."""
    s = Scene(60, 46, 24, (30, 42), 25)
    wood = s.mat(WOOD, 0.05, 0.12)
    for x in (-0.7, 0.7):
        s.tube([(x, 0.03, -0.1), (x, 0.03, 1.0)], 0.055, wood, 8)
    s.box((0, 0, 1.18), (2.3, 0.07, 0.92), s.mat(["101014", "24242c"]), 0.03)
    s.box((0, -0.03, 1.18), (2.18, 0.05, 0.82), s.mat(YELLOW, 0.4, 0.05), 0.02)
    snow = s.mat(SNOW)
    s.ball((0, 0, 1.66), (1.0, 0.08, 0.07), snow, 0.1, 1)
    for x in (-0.7, 0.7):
        s.ball((x, 0, 0), (0.2, 0.15, 0.06), snow, 0.1, 2)
    return s.shot(tidy=0, outline=INK)
