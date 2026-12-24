"""A building as solid things, for Blender to light.

`Solid` stands in for the canvas the painters in tools/art32/buildings32 draw
on. Their parts (roofs, walls, windows, doors) come here as shapes, placed by
where they show in the picture: X across and Y down in game pixels, and `p`,
how far they stand out toward you (the front wall is 0). What a painter still
draws pixel by pixel (letters, a towel, a tuft of grass) is kept as painted
and becomes a thin card that casts a shadow and takes one.

The camera looks a little down (PITCH), so treads, sills and caps show their
tops; `spot` puts a thing where it must be to land on its picture pixel.
"""
from __future__ import annotations

import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "art32", "buildings32"))
import kit as T  # noqa: E402
import fine  # noqa: E402

# stuff the painters' ramps have no name for: nylon, a green house, packed dirt
T.RAMPS.update({
    "orange": ["7a3420", "b5552a", "dc7a34", "f0a050", "fbca84"],
    "azure": ["1f3a5c", "2f5f8e", "4a8bb8", "78b4d2", "b0dae8"],
    "siding": ["3c5540", "5b7a52", "7d9b69", "9fb886", "c4d4a8"],
    "lawn": ["4a6230", "6d8638", "91a645", "b0bd58", "ced47c"],
    "dirt": ["3f2b20", "654630", "8a653f", "a98450", "c6a670"],
})

PITCH = math.radians(17)
SIN, COS = math.sin(PITCH), math.cos(PITCH)
RAMP = {r: i + 1 for i, r in enumerate(T.RAMPS)}        # 0 is nothing
RAMPS = list(T.RAMPS)
CARD = 63                                               # "as painted" in the id pass


def spot(x, y, p):
    """The place in the world that shows at picture (x, y), standing out p."""
    return (x, -p, (-y + p * SIN) / COS)


class Solid(fine.Canvas):
    def __init__(self, w: int, h: int):
        super().__init__(w, h)
        self.verts: list = []
        self.faces: list = []
        self.paint: list = []                           # (ramp number, tone) of each face
        self.smooth: list = []
        self.snow = ([], [], [], [])                    # the same, only when it lies
        self.D = np.zeros((self.H, self.W), np.float32)     # how far out the front thing is
        self.card = np.full((self.H, self.W), np.nan, np.float32)
        self.M = np.zeros((self.H, self.W), np.float32)     # weathering, in tones
        self.MD = np.zeros((self.H, self.W), np.float32)
        self.roofs: list = []
        self.summer: list = []                          # (first, end) of the faces that winter takes away
        self.clear: list = []                           # (x, y, w, h, p): words that snow stays behind
        self.pasted: list = []
        self.eave_p = 9.0
        self.p = 0.0                                    # what walls stand on
        self.raise_by = 0.8                             # a card's thickness

    # ------------------------------------------------------------- shapes
    def add(self, pts, faces, ramp, tone, smooth=False, snow=False, world=False) -> None:
        v, f, c, s = self.snow if snow else (self.verts, self.faces, self.paint, self.smooth)
        n = len(v)
        v.extend(pts if world else [spot(*q) for q in pts])
        for k, q in enumerate(faces):
            f.append([i + n for i in q])
            t = tone[k] if isinstance(tone, (list, tuple, np.ndarray)) else tone
            c.append((RAMP[ramp], t))
            s.append(smooth)

    def cover(self, x, y, w, h, p) -> None:
        """What was painted there is behind something now."""
        x0, y0, x1, y1 = (int(round(v)) for v in (x, y, x + w, y + h))
        s = (slice(max(y0, 0), max(y1, 0)), slice(max(x0, 0), max(x1, 0)))
        self.card[s] = np.nan
        self.G[s] = 0
        self.M[s] = 0
        self.D[s] = p

    def front(self, x, y, w, h) -> float:
        s = self.D[max(int(y), 0):max(int(math.ceil(y + h)), 1), max(int(x), 0):max(int(math.ceil(x + w)), 1)]
        return float(s.max()) if s.size else 0.0

    def box(self, x, y, w, h, c, edge=None):            # the painters' own box, in cells
        super().box(x, y, w, h, c, edge or T.INK)

    def block(self, x, y, w, h, p, c, deep=3.0, cut=0.8, tilt=(0.0, 0.0), snow=False, cover=True) -> None:
        """A box whose front shows at x, y, w, h, its edges chamfered by
        `cut`. `tilt` leans the face: how much further out its right side and
        its foot stand."""
        if w <= 0 or h <= 0:
            return
        ramp, tone = c
        cut = min(cut, w / 2.2, h / 2.2)
        cx, cy = x + w / 2, y + h / 2

        def out(X, Y, q):
            return (X, Y, q + (X - cx) / w * tilt[0] + (Y - cy) / h * tilt[1])
        ring = lambda i, q: [out(x + i, y + i, q), out(x + w - i, y + i, q), out(x + w - i, y + h - i, q), out(x + i, y + h - i, q)]
        if cut > 0.05:
            pts = ring(cut, p) + ring(0, p - cut)
            faces = [[3, 2, 1, 0]] + [[i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i] for i in range(4)]
            n = 4
        else:
            pts, faces, n = ring(0, p), [[3, 2, 1, 0]], 0
        # straight back from the front's rim, so its top shows from above
        rim = [spot(*q) for q in pts]
        back = [(a, b + deep, z) for a, b, z in rim[n:n + 4]]
        faces += [[n + i, n + (i + 1) % 4, len(pts) + (i + 1) % 4, len(pts) + i] for i in range(4)]
        self.add(rim + back, faces, ramp, tone, snow=snow, world=True)
        if cover and not snow:
            self.cover(x, y, w, h, p)

    def sheet(self, corners, c, thick=1.5, snow=False) -> None:
        """A flat slab through four picture corners (x, y, p), clockwise from
        the top left, `thick` deep."""
        ramp, tone = c
        a = [spot(*q) for q in corners]
        b = [(x, y + thick, z) for x, y, z in a]
        self.add(a + b, [[3, 2, 1, 0]] + [[i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i] for i in range(4)], ramp, tone,
                 snow=snow, world=True)

    def lump(self, x, y, p, rx, ry, c, deep=None, snow=False, n=8) -> None:
        """An egg shape: apples, moss, river stones, shrubs."""
        ramp, tone = c
        deep = deep or min(rx, ry)
        cx, cy, cz = spot(x, y, p)
        pts, faces = [], []
        rows = 5
        for j in range(rows + 1):
            a = math.pi * j / rows
            for i in range(n):
                b = 2 * math.pi * i / n
                pts.append((cx + rx * math.sin(a) * math.cos(b), cy + deep * math.sin(a) * math.sin(b), cz + ry * math.cos(a)))
        for j in range(rows):
            for i in range(n):
                k = (i + 1) % n
                faces.append([j * n + i, j * n + n + i, j * n + n + k, j * n + k])
        self.add(pts, faces, ramp, tone, True, snow, True)

    def rod(self, x0, y0, x1, y1, r, p, c, r1=None, n=10, caps=True, flat=False) -> None:
        """A round bar from one picture point to another, its middle at p."""
        ramp, tone = c
        r1 = r if r1 is None else r1
        a, b = np.array(spot(x0, y0, p)), np.array(spot(x1, y1, p))
        d = b - a
        ln = np.linalg.norm(d)
        if ln < 1e-6:
            return
        d /= ln
        u = np.array((0.0, -1.0, 0.0))                  # toward you
        u -= d * u.dot(d)
        u /= np.linalg.norm(u)
        v = np.cross(d, u)
        pts, faces = [], []
        for q, rr in ((a, r), (b, r1)):
            for i in range(n):
                t = 2 * math.pi * i / n
                pts.append(tuple(q + (u * math.cos(t) + v * math.sin(t)) * rr))
        for i in range(n):
            k = (i + 1) % n
            faces.append([i, k, n + k, n + i])
        self.add(pts, faces, ramp, tone, not flat, world=True)
        if caps:
            self.add(pts, [list(range(n))[::-1], list(range(n, 2 * n))], ramp, tone, world=True)
        lo, hi = min(y0, y1), max(y0, y1)
        m = max(r, r1)
        if abs(x1 - x0) >= abs(y1 - y0):
            if abs(y1 - y0) < 1:
                self.cover(min(x0, x1), lo - m, abs(x1 - x0), 2 * m, p + m)
        elif abs(x1 - x0) < 1:
            self.cover(x0 - m, lo, 2 * m, hi - lo, p + m)

    def disc(self, x, y, r, p, c, deep=4, n=12) -> None:
        """The sawn end of a log, facing you."""
        ramp, tone = c
        cx, cy, cz = spot(x, y, p)
        pts = [(cx + r * math.cos(2 * math.pi * i / n), cy, cz + r * math.sin(2 * math.pi * i / n)) for i in range(n)]
        pts += [(a, b + deep, z) for a, b, z in pts]
        self.add(pts, [list(range(n))] + [[i, n + i, n + (i + 1) % n, (i + 1) % n] for i in range(n)], ramp, tone, world=True)
        self.cover(x - r, y - r, 2 * r, 2 * r, p)

    def cloth(self, x0, x1, y0, y1, depth, c, edges=None, step=1.5, snow=False, thick=0.0, tone=None) -> None:
        """A soft surface over rows y0..y1: `depth(x, y)` arrays of p, and
        `edges(y)` its left and right side at a row."""
        ramp, base = c
        ny = max(2, int((y1 - y0) / step) + 1)
        nx = max(2, int((x1 - x0) / step) + 1)
        ys = np.linspace(y0, y1, ny)
        u = np.linspace(0, 1, nx)
        X, Y = np.zeros((ny, nx)), np.repeat(ys[:, None], nx, 1)
        for j, y in enumerate(ys):
            a, b = edges(y) if edges else (x0, x1)
            X[j] = a + (b - a) * u
        P = depth(X, Y)
        pts = [spot(X[j, i], Y[j, i], P[j, i]) for j in range(ny) for i in range(nx)]
        faces, tones = [], []
        for j in range(ny - 1):
            for i in range(nx - 1):
                k = j * nx + i
                faces.append([k, k + nx, k + nx + 1, k + 1])
                tones.append(base if tone is None else base + tone((X[j, i] + X[j, i + 1]) / 2, (ys[j] + ys[j + 1]) / 2))
        if thick:                                       # a hem along the foot
            n = len(pts)
            pts += [(q[0], q[1] + thick, q[2]) for q in pts[(ny - 1) * nx:ny * nx]]
            for i in range(nx - 1):
                k = (ny - 1) * nx + i
                faces.append([k, n + i, n + i + 1, k + 1])
                tones.append(base)
        self.add(pts, faces, ramp, tones, True, snow, True)
        if not snow:
            for j in range(int(y0), int(math.ceil(y1))):
                a, b = edges(j) if edges else (x0, x1)
                p = float(depth(np.array([[(a + b) / 2]]), np.array([[float(j)]]))[0, 0])
                self.cover(a, j, b - a, 1, p)

    # ------------------------------------------------------- paint on top
    def mark(self, x, y, w, h, d) -> None:
        """Weathering: `d` tones lighter or darker on whatever is in front."""
        s = (slice(max(int(y), 0), max(int(y + h), 0)), slice(max(int(x), 0), max(int(x + w), 0)))
        self.M[s] = d
        self.MD[s] = self.D[s]

    def R(self, x, y, w, h, c) -> None:
        x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, self.W), min(y + h, self.H)
        if x1 <= x0 or y1 <= y0:
            return
        super().R(x, y, w, h, c)
        s = (slice(y0, y1), slice(x0, x1))
        old = self.card[s]
        # a stroke on a card lies in it; on anything else it makes a new one
        base = float(np.nanmax(old)) if not np.isnan(old).all() else float(self.D[s].max()) + self.raise_by
        self.card[s] = base
        self.D[s] = np.maximum(self.D[s], base)
        self.M[s] = 0

    def Shade(self, x, y, w, h, d) -> None:
        """The sun does this now."""

    def on_glass(self) -> np.ndarray:
        return self.G[..., 3] > 0

    def cards(self) -> None:
        """Turns what is still painted into thin cards."""
        done = np.isnan(self.card)
        for y in range(self.H):
            x = 0
            while x < self.W:
                if done[y, x]:
                    x += 1
                    continue
                p = self.card[y, x]
                x1 = x
                while x1 < self.W and not done[y, x1] and self.card[y, x1] == p:
                    x1 += 1
                y1 = y + 1
                while y1 < self.H and not done[y1, x:x1].any() and (self.card[y1, x:x1] == p).all():
                    y1 += 1
                done[y:y1, x:x1] = True
                n = len(self.paint)
                self.block(x, y, x1 - x, y1 - y, float(p), ("ink", 0), deep=1.6, cut=0.0, cover=False)
                self.paint[n:] = [(CARD, 0)] * (len(self.paint) - n)
                x = x1

    def finish(self) -> None:
        """The painters call this last: tidy what was painted in cells."""
        if getattr(self, "finished", False):
            return
        self.finished = True
        card = ~np.isnan(self.card)
        hid = np.where(card, self.A, 0)
        self.A = hid
        self.coarse &= card
        self._thin_ink()
        self._smooth()
        self.A = np.where(card, self.A, 0)
        self.cards()

    outline = finish
