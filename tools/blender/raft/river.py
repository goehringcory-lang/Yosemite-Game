"""What stands in the Merced for the rafts to steer round: trees fallen in from
the banks, gravel bars that come up as the river drops, and the noses of the
bridge piers. Each is modelled for one snag of data/raft/river.json, to its own
length and width."""
from __future__ import annotations

import json
import math
import os

import numpy as np

import view
import studio
from mathutils import Vector
from studio import Mat, ball, box, fresh, rnd, rock, tube

RIVER = os.path.join(view.ROOT, "data", "raft", "river.json")
FLAT = view.FLAT
FOAM = [(244, 246, 238, 255), (191, 227, 220, 255), (127, 192, 189, 255)]
SHOAL = (150, 196, 176)

studio.draw.RAMPS.update({
    "needle": ["12302c", "1c4736", "2b613e", "417e46", "66a050", "98c468"],
    "dead": ["42231c", "663423", "8c4c2a", "b06c36", "ce9248", "e8ba70"],
    "aspen": ["1c4230", "2c6038", "468240", "6ca44c", "9cc45c", "d0e084"],
    "drift": ["4c4244", "6e6260", "918378", "b3a492", "d2c5ae", "ece2cc"],
    "gravel": ["55525c", "77736f", "99938c", "bab3a5", "d9d0bc", "f0e8d6"],
    "wetstone": ["35434e", "485a62", "5f7276", "7c8f8e", "9cb0a8", "c2d2c4"],
    "sand": ["8a6844", "ab875a", "c8a674", "dec390", "edd9ae", "f8ecce"],
})


def _river():
    with open(RIVER) as f:
        return json.load(f)


def snags():
    return {s["id"]: s for s in _river()["snags"]}


def _seed(name):
    return sum(ord(c) * (i + 3) for i, c in enumerate(name)) % 9973


def limb(p, q, r0, r1, mat, bend=0.0, seed=0, n=6, sides=10):
    """A tapering length of wood with a little bend in it."""
    p, q = Vector(p), Vector(q)
    d = q - p
    off = Vector((rnd(seed, 1) - 0.5, rnd(seed, 2) - 0.5, rnd(seed, 3) - 0.3)) * d.length * bend
    pts = [p + d * (i / n) + off * math.sin(math.pi * i / n) for i in range(n + 1)]
    tube(pts, [r0 + (r1 - r0) * i / n for i in range(n + 1)], mat, sides)
    return pts


def spray(tip, way, size, ramp, seed):
    """The end of a bough: a handful of needles or leaves lying over."""
    n = 9 if ramp == "aspen" else 11
    way = way.normalized()
    side = Vector((-way.y, way.x, 0))
    for i in range(n):
        t = rnd(seed, i, 1)
        s = (rnd(seed, i, 2) - 0.5) * 2
        c = tip + way * (t - 0.6) * size * 1.5 + side * s * size * (1.05 - 0.45 * t) + Vector((0, 0, (rnd(seed, i, 3) - 0.35) * size * 0.7))
        r = size * (0.34 + 0.2 * rnd(seed, i, 4))
        ball(c, (r * 1.15, r, r * 0.8), Mat(ramp, "leaf", gain=1.05 + 0.25 * rnd(seed, i, 5), scale=0.8), 9)


def fallen(name):
    """A tree fallen from the bank at "at" with its top out at "to": the river
    combs through its branches."""
    snag = snags()[name]
    seed = _seed(name)
    (ax, ay), (bx, by) = snag["at"], snag["to"]
    m = 36
    w, h = abs(bx - ax) + m * 2 + 10, abs(by - ay) + m * 2
    ox, oy = m + max(ax - bx, 0) - 4, m + max(ay - by, 0)
    fresh(seed)
    # the picture's px, down, as y away over the ground
    lay = lambda x, y, z=0.0: Vector((x, (h - y) / FLAT, z))  # noqa: E731
    p, q = lay(ox, oy), lay(ox + bx - ax, oy + by - ay)
    along = (q - p).normalized()
    side = Vector((along.y, -along.x, 0))
    if side.x > 0:
        side = -side                               # downstream
    pine = seed % 2 == 0
    green = "needle" if pine else "aspen"
    bark = Mat("bark", "bark", axis="x", gain=1.35, scale=0.9, spots=("leaf", 0.13, 5))
    root = p - along * 15
    foot, top = root + Vector((0, 0, 5.2)), q + along * 3 + Vector((0, 0, 1.2))
    limb(foot, top, 4.7, 1.6, bark, 0.03, seed, 12, 16)
    # the root plate, up on the bank: soil still in it
    ball(root - along * 1.2 + Vector((0, 0, 4.6)), (4.6, 4.8, 5.6), Mat("soil", "earth", gain=1.7), 16)
    for k in range(11):
        a = math.tau * k / 11 + rnd(seed, k, 9) * 0.4
        out = Vector((-along.y * math.cos(a), along.x * math.cos(a), math.sin(a))) * (7 + 4.5 * rnd(seed, k, 8))
        end = root - along * (3 + 3.4 * rnd(seed, k, 7)) + out + Vector((0, 0, 4.8))
        end.z = max(end.z, 0.4)
        limb(root + Vector((0, 0, 4.8)), end, 1.8, 0.55, Mat("bark", "bark", gain=1.9), 0.16, seed + k, 5, 7)

    def branches(which, count, longest):
        for k in range(count):
            t = 0.24 + 0.72 * (k + 0.5) / count + (rnd(seed, which, k) - 0.5) * 0.06
            base = foot + (top - foot) * (0.2 + 0.8 * t)
            back = 0.35 + 0.35 * rnd(seed, which, k, 2)
            way = (side * which * (1.0 - back) + along * back).normalized()
            reach = longest * (1.1 - 0.5 * t) * (0.75 + 0.4 * rnd(seed, which, k, 3))
            up = 0.34 * (rnd(seed, which, k, 4) - 0.25)
            end = base + way * reach + Vector((0, 0, up * reach))
            end.z = max(end.z, 0.6)
            limb(base, end, 1.25, 0.5, Mat("bark", "bark", gain=1.5), 0.12, seed + 20 * which + k, 5, 7)
            for j in range(3):
                u = 0.5 + 0.5 * (j + rnd(seed, which, k, 10 + j)) / 3
                fork = base + (end - base) * u
                off = way * 0.75 + along * (0.8 if j % 2 else -0.6)
                tip = fork + off * (3.6 + 3.4 * rnd(seed, which, k, 20 + j))
                tip.z = max(tip.z, 0.8)
                limb(fork, tip, 0.6, 0.35, Mat("bark", "bark", gain=1.6), 0, 0, 2, 5)
                if rnd(seed, which, k, 30 + j) < 0.8:
                    spray(tip, off, 3.3, green if rnd(seed, which, k, 40 + j) < 0.7 else "dead", seed + 100 * which + 10 * k + j)
            spray(end, way, 3.7, green if rnd(seed, which, k, 5) < 0.75 else "dead", seed + 7 * k + which)
    branches(-1, 4, 11)
    branches(1, 6, 18)
    spray(top + along * 3, along, 4.2, green, seed + 3)
    a = view.picture(w, h, samples=20).a
    wood = a[..., 3] > 0
    rng = np.random.default_rng(seed)

    def dash(x, y, n, c):
        for i in range(n):
            xx, yy = int(round(x)) + i, int(round(y))
            if 0 <= xx < w and 0 <= yy < h and not wood[yy, xx]:
                a[yy, xx] = FOAM[c]
    # white water against its upstream side, and streaks combed out below it
    pp, qq = np.array([ox, oy], float), np.array([ox + bx - ax, oy + by - ay], float)
    al = (qq - pp) / np.linalg.norm(qq - pp)
    sd = np.array([al[1], -al[0]])
    if sd[0] > 0:
        sd = -sd
    for k in range(18):
        t = k / 17.0
        c = pp + (qq - pp) * t - sd * (6.0 - 2.6 * t)
        dash(c[0] + rng.random() * 2, c[1] + rng.random() * 2 - 1, 2 + int(rng.random() * 3), 0 if rng.random() < 0.7 else 1)
    for k in range(16):
        c = pp + (qq - pp) * (0.1 + 0.9 * rng.random()) + sd * (10 + rng.random() * 20)
        dash(c[0], c[1], 3 + int(rng.random() * 6), 1 if rng.random() < 0.5 else 2)
    return a, (ox, oy)


def _noise(h, w, seed, sizes=((13, 0.16), (6, 0.09))):
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    out = np.zeros((h, w))
    for size, amount in sizes:
        g = rng.random((h // size + 3, w // size + 3))
        fy, fx = yy / size, xx / size
        iy, ix = fy.astype(int), fx.astype(int)
        ty, tx = fy - iy, fx - ix
        ty, tx = ty * ty * (3 - 2 * ty), tx * tx * (3 - 2 * tx)
        v = (g[iy, ix] * (1 - tx) + g[iy, ix + 1] * tx) * (1 - ty) + (g[iy + 1, ix] * (1 - tx) + g[iy + 1, ix + 1] * tx) * ty
        out += (v - 0.5) * 2 * amount
    return out


def bar(name):
    """A bar of gravel in midstream, the shape of its capsule: a low back of
    sand under cobbles, wet round its edge, on a pale shoal."""
    snag = snags()[name]
    seed = _seed(name)
    (ax, ay), (bx, by) = snag["at"], snag["to"]
    r = snag["r"] + 5
    x0, x1 = min(ax, bx), max(ax, bx)
    y0, y1 = min(ay, by), max(ay, by)
    m = 10
    w, h = int(x1 - x0 + r * 2 + m * 2), int(y1 - y0 + r * 2 * FLAT + m * 2)
    ox, oy = r + m + ax - x0, r * FLAT + m + ay - y0
    pa, pb = np.array([ox, oy]), np.array([ox + bx - ax, oy + by - ay])
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    d = np.array([pb[0] - pa[0], (pb[1] - pa[1]) / FLAT])
    ll = max(float(d @ d), 1e-6)
    px, py = xx - pa[0], (yy - pa[1]) / FLAT
    t = np.clip((px * d[0] + py * d[1]) / ll, 0, 1)
    dist = np.hypot(px - d[0] * t, py - d[1] * t) / r
    left, right = min(pa[0], pb[0]), max(pa[0], pb[0])
    # ragged round the edge, and thinner at the downstream tail
    k = dist + _noise(h, w, seed) + np.clip((left + 26 - xx) / 40.0, 0, 1) * 0.35
    fresh(seed)
    # its back, a couple of px out of the water where it's driest
    high = np.clip((0.62 - k) / 0.42, -0.4, 1.0)
    nx, ny = w // 2, h // 2

    def mound(u, v):
        x, y = u * (w - 1), (1 - v) * (h - 1)
        z = high[int(round(y)), int(round(x))]
        return x, (h - y) / FLAT, (2.8 * z ** 0.7 if z > 0 else z * 6 - 0.4)
    studio.sheet(mound, nx, ny, Mat("sand", "earth", gain=1.05, scale=0.7), 0)
    rng = np.random.default_rng(seed)
    for i in range(int((x1 - x0 + r * 2) * r / 9)):
        x, y = rng.random() * w, rng.random() * h
        v = k[int(y), int(x)]
        if v > 0.74 or (v < 0.3 and rng.random() < 0.5):
            continue
        big = 1.3 + rng.random() ** 2 * 3.4
        z = high[int(y), int(x)]
        wet = v > 0.55
        rock((x, (h - y) / FLAT, (2.8 * max(z, 0) ** 0.7) + big * 0.12), (big * 1.25, big * 1.05, big * 0.78),
             Mat("wetstone" if wet else "gravel", "stone", gain=(1.0 if wet else 1.12) * (0.88 + 0.26 * rng.random())), seed=i, rough=0.16)
    # a stick or two the spring left, and willow shoots
    for i in range(2):
        x = left + 10 + rng.random() * max(x1 - x0 - 20, 4)
        y = oy - 2 + rng.random() * 5
        if k[int(y), int(x)] < 0.45:
            limb((x, (h - y) / FLAT, 4.4), (x + 12 + rng.random() * 6, (h - y + 3 - rng.random() * 5) / FLAT, 3.6), 1.15, 0.6, Mat("drift", "grain", gain=1.05), 0.1, i, 5, 8)
    for i in range(6):
        x, y = left + rng.random() * (x1 - x0), oy - 3 + rng.random() * 6
        if k[int(y), int(x)] < 0.42:
            for j in range(5):
                lean = (rng.random() - 0.5) * 5
                tube([(x + j - 2, (h - y) / FLAT, 2.4), (x + j - 2 + lean * 0.4, (h - y) / FLAT, 5.4), (x + j - 2 + lean, (h - y) / FLAT, 7.6)], [0.7, 0.6, 0.3], Mat("aspen", "matte", gain=2.0), 5)
    a = view.picture(w, h, samples=16, outline=False, crease=1.6).a
    # what's under water shows pale through it, fading out
    dry = k < 0.6
    show = (a[..., 3] > 0) & (dry | _raised(a, k))
    a[~show] = 0
    under = ~show & (k < 0.98)
    fade = np.clip(1.0 - (k - 0.6) / 0.38, 0, 1)
    a[under] = np.dstack([np.full_like(k, SHOAL[0]), np.full_like(k, SHOAL[1]), np.full_like(k, SHOAL[2]), np.round(fade * 4) / 4 * 120]).astype(np.uint8)[under]
    # broken water at the head of it (upstream, east) and along the sides
    rim = (k > 0.58) & (k < 0.7)
    for y, x in zip(*np.nonzero(rim)):
        if rng.random() < (0.55 if x > right + r * 0.2 else 0.1):
            a[y, x] = FOAM[0] if rng.random() < 0.7 else FOAM[1]
    return a, (ox, oy)


def _raised(a, k):
    """Stones standing out of the shallows round the edge."""
    x, y, z, m = view.ground()
    stone = np.zeros(k.shape, bool)
    for i, mt in enumerate(studio.S.mats, 1):
        if mt.ramp in ("gravel", "wetstone", "drift", "aspen"):
            stone |= m == i
    return stone & (z > 0.2) & (k < 0.86)


def pier(name):
    """A bridge pier: courses of cut stone with a sharp nose upstream. Only its
    two ends are kept, where they stick out from under the deck."""
    snag = snags()[name]
    seed = _seed(name)
    ax, bx = snag["at"][0], snag["to"][0]
    x0, x1 = min(ax, bx), max(ax, bx)
    r = snag["r"]
    m = 14
    w, h = int(x1 - x0 + r * 2 + m * 2), int(r * 2 * FLAT + 22)
    ox, oy = r + m + ax - x0, h - r * FLAT - 6
    long = x1 - x0
    fresh(seed)
    y = (h - oy) / FLAT
    left = m + r

    def plan(grow=0.0):
        g = r + grow
        round_end = [(left + g * math.cos(t), y + g * math.sin(t)) for t in (math.pi / 2 + math.pi * i / 8 for i in range(9))]
        return round_end + [(left + long, y - g), (left + long + g * 1.1 + 3, y), (left + long, y + g)]
    for c in range(3):                              # courses, each a hair in from the last
        studio.slab(plan(0.35 - 0.25 * c), c * 2.7, 2.5, Mat("stone", "stone", gain=0.92 + 0.08 * c), 0.35)
        for i in range(int((long + 2 * r) / 9) + 1):
            xx = left - r + 4 + i * 9 + (c % 2) * 4.5
            if xx < left + long:
                box(xx, y - r - 0.6, c * 2.7, 0.7, 1, 2.5, Mat("stone", "matte", gain=0.25), 0)
    studio.slab(plan(0.8), 8.1, 1.7, Mat("stone", "stone", gain=1.15, scale=0.7), 0.5)
    a = view.picture(w, h, samples=24).a
    solid = a[..., 3] > 0
    rng = np.random.default_rng(seed)

    def dash(x, yy, n, c):
        for i in range(n):
            xx, y_ = int(round(x)) + i, int(round(yy))
            if 0 <= xx < w and 0 <= y_ < h and not solid[y_, xx]:
                a[y_, xx] = FOAM[c]
    nose = ox + (bx - ax if bx > ax else 0)
    for _ in range(18):
        t = rng.random()
        dash(nose + r * (0.2 + t), oy + (rng.random() - 0.35) * r * 2.4, 2 + int(3 * rng.random()), 0 if rng.random() < 0.7 else 1)
    for _ in range(12):
        dash(rng.random() * m, oy + (rng.random() - 0.4) * r * 2.2, 3 + int(rng.random() * 5), 1 if rng.random() < 0.5 else 2)
    return a, (ox, oy)


KINDS = {"log": fallen, "bar": bar, "pier": pier}


def _trim(a, ox, oy):
    rows = np.flatnonzero(a[..., 3].any(axis=1))
    cols = np.flatnonzero(a[..., 3].any(axis=0))
    return a[rows[0]:rows[-1] + 1, cols[0]:cols[-1] + 1], [round(float(ox - cols[0]), 1), round(float(oy - rows[0]), 1)]


def pictures(name):
    """One snag's pictures by file name, each cut to what's drawn, with where
    its "at" falls in it. A pier has two: its nose, and its _tail downstream."""
    snag = snags()[name]
    a, (ox, oy) = KINDS[snag["kind"]](name)
    if snag["kind"] != "pier":
        return {name: _trim(a, ox, oy)}
    x0, x1 = sorted((snag["at"][0], snag["to"][0]))
    deck = next(b["deck"] for b in _river()["bridges"] if b["deck"][0] < x1 and b["deck"][0] + b["deck"][2] > x0)
    left, right = (int(round(ox + x - snag["at"][0])) for x in (deck[0], deck[0] + deck[2]))
    nose, tail = a.copy(), a.copy()
    nose[:, :right] = 0
    tail[:, left:] = 0
    return {name: _trim(nose, ox, oy), name + "_tail": _trim(tail, ox, oy)}
