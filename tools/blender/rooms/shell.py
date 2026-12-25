"""The rooms themselves in Blender: floors laid board by board, walls of logs,
lap siding, cut granite or canvas, beams, panelling and trim, with everything
that hangs on them standing out from the wall and the furniture's own models
throwing the shadows.

The rooms' plans stay where they were, in tools/hubs/interiors32/park_rooms.py
and ahwahnee32/rooms.py. Those painters run as before on a Canvas that listens:
where one lays a surface (boards, stone, timber) it is built as shapes instead
of painted, and where one hangs something flat (a painting, a map, a window)
the painting is kept and its outline stands out from the wall. Just before the
painters come to the room's light, Blender lights all of it; that light goes on
through the same Canvas steps, under the daylight shafts and lamplight the game
expects to find (data/park/room_windows.json).
"""
from __future__ import annotations

import functools
import os

import numpy as np

import solid
from solid import ROOT, Model, kit, mat

import decor as D
import materials as M
import park_rooms as PR
import rooms as AR
import walls as WL
from kit import Canvas, down, hash2, lerp, up

BUILT = 251     # the alpha of a pixel whose colour the render will give
SUN = (-0.42, -0.5, 1.0)
GAIN = {"wall": 1.2, "floor": 1.0, "top": 1.0}


class Room(Canvas):
    """A Canvas that also gathers what was built on it."""

    last = None
    art = 0                      # inside a flat piece's painter

    def __init__(self, w, h, fill=None):
        self.solids = []         # (zone, x, row, build, its top row) in the order laid
        self.zone = None
        self.rise = np.zeros((h, w), np.float32)   # how far each pixel stands out
        self.still = np.zeros((h, w), bool)        # flat art the light leaves alone
        self.owner = np.full((h, w), -1, np.int32)  # which solid shows there
        super().__init__(w, h, fill)
        if h > 300:
            Room.last = self

    def lay(self, x, y, w, h, build, sink=0.0):
        """Leaves the area to be built by build(place). sink: how far the surface
        is set back, so that its proudest part is level with the wall's face."""
        x0, y0, x1, y1 = self._clip(x, y, w, h)
        if (self.a[y0:y1, x0:x1, 3] == BUILT).any():
            sink = 0.0           # laid over another wall: it stands out from it
        self.rect(x, y, w, h, "G3")
        self.a[y0:y1, x0:x1, 3] = BUILT
        self.rise[y0:y1, x0:x1] = 0
        self.still[y0:y1, x0:x1] = False
        self.owner[y0:y1, x0:x1] = len(self.solids)
        self.solids.append([self.zone, 0, 0, build, y, sink])

    def blit(self, other, x, y):
        super().blit(other, x, y)
        for zone, dx, dy, build, top, sink in getattr(other, "solids", ()):
            self.solids.append([self.zone or zone, dx + x, dy + y, build, top, 0.0])


class Place:
    """Turns picture columns and rows into the room's space: on the back wall,
    on the floor, or on top of the side and front walls."""

    def __init__(self, zone, W, H, wall, model, dx=0, dy=0, sink=0.0):
        self.zone, self.W, self.H, self.wall, self.m = zone, W, H, wall, model
        self.dx, self.dy, self.sink = dx, dy, sink

    def slab(self, x0, x1, r0, r1, p, m, ch=0.5, grain="x"):
        """A block over columns x0..x1 and rows r0..r1, standing out by p."""
        x0, x1, r0, r1 = x0 + self.dx, x1 + self.dx, r0 + self.dy, r1 + self.dy
        x0, x1 = max(x0, -4), min(x1, self.W + 4)
        if x1 - x0 < 0.3 or r1 - r0 < 0.3:
            return
        y, z, g = self.at(r0, r1, p - self.sink)
        self.m.box(x0, x1, y[0], y[1], z[0], z[1], m, ch=ch, grain={"x": "x", "v": g}[grain])

    def at(self, r0, r1, p):
        H, wh = self.H, self.wall
        if self.zone == "wall":
            y0 = H - wh
            return (y0 - p, y0 + 12), (min(wh - r1 + p, wh - r0 - 0.2), wh - r0), "z"
        z = wh if self.zone == "top" else 0.0
        return (H - r1 - z, max(H - r0 - z - p, H - r1 - z + 0.2)), (z + min(p, 0) - 2, z + p), "y"

    def point(self, x, r, p):
        """The point standing p out that shows at column x and row r."""
        x, r, p = x + self.dx, r + self.dy, p - self.sink
        if self.zone == "wall":
            return x, self.H - self.wall - p, self.wall - r + p
        z = (self.wall if self.zone == "top" else 0.0) + p
        return x, self.H - r - z, z

    def log(self, x0, x1, r, half, m, rnd=0.0):
        """A round log across, its middle at row r."""
        x, y, z = self.point(0, r, 0)
        self.m.lathe(z, y, [(half, max(-4, x0 + self.dx)), (half * (1 + rnd), (x0 + x1) / 2 + self.dx), (half, min(self.W + 4, x1 + self.dx))], m, axis="x", grain="x", seg=22)

    def stone(self, x, r, rx, rr, p, m, seed):
        """A rounded stone bedded in mortar."""
        px, py, pz = self.point(x, r, 0)
        keep, self.m.rng = self.m.rng, np.random.default_rng(seed)
        ry, rz = (p, rr) if self.zone == "wall" else (rr, p)
        self.m.ball(px, py, pz, rx, m, ry, rz, sq=0.8, lump=0.025, seg=16)
        self.m.rng = keep


# ----------------------------------------------------------- built surfaces

def _tuned(c, by):
    """A colour, moved a part of a step."""
    return kit.step(c, by) if by else kit.col(c)


def boards(cv, x0, y0, w, h, base, seed, bw=20, batten=True):
    def build(p):
        for i, bx in enumerate(range(x0, x0 + w, bw)):
            x1 = min(bx + bw, x0 + w)
            m = mat(_tuned(base, 0), "wood", round((hash2(i, 1, seed) - 0.5) * 1.2 * 3) / 3)
            p.slab(bx + (0 if batten else 0.35), x1 - (0 if batten else 0.35), y0, y0 + h, 1.4 + 0.5 * hash2(i, 2, seed), m, ch=0.7, grain="v")
            if batten and bx > x0:
                p.slab(bx - 2.5, bx + 2.5, y0, y0 + h, 3.6, mat(_tuned(base, 0), "wood", 0.33), ch=0.9, grain="v")
    cv.lay(x0, y0, w, h, build, 3.6)


def logs(cv, x0, y0, w, h, base, seed, lh=16, chink="T2"):
    def build(p):
        p.slab(x0, x0 + w, y0, y0 + h, 1.5, mat(chink, "slab"), ch=0)
        for r, ly in enumerate(range(y0 + h, y0 - lh, -lh)):
            m = mat(kit.col(base), "wood", 0.33 + round((hash2(r, 9, seed) - 0.5) * 2) / 3)
            p.log(x0, x0 + w, ly - lh / 2, lh / 2 - 0.7, m, 0.02 * (hash2(r, 4, seed) - 0.5))
            # knots, where limbs came off
            for k in range(w // 260 + 1):
                kx = x0 + hash2(r, k, seed + 5) * w
                x, y, z = p.point(kx, ly - lh * (0.45 + 0.2 * hash2(k, r, seed)), lh / 2 - 1.2)
                p.m.ball(x, y, z, 2.6, mat(kit.step(base, -1), "wood"), 1.1, 1.8, seg=10)
    cv.lay(x0, y0, w, h, build, 7.4)


def log_ends(cv, sx, H, base, seed):
    """A log wall from above: its top logs running back."""
    def build(p):
        p.slab(sx, sx + 32, 0, H, 0.5, mat("B0"), ch=0)
        for k in range(2):
            x, y, z = p.point(sx + 8 + 16 * k, 0, 0)
            p.m.lathe(x, z, [(7.6, y - H), (7.9, y - H * 0.4), (7.6, y)], mat(kit.col(base), "wood", -0.33 * k), axis="y", grain="z", seg=22)
    cv.lay(sx, 0, 32, H, build, 7.4)


def lap(cv, x0, y0, w, h, base, seed, course=10):
    def build(p):
        m = [mat(kit.col(base), "plain", k / 3) for k in (-1, 0, 0, 0.5)]
        p.slab(x0, x0 + w, y0, y0 + h, 0.2, m[1], ch=0)
        for i, ry in enumerate(range(y0, y0 + h, course)):
            x, j = x0 - int(hash2(i, 1, seed) * 180), 0
            while x < x0 + w:
                x1 = x + 180 + int(hash2(i, j, seed) * 120)
                a, b = max(x, x0) + p.dx, min(x1, x0 + w) + p.dx - 0.25
                if b > a:
                    # each board leans out over the one below
                    top, foot = p.point(0, ry - 0.5, 0.3), p.point(0, ry + course, 2.9)
                    under = p.point(0, ry + course + (2.9 if p.zone == "wall" else 0), 0.0)
                    v = [(a, *top[1:]), (b, *top[1:]), (b, *foot[1:]), (a, *foot[1:]), (a, *under[1:]), (b, *under[1:])]
                    p.m.add(v, [[3, 2, 1, 0], [4, 5, 2, 3], [0, 4, 3], [1, 2, 5]], m[int(hash2(i, j, seed + 3) * 4)])
                x, j = x1, j + 1
    cv.lay(x0, y0, w, h, build, 2.9)


def _sheet(p, x0, y0, w, h, m, fn, step=4):
    """A skin over the area, standing out by fn(x, row)."""
    nu, nv = max(1, w // step), max(1, h // step)
    p.m.sheet(lambda u, v: p.point(x0 + w * u, y0 + h * v, fn(x0 + w * u, y0 + h * v)), nu, nv, m)


def _waves(seed, much, cell):
    a = kit.noise(256, 256, 32, seed) - 0.5
    return lambda x, r: 1 + much * float(a[int(r * 32 / cell) % 256, int(x * 32 / cell) % 256])


def plaster(cv, x0, y0, w, h, base, seed, rough=False, warm=0.0):
    c = lerp(base, "T3", warm) if warm > 0 else kit.col(base)
    def build(p):
        _sheet(p, x0, y0, w, h, mat(c), _waves(seed, 2.6 if rough else 2.0, 34 if rough else 70))
    cv.lay(x0, y0, w, h, build, 3)


def stucco(cv, x0, y0, w, h, base, seed, warm=0.0):
    plaster(cv, x0, y0, w, h, base, seed, True, warm)


def hotel_plaster(cv, x0, y0, w, h, seed, base="T3"):
    plaster(cv, x0, y0, w, h, lerp(base, "N", 0.3), seed)


def canvas_wall(cv, x0, y0, w, h, base, seed):
    def build(p):
        n = 64
        for k, sx in enumerate(range(x0, x0 + w, n)):
            ww = min(n, x0 + w - sx)
            def belly(x, r, sx=sx, k=k):
                u, v = (x - sx) / n, (r - y0) / max(1, h)
                return 1 + 7 * np.sin(np.pi * min(1, u)) ** 0.8 * (0.35 + 0.65 * v) + 0.9 * np.sin(x * 0.42 + 2 * np.sin(r * 0.03 + k)) * v
            _sheet(p, sx, y0, ww, h, mat(kit.col(base), "cloth"), belly, 3)
            # the sewn seam and its cord
            p.slab(sx - 1, sx + 1, y0, y0 + h, 2.4, mat(kit.col(down(base)), "cloth"), ch=0.4, grain="v")
    cv.lay(x0, y0, w, h, build, 9)
    for px in range(x0 + 16, x0 + w, 192):
        timber(cv, px, y0, 7, h, seed + px, rise=3)


def fieldstone(cv, x0, y0, w, h, seed, light=0.0, cell=22, mortar="G2"):
    def build(p):
        p.slab(x0, x0 + w, y0, y0 + h, 1.0, mat(mortar, "stone", light - 0.33), ch=0)
        for j, sy in enumerate(range(y0 - cell // 2, y0 + h + cell, int(cell * 0.72))):
            for i, sx in enumerate(range(x0 - cell // 2 + (j % 2) * cell // 2, x0 + w + cell, cell)):
                t = ["G3", "G3", "G4", "G2", "G3", "T1", "G4", "G3", "G4", "G3"][int(hash2(i, j, seed + 4) * 10)]
                jx, jy = sx + (hash2(i, j, seed) - 0.5) * cell * 0.4, sy + (hash2(j, i, seed + 1) - 0.5) * cell * 0.24
                rx, rr = cell * (0.45 + 0.1 * hash2(i, j, seed + 2)), cell * (0.36 + 0.07 * hash2(i, j, seed + 3))
                if not (x0 - rx * 0.4 < jx < x0 + w + rx * 0.4 and y0 - rr * 0.4 < jy < y0 + h + rr * 0.4):
                    continue
                jx, jy = np.clip(jx, x0 + rx - 2, x0 + w - rx + 2), np.clip(jy, y0 + rr - 2, y0 + h - rr + 2)
                p.stone(jx, jy, rx, rr, 4.2 + 1.6 * hash2(j, i, seed + 5), mat(t, "slab", round(light * 3) / 3), int(hash2(i, j, seed + 6) * 1e6))
    cv.lay(x0, y0, w, h, build, 5.8)


def granite(cv, x0, y0, w, h, seed, course=16, light=0.0):
    def build(p):
        p.slab(x0, x0 + w, y0, y0 + h, 0.4, mat("G1", "stone", 0.4), ch=0)
        for r, y in enumerate(range(y0, y0 + h, course)):
            x, k = x0 - int(hash2(r, 3, seed) * 30), 0
            while x < x0 + w:
                bw = 26 + int(hash2(r, k, seed) * 30)
                t = ["G3", "G3", "G4", "G2", "G3"][int(hash2(k, r, seed + 1) * 5)]
                p.slab(max(x + 0.6, x0), min(x + bw - 0.2, x0 + w), y + 0.6, min(y + course - 0.2, y0 + h), 2.4 + 1.4 * hash2(r, k, seed + 7), mat(t, "slab", round((light + (hash2(k, r, seed + 8) - 0.5) * 0.7) * 3) / 3), ch=1.3)
                x, k = x + bw, k + 1
    cv.lay(x0, y0, w, h, build, 3.8)


def board_formed(cv, x0, y0, w, h, seed, base="B2"):
    def build(p):
        for i, bx in enumerate(range(x0 - 4, x0 + w, 9)):
            p.slab(max(bx, x0) + 0.2, min(bx + 9, x0 + w) - 0.2, y0, y0 + h, 1.2 + 0.9 * hash2(i, 5, seed), mat(kit.col(base), "wood", round((hash2(i, 6, seed) - 0.5) * 2) / 3), ch=0.6, grain="v")
    cv.lay(x0, y0, w, h, build, 2.1)


def timber(cv, x, y, w, h, seed=1, vertical=True, rise=None):
    over = float(cv.rise[max(0, y):y + h, max(0, x):x + w].max(initial=0)) if cv.zone != "top" else 0
    out = rise or over + max(3.0, min(7.0, min(w, h) * 0.45))
    n = len(cv.solids)
    def build(p):
        # what a later piece hides of it is not there to poke through
        ys, xs = np.nonzero(cv.owner == n)
        x0, x1, y0, y1 = (xs.min(), xs.max() + 1, ys.min(), ys.max() + 1) if len(ys) and cv is Room.last else (x, x + w, y, y + h)
        p.slab(x0, x1, y0, y1, out, mat("B1", "wood", 0.6), ch=min(1.6, min(w, h) * 0.16), grain="v" if vertical else "x")
    cv.lay(x, y, w, h, build)
    cv.rise[max(0, y):y + h, max(0, x):x + w] = out


def wainscot(cv, x0, y0, w, h, base, seed, pw=44, gap=8):
    def build(p):
        c = kit.col(base)
        p.slab(x0, x0 + w, y0, y0 + h, 2, mat(c, "wood", -0.33), ch=0)
        p.slab(x0, x0 + w, y0, y0 + 5, 5.4, mat(c, "wood", 0.33), ch=1.2)
        p.slab(x0, x0 + w, y0 + h - 6, y0 + h, 3.6, mat(c, "wood"), ch=0.6)
        for i, px in enumerate(range(x0 - gap // 2, x0 + w, pw + gap)):
            p.slab(px, px + gap + 1, y0 + 4, y0 + h, 3.6, mat(c, "wood"), ch=0.7, grain="v")
            p.slab(px + gap + 5, px + gap + pw - 4, y0 + 10, y0 + h - 9, 3.4, mat(c, "wood", round((hash2(i, 1, seed) - 0.5) * 2) / 3), ch=1.4, grain="v")
    cv.lay(x0, y0, w, h, build)
    cv.rise[y0:y0 + h, x0:x0 + w] = 3.6


def hotel_wainscot(cv, x0, y0, w, h, seed):
    wainscot(cv, x0, y0, w, h, "B2", seed, 40, 7)


def skirting(cv, x0, y, w, base, h=8):
    def build(p):
        p.slab(x0, x0 + w, y - h, y, 4.4, mat(kit.col(base), "wood", 0.33), ch=1.1)
    cv.lay(x0, y - h, w, h, build)


def cornice(cv, w, base, h=12):
    def build(p):
        p.slab(0, w, 0, h, 3, mat(kit.col(down(base)), "wood"), ch=0.8)
        p.slab(0, w, 0, h - 4, 5.5, mat(kit.col(down(base)), "wood", 0.33), ch=1.2)
        p.slab(0, w, 0, 4, 7, mat(kit.col(down(base)), "wood"), ch=1)
    cv.lay(0, 0, w, h, build)


def boards_floor(cv, x0, y0, w, h, ramp, seed, row_h=16):
    seam, shade, body, light = ramp
    def build(p):
        p.slab(x0, x0 + w, y0, y0 + h, -0.9, mat(tuple(seam)), ch=0)
        for r in range((h + row_h - 1) // row_h):
            y, x, k = y0 + r * row_h, x0 - int(hash2(r, 1, seed) * 170), 0
            while x < x0 + w:
                ln = 150 + int(hash2(r, k, seed + 1) * 190)
                t = hash2(r, k, seed + 2)
                c = lerp(body, shade, 0.5) if t < 0.2 else lerp(body, shade, 0.25) if t < 0.5 else tuple(body) if t < 0.86 else lerp(body, light, 0.35)
                a, b = max(x, x0), min(x + ln, x0 + w)
                if b > a:
                    p.slab(a + 0.3, b - 0.3, y + 0.3, min(y + row_h, y0 + h) - 0.3, 0.25 * hash2(k, r, seed + 9), mat(c, "wood"), ch=0.55)
                    if hash2(r, k, seed + 7) > 0.8 and b - a > 50:
                        x_, y_, z_ = p.point(a + 16 + hash2(r, k, seed + 8) * (b - a - 32), y + 6 + 4 * hash2(k, r, 3), 0.1)
                        p.m.ball(x_, y_, z_, 2.6, mat(lerp(shade, seam, 0.4), "wood"), 1.7, 0.4, seg=12)
                x, k = x + ln, k + 1
    cv.lay(x0, y0, w, h, build)


def planks(cv, x0, y0, w, h, name, seed):
    boards_floor(cv, x0, y0, w, h, WL.wood(name), seed)


def _tiled(cv, x0, y0, w, h, a, b, seed, size, grout, dots, spread):
    def build(p):
        p.slab(x0, x0 + w, y0, y0 + h, -0.7, mat(grout), ch=0)
        for ty in range(0, h, size):
            for tx in range(0, w, size):
                t = a if (tx // size + ty // size) % 2 == 0 else b
                k = round((hash2(tx // size, ty // size, seed) - 0.5) * spread * 3) / 3
                p.slab(x0 + tx + 0.4, min(x0 + tx + size, x0 + w) - 0.4, y0 + ty + 0.4, min(y0 + ty + size, y0 + h) - 0.4, 0.4 * hash2(ty, tx, seed), mat(kit.col(t), "plain", k), ch=0.9)
                if dots and tx and ty:
                    x, y, z = p.point(x0 + tx, y0 + ty, 0.6)
                    p.m.add([(x - 2.6, y, z), (x, y - 2.6, z), (x + 2.6, y, z), (x, y + 2.6, z)], [[0, 1, 2, 3]], mat(dots[0]))
                    p.m.add([(x - 1, y, z + 0.1), (x, y - 1, z + 0.1), (x + 1, y, z + 0.1), (x, y + 1, z + 0.1)], [[0, 1, 2, 3]], mat(dots[1]))
    cv.lay(x0, y0, w, h, build)


def checker(cv, x0, y0, w, h, a, b, seed, size=32, dots=None):
    _tiled(cv, x0, y0, w, h, a, b, seed, size, lerp(a, down(a, 2), 0.6) if a != "N" else kit.col("G4"), dots, 0.7)


def tiles(cv, x0, y0, w, h, seed, a="T1", b="B3", size=32, grout="B1", dots=None):
    _tiled(cv, x0, y0, w, h, a, b, seed, size, lerp(a, grout, 0.6), dots, 1.0)


def flagstones(cv, x0, y0, w, h, base, seed, cell=38):
    """Slabs of split stone, no two alike, bedded close."""
    def build(p):
        from scipy.spatial import Voronoi
        nx, ny = w // cell + 5, h // cell + 5
        pts = np.array([((i - 2 + 0.15 + 0.7 * hash2(i, j, seed)) * cell, (j - 2 + 0.15 + 0.7 * hash2(j, i, seed + 1)) * cell) for j in range(ny) for i in range(nx)])
        vor = Voronoi(pts)
        p.slab(x0, x0 + w, y0, y0 + h, -1.0, mat(lerp(down(base), down(base, 2), 0.6), "stone"), ch=0)
        for n, reg in enumerate(vor.point_region):
            ring = vor.regions[reg]
            if not ring or -1 in ring:
                continue
            poly = np.clip(vor.vertices[ring], [-3, 0], [w + 3, h])
            if np.ptp(poly[:, 0]) < 3 or np.ptp(poly[:, 1]) < 3:
                continue
            mid = poly.mean(0)
            far = np.linalg.norm(poly - mid, axis=1, keepdims=True) + 1e-6
            rings = []
            up_ = 0.4 * hash2(n, 2, seed)
            for inset, z in ((0.9, -1.4), (0.9, up_ - 0.7), (2.0, up_)):
                q = mid + (poly - mid) * np.maximum(0.2, 1 - inset * 1.25 / far)
                rings.append([p.point(x0 + a, y0 + b, 0)[:2] + (z,) for a, b in q])
            k = len(poly)
            v = np.array(rings).reshape(-1, 3)
            area = sum(v[2 * k + i][0] * v[2 * k + (i + 1) % k][1] - v[2 * k + (i + 1) % k][0] * v[2 * k + i][1] for i in range(k))
            top = [2 * k + i for i in range(k)]
            f = [top if area > 0 else top[::-1]] + [[j * k + i, j * k + (i + 1) % k, (j + 1) * k + (i + 1) % k, (j + 1) * k + i] for j in (0, 1) for i in range(k)]
            p.m.add(v, f, mat(kit.col(base), "slab", round((hash2(n, 3, seed) - 0.5) * 3) / 3))
    cv.lay(x0, y0, w, h, build)


def earth(cv, x0, y0, w, h, base, seed):
    """Packed earth, trodden smooth in the middle, grit and straw by the forge."""
    def build(p):
        a = kit.noise(256, 256, 24, seed) - 0.5
        _sheet(p, x0, y0, w, h, mat(kit.col(base), "slab"), lambda x, r: 1.7 * float(a[int(r * 0.7) % 256, int(x * 0.5) % 256]), 6)
        for i in range(int(w * h / 1500)):
            px, py, k = x0 + hash2(i, 1, seed) * w, y0 + hash2(i, 2, seed) * h, hash2(i, 3, seed)
            x, y, z = p.point(px, py, 0.8)
            if k > 0.7:
                p.m.ball(x, y, z, 2.6, mat("G3", "stone"), 1.8, 1.5, lump=0.15, seg=9)
            elif k > 0.55:
                p.m.tube([(x, y, z + 0.4), (x + 7, y + (2 if k > 0.62 else -2), z + 0.4)], 0.5, mat("T2"), seg=5)
    cv.lay(x0, y0, w, h, build)


BUILDERS = {
    WL: {"boards": boards, "logs": logs, "lap": lap, "plaster": plaster, "stucco": stucco, "canvas_wall": canvas_wall, "fieldstone": fieldstone,
         "flagstones": flagstones, "earth": earth, "planks": planks, "wainscot": wainscot, "skirting": skirting, "cornice": cornice, "checker": checker},
    M: {"boards_floor": boards_floor, "tiles": tiles, "granite": granite, "board_formed": board_formed, "plaster": hotel_plaster, "timber": timber, "wainscot": hotel_wainscot},
}

# Flat pieces that stay as they are painted, and how far each stands out.
# STILL keep their colours exactly: the Native designs, and lamps.
HUNG = {
    M: {"tall_window": 2.5, "stained": 1.5, "sconce": 5, "wall_sign": 3, "arch": 3, "frieze": 0.6, "rug": 1.0, "door_side": 0, "door_front": 0, "inlay_border": 0, "carpet": 0},
    D: {"window": 2.5, "lancet": 2.5, "stained": 1.5, "frame": 3, "sign": 3, "clock": 3.5, "flag": 2.5, "cross": 3, "antlers": 6, "shelf": 7, "baskets": 3, "pegs": 5,
        "po_boxes": 3, "bars": 2, "notice_board": 3, "shirt_rack": 6, "sconce": 5, "bunting": 2, "rope_wall": 5, "topo": 2, "shoe_wall": 5, "gear_rail": 4, "park_print": 2.5,
        "snowshoes": 3, "skis": 3, "quilt": 2, "patches": 2},
    AR: {"_painting": 4, "_valley_map": 3, "_mural": 3, "_drape": 5},
}
STILL = {"frieze", "baskets", "sconce"}
ART = mat((1, 2, 3))     # what stands behind flat art: only its light is used


def _cut(mask):
    """A mask as few upright rectangles: (x0, x1, r0, r1)."""
    out, open_ = [], {}
    for r in range(mask.shape[0] + 1):
        runs = set()
        if r < mask.shape[0] and mask[r].any():
            e = np.flatnonzero(np.diff(np.concatenate([[0], mask[r].astype(np.int8), [0]])))
            runs = {(int(a), int(b)) for a, b in zip(e[::2], e[1::2])}
        for k in [k for k in open_ if k not in runs]:
            out.append((*k, open_.pop(k), r))
        for k in runs:
            open_.setdefault(k, r)
    return out


def _built(orig, new):
    @functools.wraps(orig)
    def run(cv, *a, **k):
        if not isinstance(cv, Room) or Room.art:
            return orig(cv, *a, **k)
        return new(cv, *a, **k)
    return run


def _hung(orig, name, out):
    @functools.wraps(orig)
    def run(cv, *a, **k):
        if not isinstance(cv, Room) or Room.art:
            return orig(cv, *a, **k)
        before, seen = cv.a.copy(), len(cv.panes)
        # painted at a third alpha so that a pixel of the same colour still tells
        cv.a[..., 3] = np.where(cv.a[..., 3] == 255, 254, cv.a[..., 3])
        Room.art += 1
        orig(cv, *a, **k)
        Room.art -= 1
        new = cv.a[..., 3] == 255
        cv.a[..., 3] = np.where(new, 255, before[..., 3])
        cv.still[new] = name in STILL
        cv.owner[new] = len(cv.solids)
        ys, xs = np.nonzero(new)
        if not len(ys):
            return
        x0, y0 = int(xs.min()), int(ys.min())
        part = new[y0:ys.max() + 1, x0:xs.max() + 1].copy()
        for x, y, view in cv.panes[seen:]:
            # the glass is set back in its sash
            h, w = view.shape[:2]
            glass = np.all(cv.a[y:y + h, x:x + w, :3] == view, axis=-1)
            part[max(0, y - y0):y - y0 + h, max(0, x - x0):x - x0 + w] &= ~glass
        base = float(cv.rise[new].max())
        p = base + out + 0.05
        cv.rise[new] = p if out else 0
        rects = _cut(part)
        back = _cut(new[y0:ys.max() + 1, x0:xs.max() + 1])
        art = ART

        def build(pl):
            # the wall behind is hidden, so what was built there makes no marks
            for a_, b_, r0, r1 in back:
                pl.slab(x0 + a_, x0 + b_, y0 + r0, y0 + r1, base + min(out, 1.4) if name != "rug" else out, art, ch=0)
            if out > 1.4:
                for a_, b_, r0, r1 in rects:
                    pl.slab(x0 + a_, x0 + b_, y0 + r0, y0 + r1, p, art, ch=0)
        cv.solids.append(["wall" if name == "arch" else cv.zone, 0, 0, build, y0, 0.0])
    return run


# ------------------------------------------------------------------ lighting

def furniture(room_id, W, H, wh, walls=True):
    """The room's furniture where its scene stands it, for its shadows, and
    the side and front walls as something to be in the lee of."""
    from pieces import FRAMES, PIECES
    out = Model()
    dark = mat("G3")
    for x0, x1, y0, y1 in ((-60, 32, -40, H), (W - 32, W + 60, -40, H), (0, W, -60, 32)) if walls else ():
        out.box(x0, x1, y0, y1, 0, 15, dark, ch=0)
    for p in AR.scene_props(room_id):
        if p["y"] < wh + 2:
            continue
        name = os.path.splitext(os.path.basename(p["tex"]))[0]
        w, h = AR._size(p["tex"], p.get("frames", 1))
        if name in PIECES:
            piece = PIECES[name](w, h, 0) if name in FRAMES else PIECES[name](w, h)
        else:
            piece = Model()
            piece.box(w * 0.2, w * 0.8, 0, 5, 0, h * 0.8, dark)
        out.join(piece, p["x"] - w / 2, H - p["y"], 0)
    return out


def light_room(cv, wh, room_id, walls=True):
    """Renders what was built and hung, and gives the Canvas its light."""
    W, H = cv.w, cv.h
    room, over = Model(), Model()
    over.mats, over.oid = room.mats, 30000
    for zone, dx, dy, build, top, sink in cv.solids:
        zone = zone or ("floor" if top + dy >= wh else "wall")
        build(Place(zone, W, H, wh, over if zone == "top" else room, dx, dy, sink))
    light, mid, oid = solid.render(room, W, H, hidden=furniture(room_id, W, H, wh, walls), floor=False, samples=6, quick=True, up=0.0, sup=2, soft=26.0, fill=0.62, sun_from=SUN, over=over)
    light, mid, oid = solid.shrink(light, mid, oid, 2)
    built = cv.a[..., 3] == BUILT
    zones = np.where(oid > 30000, 2, np.where(np.arange(H)[:, None] < wh, 0, 1))
    amount = np.zeros((H, W), np.float32)
    for k, name in enumerate(("wall", "floor", "top")):
        on = zones == k
        if on.any():
            amount[on] = np.log2(np.maximum(light[on], 1e-3) / np.median(light[on])) * solid.CONTRAST * GAIN[name]
    amount = np.clip(amount, -2.2, 1.3) + np.where(built, solid.lips(oid) * 0.8, 0)
    n = kit.LIGHT_PARTS
    lift = np.array([m.lift for m in room.mats] + [0], np.float32)[mid]
    q = np.round((amount + np.where(built, lift, 0)) * n).astype(np.int64)
    q = solid.clean(q + 64 + oid.astype(np.int64) * 256, 2) % 256 - 64
    glass = np.zeros((H, W), bool)
    for x, y, view in cv.panes:
        h, w = view.shape[:2]
        glass[y:y + h, x:x + w] |= np.all(cv.a[y:y + h, x:x + w, :3] == view, axis=-1)
    for k in range(len(cv.solids)):
        # a rug's own level is as painted, whatever the floor's is
        lying = ~built & (cv.owner == k) & (zones == 1)
        if lying.any():
            q[lying] -= int(np.median(q[lying]))
    # a painting is as bright as it was painted: light only leaves it, in shadow
    q[~built] = np.where(q[~built] < -1, q[~built] + 1, 0)
    q[glass | cv.still] = 0
    cols = np.array([m.color for m in room.mats] + [(0, 0, 0)], np.uint8)
    if ART in room.mats:
        # an edge pixel that caught the back of something flat takes its neighbour's colour
        from scipy.ndimage import distance_transform_edt
        near = distance_transform_edt((mid == room.mats.index(ART)) | ~built, return_distances=False, return_indices=True)
        mid = mid[tuple(near)]
    cv.a[built, :3] = cols[mid][built]
    cv.a[built, 3] = 255
    # flat things take less of it, so a painting's own light still reads
    cv.d += np.where(built, q, np.round(q * 0.7)) / n


def install():
    """Teaches the painters to build."""
    for mod, fns in BUILDERS.items():
        for name, fn in fns.items():
            setattr(mod, name, _built(getattr(mod, name), fn))
    PR._log_ends = _built(PR._log_ends, log_ends)
    for mod, fns in HUNG.items():
        for name, out in fns.items():
            setattr(mod, name, _hung(getattr(mod, name), name, out))
    for mod in (D, M, PR, AR, WL):
        mod.Canvas = Room

    def zoned(fn, zone):
        def run(cv, *a, **k):
            cv.zone = zone
            fn(cv, *a, **k)
            cv.zone = None
        return run
    PR.surround, AR.surround = zoned(PR.surround, "top"), zoned(AR.surround, "top")
    vignette = AR.vignette

    def lit(H, W, wh, strength=1.0):
        light_room(Room.last, wh, install.room)
        return vignette(H, W, wh, strength)
    AR.vignette = lit
    # the furniture throws its own shadows now; only lamps and fires are left
    shades = AR.furniture_light

    def lamps(delta, room_id, wall_h):
        d = np.zeros_like(delta)
        shades(d, room_id, wall_h)
        delta += np.maximum(d, 0)
    AR.furniture_light = lamps


def paint(room_id):
    """One room's finished Canvas."""
    install.room = room_id
    if room_id == "guardian_cave":
        import cave
        return cave.picture()
    if room_id in AR.ROOMS:
        return AR.ROOMS[room_id]()
    return PR.paint_spec(PR.CURRY[room_id]) if room_id in PR.CURRY else PR.paint(room_id)


def room_ids():
    return list(AR.ROOMS) + PR.room_ids() + list(PR.CURRY) + ["guardian_cave"]


def out_path(room_id):
    if room_id == "guardian_cave":
        return "assets/sprites/cave/cave_room.png"
    return PR.CURRY[room_id]["out"] if room_id in PR.CURRY else "assets/sprites/interiors/%s.png" % room_id
