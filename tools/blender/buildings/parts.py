"""The buildings' parts (see tools/art32/buildings32/fine.py) as solid things:
split shingles, squared logs with chinking, fitted stone, sashes set back in
their frames, canvas that sags between its seams.

Same names and arguments as fine.py's, in the same cells, so every door and
window stays where it was. `install()` puts them in place of fine.py's.
"""
from __future__ import annotations

import math

import numpy as np

import solid  # noqa: F401  (finds kit and fine)
from solid import Solid
import fine
import kit as T

h2 = T.h2
INK = T.INK
SLOPE = 1.05                    # how much a roof runs back for each row it climbs
PORCH = 11.0


def rnd(a, b, seed, k=1.0):
    """-k..k, always the same for a spot."""
    return (h2(a, b, seed) * 2 - 1) * k


def top_of(ramp):
    return len(T.RAMPS[ramp]) - 1


# ================================================================== roofs
class Plane:
    """A roof's slope: how far out it is at each row."""

    def __init__(self, x0, x1, y0, y1, inset, p, run=SLOPE):
        self.x0, self.x1, self.y0, self.y1, self.inset, self.p, self.run = x0, x1, y0, y1, inset, p, run

    def at(self, y):
        return self.p - (self.y1 - y) * self.run

    def depth(self, x, y):
        return self.at(y)

    def sides(self, y):
        k = min(max((self.y1 - y) / max(1, self.y1 - self.y0), 0), 1) * self.inset
        return self.x0 + k, self.x1 - k


def shingles(cv, plane, ramp, seed, course=6, tile=8, lift=1.7, moss=0.0):
    """Split shingles in overlapping courses, no two quite alike."""
    y1 = plane.y1
    row = 0
    while y1 - row * course > plane.y0 + 1:
        foot = y1 - row * course
        head = max(foot - course - 2, plane.y0)
        lo, hi = plane.sides(head), plane.sides(foot)
        x = min(lo[0], hi[0]) - int(h2(row, 1, seed) * tile)
        i = 0
        while x < max(lo[1], hi[1]):
            w = max(4, round(tile * (0.7 + 0.7 * h2(i, row, seed))))
            slip = round(rnd(i, row, seed + 3, 0.8)) if row else 0
            f = foot - slip
            (a0, b0), (a1, b1) = plane.sides(head), plane.sides(f)
            l0, r0, l1, r1 = max(x, a0), min(x + w - 0.7, b0), max(x, a1), min(x + w - 0.7, b1)
            if r1 - l1 > 0.8:
                if r0 < l0:
                    l0 = r0 = min(max((l0 + r0) / 2, a0), b0)
                up = lift * (0.75 + 0.5 * h2(i, row, seed + 5))
                n = h2(i, row, seed + 7)
                tone = 1.65 + (-0.5 if n < 0.16 else 0.0 if n < 0.8 else 0.5)
                lean = rnd(i, row, seed + 9, 0.35)
                a, b = plane.depth(l0, head) + 0.2, plane.depth(r0, head) + 0.2
                c, d = plane.depth(r1, f) + up + lean, plane.depth(l1, f) + up - lean
                cv.sheet([(l0, head, a), (r0, head, b), (r1, f, c), (l1, f, d)], (ramp, tone), thick=up)
                # the dark line where it goes in under the course above
                k = (foot - course + 1.3 - head) / max(f - head, 1)
                if 0 < k < 1:
                    m = lambda u, v, k=k: u + (v - u) * k
                    cv.sheet([(l0, head, a + 0.12), (r0, head, b + 0.12), (m(r0, r1), m(head, f), m(b, c) + 0.12),
                              (m(l0, l1), m(head, f), m(a, d) + 0.12)], (ramp, tone - 1.3), thick=0.1)
            x += w
            i += 1
        row += 1


class Facet:
    """One face of a hipped or pointed roof. `left(y)` and `right(y)` give the
    (x, p) of its two edges at a row, so it can turn away and flare."""

    def __init__(self, y0, y1, left, right):
        self.y0, self.y1, self.left, self.right = y0, y1, left, right
        self.x0, self.x1 = left(y1)[0], right(y1)[0]

    def sides(self, y):
        return self.left(y)[0], self.right(y)[0]

    def depth(self, x, y):
        (a, p), (b, q) = self.left(y), self.right(y)
        return p + (q - p) * (min(max(x, a), b) - a) / max(b - a, 0.5)

    def lay(self, cv, ramp, seed, course=6, tile=8, lift=1.7, snow=True):
        n = max(2, int((self.y1 - self.y0) / 4))
        ys = [self.y0 + (self.y1 - self.y0) * k / n for k in range(n + 1)]
        for a, b in zip(ys, ys[1:]):
            c = [(*self.left(a), a), (*self.right(a), a), (*self.right(b), b), (*self.left(b), b)]
            cv.sheet([(x, y, p) for x, p, y in c], (ramp, 1), thick=2)
            if snow:
                cv.sheet([(x, y + (2 if y == self.y1 else 0), p + 3.4) for x, p, y in c], ("snow", 2.5), thick=3, snow=True)
        for y in range(int(self.y0), int(self.y1)):
            a, b = self.sides(y)
            cv.cover(a, y, max(b - a, 1), 1, max(self.left(y)[1], self.right(y)[1]) + 1.5)
        shingles(cv, self, ramp, seed, course, tile, lift)


def slab(cv, plane, ramp, thick=2.0):
    """The roof deck: what the shingles lie on, and what shades the wall."""
    (a0, b0), (a1, b1) = plane.sides(plane.y0), plane.sides(plane.y1)
    cv.sheet([(a0, plane.y0, plane.at(plane.y0)), (b0, plane.y0, plane.at(plane.y0)),
              (b1, plane.y1, plane.at(plane.y1)), (a1, plane.y1, plane.at(plane.y1))], (ramp, 1), thick=thick)
    for y in range(int(plane.y0), int(plane.y1) + 1):
        a, b = plane.sides(y)
        cv.cover(a, y, b - a, 1, plane.at(y) + 1.5)


def blanket(cv, plane, seed, deep=3.4, lip=True):
    """Snow on a slope: thick, soft, hanging a little over the eave."""
    y1 = plane.y1 + (2 if lip else 0)

    def depth(X, Y):
        k = ((plane.y1 - Y).clip(0) / max(1, plane.y1 - plane.y0)).clip(0, 1) * plane.inset
        side = np.minimum(X - plane.x0 - k, plane.x1 - k - X)
        soft = np.sin(X * 0.13 + Y * 0.05 + seed) * 0.9 + np.sin(X * 0.043 + Y * 0.11 + seed * 2) * 1.3 + np.sin(Y * 0.31 + np.sin(X * 0.05) * 2) * 1.1
        full = deep + 1.6 + soft
        edge = np.clip(0.72 + side / 12.0, 0.72, 1) * np.clip((Y - plane.y0 + 1.5) / 3.0, 0.5, 1) ** 0.5
        foot = np.clip((y1 - Y) / 3.5, 0, 1) ** 0.5
        return plane.p - (plane.y1 - np.minimum(Y, plane.y1)) * plane.run + 1.6 + full * edge * (0.25 + 0.75 * foot)
    cv.cloth(plane.x0 - 0.5, plane.x1 + 0.5, plane.y0 - 1, y1, depth, ("snow", 2.5), edges=lambda y: (plane.sides(y)[0] - 0.6, plane.sides(y)[1] + 0.6), step=1.2, snow=True)
    # its lip, and what hangs from it
    if lip:
        a, b = plane.sides(plane.y1)
        x = a + 2
        i = 0
        while x < b - 3:
            w = 5 + h2(i, 1, seed) * 9
            cv.lump(x + w / 2, y1 - 0.5, plane.p + 2.4, w * 0.62, 2.1, ("snow", 3), snow=True)
            if h2(i, 2, seed) < 0.55:
                ln = 2.5 + h2(i, 3, seed) * 4.5
                q = [(x + w / 2 - 1, y1, plane.p + 2.6), (x + w / 2 + 1, y1, plane.p + 2.6), (x + w / 2, y1, plane.p + 1),
                     (x + w / 2, y1 + ln, plane.p + 2)]
                cv.add(q, [[0, 3, 1], [1, 3, 2], [2, 3, 0]], "snow", 2.5, snow=True)
            x += w
            i += 1


def ridge_cap(cv, plane, ramp, seed, w=9):
    a, b = plane.sides(plane.y0)
    x, i = a, 0
    while x < b - 1:
        ww = min(w, b - x)
        t = 3 + rnd(i, 5, seed, 0.5)
        cv.block(x, plane.y0, ww - 0.4, 3.4, plane.at(plane.y0) + 2.6 + (i % 2) * 0.5, (ramp, min(t, top_of(ramp))), deep=5, cut=1.0)
        x += ww
        i += 1


def hip_caps(cv, plane, ramp, seed, course=6):
    """Short boards lapped up each hip."""
    for side in (0, 1):
        y = plane.y1
        i = 0
        while y > plane.y0 + 2:
            up = max(y - course, plane.y0)
            xa, xb = plane.sides(y)[side], plane.sides(up)[side]
            s = 1 if side == 0 else -1
            w = 3.2
            pa, pb = plane.at(y) + 2.9, plane.at(up) + 1.9
            q = [(xb, up, pb), (xb + s * w, up, pb), (xa + s * w, y, pa), (xa, y, pa)]
            if side:
                q = [q[1], q[0], q[3], q[2]]
            cv.sheet(q, (ramp, 2.4 + rnd(i, side, seed, 0.5)), thick=2.0)
            y -= course
            i += 1


def weather(cv, plane, seed, streaks=True):
    """What years do to a roof: darker runs below the ridge, needles caught."""
    w = plane.x1 - plane.x0
    if streaks:
        for i in range(int(w // 26)):
            x = plane.x0 + h2(i, 31, seed) * w
            y = plane.y0 + 5 + h2(i, 32, seed) * (plane.y1 - plane.y0) * 0.5
            n = 8 + h2(i, 33, seed) * 18
            a, b = plane.sides(y)
            if a + 4 < x < b - 8:
                cv.mark(x, y, 2 + h2(i, 34, seed) * 4, min(n, plane.y1 - y), -0.5)


def roof(cv, x0, x1, ridge, eave, ramp, seed, slope=3, plain=False):
    X0, X1, top, bot = x0 * 2, x1 * 2 + 2, ridge * 2, eave * 2 + 2
    plane = Plane(X0, X1, top, bot, (bot - top) / slope, cv.eave_p)
    slab(cv, plane, ramp)
    if plain:
        tin(cv, plane, ramp, seed)
    else:
        shingles(cv, plane, ramp, seed)
        hip_caps(cv, plane, ramp, seed)
        weather(cv, plane, seed)
    ridge_cap(cv, plane, ramp, seed, 9 if not plain else 40)
    cv.roofs.append(plane)
    blanket(cv, plane, seed)


def tin(cv, plane, ramp, seed):
    """Standing-seam metal, each pan a little oil-canned, some rust."""
    pan, i = 10, 0
    x = plane.x0
    while x < plane.x1:
        w = min(pan, plane.x1 - x)
        (a0, b0), (a1, b1) = plane.sides(plane.y0), plane.sides(plane.y1)
        q = lambda X, Y, up: (min(max(X, a0 if Y == plane.y0 else a1), b0 if Y == plane.y0 else b1), Y, plane.at(Y) + up)
        t = 2.6 + rnd(i, 1, seed, 0.45)
        lean = rnd(i, 2, seed, 0.5)
        cv.sheet([q(x, plane.y0, 0.6), q(x + w, plane.y0, 0.6 + lean), q(x + w, plane.y1, 0.6 + lean), q(x, plane.y1, 0.6)], (ramp, t), thick=1)
        cv.sheet([q(x, plane.y0, 2.2), q(x + 1.2, plane.y0, 2.2), q(x + 1.2, plane.y1, 2.2), q(x, plane.y1, 2.2)], (ramp, 3), thick=2)
        x += pan
        i += 1
    hip_caps(cv, plane, ramp, seed, course=18)


def _course(cv, ramp, x0, x1, y, eave_y, seed, course=6, tile=8):
    """Painters that lay a roof row by row: the whole course at its foot."""
    if (eave_y - y) % course == 0:
        plane = Plane(x0, x1 + 1, y - course, y + 1, 0, cv.eave_p - (eave_y - y) * SLOPE)
        shingles(cv, plane, ramp, seed + y, course, tile)


def moss(cv, spots, x0, x1, y0, y1, seed):
    """Cushions of moss sitting in the courses."""
    for i in range(spots):
        cx = (x0 + h2(i, 1, seed) * (x1 - x0)) * 2
        cy = (y0 + h2(i, 2, seed) * (y1 - y0)) * 2
        for k in range(4 + int(h2(i, 3, seed) * 5)):
            x, y = cx + rnd(i, 10 + k, seed, 8), cy + rnd(i, 30 + k, seed, 3)
            if 0 <= x < cv.W and 0 <= y < cv.H:
                p = float(cv.D[int(y), int(x)])
                cv.lump(x, y, p, 2.4 + h2(i, 50 + k, seed) * 2.6, 1.4 + h2(i, 60 + k, seed), ("leaf", 1 + (k % 3 == 0)), deep=1.8)


def canvas_roof(cv, x0, x1, ridge, eave, ramp="canvas", inset=6, panel=9, bow=True):
    """Heavy canvas over a ridge pole and rafters: it sags between them."""
    X0, X1, top, bot = x0 * 2, x1 * 2 + 2, ridge * 2, eave * 2 + 2
    plane = Plane(X0, X1, top, bot, inset * 2, cv.eave_p)
    pw = panel * 2
    seed = X1 * 7 + bot
    n = max(1, round((X1 - X0) / pw))
    pw = (X1 - X0) / n

    def depth(X, Y):
        k = (Y - top) / (bot - top)
        a = X0 + (1 - k) * plane.inset
        b = X1 - (1 - k) * plane.inset
        u = (X - a) / np.maximum(b - a, 1) * n
        f = u - np.floor(u)
        sag = np.sin(f * math.pi) ** 0.8
        droop = np.sin(k * math.pi) * 2.2                # the slack between ridge and eave
        pull = np.sin(X * 0.31 + seed) * 0.35 * k + np.sin(X * 0.17 + Y * 0.12 + seed) * 0.4
        crease = np.exp(-((f - 0.5 - 0.25 * np.sin(seed + np.floor(u) * 2.1)) * 6) ** 2) * k * 0.9
        return plane.p - (bot - Y) * plane.run + 1.8 - sag * (0.6 + 1.5 * k) - droop + pull + crease

    def seam(x, y):
        a, b = plane.sides(y)
        u = (x - a) / max(b - a, 1) * n
        f = abs(u - round(u)) * pw
        return -0.7 if f < 0.8 else 0.0
    slab(cv, Plane(X0 + 1, X1 - 1, top + 1, bot - 1, inset * 2, plane.p - 4), ramp)
    cv.cloth(X0, X1, top, bot, depth, (ramp, 2.6), edges=plane.sides, step=1.0, thick=1.5, tone=seam)
    # the ridge pole under the cloth, and water stains toward the foot
    a, b = plane.sides(top)
    cv.rod(a, top + 1.6, b, top + 1.6, 1.9, plane.at(top) + 0.4, (ramp, 2.6))
    for i in range(int((X1 - X0) // 30)):
        x = X0 + 6 + h2(i, 3, seed) * (X1 - X0 - 18)
        cv.mark(x, bot - 6 - h2(i, 4, seed) * 7, 3 + h2(i, 5, seed) * 6, 5, -0.5)
    cv.roofs.append(plane)
    blanket(cv, plane, seed, deep=8)                 # over a sewn patch


def canvas_wall(cv, x, y, w, h, ramp="canvas", panel=9):
    X, Y, W, H, pw = x * 2, y * 2, w * 2, h * 2, panel * 2
    n = max(1, round(W / pw))
    pw = W / n
    seed = W * 3 + X

    def depth(XX, YY):
        u = (XX - X) / pw
        f = u - np.floor(u)
        k = (YY - Y) / H
        fold = np.sin(f * math.pi) ** 0.7 * (0.5 + 1.1 * k)
        slack = np.sin(XX * 0.42 + np.sin(YY * 0.1) * 1.2 + seed) * 0.45 * (0.3 + k) + np.sin(XX * 0.13 + YY * 0.21 + seed) * 0.35
        return cv.p + 0.6 + fold + slack
    cv.cloth(X, X + W, Y, Y + H, depth, (ramp, 2.7), step=1.0,
             tone=lambda a, b: -0.7 if abs((a - X) / pw - round((a - X) / pw)) * pw < 0.8 else 0.0)
    for i in range(int(W // 24)):                       # splashed dirt along the foot
        a = X + h2(i, 1, seed) * (W - 10)
        cv.mark(a, Y + H - 3 - h2(i, 2, seed) * 3, 5 + h2(i, 3, seed) * 7, 6, -0.5)


def eave_trim(cv, x0, x1, y, trim, rafters=True):
    """The board along the eave, and rafter tails under it."""
    X, W, Y = x0 * 2, (x1 - x0 + 1) * 2, y * 2
    p = cv.eave_p
    if rafters:
        for x in range(X + 8, X + W - 8, 12):
            cv.block(x, Y + 2, 4, 4.5, p - 0.6, (trim, 2.2), deep=p + 6, cut=0.7)
    cv.block(X, Y, W, 3.4, p + 0.4, (trim, 2.8), deep=2.5, cut=0.8)


def chimney(cv, cx, top, bottom, w=10, ramp="stone", seed=0):
    """Rubble stone, a slab cap, a clay pot black with soot."""
    x = cx - w // 2
    cv.smoke = (cx, top)
    X, Y, W, H = x * 2, (top + 3) * 2, w * 2, (bottom - top - 2) * 2
    p = float(cv.D[min(int(Y + H - 1), cv.H - 1), min(max(X + W // 2, 0), cv.W - 1)]) + 1.5
    old, cv.p = cv.p, p
    _masonry(cv, X, Y, W, H, seed, ramp, course=7, light=0, deep=W * 0.8)
    cv.p = old
    cv.block(X - 1, Y + H - 3, W + 2, 3, p + 2.2, ("iron", 1.6), deep=6)     # flashing
    cy = top * 2
    cv.rod(X + W / 2, cy + 1, X + W / 2, cy - 2, W * 0.28, p - 2, ("cedar", 1.2), n=12)
    cv.block(X - 4, cy + 1, W + 8, 5.4, p + 3.5, (ramp, 3.4), deep=9, cut=1.2, tilt=(0.3, 0))
    cv.mark(X, Y, W, 4, -0.5)
    cv.block(X - 4, cy, W + 8, 3.0, p + 4.0, ("snow", 3), deep=9, cut=1.3, snow=True)


def stovepipe(cv, cx, top, bottom):
    cv.smoke = (cx, top)
    X, Y, B = cx * 2 + 1, top * 2, (bottom + 1) * 2
    p = float(cv.D[min(B - 1, cv.H - 1), min(X, cv.W - 1)]) + 1
    cv.rod(X, Y + 4, X, B, 3.6, p, ("iron", 2.2), n=16)
    for y in range(Y + 11, B - 3, 9):
        cv.rod(X, y, X, y + 1.4, 4.1, p, ("iron", 2.6), n=16)
    cv.rod(X, Y + 5.5, X, Y + 1, 6.4, p, ("iron", 2.6), r1=1.0, n=16)
    cv.rod(X, B - 2, X, B, 6, p, ("iron", 2.0), n=16)
    cv.rod(X, Y + 3, X, Y, 6.6, p, ("snow", 3), r1=2, n=16) if False else None


def gable(cv, cx, base, height, roof_ramp, wall, trim, seed, window=True, run=1, lit=False):
    """A gable facing you, its little roof running back into the big one."""
    X, Y0, H = cx * 2 + 1, (base - height + 1) * 2, height * 2
    foot = Y0 + H
    p = cv.eave_p + 1.5
    half = H * run
    core = max(half - 7 * max(1, run * 0.8), 1)
    # the boarded triangle, a plank at a time
    x = -core
    i = 0
    while x < core:
        w = min(4.6, core - x)
        ya, yb = foot - (core - abs(x)) / run, foot - (core - abs(x + w)) / run
        pp = p + rnd(i, 3, seed, 0.25)
        cv.sheet([(X + x, ya, pp), (X + x + w - 0.6, yb, pp), (X + x + w - 0.6, foot, pp), (X + x, foot, pp)],
                 (wall, 2 + rnd(i, 7, seed, 0.6)), thick=3)
        x += w
        i += 1
    cv.sheet([(X, Y0 + 5, p - 1), (X, Y0 + 5, p - 1), (X + core, foot, p - 1), (X - core, foot, p - 1)], (wall, 0.5), thick=1)
    for y in range(Y0, foot):
        hw = (y - Y0) * run + run
        cv.cover(X - hw, y, hw * 2, 1, p)
    # its roof: two slopes seen edge on, bargeboards, and shingle butts
    back = 34
    for s in (-1, 1):
        for lift, thick, out, ramp, t in ((0, 3.4, 5, trim, 3), (-3.6, 3.0, 6.2, roof_ramp, 2.3)):
            a = spot3(X, Y0 + 3.6 + lift, p + out)
            b = spot3(X + s * half, Y0 + 3.6 + lift + H, p + out)
            pts = [a, b, (b[0], b[1], b[2] - thick), (a[0], a[1], a[2] - thick)]
            pts += [(q[0], q[1] + back, q[2]) for q in pts]
            faces = [[0, 1, 2, 3], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]]
            if s > 0:
                faces = [f[::-1] for f in faces]
            cv.add(pts, faces, ramp, t, world=True)
        n = int(H // 5)
        for k in range(n):                              # shingle ends along the verge
            y = Y0 + k * H / n
            u = (k + 0.5) / n
            cv.block(X + s * half * u - 3, y - 0.4, 6, 3.2, p + 6.6 + (k % 2) * 0.4, (roof_ramp, 2.2 + rnd(k, s, seed, 0.6)), deep=5, cut=0.8, cover=False)
        # snow on the slope
        a = spot3(X, Y0 - 1.2, p + 8.5)
        b = spot3(X + s * (half + 2), Y0 - 1.2 + H, p + 8.5)
        pts = [a, b, (b[0], b[1], b[2] - 5.2), (a[0], a[1], a[2] - 5.2)] + [(q[0], q[1] + back, q[2] + 1) for q in (a, b, (b[0], b[1], b[2] - 3), (a[0], a[1], a[2] - 3))]
        faces = [[0, 1, 2, 3], [0, 4, 5, 1], [1, 5, 6, 2], [3, 7, 4, 0]]
        cv.add(pts, [f[::-1] for f in faces] if s > 0 else faces, "snow", 2.8, snow=True, world=True)
    cv.block(X - core, foot - 3, core * 2, 3, p + 2, (trim, 2.6), deep=3)
    if window and height * run >= 14:
        wy = base - 7 if run == 1 else base - max(8, height // 2 + 3)
        old, cv.p = cv.p, p + 1
        pane(cv, cx - 3, wy, 7, 6, trim, lit)
        cv.p = old
    for y in range(Y0, foot):                           # painters ask how far out it is
        hw = (y - Y0) * run + run
        for a, b, q in ((X - hw, X + hw, p), (X - hw, X - hw + 8, p + 7.4), (X + hw - 8, X + hw, p + 7.4)):
            s = slice(max(int(a), 0), max(int(b), 0))
            cv.D[y, s] = np.maximum(cv.D[y, s], q)


spot3 = solid.spot


# ================================================================== walls
def stand(cv, X, Y, W, H):
    """What a wall stands on: the building's front, or what is there already."""
    s = cv.D[max(int(Y), 0):max(int(Y + H), 1), max(int(X), 0):max(int(X + W), 1)]
    return max(cv.p, float(np.median(s)) if s.size else 0.0)


def boards(cv, x, y, w, h, ramp, seed, plank=5):
    X, Y, W, H, pw = x * 2, y * 2, w * 2, h * 2, plank * 2 - 1
    at = stand(cv, X, Y, W, H)
    cv.block(X, Y, W, H, at - 0.8, (ramp, 0.2), deep=2, cut=0)
    px, p = X, 0
    while px < X + W:
        pwid = min(pw + round(rnd(p, 3, seed, 1.4)), X + W - px)
        n = h2(p, 7, seed)
        t = 2 + (0.8 if n > 0.88 else -0.7 if n < 0.14 else rnd(p, 9, seed, 0.45)) + (0.5 if ramp == "cream" else 0)
        cv.block(px, Y, pwid - 0.9, H, at + 1 + rnd(p, 5, seed, 0.45), (ramp, t), deep=2, cut=0.7, tilt=(rnd(p, 6, seed, 0.5), 0))
        for k in range(1 + H // 16):                    # grain, knots, a nail
            gy = Y + 2 + h2(p, 20 + k, seed) * max(1, H - 12)
            cv.mark(px + 2 + h2(p, 40 + k, seed) * max(1, pwid - 5), gy, 1, 4 + h2(p, k, seed + 2) * 8, -0.6)
        if h2(p, 11, seed) < 0.3 and H > 14:
            cv.mark(px + 3, Y + 6 + h2(p, 12, seed) * (H - 12), 2, 2, -1.2)
        cv.mark(px, Y + H - 3 - h2(p, 14, seed) * 3, pwid, 6, -0.4)      # damp at the foot
        px += pwid
        p += 1


def logs(cv, x, y, w, h, ramp, seed):
    """Peeled logs with lime chinking, their sawn ends crossing at the corners."""
    X, Y, W, H, d = x * 2, y * 2, w * 2, h * 2, 9
    cv.block(X, Y, W, H, cv.p - 1.8, ("shake", 1.6), deep=2, cut=0)
    n = H // d + 1
    for j in range(n):
        cy = Y + H - d * (j + 0.5)
        if cy < Y - 1:
            break
        r = d / 2 - 0.35 + rnd(j, 1, seed, 0.3)
        cv.rod(X, cy, X + W, cy, r, cv.p + 0.9 - r, (ramp, 2.1 + rnd(j, 2, seed, 0.4)), n=20)
        for i in range(W // 26):                        # checks and knots
            gx = X + 10 + h2(i, j, seed + 3) * (W - 30)
            cv.mark(gx, cy + rnd(i, j, seed + 1, 2.2), 5 + h2(i, j, seed + 4) * 11, 1, -0.9)
        if h2(j, 8, seed) < 0.5:
            cv.mark(X + h2(j, 9, seed) * W, cy - 1, 2, 2, -1.2)
    for j in range(n):
        cy = Y + H - d * (j + 0.5)
        if cy < Y:
            break
        for k, ex in enumerate((X + 4, X + W - 4)):
            r = d / 2 - 0.2 - (j + k) % 2 * 0.4
            out = cv.p + 5 + ((j + k) % 2) * 1.2
            cv.disc(ex, cy, r, out, (ramp if ramp != "bark" else "wood", 3.3), deep=8, n=14)
            cv.disc(ex, cy, r * 0.62, out + 0.3, (ramp if ramp != "bark" else "wood", 2.6), deep=1)
            cv.disc(ex, cy, r * 0.3, out + 0.5, (ramp if ramp != "bark" else "wood", 3.4), deep=1)


def _masonry(cv, X, Y, W, H, seed, ramp="stone", course=9, light=0, grain=(8, 9), deep=3.0):
    """Fitted granite: every block its own size, tone and tilt."""
    if W <= 0 or H <= 0:
        return
    p = stand(cv, X, Y, W, H)
    cv.block(X, Y, W, H, p - 0.9, (ramp, 0.9), deep=deep, cut=0)
    yy, j = Y, 0
    skip = {}
    while yy < Y + H:
        rh = course + round(rnd(j, 71, seed, min(2.0, course / 5)))
        if Y + H - yy - rh < course * 0.55:
            rh = Y + H - yy
        rh = min(rh, Y + H - yy)
        xx, i = X - int(h2(j, 3, seed) * 7), 0
        while xx < X + W:
            bw = grain[0] + int(h2(i, j, seed) * grain[1])
            if X + W - (xx + bw) < 4:
                bw = X + W - xx
            x0, x1 = max(xx, X), min(xx + bw, X + W)
            n = h2(i, j, seed + 5)
            t = 2.9 + 0.3 * light + (-0.9 if n < 0.1 else -0.45 if n < 0.3 else 0 if n < 0.72 else 0.45)
            r = ramp
            if ramp == "stone" and h2(i, j, seed + 41) < 0.07:
                r, t = "shake", t - 0.4                 # a rust-stained one
            if x1 - x0 > 1 and rh > 2:
                out = p + 0.9 + h2(i, j, seed + 6) * 1.1
                cv.block(x0, yy, x1 - x0 - 0.9, rh - 0.9, out, (r, t), deep=deep, cut=1.0 if rh > 4 else 0.6,
                         tilt=(rnd(i, j, seed + 8, 0.9), rnd(i, j, seed + 9, 0.8)))
                if x1 - x0 > 6 and rh > 5 and h2(i, j, seed + 9) < 0.5:
                    cv.mark(x0 + 2 + h2(i, j, seed + 11) * (x1 - x0 - 6), yy + 2 + h2(i, j, seed + 13) * (rh - 5),
                            2 + h2(i, j, seed + 15) * 2, 1, -0.6 if n > 0.4 else 0.6)
            xx += bw
            i += 1
        yy += rh
        j += 1


def stones(cv, x, y, w, h, seed, rows=5, light=0, ramp="stone"):
    _masonry(cv, x * 2, y * 2, w * 2, h * 2, seed, ramp, course=max(6, rows * 2 - 1), light=light)


def clapboard(cv, x, y, w, h, ramp="cream"):
    X, Y, W, H = x * 2, y * 2, w * 2, h * 2
    j, yy = 0, Y + H
    while yy > Y:
        t = max(yy - 5, Y)
        p = cv.p
        cv.sheet([(X, t, p), (X + W, t, p), (X + W, yy, p + 1.5), (X, yy, p + 1.5)], (ramp, 2.9 + rnd(j, 1, X + W, 0.2)), thick=2)
        for k in range(int(W // 70) + 1):               # where boards butt
            cv.mark(X + h2(j, k, W) * W, t + 1, 1, 4, -0.6)
        yy -= 5
        j += 1
    keep = cv.M.copy(), cv.MD.copy()
    cv.cover(X, Y, W, H, cv.p + 1)
    cv.M[:], cv.MD[:] = keep[0], np.where(keep[0] != 0, cv.p + 1, keep[1])


def plaster(cv, x, y, w, h, seed):
    X, Y, W, H = x * 2, y * 2, w * 2, h * 2
    cv.cloth(X, X + W, Y, Y + H, lambda a, b: cv.p + 0.6 + np.sin(a * 0.21 + b * 0.13 + seed) * 0.25 + np.sin(a * 0.09 - b * 0.17) * 0.3,
             ("stucco", 2.9), step=2)
    for i in range(W * H // 160):
        cv.mark(X + h2(i, 1, seed) * (W - 5), Y + 1 + h2(i, 2, seed) * (H - 3), 2 + h2(i, 3, seed) * 4, 1, 0.5 if i % 3 else -0.5)
    cv.mark(X, Y + H - 4, W, 4, -0.5)


def tuft(cv, gx, foot, p, seed, tall=6):
    """Blades of grass against the wall."""
    for k in range(6):
        x = gx + k * 1.4
        h = tall * (0.45 + 0.6 * h2(k, int(gx), seed))
        lean = rnd(k, int(gx), seed + 1, 2.2)
        cv.sheet([(x + lean, foot - h, p + 1.5), (x + lean + 0.5, foot - h, p + 1.5), (x + 1.3, foot, p), (x - 0.3, foot, p)],
                 ("leaf", 1.4 + h2(k, int(gx), seed + 2) * 1.4), thick=0.5)


def foundation(cv, x, y, w, h, seed, tufts=True):
    X, Y, W, H = x * 2, y * 2, w * 2, h * 2
    old, cv.p = cv.p, cv.p + 2.5
    _masonry(cv, X, Y, W, H, seed + 77, course=max(H // 2, 7) if H > 9 else H, light=1, deep=6)
    if tufts:
        for i in range(W // 13):
            if h2(i, 5, seed) < 0.6:
                gx = X + i * 13 + int(h2(i, 6, seed) * 8)
                if gx + 9 < X + W:
                    tuft(cv, gx, Y + H, cv.p + 3, seed, 4 + h2(i, 8, seed) * 4)
    cv.p = old


def corner_posts(cv, x, y, w, h, trim):
    for px in (x * 2, (x + w) * 2 - 6):
        cv.block(px, y * 2, 6, h * 2, cv.p + 3, (trim, 2.6), deep=4, cut=0.9)
        cv.mark(px + 2, y * 2 + 5, 1, h, -0.5)


# =============================================================== openings
def glazing(cv, X, Y, W, H, lit, dark=False):
    """Old glass: the sky at its top, the tree line below, a slant of light."""
    base = cv.front(X, Y, W, H)
    cv.block(X, Y, W, H, base, ("glass", 1), deep=1, cut=0)
    old, cv.raise_by = cv.raise_by, 0.15
    for i in range(int(W)):
        gx = int(X) + i
        line = H * 0.56 + (abs((gx % 7) - 3) / 3 - 0.5) * H * 0.2 + (abs((gx % 17) - 8) / 8 - 0.5) * H * 0.2
        line = int(min(max(line, 2), H - 1))
        cv.R(gx, int(Y), 1, line, ("glass", 3))
        cv.R(gx, int(Y) + max(line // 3, 1), 1, line - max(line // 3, 1), ("glass", 2))
        cv.R(gx, int(Y) + line, 1, int(H) - line, ("glass", 1))
    k = int(W * 0.62)
    for j in range(int(H)):                             # the slant
        for s in (0, 1, 4):
            gx = k - j + s + int(H * 0.25)
            if 0 <= gx < W:
                cv.R(int(X) + gx, int(Y) + j, 1, 1, ("glass", 4 if j < H * 0.5 else 2))
    cv.raise_by = old
    if lit:
        cv.Light(int(X), int(Y), int(W), int(H), int(Y + (H + 1) // 2))


def pane(cv, x, y, w, h, trim, lit, curtain=None):
    X, Y, W, H = x * 2, y * 2, w * 2, h * 2
    p = max(cv.p + 1.0, cv.front(X, Y, W, H) + 0.3)
    t = 2.9
    # the hole, then the sash set back in it
    cv.block(X - 1, Y - 1, W + 2, H + 2, p + 0.2, ("ink", 0), deep=2, cut=0)
    gx, gy, gw, gh = X + 2, Y + 2, W - 4, H - 4
    cv.cover(gx, gy, gw, gh, p + 0.4)
    glazing(cv, gx, gy, gw, gh, lit)
    if curtain and gh > 7:
        old, cv.raise_by = cv.raise_by, 0.1
        lights = cv.G.copy()
        for side, x0 in ((1, gx), (-1, gx + gw - 1)):
            for j in range(gh):
                wide = 4 if j < gh // 2 else 2 if j == gh // 2 else 3
                for i in range(wide):
                    cv.R(x0 + side * i, gy + j, 1, 1, (curtain, 3 if i == 1 else 2 if i < wide - 1 else 1))
        for i in range(gw):
            cv.R(gx + i, gy, 1, 2 + (i % 4 < 2), (curtain, 3 if i % 4 < 2 else 2))
        cv.G = np.where(cv.G[..., 3:] > 0, cv.G, lights // np.array([2, 2, 2, 1], np.uint8))
        cv.raise_by = old
    # muntins, then the frame, proud of the wall
    q = p + 1.4
    if gw >= 8:
        cv.block(gx + gw // 2 - 1, gy, 2, gh, q, (trim, t), deep=1.5, cut=0.5)
    if gh >= 8:
        cv.block(gx, gy + gh // 2 - 1, gw, 2, q, (trim, t), deep=1.5, cut=0.5)
    f = p + 2.6
    cv.block(X, Y, 2, H, f, (trim, t), deep=3, cut=0.6)
    cv.block(X + W - 2, Y, 2, H, f, (trim, t), deep=3, cut=0.6)
    cv.block(X, Y + H - 2, W, 2, f, (trim, t), deep=3, cut=0.6)
    cv.block(X - 1, Y - 1, W + 2, 3, f + 0.8, (trim, t + 0.2), deep=4, cut=0.7)


def window(cv, cx, y, h, trim, lit, seed, w=9, curtain=None, box=False, shutter=None):
    x = cx - w // 2
    if shutter:
        for sx in (x - 4, x + w + 1):
            _shutter(cv, sx * 2 - 1, y * 2 - 1, 8, h * 2 + 2, shutter)
    pane(cv, x, y, w, h, trim, lit, curtain)
    X, Y, W = (x - 1) * 2, (y + h) * 2, (w + 2) * 2
    cv.block(X, Y, W, 3.2, cv.p + 5.5, (trim, 3), deep=5, cut=0.8)
    cv.block(X, Y - 1, W, 2, cv.p + 5.5, ("snow", 3), deep=4, cut=0.8, snow=True)
    if h > 6:                                           # rain has run below the sill's ends
        for sx in (X, X + W - 2):
            cv.mark(sx, Y + 4, 2, 4 + h2(sx, 3, seed) * 5, -0.5)
    if box:
        flower_box(cv, x - 1, y + h - 1, w + 2, seed)


def _shutter(cv, X, Y, W, H, ramp):
    p = cv.p + 2.4
    cv.block(X, Y, W, H, p - 1, (ramp, 1), deep=2, cut=0.3)
    for sx in (X, X + W - 1.7):
        cv.block(sx, Y, 1.7, H, p + 0.6, (ramp, 2.3), deep=2, cut=0.5)
    for yy in (Y, Y + H - 2, Y + H / 2 - 1):
        cv.block(X, yy, W, 2, p + 0.6, (ramp, 2.3), deep=2, cut=0.5)
    yy = Y + 2
    while yy < Y + H - 3:                               # slats tipped to the light
        cv.sheet([(X + 1.7, yy, p - 0.9), (X + W - 1.7, yy, p - 0.9), (X + W - 1.7, yy + 2.2, p + 0.7), (X + 1.7, yy + 2.2, p + 0.7)],
                 (ramp, 2.2), thick=0.6)
        yy += 3


def flower_box(cv, x, y, w, seed):
    a = T.BLOOMS[int(h2(x, 1, seed) * 5) % 5]
    b = T.BLOOMS[int(h2(x, 2, seed) * 5) % 5]
    X, Y, W = x * 2, y * 2, w * 2
    p = cv.p + 8
    cv.block(X - 1, Y + 4, W + 2, 6.5, p, ("honey", 2.2), deep=6, cut=0.9)
    cv.mark(X, Y + 7, W, 1, -0.7)
    first = len(cv.faces)
    for i in range(W // 2):
        cv.lump(X + 1 + i * 2, Y + 3.4 - h2(i, 3, seed) * 2.4, p - 1.5 + rnd(i, 4, seed, 1.5), 2.0, 1.7, ("leaf", 1 + (i % 3 == 0)), n=6)
    for k, i in enumerate(range(1, W - 1, 4)):
        c = a if k % 3 else b
        cv.lump(X + i + 0.8, Y + 0.6 + (k % 2) * 2.4, p + 0.6, 1.7, 1.6, (c[0], c[1] + 0.2), n=8)
    cv.summer.append((first, len(cv.faces)))            # snow lies in the box instead
    for i in range(W // 4):
        cv.lump(X + 2 + i * 4, Y + 3.8 - h2(i, 5, seed) * 1.2, p - 1.5, 3.2, 2.2, ("snow", 2.8), snow=True)


def door(cv, cx, bottom, h, color, trim, w=9, glass=True, lit=True, double=False):
    if double:
        w = max(w, 13)
    x, y = cx - w // 2, bottom - h + 1
    X, Y, W, H = x * 2, y * 2, w * 2, h * 2
    p = max(cv.p + 0.6, cv.front(X, Y, W, H))
    cv.block(X - 1, Y - 1, W + 2, H + 1, p + 0.5, ("ink", 0), deep=2, cut=0)
    leaves = [(X, W // 2), (X + W // 2, W // 2)] if double else [(X, W)]
    for n, (lx, lw) in enumerate(leaves):
        lx, lw = lx + 0.3, lw - 0.6
        q = p + 1.3
        cv.block(lx, Y, lw, H, q, (color, 1.7), deep=1.5, cut=0.4)
        st = 3 if lw > 14 else 2.4                      # stiles and rails round sunk panels
        g = max(8, H // 3)
        cuts = [Y, Y + 3 + g + 2, Y + H - 3.2]
        for sx in (lx, lx + lw - st):
            cv.block(sx, Y, st, H, q + 1.1, (color, 2.3), deep=1.5, cut=0.6)
        for yy, hh in ((cuts[0], 3), (cuts[1], 3), (cuts[2], 3.2)):
            cv.block(lx, yy, lw, hh, q + 1.1, (color, 2.3), deep=1.5, cut=0.6)
        gx, gw = math.ceil(lx + st), int(lw - 2 * st)
        if glass and gw > 2:
            glazing(cv, gx, Y + 3, gw, g + 2, lit)
            if gw > 7:
                cv.block(gx + gw // 2 - 0.5, Y + 3, 1.4, g + 2, q + 0.9, (color, 2.3), deep=1, cut=0.4)
        py = cuts[1] + 3
        if cuts[2] - py > 5 and gw > 4:
            cv.block(gx + 1, py + 1, gw - 2, cuts[2] - py - 2, q + 0.7, (color, 2.1), deep=1, cut=0.7)
        kx = lx + lw - st + 0.4 if not double or n == 0 else lx + 0.5
        cv.lump(kx + 1, Y + H / 2 + 3, q + 2, 1.3, 1.3, ("gold", 2.2))
        if not double:
            for hy in (Y + 4, Y + H - 7):
                cv.block(lx, hy, 2, 3, q + 1.6, ("iron", 2), deep=1, cut=0.3)
    f = p + 3.4
    for sx in (X - 4.4, X + W + 0.4):
        cv.block(sx, Y - 3, 4, H + 3, f, (trim, 2.8), deep=4, cut=0.8)
    cv.block(X - 6, Y - 7, W + 12, 4.4, f + 1.4, (trim, 3), deep=5, cut=0.9)
    cv.block(X - 5, Y + H - 1.5, W + 10, 1.8, f + 2, ("stone", 3), deep=5, cut=0.5)


def lantern(cv, cx, y):
    X, Y = cx * 2, y * 2
    p = max(cv.front(X - 3, Y, 8, 12), cv.p) + 4
    cv.block(X + 0.2, Y - 3, 1.6, 4, p - 1, ("iron", 2), deep=4, cut=0.4)
    cv.block(X - 3, Y + 3, 8, 8, p, ("gold", 3), deep=6, cut=0.3)
    cv.raise_by, old = 0.1, cv.raise_by
    cv.R(X - 3, Y + 3, 8, 8, ("gold", 2))
    cv.R(X - 2, Y + 4, 5, 5, ("gold", 3))
    cv.Light(X - 3, Y + 3, 8, 8, Y + 8)
    cv.raise_by = old
    for sx in (X - 3.6, X + 0.4, X + 4.4):
        cv.block(sx, Y + 2, 1.2, 9.6, p + 0.7, ("iron", 1.7), deep=1.5, cut=0.3)
    cv.rod(X + 1, Y + 2.6, X + 1, Y - 0.6, 6, p - 3, ("iron", 2.4), r1=1.5, n=4, flat=True)
    cv.block(X - 4, Y + 10.6, 10, 1.8, p + 1, ("iron", 2), deep=7, cut=0.5)


def steps(cv, cx, y, bottom, w=15, ramp="stone"):
    p = max(cv.front(cx * 2 - w, y * 2, w * 2, 4), cv.p)
    n = len(range(y, bottom + 1, 2))
    for i, yy in enumerate(range(y, bottom + 1, 2)):
        ww = (w + i * 2) * 2
        X, Y = cx * 2 - ww // 2, yy * 2
        hgt = min(4, (bottom + 1 - yy) * 2)
        out = p + 1.5 + i * 4.5
        if ramp == "stone":
            k, xx = 0, X
            while xx < X + ww:                          # worn slabs
                bw = min(13 + round(h2(k, i, ww) * 9), X + ww - xx)
                if X + ww - xx - bw < 6:
                    bw = X + ww - xx
                cv.block(xx, Y + 0.6, bw - 0.5, hgt - 0.6, out + rnd(k, i, ww, 0.3), (ramp, 3.4 + rnd(k, i, ww + 1, 0.4)), deep=out - cv.p, cut=0.9)
                xx += bw
                k += 1
            cv.mark(X, Y + hgt - 1, ww, 1, -1.0)        # the riser's foot
        else:
            cv.block(X, Y + 0.4, ww, hgt - 0.4, out, (ramp, 2.7 + 0.2 * (i % 2)), deep=7, cut=0.8)


# ================================================================= porch
def post(cv, x, y, h, trim, brace=True):
    X, Y, H = x * 2 + 1, y * 2, h * 2
    p = PORCH
    cv.eave_p = max(cv.eave_p, PORCH + 4)
    if trim == "cream":                                 # turned and painted
        cv.block(X - 2.6, Y, 5.2, H, p + 2, (trim, 3), deep=5, cut=1.1)
        for dy, ht in ((0, 3), (H - 6, 6)):
            cv.block(X - 3.8, Y + dy, 7.6, ht, p + 3, (trim, 3), deep=7, cut=0.9)
    else:                                               # a peeled log
        cv.rod(X, Y, X, Y + H, 3.2, p, (trim, 2.5), n=16)
        for dy, ht in ((0, 3), (H - 4, 4)):
            cv.block(X - 4, Y + dy, 8, ht, p + 4, (trim, 2.6), deep=8, cut=0.9)
        cv.mark(X - 1, Y + 6 + h2(x, 1, H) * 8, 1, 6, -0.7)
        cv.mark(X + 1, Y + H - 16 - h2(x, 2, H) * 5, 1, 5, -0.7)
    if brace:
        for s in (-1, 1):
            cv.rod(X + s * 2, Y + 12, X + s * 11, Y + 3, 1.5, p, (trim, 2.5), n=8)


def rail(cv, x0, x1, y, h, trim):
    if x1 < x0:
        return
    X, W, Y, H = x0 * 2, (x1 - x0 + 1) * 2, y * 2, h * 2
    p = PORCH + 0.5
    for x in range(X + 2, X + W - 2, 6):
        cv.block(x, Y + 1, 2, H - 1, p, (trim, 2.6), deep=2, cut=0.6)
    cv.block(X, Y, W, 3, p + 1.6, (trim, 3), deep=5, cut=0.8)
    cv.block(X, Y + H - 2.6, W, 2, p + 0.8, (trim, 2.6), deep=3, cut=0.6)
    cv.block(X, Y - 1.4, W, 2.2, p + 1.8, ("snow", 3), deep=5, cut=0.9, snow=True)


def deck(cv, x, y, w, trim):
    X, Y, W = x * 2, y * 2, w * 2
    p = PORCH + 3
    k, xx = 0, X
    while xx < X + W:                                   # boards, end on
        bw = min(6, X + W - xx)
        cv.block(xx, Y + 0.6, bw - 0.5, 2, p + rnd(k, 1, W, 0.35), (trim, 2.7 + rnd(k, 2, W, 0.6)), deep=p - cv.p, cut=0.4)
        xx += bw
        k += 1
    cv.block(X, Y + 2.4, W, 3.2, p - 1, (trim, 2), deep=5, cut=0.6)
    cv.eave_p = max(cv.eave_p, PORCH + 4)


def awning(cv, x, y, w, h, a, b="cream", band=5):
    """Striped canvas on a frame, bellied by the wind, with a scalloped hem."""
    X, Y, W, H, bw = x * 2, y * 2, w * 2, h * 2, band * 2
    p0, p1 = cv.front(X, Y, W, 4) + 1, cv.front(X, Y, W, 4) + 12
    n = max(1, round(W / bw))
    for i in range(n):
        xa, xb = X + W * i / n, X + W * (i + 1) / n
        c = (a, 2.6) if i % 2 == 0 else (b, 3)
        cv.cloth(xa, xb, Y, Y + H - 3,
                 lambda XX, YY, xa=xa, xb=xb: p0 + (YY - Y) / (H - 3) * (p1 - p0) + np.sin((XX - xa) / (xb - xa) * math.pi) * -0.9 * (YY - Y) / H, c, step=1.0)
        m, r = (xa + xb) / 2, (xb - xa) / 2             # one scallop
        k = 8
        pts = [(xa, Y + H - 3, p1), (xb, Y + H - 3, p1)] + [(m + r * math.cos(math.pi * q / k), Y + H - 0.5 + 3.2 * math.sin(math.pi * q / k), p1 - 0.5) for q in range(k + 1)]
        cv.add(pts, [list(range(len(pts)))[::-1]], c[0], c[1] - 0.2)
        cv.cover(xa, Y + H - 4, xb - xa, 6, p1)


# ============================================================== lettering
def letters(cv, x, y, text, c, narrow=False):
    wide = T.text_width(text, narrow) * 2
    cv.clear.append((x * 2 - 6, y * 2 - 3, wide + 12, 17, cv.front(x * 2, y * 2, wide, 10) - 2))
    for g in T.glyphs(text, narrow):
        m = fine._bold(g)
        for j, i in zip(*np.where(m)):
            cv.P(x * 2 + int(i), y * 2 + int(j), c)
        x += len(g[0]) + 1


def sign(cv, cx, bottom, text, ramp="bark", ink=("cream", 4), room=None):
    """A routed board: planks in a frame, the letters cut and painted."""
    lines = text.split("\n")
    room = room or cv.w - 4
    narrow = max(T.text_width(t) for t in lines) + 6 > room
    tw = max(T.text_width(t, narrow) for t in lines)
    w = max(min(tw + 8, room), min(cv.w - 2, tw + 4))
    if (w - T.text_width(lines[0], narrow)) % 2:
        w += 1 if w < room else -1
    h = 6 * len(lines) + 5
    x, y = cx - w // 2, bottom - h + 1
    X, Y, W, H = x * 2, y * 2, w * 2, h * 2
    p = max(cv.front(X, Y, W, H), cv.eave_p) + 2.5
    nb = max(1, round((H - 4) / 8))
    for k in range(nb):
        cv.block(X + 1, Y + 1 + (H - 2) * k / nb, W - 2, (H - 2) / nb - 0.5, p + rnd(k, 1, W, 0.2), (ramp, 1.5 + rnd(k, 2, W, 0.25)), deep=3, cut=0.5)
        for i in range(W // 22):
            cv.mark(X + 5 + h2(i, k, W) * (W - 20), Y + 4 + (H - 4) * k / nb + h2(i, k, H) * 4, 4 + h2(i, k, 9) * 8, 1, -0.5)
    cv.D[Y + 1:Y + H - 1, X + 1:X + W - 1] = p + 0.3        # letters bridge the gap between planks
    marks = cv.M.copy()
    for a, b, ww, hh in ((X, Y, W, 3), (X, Y + H - 3, W, 3), (X, Y, 3, H), (X + W - 3, Y, 3, H)):
        cv.block(a, b, ww, hh, p + 1.8, ("honey", 2.6), deep=4, cut=0.9)
    cv.M[Y + 3:Y + H - 3, X + 3:X + W - 3] = marks[Y + 3:Y + H - 3, X + 3:X + W - 3]
    cv.block(X, Y - 1.6, W, 2.4, p + 2, ("snow", 3), deep=5, cut=0.9, snow=True)
    old, cv.raise_by = cv.raise_by, 0.25
    for i, t in enumerate(lines):
        tx, ty = x + (w - T.text_width(t, narrow)) // 2, y + 3 + i * 6
        for g in T.glyphs(t, narrow):
            for j, k in zip(*np.where(fine._bold(g))):
                cv.P(tx * 2 + int(k) + 1, ty * 2 + int(j) + 1, INK)
            tx += len(g[0]) + 1
        letters(cv, x + (w - T.text_width(t, narrow)) // 2, ty, t, ink, narrow)
    cv.raise_by = old
    return y


# ================================================================== goods
def barrel(cv, x, bottom):
    X, B = x * 2 + 8, bottom * 2 + 1
    p = PORCH - 3
    for a, b, r0, r1 in ((B, B - 6, 5.4, 6.6), (B - 6, B - 12, 6.6, 6.6), (B - 12, B - 17, 6.6, 5.4)):
        cv.rod(X, a, X, b, r0, p, ("honey", 2), r1=r1, n=14, flat=True)
    for y in (B - 4, B - 14):
        cv.rod(X, y, X, y - 1.8, 6.6, p, ("iron", 2.4), n=16)


def crate(cv, x, bottom, fill="crimson"):
    X, B = x * 2, bottom * 2 + 1
    p = PORCH - 1
    for k in range(9):
        cv.lump(X + 3 + (k % 5) * 3.4 + (k > 4) * 1.6, B - 9 - (k > 4) * 2.6, p - 2 - (k % 2) * 2, 2.5, 2.4, (fill, 2 + rnd(k, 1, X, 0.4)))
    for j in range(2):
        cv.block(X, B - 8 + j * 4, 20, 3.4, p, ("honey", 2.4 + 0.3 * j), deep=9, cut=0.6)
    for sx in (X, X + 17):
        cv.block(sx, B - 8.5, 3, 8.5, p + 0.8, ("honey", 2.2), deep=2, cut=0.5)


def _panel(cv, x, y, w, h, color):
    p = cv.front(x, y, w, h)
    cv.block(x, y, w, h, p - 0.3, (color, 1.4), deep=1, cut=0)
    cv.block(x + 1.4, y + 1.4, w - 2.8, h - 2.8, p + 0.5, (color, 2.1), deep=1, cut=0.7)


NAMES = [n for n in fine._PARTS if n not in ("Canvas", "shingle")]


def install() -> None:
    fine.install()
    here = globals()
    for name in NAMES:
        setattr(T, name, here[name])
        setattr(fine, name, here[name])
    for mod in (T, fine):
        mod.Canvas = Solid
    fine._masonry, fine._course, fine._panel = _masonry, _course, _panel
