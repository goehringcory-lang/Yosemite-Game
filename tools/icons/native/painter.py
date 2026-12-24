"""Native 32 px icon painter: 1 art pixel = 1 game pixel.

An icon is a list of shapes in 32-unit coordinates, painted back to front at
whatever size is asked (32 for the slot, smaller for the thing lying in the
world), so both come out at 1:1 grain with nothing scaled. Each shape has a
material (four palette tones: line, shadow, base, lit), is lit from the upper
left, and is edged in its line tone where it lies over another shape. The
whole drawing gets one closed 2c1b1a rim."""
from __future__ import annotations

import math
import os
import sys
import zlib

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "art32"))
import palette as P  # noqa: E402

N = {"%s%d" % (r, s): c for (r, s), c in zip(P.RAMP_OF, P.COLORS)}
N.update(lupine=N["accent0"], pink=N["accent1"], poppy=N["accent2"], snow=N["accent3"], ink=(0x2c, 0x1b, 0x1a))
RIM = N["ink"]


def _m(s: str):
    return [N[k] for k in s.split()]


# line, shadow, base, lit
MATS = {
    "red": _m("bark1 poppy poppy pink"), "crimson": _m("ink bark1 poppy amber1"),
    "pink": _m("poppy poppy pink snow"), "rose": _m("bark2 amber0 pink snow"),
    "purple": _m("night1 night1 lupine merced4"), "blue": _m("merced0 merced1 merced2 merced3"),
    "sky": _m("merced1 merced3 merced4 merced5"), "navy": _m("night0 merced0 merced1 merced2"),
    "ink": _m("night0 night0 granite0 granite1"), "iron": _m("night0 granite0 granite1 granite2"),
    "metal": _m("granite0 granite1 granite3 granite5"), "steel": _m("granite0 granite2 granite3 granite4"),
    "stone": _m("granite1 granite2 granite3 granite4"), "white": _m("granite2 granite4 snow snow"),
    "cream": _m("tan1 tan3 granite5 snow"), "paper": _m("tan1 granite4 granite5 snow"),
    "straw": _m("tan0 tan2 tan3 granite5"), "tan": _m("bark1 tan0 tan1 tan3"),
    "khaki": _m("tan0 tan1 tan3 granite5"), "crust": _m("bark1 bark2 bark3 tan2"),
    "wood": _m("ink bark1 bark2 bark3"), "brown": _m("ink bark1 bark2 tan1"),
    "choc": _m("ink ink bark1 bark2"), "gold": _m("oak0 oak1 oak2 oak3"),
    "yellow": _m("oak0 oak2 oak3 granite5"), "orange": _m("amber0 amber0 amber1 amber2"),
    "flame": _m("amber0 amber1 amber2 amber3"), "rust": _m("bark1 bark2 amber0 amber1"),
    "leaf": _m("pine0 pine1 pine2 pine3"), "pine": _m("pine0 pine0 pine1 pine2"),
    "lime": _m("pine2 meadow0 meadow1 meadow3"), "sage": _m("pine2 pine3 meadow2 meadow3"),
    "olive": _m("bark1 pine2 pine3 meadow1"),
}

LIGHT = (-0.62, -0.78)
LIGHT_FILE = os.path.join(HERE, "light.npz")
# what glints, and the tone of the glint
SHINE = {"metal": N["snow"], "steel": N["granite5"], "iron": N["granite3"], "ink": N["granite2"], "gold": N["granite5"],
         "yellow": N["snow"], "white": N["snow"], "blue": N["merced4"], "sky": N["snow"], "navy": N["merced3"],
         "red": N["pink"], "crimson": N["pink"], "purple": N["merced5"], "leaf": N["meadow1"], "lime": N["meadow3"],
         "pine": N["pine3"], "wood": N["tan2"], "brown": N["tan2"], "choc": N["bark3"], "crust": N["tan3"],
         "orange": N["amber3"], "rust": N["amber2"], "tan": N["granite5"], "stone": N["granite5"]}
# light on a plain face turned to you is about 1; where one tone ends and the next begins
CUTS = (0.34, 0.74, 1.13, 1.40)
PLAIN = 128.0


def _grid(size):
    step = 32.0 / size
    c = (np.arange(size) + 0.5) * step
    return np.meshgrid(c, c)


class Shape:
    def __init__(self, mat, shade, line):
        self.mat, self.shade, self.line = mat, shade, line

    def mask(self, X, Y, px):
        raise NotImplementedError


class Ellipse(Shape):
    def __init__(self, cx, cy, rx, ry, mat, shade="ball", line=True, angle=0):
        super().__init__(mat, shade, line)
        self.c, self.r, self.a = (cx, cy), (rx, ry), math.radians(angle)

    def mask(self, X, Y, px):
        dx, dy = X - self.c[0], Y - self.c[1]
        ca, sa = math.cos(self.a), math.sin(self.a)
        u, v = dx * ca + dy * sa, -dx * sa + dy * ca
        return (u / self.r[0]) ** 2 + (v / self.r[1]) ** 2 <= 1.02


class Poly(Shape):
    def __init__(self, pts, mat, shade="flat", line=True):
        super().__init__(mat, shade, line)
        self.pts = pts

    def mask(self, X, Y, px):
        inside = np.zeros(X.shape, bool)
        n = len(self.pts)
        for i in range(n):
            (x0, y0), (x1, y1) = self.pts[i], self.pts[(i + 1) % n]
            if y0 == y1:
                continue
            cross = ((Y >= min(y0, y1)) & (Y < max(y0, y1)) & (X < x0 + (Y - y0) * (x1 - x0) / (y1 - y0)))
            inside ^= cross
        return inside


class Line(Shape):
    """A thick polyline; width in 32-units, never thinner than 1 px."""

    def __init__(self, pts, width, mat, shade="flat", line=True):
        super().__init__(mat, shade, line)
        self.pts, self.w = pts, width

    def mask(self, X, Y, px):
        half = max(self.w, px * 1.05) / 2.0
        out = np.zeros(X.shape, bool)
        pts = self.pts if len(self.pts) > 1 else self.pts * 2
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            vx, vy = x1 - x0, y1 - y0
            L2 = vx * vx + vy * vy
            t = np.clip(((X - x0) * vx + (Y - y0) * vy) / L2, 0, 1) if L2 else 0
            out |= np.hypot(X - x0 - t * vx, Y - y0 - t * vy) <= half + 1e-6
        return out


# ---------------------------------------------------------------- the short names

def E(cx, cy, rx, ry, mat, shade="ball", **k):
    return Ellipse(cx, cy, rx, ry, mat, shade, **k)


def G(pts, mat, shade="flat", **k):
    return Poly(pts, mat, shade, **k)


def R(x0, y0, x1, y1, mat, shade="flat", c=0, **k):
    """A box from (x0, y0) to (x1, y1), corners cut by c."""
    if c:
        pts = [(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)]
    else:
        pts = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
    return Poly(pts, mat, shade, **k)


def L(pts, width, mat, shade="flat", **k):
    return Line(pts, width, mat, shade, **k)


class Cut(Ellipse):
    """A hole clean through the drawing (the rim closes round it)."""


def C(cx, cy, rx, ry):
    return Cut(cx, cy, rx, ry, "ink")


class Detail:
    """Single-pixel detail painted over the shapes: a colour name, or
    (material, tone). Only lands on the drawing unless free=True."""

    def __init__(self, pts, color, line=False, free=False):
        self.pts, self.color, self.is_line, self.free = pts, color, line, free


def D(color, *pts, **k):
    """Dots."""
    return Detail(list(pts), color, **k)


def S(color, *pts, **k):
    """A 1 px stroke through the points."""
    return Detail(list(pts), color, line=True, **k)


# ---------------------------------------------------------------- painting

def _shade(m, X, Y, shade, brush=1):
    """Tone (1 shadow, 2 base, 3 lit) for every pixel of mask m."""
    tone = np.full(m.shape, 2, np.int8)
    ys, xs = np.nonzero(m)
    if not len(ys):
        return tone
    x0, x1 = X[m].min(), X[m].max()
    y0, y1 = Y[m].min(), Y[m].max()
    nx = (X - (x0 + x1) / 2) / max((x1 - x0) / 2, 0.5)
    ny = (Y - (y0 + y1) / 2) / max((y1 - y0) / 2, 0.5)
    # is there still shape [brush] pixels that way? (the width of a bevel)
    pad = np.pad(m, brush)
    h, w = m.shape
    up, left = pad[:h, brush:brush + w], pad[brush:brush + h, :w]
    down, right = pad[2 * brush:, brush:brush + w], pad[brush:brush + h, 2 * brush:]
    big = min(x1 - x0, y1 - y0) >= 3
    if shade == "ball":
        t = nx * LIGHT[0] + ny * LIGHT[1]
        tone[t < -0.32] = 1
        tone[t > 0.52] = 3
        if big:
            tone[m & (~down | ~right) & (t < 0.1)] = 1
    elif shade == "cyl":          # round across, lit on the left
        tone[nx < -0.35] = 3
        tone[nx > 0.3] = 1
    elif shade == "roll":         # round top to bottom
        tone[ny < -0.35] = 3
        tone[ny > 0.3] = 1
    elif shade == "flat":
        if big:
            tone[m & (~down | ~right)] = 1
            tone[m & (~up | ~left) & (tone == 2)] = 3
    elif shade in ("dark", "base", "light"):
        tone[:] = {"dark": 1, "base": 2, "light": 3}[shade]
    return tone


def stamp(shapes) -> int:
    """A number that changes when the drawing does."""
    out = []
    for s in shapes:
        out.append((type(s).__name__, sorted((k, repr(v)) for k, v in vars(s).items())))
    return zlib.crc32(repr(out).encode())


_lights: dict | None = None


def light_of(key, shapes, size):
    """Blender's light on this icon at size x size, or None if it has none."""
    global _lights
    if _lights is None:
        _lights = dict(np.load(LIGHT_FILE)) if os.path.exists(LIGHT_FILE) else {}
    a = _lights.get("%s:%08x" % (key, stamp(shapes)))
    if a is None:
        return None
    from PIL import Image  # noqa: PLC0415
    return np.asarray(Image.fromarray(a).resize((size, size), Image.BOX), np.float32) / PLAIN


def _settle(tone, m):
    """No lone pixels: one takes the tone most of its neighbours have."""
    t = np.pad(np.where(m, tone, -1), 1, constant_values=-1)
    near = np.stack([t[:-2, 1:-1], t[2:, 1:-1], t[1:-1, :-2], t[1:-1, 2:]])
    lone = m & (near != tone).all(axis=0) & (near >= 0).any(axis=0)
    count = np.stack([(near == k).sum(axis=0) for k in range(5)])
    return np.where(lone, count.argmax(axis=0), tone).astype(np.int8)


def paint(shapes, size=32, key=None):
    """The shapes on a size x size canvas, rimmed. RGBA uint8. With its [key]
    an icon is shaded by its light from Blender."""
    light = light_of(key, shapes, size) if key else None
    X, Y = _grid(size)
    px = 32.0 / size
    k = size / 32.0
    out = np.zeros((size, size, 4), np.uint8)
    pad_px = max(1, round(3 * k))
    lo, hi = pad_px, size - 1 - pad_px
    brush = max(1, round(k))  # details and bevels, in pixels
    box = np.zeros((size, size), bool)
    box[lo:hi + 1, lo:hi + 1] = True
    filled = np.zeros((size, size), bool)
    for s in shapes:
        if isinstance(s, Detail):
            col = N[s.color] if isinstance(s.color, str) else MATS[s.color[0]][s.color[1]]
            pts = [(int(math.floor(x * k)), int(math.floor(y * k))) for x, y in s.pts]
            cells = []
            if s.is_line:
                for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
                    n = max(abs(x1 - x0), abs(y1 - y0), 1)
                    cells += [(round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n)) for i in range(n + 1)]
            else:
                cells = pts
            cells = [(x + i, y + j) for x, y in cells for i in range(brush) for j in range(brush)]
            for x, y in cells:
                if 0 <= x < size and 0 <= y < size and box[y, x] and (filled[y, x] or s.free):
                    out[y, x] = (*col, 255)
                    filled[y, x] = True
            continue
        m = s.mask(X, Y, px) & box
        if isinstance(s, Cut):
            filled &= ~m
            out[m] = 0
            continue
        if not m.any():
            continue
        mat = MATS[s.mat]
        if light is not None:
            tones = np.digitize(light, CUTS).astype(np.int8)
            if s.shade in ("dark", "light"):            # a hollow stays dark, a lit face light
                tones = np.clip(tones - 1, 0, 1) if s.shade == "dark" else np.clip(tones + 1, 2, 4)
            if s.mat not in SHINE:
                tones = np.minimum(tones, 3)
            if min(m.any(axis=0).sum(), m.any(axis=1).sum()) <= 2 * brush:
                tones = np.maximum(tones, 1)            # thin things keep their colour
            tones = _settle(tones, m)
            ramp = [*mat, SHINE.get(s.mat, mat[3])]
        else:
            tones, ramp = _shade(m, X, Y, s.shade, brush), mat
        for t, c in enumerate(ramp):
            out[m & (tones == t)] = (*c, 255)
        if s.line and (filled & ~m).any():
            under = filled & ~m
            p = np.pad(under, 1)
            edge = m & (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:])
            # keep thin shapes their own colour
            q = np.pad(m, 1)
            core = q[1:-1, 1:-1] & ((q[:-2, 1:-1] & q[2:, 1:-1]) | (q[1:-1, :-2] & q[1:-1, 2:]))
            if edge.sum() < 0.75 * m.sum() and core.any():
                out[edge] = (*mat[0], 255)
        filled |= m
    p = np.pad(filled, 1)
    ring = ~filled & (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:])
    out[ring] = (*RIM, 255)
    return out
