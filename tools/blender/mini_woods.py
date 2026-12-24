"""The edge of the woods behind the camp games: conifers modelled limb by
limb, standing back into the shade, with brush along their feet."""

import math

import numpy as np

from pixel_scene import Scene

FIR = ["12261c", "1a3626", "234a30", "2f613a", "437c46", "659a54"]
PINE = ["1a2c1c", "25422a", "335a34", "477540", "64914c", "8cb05c"]
BARK = ["2a1b14", "47301f", "6b4829", "8f653c", "b0885a"]
BRUSH = ["15241a", "1c3224", "27452e", "355a36", "4a7540", "6a924c"]
SNOW = ["7c96b8", "a4bcd8", "c8dbee", "e4eef8", "fbfdff"]


def conifer(s, needles, bark, tall, wide, rng, bare=0.12, snow=None):
    """A tree of drooping sprays round a straight trunk, about [tall] m."""
    s.tube([(0, 0, 0), (0.02, 0, tall * 0.5), (0, 0, tall * 0.97)], [tall * 0.018, tall * 0.012, 0.02], bark, 6)
    v, f, which = [], [], []
    z = tall * bare
    while z < tall * 0.985:
        t = (z / tall - bare) / (1 - bare)
        reach = wide * (1 - t) ** 0.8 * (0.35 + 0.65 * min(1, t * 5 + 0.5)) + 0.1
        count = max(int(6 + 5 * (1 - t)), 5)
        spin = rng.uniform(0, 6)
        for k in range(count):
            a = spin + math.tau * k / count + rng.normal(0, 0.2)
            long = reach * rng.uniform(0.68, 1.12)
            droop = rng.uniform(0.18, 0.42) - 0.35 * t
            zz = z + rng.normal(0, 0.05 * tall / 10)
            ca, sa = math.cos(a), math.sin(a)
            half = long * 0.46 + 0.10
            top = snow is not None and rng.random() < 0.75
            # a spray: a spine with ragged fingers down both sides
            n = len(v)
            steps = 5
            for i in range(steps + 1):
                u = i / steps
                d = long * u
                drop = zz - droop * long * u * u + 0.12 * long * u
                w = half * math.sin(min(u * 1.25 + 0.15, 1.0) * math.pi * 0.9) * (1.15 if i % 2 else 0.6)
                for side in (-1, 0, 1):
                    v.append((ca * d - sa * w * side, sa * d + ca * w * side, drop - (0.18 * w if side else 0)))
            for i in range(steps):
                for c in (0, 1):
                    p = n + i * 3 + c
                    f.append([p, p + 3, p + 4, p + 1])
                    which.append(1 if top and i >= 1 else 0)
        z += tall * 0.028 * (1.25 - 0.5 * t)
    ob = s.mesh(v, f, [needles, snow] if snow else needles, which=which if snow else None)
    # the leader at the top, so the crown ends in a point and not in crumbs
    s.tube([(0, 0, tall * 0.86), (0, 0, tall * 0.95), (0, 0, tall * 1.02)], [tall * 0.03, tall * 0.014, 0.02], needles, 6)
    return ob


class _Kind:
    """A tree built once off stage and stood wherever it's wanted."""

    def __init__(self, s, make):
        before = set(s.sc.objects)
        make()
        self.parts = [o for o in s.sc.objects if o not in before]
        self.s = s
        for o in self.parts:
            o.location = (0, 0, -500)

    def stand(self, x, y, z, turn, size):
        for o in self.parts:
            self.s.copy(o, (x, y, z), turn, size)


def edge(w, h, seed, snowy=False):
    """The woods' far edge, w x h, clear above the crowns: taller toward the
    sides, so the view from there stands open in the middle."""
    ppm = 13.0
    s = Scene(w, h, ppm, (w / 2, h - 6), 5.0)
    rng = np.random.default_rng(seed)
    bark = s.mat(BARK, 0.5, 0.1)
    snow = s.mat(SNOW) if snowy else None
    kinds = []
    for i in range(7):
        m = s.mat(PINE if i % 3 == 1 else FIR, 0.7, 0.12)
        tall, wide = (10, 2.5) if i % 3 == 1 else (10, 1.95 + 0.3 * (i % 2))
        kinds.append(_Kind(s, lambda: conifer(s, m, bark, tall, wide, rng, 0.2 if i % 3 == 1 else 0.06, snow)))
    span = w / ppm / 2
    for row, (away, count, base) in enumerate([(26, 84, 5.6), (17, 60, 4.7), (8, 34, 3.7)]):
        for k in range(count):
            x = (k + rng.uniform(-0.42, 0.42)) / (count - 1) * 2 * span * 1.04 - span * 1.04
            side = abs(x) / span
            if row == 2 and side < 0.4:
                continue
            tall = base * rng.uniform(0.78, 1.2) + 7.5 * side ** 2.2
            kinds[rng.integers(len(kinds))].stand(x, away + rng.uniform(-3, 3), 0, rng.uniform(0, 6), tall / 10)
    # brush along the front, and the shade in under the trees
    leaf = s.mat(BRUSH, 0.16, 0.2, bump=0.12)
    snows = snow or leaf
    for i in range(330):
        x, y = rng.uniform(-span * 1.02, span * 1.02), rng.uniform(1, 9)
        r = rng.uniform(0.2, 0.6)
        s.ball((x, y, r * 0.3), (r * 1.25, r, r * 0.72), snows if snowy and i % 3 else leaf, 0.3, i, detail=3)
    dark = s.mat(["0f1c16", "14261c", "1a3022"])
    s.box((0, 34, 0.0), (span * 2.2, 0.2, 2.2), dark)
    s.box((0, 15, -0.2), (span * 2.2, 40, 0.4), dark)
    return s.shot(tidy=2, crumbs=9)
