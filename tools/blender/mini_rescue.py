"""The rescue lower: the flakes in the rope's way, the ledge you brace on and
the ground they come down to. The rock comes out in eight greys, dark to
light, and the game colours it as it does the wall it hangs on."""

import math

import numpy as np
from PIL import Image

from mini_yards import DUFF, LOW_SUN, STONE, W, Yard
from pixel_scene import Scene, swell

GREYS = ["%02x%02x%02x" % ((k * 32 + 16,) * 3) for k in range(8)]


def _slab(s, mat, wide, tall, thick, seed, lean, shelf=False):
    """A broken slab of granite fixed to the wall (y = 0), thickest along its
    lower edge where it's come away, or, a [shelf], along its top."""
    rng = np.random.default_rng(seed)
    n, m = 150, 90
    xs, zs = np.linspace(-0.5, 0.5, n), np.linspace(0, 1, m)
    gx, gz = np.meshgrid(xs, zs)
    ends = np.clip(1 - np.abs(gx * 2) ** 5, 0, 1) ** 0.5
    # planes meeting at hard edges, as granite parts
    cut = np.full(gx.shape, 9.0)
    for _ in range(12):
        a, b, c = rng.uniform(-1.6, 1.6), rng.uniform(-0.6, 0.45), rng.uniform(0.6, 1.0)
        cut = np.minimum(cut, a * gx + b * (gz - 0.5) + c)
    front = thick * cut * ends * (0.5 + 0.5 * np.clip((gz if shelf else 1 - gz) * 1.6, 0, 1))
    front += swell(xs, zs, (0.06, 0.2), seed) * 0.008
    top = 1 - 0.2 * (np.abs(gx * 2) ** 2.2) + swell(xs, zs, 0.2, seed + 2) * 0.03
    if shelf:
        top = 1 - 0.03 * swell(xs, zs, 0.3, seed + 2) - 0.05
    foot = (0.5 if shelf else 0.12) * np.abs(gx * 2) ** 1.6 + (swell(xs, zs, 0.16, seed + 3) + 1) * 0.045
    z = foot + (top - foot) * gz
    x = gx * wide + lean * gz
    v = [np.stack([x, -front, z * tall], -1).reshape(-1, 3), np.stack([x, np.full(x.shape, 0.06), z * tall], -1).reshape(-1, 3)]
    idx = np.arange(n * m).reshape(m, n)
    f = np.stack([idx[:-1, :-1], idx[:-1, 1:], idx[1:, 1:], idx[1:, :-1]], -1).reshape(-1, 4)
    k = n * m
    rim = []
    for line in (idx[0], idx[-1][::-1], idx[:, -1], idx[:, 0][::-1]):
        a, b = line[:-1], line[1:]
        rim.append(np.stack([a, a + k, b + k, b], -1))
    s.mesh(np.concatenate(v), np.concatenate([f] + rim), mat)


def snag(which, tall):
    """A flake 150 px across and [tall] high, casting its shade on the wall
    below it: the wall itself is left clear, its shade a dark see-through."""
    head, foot = 10, 26
    w, h = 176, tall + head + foot
    out = []
    for wall in (False, True):
        s = Scene(w, h, 60, (w / 2, h - foot), 0, (-0.5, -0.42, 0.85))
        rock = s.mat(GREYS, 0.14, 0.07, bump=0.006)
        _slab(s, rock, 150 / 60, tall / 60, 0.34, 30 + which, (-0.12, 0.1, 0.02)[which])
        if wall:
            s.box((0, 0.1, 0.5), (9, 0.08, 9), s.mat(GREYS))
        out.append(np.asarray(s.shot(tidy=2)).copy())
    rock, both = out
    plain = rock[..., 3] == 0
    shade = plain & (both[..., 0] < np.percentile(both[plain][:, 0], 80))
    # only the shade it throws, not specks of it
    rock[shade] = (14, 12, 26, 96)
    return Image.fromarray(rock, "RGBA")


def ledge():
    """The ledge at the anchor, 176 x 52, its top at row 8."""
    s = Scene(176, 52, 60, (88, 44), 14, (-0.5, -0.42, 0.85))
    rock = s.mat(GREYS, 0.2, 0.1, bump=0.015)
    rng = np.random.default_rng(7)
    _slab(s, rock, 2.8, 0.62, 0.42, 61, 0.0, True)
    _slab(s, rock, 1.3, 0.5, 0.5, 64, 0.08, True)
    for i in range(9):
        r = rng.uniform(0.03, 0.08)
        s.ball((rng.uniform(-1.2, 1.2), -0.2, 0.6), (r * 1.3, r, r * 0.8), rock, 0.35, i, detail=2)
    return s.shot(tidy=2, crumbs=12)


def talus():
    """The foot of the wall, 960 x 104: duff and ferns, and blocks that came
    down off the face long ago."""
    y = Yard(88, 34, None, 44)
    s = y.s
    s.field(y.xs, y.ys, y.z + swell(y.xs, y.ys, 1.2, 9) * 0.05, s.mat(DUFF, 0.16, 0.22, (1.6, 1, 1), 0.02))
    rock = s.mat(STONE, 0.18, 0.1, bump=0.02)
    rng = np.random.default_rng(3)
    for i in range(34):
        r = rng.uniform(0.12, 0.3) if i % 4 else rng.uniform(0.35, 0.62)
        yy = rng.uniform(0.6, y.deep - 0.3) if i % 4 else y.deep - rng.uniform(0.35, 0.8)
        x = rng.uniform(-9.8, 9.8)
        if abs(x + 2.8) < 0.8:
            continue # where they'll be set down
        s.ball((x, yy, r * 0.25), (r * 1.3, r, r * 0.85), rock, 0.45, i, turn=(rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), rng.uniform(0, 3)))
    y.litter(lambda x, yy: True, 900, 22, 40, 46)
    return s.shot(tidy=2, crumbs=8)
