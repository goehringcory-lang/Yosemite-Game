"""The drawing kit the animal painters share (Look Test C's rules).

An animal is built from soft shapes (capsules, ellipses, polygons) held as
signed distance fields. Shapes in one group melt into each other, so a rump,
a belly and a shoulder make one body with no seams; the group is lit from the
upper left as a rounded form and cut into four flat tones. Markings only
change which colour ramp a pixel uses, so a white rump or a barred flank
keeps the shading under it. The ramps are hue-shifted in OKLCh: shade leans
cool, light leans warm. Last comes a one pixel rim in OUTLINE.

The light is Blender's (light.py): every shape is worked out finer than a
pixel, raised into a rounded form with fur or feathers on it, and rendered
under the game's sun, so a neck shades the shoulder behind it and a belly
goes dark. The render is then read back into the four tones, a pixel at a
time. Without Blender (no bpy) the shapes are lit flat, by formula.

Coordinates are pixels: x to the right, y down, y = 0 at the ground under
the feet (so everything standing has negative y).
"""
from __future__ import annotations

import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "art32"))
from vivid import oklab_to_srgb, srgb_to_oklab  # noqa: E402

OUTLINE = "2a1c26"
## EyeShine finds an animal's eyes by this colour (nothing else may be as
## dark): one pixel for each eye that shows.
EYE = "0c0a08"
## The rest of an eye, dark but not EYE.
PUPIL = "231720"
GLINT = "fbf6ea"
NOSE = "2c1c22"

DEEP, SHADE, BASE, LIGHT = range(4)


def rgb(hex_: str) -> tuple[int, int, int]:
    return tuple(int(hex_[i:i + 2], 16) for i in (0, 2, 4))


def _turn(h: float, target: float, by: float) -> float:
    d = (target - h + 180.0) % 360.0 - 180.0
    return h + max(-by, min(by, d))


def ramp(hex_: str) -> list[tuple[int, int, int]]:
    """Four tones of a colour, dark to light, hue-shifted."""
    lab = srgb_to_oklab(np.array([rgb(hex_)], float) / 255.0)[0]
    L, C, h = lab[0], math.hypot(lab[1], lab[2]), math.degrees(math.atan2(lab[2], lab[1]))
    out = []
    # a black coat or wing needs its lights lifted to show its shape
    black = max(0.0, min((0.34 - L) / 0.1, 1.0))
    L += 0.03 * black
    warm = 3.0 if C > 0.1 and (h % 360.0) < 45.0 else 8.0  # a red stays red
    for dl, turn, gain in ((-0.19, 18.0, 0.76), (-0.09, 9.0, 0.96), (0.0, 0.0, 1.0), (0.075 + 0.075 * black, warm, 0.96)):
        l2 = min(max(L + dl * (0.55 + 0.45 * min(L / 0.5, 1.0)), 0.2), 0.985)
        h2 = _turn(h, 300.0, turn) if dl < 0 else _turn(h, 88.0, turn)
        c2 = C * gain
        a, b = c2 * math.cos(math.radians(h2)), c2 * math.sin(math.radians(h2))
        # a gray leans a touch blue-violet in the shade, cream in the light
        gray = max(0.0, 1.0 - C / 0.04)
        lean, at = (0.016 * -dl / 0.19, 290.0) if dl < 0 else (0.010 * dl / 0.075, 85.0)
        a += gray * lean * math.cos(math.radians(at))
        b += gray * lean * math.sin(math.radians(at))
        c = oklab_to_srgb(np.array([[l2, a, b]]))[0]
        out.append(tuple(int(round(float(v) * 255)) for v in c))
    return out


def halves(tones):
    """A ramp with the step between each two tones."""
    out = [tones[0]]
    for a, b in zip(tones, tones[1:]):
        out += [tuple((x + y + 1) // 2 for x, y in zip(a, b)), b]
    return out


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return b + (a - b) * h - k * h * (1.0 - h)


def lerp(a, b, t):
    return a + (b - a) * t


def mix(p, q, t):
    return (lerp(p[0], q[0], t), lerp(p[1], q[1], t))


def add(p, q):
    return (p[0] + q[0], p[1] + q[1])


def ik(top, foot, l1, l2, bend):
    """The joint between a top and a foot; bend 1 forward, -1 back."""
    dx, dy = foot[0] - top[0], foot[1] - top[1]
    d = max(math.hypot(dx, dy), 0.01)
    d2 = min(d, l1 + l2 - 0.01)
    a = (l1 * l1 - l2 * l2 + d2 * d2) / (2 * d2)
    h = math.sqrt(max(l1 * l1 - a * a, 0.0))
    ux, uy = dx / d, dy / d
    # the side of the leg toward +x is (uy, -ux) for a leg pointing down
    return (top[0] + ux * a + uy * h * bend, top[1] + uy * a - ux * h * bend)


## Samples to a pixel, each way.
FINE = 4


class Fig:
    """One frame of one animal. [fur]: how rough its coat is, in pixels."""

    def __init__(self, w: int, h: int, foot_row: int, ox: int = 0, fur: float = 0.6):
        # ox: how far x = 0 is from the cell's left edge
        self.w, self.h, self.foot, self.ox, self.fur = w, h, foot_row + 1, ox, fur
        at = lambda n: (np.arange(n * FINE) + 0.5) / FINE
        xs, ys = np.meshgrid(at(w) - ox, at(h) - self.foot)
        self.X, self.Y = xs, ys
        # each sample: how high it stands toward us, its colour, how many
        # tones it's moved by hand, and a flat tone if it has one
        self.high = np.full(xs.shape, np.nan)
        self.ink = np.zeros(xs.shape, int)
        self.move = np.zeros(xs.shape)
        self.fixed = np.full(xs.shape, -1)
        self.soft = np.zeros(xs.shape)
        self.level = 0.0
        self.crisp: list[tuple] = []
        self.inks: list[str] = []
        self.raw: dict[tuple[int, int], str] = {}

    # ---- shapes
    def cap(self, a, b, ra, rb=None):
        rb = ra if rb is None else rb
        dx, dy = b[0] - a[0], b[1] - a[1]
        n = max(dx * dx + dy * dy, 1e-6)
        t = np.clip(((self.X - a[0]) * dx + (self.Y - a[1]) * dy) / n, 0, 1)
        return np.hypot(self.X - a[0] - dx * t, self.Y - a[1] - dy * t) - (ra + (rb - ra) * t)

    def path(self, pts, rs):
        d = None
        for i in range(len(pts) - 1):
            c = self.cap(pts[i], pts[i + 1], rs[i], rs[i + 1])
            d = c if d is None else np.minimum(d, c)
        return d

    def ell(self, c, rx, ry, turn=0.0):
        t = math.radians(turn)
        x, y = self.X - c[0], self.Y - c[1]
        u, v = x * math.cos(t) + y * math.sin(t), -x * math.sin(t) + y * math.cos(t)
        k = np.hypot(u / rx, v / ry)
        g = np.hypot(u / rx ** 2, v / ry ** 2)
        return np.where(k < 1e-6, -min(rx, ry), k * (k - 1.0) / np.maximum(g, 1e-6))

    def poly(self, pts):
        d = np.full(self.X.shape, 1e9)
        inside = np.zeros(self.X.shape, bool)
        n = len(pts)
        for i in range(n):
            a, b = pts[i], pts[(i + 1) % n]
            d = np.minimum(d, self.cap(a, b, 0.0))
            cross = ((a[1] > self.Y) != (b[1] > self.Y))
            with np.errstate(divide="ignore", invalid="ignore"):
                x = (b[0] - a[0]) * (self.Y - a[1]) / ((b[1] - a[1]) or 1e-9) + a[0]
            inside ^= cross & (self.X < x)
        return np.where(inside, -d, d)

    def join(self, *ds, k=2.0):
        d = ds[0]
        for e in ds[1:]:
            d = smin(d, e, k)
        return d

    # ---- painting
    def _ink(self, hex_):
        if hex_ not in self.inks:
            self.inks.append(hex_)
        return self.inks.index(hex_)

    @property
    def on(self):
        return ~np.isnan(self.high)

    def paint(self, d, color, round_=5.0, dim=0, line=None):
        """A lit, rounded form. [dim] drops it that many tones (a far leg).
        [line] draws its edge over whatever it lies on, below that y (True:
        all the way round)."""
        mask = d < 0
        if not mask.any():
            return mask
        # as deep as it is thick, but no deeper than [round_] at the edge
        deep = np.clip(-d / round_, 0, 1)
        rise = np.sqrt(np.maximum(1.0 - (1.0 - deep) ** 2, 0.0)) * round_
        # each shape lies on the one before
        top = rise + self.level
        under = np.where(self.on, self.high, -np.inf)
        self.high[mask] = np.maximum(top, under + 0.25)[mask]
        self.level += 0.9
        self.ink[mask] = self._ink(color)
        self.move[mask] = -dim
        self.fixed[mask] = -1
        self.soft[mask] = min(round_ / 3.0, 1.0)
        if line is not None:
            edge = (d >= 0) & (d < 1.0) & self.on
            if line is not True:
                edge &= self.Y > line
            self.move[edge] = -2.5
        return mask

    def swell(self, at, rx, ry, by, within=None):
        """Muscle under the coat: raises it by [by] at [at] (a hollow if
        it's below nothing), dying away at [rx], [ry]."""
        q = ((self.X - at[0]) / rx) ** 2 + ((self.Y - at[1]) / ry) ** 2
        rise = by * np.clip(1.0 - q, 0.0, 1.0) ** 1.5
        m = self.on if within is None else within
        self.high[m] += rise[m]

    def mark(self, d, color, within=None, lift=0):
        """A marking: recolours what's under it, keeping its shading."""
        m = (d < 0) & self.on
        if within is not None:
            m &= within
        self.ink[m] = self._ink(color)
        self.move[m] += lift
        return m

    def shade(self, d, by=-1, within=None):
        m = (d < 0) & self.on
        if within is not None:
            m &= within
        self.move[m] += by

    def box(self, x, y, w, h, color, tone=None):
        """A flat, hard-edged block (tack, loads): lit on top, shaded at the
        right and below. x and y are whole pixels from the ground."""
        X, Y = np.floor(self.X).astype(int), np.floor(self.Y).astype(int)
        m = (X >= x) & (X < x + w) & (Y >= y) & (Y < y + h)
        self.ink[m] = self._ink(color)
        self.fixed[m] = BASE if tone is None else tone
        self.high[m] = np.where(self.on, self.high, 0.0)[m].max() + 0.6 if m.any() else 0.0
        self.level += 0.6
        if tone is None and h > 2:
            self.fixed[m & (Y == y)] = LIGHT
            self.fixed[m & (Y == y + h - 1)] = SHADE
        if tone is None and w > 3:
            self.fixed[m & (X == x + w - 1)] = SHADE

    def dot(self, x, y, color):
        """One pixel over everything, at whole pixels (y = -1 is the row
        the feet stand on)."""
        self.raw[(int(math.floor(x)) + self.ox, int(math.floor(y)) + self.foot)] = color

    def stroke(self, a, b, color):
        n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1]))) + 1
        for i in range(n + 1):
            p = mix(a, b, i / n)
            self.dot(p[0], p[1], color)

    def seen(self, x, y):
        c, r = int(math.floor(x)) + self.ox, int(math.floor(y)) + self.foot
        return 0 <= c < self.w and 0 <= r < self.h and self._cell(self.on, c, r).mean() >= 0.5

    def whole(self, mask):
        """A mask of samples as one of pixels: those half in it or more."""
        return mask.reshape(self.h, FINE, self.w, FINE).mean((1, 3)) >= 0.5

    @staticmethod
    def _cell(a, c, r):
        return a[r * FINE:(r + 1) * FINE, c * FINE:(c + 1) * FINE]

    def speckle(self, pts, color, on=None):
        """Marks on the coat only: each goes where there's animal under it."""
        for x, y in pts:
            c, r = int(math.floor(x)) + self.ox, int(math.floor(y)) + self.foot
            if self.seen(x, y) and (on is None or self.inks[np.bincount(self._cell(self.ink, c, r).ravel()).argmax()] in on):
                self._cell(self.ink, c, r)[:] = self._ink(color)
                self.crisp.append((r, c))

    @staticmethod
    def _grow(m):
        g = m.copy()
        g[1:] |= m[:-1]
        g[:-1] |= m[1:]
        g[:, 1:] |= m[:, :-1]
        g[:, :-1] |= m[:, 1:]
        return g

    @staticmethod
    def _tidy(tone, mask):
        """No lone pixels of a tone: clusters read, specks don't."""
        out = tone.copy()
        h, w = tone.shape
        for y, x in zip(*np.nonzero(mask)):
            near = [tone[y + b, x + a] for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))
                    if 0 <= x + a < w and 0 <= y + b < h and mask[y + b, x + a]]
            if len(near) >= 2 and tone[y, x] not in near:
                out[y, x] = max(set(near), key=near.count)
        return out

    def _read(self):
        """(tone in halves, ink) of each pixel out of its samples; -1 is empty."""
        import light
        lit = light.render(self.high, self.fur * self.soft, FINE)
        n = FINE * FINE
        blocks = lambda a: a.reshape(self.h, FINE, self.w, FINE).swapaxes(1, 2).reshape(self.h, self.w, n)
        on, ink, tone = blocks(self.on), blocks(self.ink), blocks(lit + self.move)
        count = np.stack([((ink == k) & on).sum(-1) for k in range(max(len(self.inks), 1))], -1)
        best = count.argmax(-1)
        mine = (ink == best[..., None]) & on
        mean = np.where(mine, tone, 0).sum(-1) / np.maximum(mine.sum(-1), 1)
        full = on.sum(-1) >= n * 0.5
        flat = blocks(self.fixed)
        flat = np.where(mine & (flat >= 0), flat, -1).max(-1)
        # half steps between the four tones, so a flank turns in the light
        out = np.clip(np.rint(mean * 2), DEEP, LIGHT * 2).astype(int)
        out = np.where(full, out, -1)
        for _ in range(2):
            out = self._tidy(out, full)
        out = np.where(full & (flat >= 0), flat * 2, out)
        for r, c in self.crisp:
            out[r, c] = max(out[r, c], SHADE * 2)
        return out, best

    def image(self, rim=True) -> np.ndarray:
        tone, ink = self._read()
        out = np.zeros((self.h, self.w, 4), np.uint8)
        ramps = np.array([halves(ramp(c)) for c in self.inks] or [[(0, 0, 0)] * 7], np.uint8)
        on = tone >= 0
        out[on, :3] = ramps[ink[on], tone[on]]
        out[on, 3] = 255
        if rim:
            edge = self._grow(on) & ~on
            out[edge] = (*rgb(OUTLINE), 255)
        for (x, y), c in self.raw.items():
            if 0 <= x < self.w and 0 <= y < self.h:
                out[y, x] = (*rgb(c), 255)
        return out


# ------------------------------------------------------------ gaits

def step(phase: float, reach: float, lift: float, duty: float):
    """Where a foot is in its cycle, from its rest: planted and sliding back
    under the body for [duty] of it, then lifted and swung forward."""
    p = phase % 1.0
    if p < duty:
        return (reach * (1.0 - 2.0 * p / duty), 0.0)
    q = (p - duty) / (1.0 - duty)
    s = q * q * (3.0 - 2.0 * q)
    return (-reach + 2.0 * reach * s, -lift * math.sin(math.pi * q))


## When each foot starts its stride: near hind, near fore, far hind, far
## fore. A walk is four even beats; a trot swings the diagonal pairs.
WALK = (0.0, 0.25, 0.5, 0.75)
TROT = (0.0, 0.5, 0.5, 0.0)


def gait(frame: int, frames: int, reach: float, lift: float, duty: float, beats=WALK):
    """The four feet of a walking frame (near hind, near fore, far hind, far
    fore), as offsets from where each stands at rest."""
    return [step(frame / frames - b, reach, lift, duty) for b in beats]


STILL = [(0.0, 0.0)] * 4
