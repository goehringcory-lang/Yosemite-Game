"""Fly fishing's pictures: the reach of river you cast over, the water the
fish is played in, the dark under the ice, and the trout."""

import math

import numpy as np
from PIL import Image

from mini_woods import BARK, FIR, PINE, SNOW, _Kind, conifer
from pixel_scene import INK, Scene, rgb, swell

STONE = ["23303a", "34444c", "4c5c60", "687674", "889088", "aeb2a2"]
WET = ["1c2830", "2c3c44", "42545a", "5c6e70", "7e8c88"]
BED = ["1e2e30", "30423e", "48584c", "66725c", "8a9070"]
WEED = ["123026", "1c4632", "2a5e3c", "448050"]
COBBLE = ["4a4642", "6a645c", "8c8478", "aca294", "cac0ac", "e4dcc6"]
GRASS = ["1d3a24", "2c5530", "3f713a", "5a8e44", "82ac54"]
WATER = ["17404e", "1f5464", "2c6c7c", "42889a", "6caab4", "a8d2d2", "e6f4f0"]
ICE = ["4a7088", "6c94aa", "94b8c8", "bcd8e2", "e2f2f6"]


def sink(im, top, deep, steps, clear, murk):
    """The water between you and a thing: colours go toward the river's, in
    flat steps, from [clear] of the way at the surface to [murk] at the bed."""
    a = np.asarray(im).astype(float).copy()
    h = a.shape[0]
    q = np.floor(np.arange(h) / h * steps) / (steps - 1)
    col = np.array(rgb(top)) * (1 - q)[:, None] + np.array(rgb(deep)) * q[:, None]
    k = (clear + (murk - clear) * q)[:, None, None]
    solid = a[..., 3:] > 0
    a[..., :3] = np.where(solid, a[..., :3] * (1 - k) + col[:, None] * k, col[:, None])
    a[..., 3] = 255
    return a


def under(ice):
    """A cut down through the water, 44 x 272: boulders, a sunk log and weed
    on the bed, and light coming down from the riffle (or the hole)."""
    w, h, ppm = 44, 272, 40
    s = Scene(w, h, ppm, (w / 2, h - 4), 12, (-0.5, -0.55, 0.9))
    rng = np.random.default_rng(12 if ice else 9)
    rock, bed = s.mat(STONE, 0.12, 0.12, bump=0.02), s.mat(BED, 0.08, 0.2, bump=0.02)
    weed = s.mat(WEED)
    xs, ys = np.linspace(-1, 1, 90), np.linspace(-1, 1.6, 420)
    gx, gy = np.meshgrid(xs, ys)
    s.field(xs, ys, swell(xs, ys, 0.5, 4) * 0.08 + 6.6 * np.clip(gy, 0, 2) ** 1.25, bed)
    for i in range(34):
        x, y, r = rng.uniform(-0.7, 0.7), rng.uniform(-0.8, 0.6), rng.uniform(0.03, 0.09)
        s.ball((x, y, 0.05 + 6.6 * max(y, 0) ** 1.25), (r, r, r * 0.7), rock, 0.3, i, detail=2)
    # the far bank: big stones stepping up out of sight into the light
    z = 0.2
    i = 0
    while z < 6.6:
        r = rng.uniform(0.16, 0.36)
        x = (-1 if i % 2 else 1) * rng.uniform(0.32, 0.62)
        s.ball((x, (z / 6.6) ** 0.8 - 0.02, z), (r * 1.25, r, r), rock, 0.42, 40 + i, turn=(0, 0, rng.uniform(0, 3)))
        z += r * rng.uniform(1.0, 2.2)
        i += 1
    if not ice:
        log = s.mat(["1c1a18", "2e2822", "453a2e", "5e4e3a", "7c6a4e"], 0.05, 0.2, (5, 1, 1), 0.01)
        s.tube([(-0.7, 0.3, 0.5), (0.0, 0.2, 0.72), (0.7, 0.35, 1.02)], [0.12, 0.10, 0.08], log, 10)
        s.tube([(0.1, 0.2, 0.75), (0.2, 0.0, 1.1), (0.15, -0.05, 1.3)], [0.035, 0.025, 0.012], log, 6)
    for i in range(9 if ice else 16):
        x, y, tall = rng.uniform(-0.55, 0.55), rng.uniform(-0.6, 0.1), rng.uniform(0.35, 1.0)
        s.tube([(x + 0.05 * math.sin(k * 1.2 + i) * k / 3, y, tall * k / 6) for k in range(7)], [0.026, 0.026, 0.024, 0.02, 0.018, 0.012, 0.005], weed, 5, squash=(1, 0.4))
    im = s.shot(tidy=2)
    if ice:
        a = sink(im, "3f7288", "0f2434", 11, 0.62, 0.72)
    else:
        a = sink(im, "4f8fa8", "173c52", 11, 0.6, 0.62)
    # shafts of light, in two flat strengths, leaning as the sun does
    yy, xx = np.mgrid[0:h, 0:w]
    if ice:
        half = 7 + yy * 0.05
        beam = np.abs(xx - 21.5) < half
        fade = np.floor(np.clip(1 - yy / 190, 0, 1) * 5) / 5
        a[..., :3] += beam[..., None] * fade[..., None] * np.array([34, 44, 44])
    else:
        for x0, wide, reach, lift in ((6, 5, 150, 20), (18, 8, 210, 24), (35, 4, 120, 18)):
            beam = np.abs(xx - x0 - yy * 0.09) < wide * (0.5 + yy / 260)
            fade = np.floor(np.clip(1 - yy / reach, 0, 1) * 5) / 5
            a[..., :3] += (beam * fade)[..., None] * np.array([lift, lift + 5, lift])
    # the surface itself
    if ice:
        a = lid(a, w)
    else:
        for x in range(w):
            y = 5 + 1.6 * math.sin(x * 0.42) + 0.9 * math.sin(x * 0.95 + 1)
            a[:int(y), x, :3] = rgb("8cc4d0")
            a[int(y) - 1:int(y), x, :3] = rgb("e6f4f0")
            a[int(y):int(y) + 2, x, :3] = rgb("6caab4")
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")


def lid(a, w):
    """The ice at the top, broken through in the middle, snow lying on it."""
    s = Scene(w, 34, 40, (w / 2, 30), 0)
    ice, snow = s.mat(ICE, 0.12, 0.16, bump=0.02), s.mat(SNOW)
    for x in (-0.44, 0.44):
        s.box((x, 0, 0.3), (0.52, 0.5, 0.36), ice, 0.05, turn=(0, 0.06 * (1 if x > 0 else -1), 0))
        s.ball((x * 1.1, -0.05, 0.52), (0.34, 0.3, 0.1), snow, 0.1, 3)
    for k, x in enumerate((-0.42, -0.32, 0.36, 0.45)):
        s.tube([(x, -0.2, 0.14), (x, -0.2, -0.02 - 0.03 * (k % 2))], [0.03, 0.005], ice, 6)
    im = np.asarray(s.shot(tidy=1))
    on = im[..., 3] > 0
    a[:34][on] = im[on]
    a[:9][~on[:9]] = (*rgb("a8d2d2"), 255)
    a[9:11][~on[9:11]] = (*rgb("e6f4f0"), 255)
    return a


def trout(step):
    """A trout nosing left, 34 x 20, at [step] (0..1) of a beat of its tail."""
    s = Scene(34, 20, 60, (15, 10), 14, (-0.35, -0.6, 0.8))
    back = ["2c3422", "444e2c", "626c3c", "828850", "a4a468"]
    side = ["8a7a5a", "b0a078", "d2c49c", "ece2c0", "fbf6e2"]
    body, pale = s.mat(back), s.mat(side)
    pink = s.mat(["8a3c46", "b8586a", "d8788a", "ee9ca4"])
    fin = s.mat(["5a3c22", "86602e", "b08a48", "d2b070"])
    wave = lambda x: 0.05 * math.sin(step * math.tau - x * 5.0) * max(x + 0.12, 0) * 3
    n, m = 22, 16
    v, f, k = [], [], []
    for i in range(n):
        t = i / (n - 1)
        x = -0.235 + 0.44 * t
        r = 0.072 * (math.sin(min(t * 1.35 + 0.06, 1) * math.pi * 0.5) if t < 0.7 else 1 - (t - 0.7) / 0.3 * 0.68)
        for j in range(m):
            a = math.tau * j / m
            v.append((x, wave(x) + r * 0.62 * math.cos(a), r * math.sin(a)))
    for i in range(n - 1):
        for j in range(m):
            f.append([i * m + j, i * m + (j + 1) % m, (i + 1) * m + (j + 1) % m, (i + 1) * m + j])
            up = math.sin(math.tau * (j + 0.5) / m)
            k.append(0 if up > 0.3 else (2 if up > -0.08 and i > 5 else 1))
    s.mesh(v, f, [body, pale, pink], True, k)
    y = wave(0.21)
    tail = wave(0.3) * 1.3
    s.mesh([(0.19, y, 0.022), (0.19, y, -0.022), (0.30, tail, -0.075), (0.265, tail, 0), (0.30, tail, 0.075)], [[0, 1, 2, 3], [0, 3, 4]], fin)
    s.mesh([(-0.02, 0, 0.06), (0.075, wave(0.07), 0.055), (0.065, wave(0.07), 0.085), (0.01, 0, 0.095)], [[0, 1, 2, 3]], body)
    s.mesh([(-0.08, -0.03, -0.04), (-0.03, -0.03, -0.05), (-0.02, -0.06, -0.105)], [[0, 1, 2]], fin)
    s.mesh([(0.09, 0, -0.035), (0.13, 0, -0.03), (0.13, 0, -0.085)], [[0, 1, 2]], fin)
    dark = s.mat(["1c1a14", "2a241a"])
    for x, z in ((-0.1, 0.045), (-0.05, 0.03), (-0.02, 0.055), (0.03, 0.035), (0.07, 0.05), (0.11, 0.03), (0.0, 0.035)):
        s.ball((x, wave(x) - 0.052, z), 0.0085, dark, detail=1)
    s.ball((-0.185, -0.04, 0.012), 0.014, s.mat(["0a0808"]), detail=2)
    s.ball((-0.19, -0.056, 0.017), 0.006, s.mat(["ffffff"]), detail=1)
    return s.shot(tidy=0, outline=INK)


def reach(snowy):
    """The bend of river you cast across, 420 x 118: a gravel bar on the
    left, where you stand, water going by, and the woods on the far bank."""
    w, h, ppm = 420, 118, 48
    s = Scene(w, h, ppm, (w / 2, h - 2), 19)
    rng = np.random.default_rng(5)
    xs, ys = np.linspace(-4.7, 4.7, 700), np.linspace(-0.6, 5.6, 420)
    gx, gy = np.meshgrid(xs, ys)
    z = swell(xs, ys, 1.4, 2) * 0.05
    near = -1.35 + 0.5 * np.sin(gy * 0.8) - 0.32 * gy + swell(xs, ys, 0.8, 3) * 0.12
    bank = 0.12 * np.sin(gx * 1.3) + 0.08 * np.sin(gx * 3.1 + 1)
    river = (gx > near) & (gy < 3.3 + bank)
    # ripples run down toward you, close together over the shallows
    ripple = swell(xs, ys, (0.5, 0.17), 6, 4) * 0.028
    z = np.where(river, -0.10 + ripple, z + 0.02)
    far = gy >= 3.3 + bank
    z += np.where(far, 0.14 * np.clip((gy - 3.3 - bank) / 0.25, 0, 1), 0)
    ground = s.mat(SNOW if snowy else COBBLE, 0.12, 0.2, bump=0.02, lift=-0.14)
    meadow = s.mat(SNOW if snowy else GRASS, 0.2, 0.2, bump=0.03, lift=-0.2)
    water = s.mat(WATER, 0.6, 0.15, (2.2, 0.5, 1), lift=-0.36)
    s.field(xs, ys, z, [ground, water, meadow], np.where(river, 1, np.where(far, 2, 0)))
    stone = s.mat(COBBLE, 0.06, 0.1)
    wet = s.mat(WET, 0.06, 0.1)
    snow = s.mat(SNOW)
    for i in range(230):
        x, y, r = rng.uniform(-4.5, 0.4), rng.uniform(-0.2, 3.0), rng.uniform(0.03, 0.09)
        if river[np.searchsorted(ys, y), np.searchsorted(xs, x)] and rng.random() < 0.85:
            continue
        s.ball((x, y, 0.02), (r * 1.2, r, r * 0.7), stone, 0.25, i, detail=2)
    foam = s.mat(["a8d2d2", "e6f4f0", "ffffff"])
    for i, (x, y, r) in enumerate(((0.6, 2.0, 0.27), (2.1, 1.1, 0.24), (3.5, 2.3, 0.34), (1.6, 2.8, 0.2), (-0.1, 0.4, 0.15))):
        s.ball((x, y, -0.02), (r * 1.25, r, r * 0.72), wet, 0.4, 70 + i)
        if snowy:
            s.ball((x, y, r * 0.5), (r * 1.0, r * 0.8, r * 0.3), snow, 0.1, i)
        for k in range(7):
            s.ball((x + rng.uniform(0.2, 0.9) * r * 2.2, y - r * 0.4 + rng.uniform(-0.15, 0.1), -0.07), (0.10, 0.03, 0.02), foam, detail=1)
    bark = s.mat(BARK, 0.3, 0.1)
    kinds = []
    for i in range(4):
        m = s.mat(PINE if i == 1 else FIR, 0.5, 0.12)
        kinds.append(_Kind(s, lambda: conifer(s, m, bark, 10, 2.1 + 0.3 * (i % 2), rng, 0.1, snow if snowy else None)))
    for i in range(76):
        kinds[i % 4].stand(rng.uniform(-5, 5), rng.uniform(4.0, 5.6), 0.1, rng.uniform(0, 6), rng.uniform(0.10, 0.19))
    s.box((0, 6.5, 1), (12, 0.1, 6), s.mat(["22384a", "2c465a"] if snowy else ["12241a", "182e20"]))
    leaf = s.mat(SNOW if snowy else ["1c3224", "27452e", "355a36", "4a7540", "6a924c"], 0.12, 0.2, bump=0.08, lift=-0.12)
    for i in range(60):
        r = rng.uniform(0.10, 0.24)
        s.ball((rng.uniform(-4.6, 4.6), 3.7 + rng.uniform(0, 0.35), 0.12), (r * 1.3, r, r * 0.8), leaf, 0.3, i, detail=2)
    return s.shot(tidy=2, crumbs=8)
