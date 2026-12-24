"""The ground the camp games are played on, modelled and lit in Blender: the
raked courts at Merced Lake and the corral at Glen Aulin."""

import math

import numpy as np

from pixel_scene import Scene, swell

PPM = 48.0
ELEV = 27.0
W = 960

# lower than the usual sun, so prints and furrows show
LOW_SUN = (-0.78, -0.2, 0.52)
SAND = ["7a6440", "a08656", "b99f6c", "c9b17c", "d9c493", "e8d8ae"]
DUFF = ["2c2016", "45321f", "5e4629", "775a34", "8f7043", "a98a58"]
NEEDLE = ["5a3a20", "74502a", "8f6a38", "a8844c"]
GRASS = ["1d3a24", "2c5530", "3f713a", "5a8e44", "82ac54"]
STONE = ["3e3c48", "5c5a64", "7e7a80", "9f9a9a", "bdb8ae", "d8d3c4"]
CONE = ["2a1b14", "47301f", "6b4829", "93683c"]
ROPE = ["7a6a4c", "a8956c", "cbbb92", "e6dab8", "f8f0d8"]
WOOD = ["3f2c1c", "664a2c", "8a6a44", "ae8c60", "cbab7e", "e6cda2"]
DUST = ["4a3724", "6a5238", "806648", "94795a", "aa9070", "c0a888"]
STRAW = ["8a6a2c", "b8923e", "dcb95c", "f0d684"]


class Yard:
    """[rows] of ground seen from a little above, its far edge at the top."""

    def __init__(self, rows, head, base, seed):
        self.s = Scene(W, rows + head, PPM, (W / 2, rows + head), ELEV, LOW_SUN)
        self.deep = rows / PPM / math.sin(math.radians(ELEV))
        self.xs = np.linspace(-10.4, 10.4, 1300)
        self.ys = np.linspace(-0.5, self.deep, 700)
        self.gx, self.gy = np.meshgrid(self.xs, self.ys)
        self.z = swell(self.xs, self.ys, 2.6, seed) * 0.05 + swell(self.xs, self.ys, 0.35, seed + 1) * 0.012
        self.z -= np.clip((self.gy - self.deep + 0.5) / 0.5, 0, 1) * 0.1
        self.rng = np.random.default_rng(seed)
        self.seed, self.rows, self.head, self.base = seed, rows, head, base

    def px(self, x, row):
        """Where the pixel ([x], [row] from the far edge) lies on the ground."""
        return (x - W / 2) / PPM, (self.rows - row) / PPM / math.sin(math.radians(ELEV))

    def at(self, x, y):
        i = int(np.clip(np.searchsorted(self.ys, y), 0, len(self.ys) - 1))
        j = int(np.clip(np.searchsorted(self.xs, x), 0, len(self.xs) - 1))
        return float(self.z[i, j])

    def press(self, x, y, turn, long, wide, deep):
        """Something treads here: a hollow with the ground pushed up round it."""
        r = long * 1.6
        i0, i1 = np.searchsorted(self.ys, (y - r, y + r))
        j0, j1 = np.searchsorted(self.xs, (x - r, x + r))
        dx, dy = self.gx[i0:i1, j0:j1] - x, self.gy[i0:i1, j0:j1] - y
        u = (dx * math.cos(turn) + dy * math.sin(turn)) / long * 2
        v = (-dx * math.sin(turn) + dy * math.cos(turn)) / wide * 2
        d = np.sqrt(u * u + v * v)
        self.z[i0:i1, j0:j1] += -deep * np.clip(1.25 - d, 0, 1) + deep * 0.5 * np.exp(-((d - 1.35) / 0.28) ** 2)

    def rope(self, points, mat, r=0.028):
        out = []
        for (x0, y0), (x1, y1) in zip(points, points[1:]):
            n = max(int(math.dist((x0, y0), (x1, y1)) / 0.12), 1)
            for k in range(n):
                t = k / n
                x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
                wob = 0.025 * math.sin(x * 2.3 + y * 1.7) + 0.012 * math.sin(x * 6.1 - y * 4.0)
                out.append((x + (wob if abs(y1 - y0) > abs(x1 - x0) else 0), y + (wob if abs(x1 - x0) >= abs(y1 - y0) else 0)))
        out.append(points[-1])
        self.s.tube([(x, y, self.at(x, y) + r * 0.7) for x, y in out], r, mat, sides=6)

    def tuft(self, mat, blades=22, tall=0.3):
        v, f = [], []
        for _ in range(blades):
            a, lean = self.rng.uniform(0, math.tau), self.rng.uniform(0.1, 0.75)
            h, w = tall * self.rng.uniform(0.5, 1.0), 0.013
            bx, by = self.rng.normal(0, 0.05, 2)
            dx, dy = math.cos(a), math.sin(a)
            n = len(v)
            v += [(bx - dy * w, by + dx * w, -0.02), (bx + dy * w, by - dx * w, -0.02),
                  (bx + dx * h * lean * 0.4 + dy * w, by + dy * h * lean * 0.4 - dx * w, h * 0.6),
                  (bx + dx * h * lean * 0.4 - dy * w, by + dy * h * lean * 0.4 + dx * w, h * 0.6),
                  (bx + dx * h * lean, by + dy * h * lean, h)]
            f += [[n, n + 1, n + 2, n + 3], [n + 3, n + 2, n + 4]]
        ob = self.s.mesh(v, f, mat)
        ob.location = (0, -60, 0)
        return ob

    def scatter(self, count, where):
        """[count] spots for which [where](x, y) says yes."""
        out = []
        for _ in range(count * 40):
            if len(out) == count:
                break
            x, y = self.rng.uniform(-10, 10), self.rng.uniform(0.1, self.deep - 0.15)
            if where(x, y):
                out.append((x, y))
        return out

    def litter(self, where, needles, cones, stones, tufts):
        s, rng = self.s, self.rng
        need, cone = s.mat(NEEDLE), s.mat(CONE)
        stone, grass = s.mat(STONE, 0.08, 0.1), s.mat(GRASS)
        v, f = [], []
        for x, y in self.scatter(needles, where):
            a, long = rng.uniform(0, math.pi), rng.uniform(0.07, 0.16)
            dx, dy, z = math.cos(a) * long, math.sin(a) * long, self.at(x, y) + 0.012
            n = len(v)
            v += [(x - dx, y - dy, z), (x + dx, y + dy, z), (x + dx, y + dy + 0.022, z + 0.012), (x - dx, y - dy + 0.022, z + 0.012)]
            f.append([n, n + 1, n + 2, n + 3])
        s.mesh(v, f, need)
        for x, y in self.scatter(cones, where):
            s.ball((x, y, self.at(x, y) + 0.04), (0.085, 0.05, 0.05), cone, detail=2, turn=(0, 0, rng.uniform(0, 3)))
        for i, (x, y) in enumerate(self.scatter(stones, where)):
            r = rng.uniform(0.05, 0.13) if i % 5 else rng.uniform(0.18, 0.3)
            s.ball((x, y, self.at(x, y) + r * 0.2), (r, r * 0.85, r * 0.65), stone, 0.35, i, turn=(0, 0, rng.uniform(0, 3)))
        kinds = [self.tuft(grass) for _ in range(5)]
        for i, (x, y) in enumerate(self.scatter(tufts, where)):
            s.copy(kinds[i % 5], (x, y, self.at(x, y)), rng.uniform(0, 6), rng.uniform(0.6, 1.25))


def court(rows, far, near, lines, seed, tread):
    """A yard of raked granite sand between ropes, in the duff under the
    pines. [far] and [near] are its ends at the top and bottom row, [lines]
    the ropes, all in the picture's pixels, and [tread] says how trodden a
    spot is (0..1)."""
    y = Yard(rows, 0, None, seed)
    s = y.s
    t = np.clip((y.deep - y.gy) / y.deep, 0, 1)
    left = (far[0] + (near[0] - far[0]) * t - W / 2) / PPM
    right = (far[1] + (near[1] - far[1]) * t - W / 2) / PPM
    rag = swell(y.xs, y.ys, 0.7, seed + 5) * 0.2
    inside = np.minimum(y.gx - left, right - y.gx) + rag
    top = y.deep - y.gy - 0.12 + rag * 0.5
    inside = np.minimum(inside, top)
    sand = inside > 0
    # the raked sand lies lower than the woods floor, which crumbles in
    y.z += np.where(sand, 0.0, 0.05) + np.exp(-(inside / 0.12) ** 2) * 0.03
    furrow = np.sin((y.gy + swell(y.xs, y.ys, 3.0, seed + 6) * 0.25) / 0.27 * math.tau)
    raked = np.clip(swell(y.xs, y.ys, 1.8, seed + 7) * 2.0 + 0.7, 0, 1) * np.clip(inside / 0.3, 0, 1)
    y.z += furrow * 0.011 * raked
    for _ in range(420):
        x, yy = y.rng.uniform(-9, 9), y.rng.uniform(0.2, y.deep - 0.3)
        i, j = np.searchsorted(y.ys, yy), np.searchsorted(y.xs, x)
        if inside[i, j] < 0.15 or y.rng.random() > tread(x, yy / y.deep):
            continue
        a = y.rng.uniform(-0.6, 0.6)
        y.press(x, yy, a, 0.34, 0.16, 0.055)
        if y.rng.random() < 0.6:
            y.press(x + 0.42 * math.cos(a), yy + 0.17, a, 0.34, 0.16, 0.055)
    m_sand = s.mat(SAND, 0.5, 0.06, (2.5, 1, 1))
    m_duff = s.mat(DUFF, 0.16, 0.22, (1.6, 1, 1), 0.02)
    s.field(y.xs, y.ys, y.z, [m_sand, m_duff], np.where(sand, 0, 1))
    rope = s.mat(ROPE, 0.05, 0.12)
    peg = s.mat(WOOD)
    for a, b in lines:
        p, q = y.px(*a), y.px(*b)
        y.rope([p, q], rope)
        for x, yy in (p, q):
            s.tube([(x, yy, 0.0), (x, yy, 0.13)], 0.035, peg, 6)

    def off(x, yy):
        return inside[np.searchsorted(y.ys, yy), np.searchsorted(y.xs, x)] < -0.12

    y.litter(off, 1500, 26, 22, 34)
    return s.shot(tidy=2)


def volleyball():
    """The court (VolleyballRally.LEFT_X..RIGHT_X), from row 484 down."""
    rows, l, r = 56, 112, 848
    top, near = 6, rows - 11
    lines = [((l + 4, top), (r - 4, top)), ((l + 4, top), (l - 16, near)), ((r - 4, top), (r + 16, near)), ((l - 16, near), (r + 16, near))]
    # most trodden about the middle of each side
    return court(rows, (92, 868), (60, 900), lines, 21, lambda x, t: 0.35 + 0.5 * math.exp(-((abs(x) - 3.4) / 2.2) ** 2))


def ultimate():
    """The field (UltimateGame.FIELD_L..FIELD_R and its end zones), from row
    336 down."""
    rows, far, near = 204, 12, 168
    l, r, end = 40, 920, 104
    lines = [((l, far), (r, far)), ((l - 16, near), (r + 16, near))]
    lines += [((x, far), (x + (-16 if x < W / 2 else 16), near)) for x in (l, l + end, r - end, r)]
    return court(rows, (36, 924), (8, 952), lines, 27, lambda x, t: 0.8)


def corral():
    """The trodden dust at Glen Aulin, hoofprints and straw, and the peeled
    pole hitch rail along the back."""
    rows, head = 112, 46
    y = Yard(rows, head, None, 33)
    s = y.s
    for _ in range(520):
        x, yy = y.rng.uniform(-10, 10), y.rng.uniform(0.0, y.deep)
        y.press(x, yy, y.rng.uniform(-0.4, 0.4), 0.2, 0.17, 0.05)
    m = s.mat(DUST, 0.35, 0.09, (2.2, 1, 1), 0.008)
    s.field(y.xs, y.ys, y.z, m)
    everywhere = lambda x, yy: True
    straw, stone = s.mat(STRAW), s.mat(STONE, 0.08, 0.1)
    v, f = [], []
    for x, yy in y.scatter(620, lambda x, yy: math.sin(x * 1.3) + math.sin(x * 0.7 + yy) > -0.2):
        a, long = y.rng.uniform(0, math.pi), y.rng.uniform(0.06, 0.16)
        dx, dy, z = math.cos(a) * long, math.sin(a) * long, y.at(x, yy) + 0.02
        n = len(v)
        v += [(x - dx, yy - dy, z), (x + dx, yy + dy, z), (x + dx, yy + dy + 0.02, z + 0.016), (x - dx, yy - dy + 0.02, z + 0.016)]
        f.append([n, n + 1, n + 2, n + 3])
    s.mesh(v, f, straw)
    for i, (x, yy) in enumerate(y.scatter(46, everywhere)):
        r = y.rng.uniform(0.03, 0.08)
        s.ball((x, yy, y.at(x, yy) + r * 0.2), (r, r * 0.85, r * 0.7), stone, 0.35, i, detail=2)
    wood = s.mat(WOOD, 0.09, 0.13, (6, 1, 1), 0.006)
    post = s.mat(WOOD, 0.09, 0.13, (1, 1, 7), 0.006)
    back = y.deep - 0.42
    for x in (50, 268, 486, 704, 920):
        px = (x - W / 2) / PPM
        s.tube([(px, back, -0.1), (px + 0.01, back, 0.5), (px, back, 1.12)], [0.15, 0.135, 0.13], post, 12)
        for k in range(4):
            s.ball((px + y.rng.uniform(-0.1, 0.1), back - 0.12, 0.2 + k * 0.22), (0.025, 0.02, 0.02), s.mat(["2a1b14", "3f2c1c"]) if k == 0 else wood, detail=1)
    pts = [(x, back - 0.17, 0.80 + 0.02 * math.sin(x * 1.1) + 0.008 * math.sin(x * 5)) for x in np.linspace(-9.3, 9.3, 60)]
    s.tube(pts, [0.10 + 0.012 * math.sin(i * 0.9) for i in range(60)], wood, 12)
    rope = s.mat(ROPE, 0.04, 0.12)
    for x in (50, 268, 486, 704, 920):
        px = (x - W / 2) / PPM
        for k in range(3):
            s.tube([(px - 0.17 + k * 0.05, back - 0.32, 0.98 - k * 0.02), (px - 0.02 + k * 0.05, back - 0.34, 0.80), (px + 0.14 + k * 0.03, back - 0.32, 0.64)], 0.02, rope, 5)
    return s.shot(tidy=2)
