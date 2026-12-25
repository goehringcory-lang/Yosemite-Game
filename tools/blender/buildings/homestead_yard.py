"""Everything that comes to stand in your yard: the camp things, the gear
tent's fittings and what sits on the porch (scripts/story/camp_piece.gd and
cabin_piece.gd draw these pictures). Each is laid out round the point it
stands on, in game pixels, as the scripts do. Things that change (a rope on
its hook, flames, what is growing) are still drawn there, on top."""
from __future__ import annotations

import math

import parts as P
import shapes
from camp import _bed
from home import FONT, ridge_tent
from odd import flat
from parts import h2, rnd

DIR = "homestead/yard/"
AT: dict = {}                                           # name -> its picture's top left corner


class Pen:
    """Shapes placed from the point a thing stands on."""

    def __init__(self, cv, ox, oy):
        self.cv, self.ox, self.oy = cv, ox, oy

    def b(self, x, y, w, h, p, ramp, tone, deep=4.0, cut=0.7):
        self.cv.block(x + self.ox, y + self.oy, w, h, p, (ramp, tone), deep=deep, cut=cut)

    def rod(self, x0, y0, x1, y1, r, p, ramp, tone, n=10, r1=None):
        self.cv.rod(x0 + self.ox, y0 + self.oy, x1 + self.ox, y1 + self.oy, r, p, (ramp, tone), n=n, r1=r1)

    def lump(self, x, y, p, rx, ry, ramp, tone, deep=None, n=8):
        self.cv.lump(x + self.ox, y + self.oy, p, rx, ry, (ramp, tone), deep=deep, n=n)

    def disc(self, x, y, r, p, ramp, tone, deep=3.0, n=12):
        self.cv.disc(x + self.ox, y + self.oy, r, p, (ramp, tone), deep=deep, n=n)

    def flat(self, x, y, w, h, p, ramp, tone, run=1.4):
        flat(self.cv, x + self.ox, y + self.oy, w, h, p, (ramp, tone), run=run)

    def sheet(self, pts, ramp, tone, thick=1.0):
        self.cv.sheet([(x + self.ox, y + self.oy, p) for x, y, p in pts], (ramp, tone), thick=thick)

    def ink(self, x, y, w, h, ramp, tone):
        old, self.cv.raise_by = self.cv.raise_by, 0.15
        self.cv.R(int(x + self.ox), int(y + self.oy), w, h, (ramp, tone))
        self.cv.raise_by = old

    def mark(self, x, y, w, h, d):
        self.cv.mark(x + self.ox, y + self.oy, w, h, d)

    def tuft(self, x, y=1, p=3, seed=1, tall=5):
        P.tuft(self.cv, x + self.ox, y + self.oy, p, seed, tall)

    def stones(self, x, y, w, h, seed, course=6, deep=6.0, p=0.0, grain=(6, 6)):
        old, self.cv.p = self.cv.p, p
        P._masonry(self.cv, x + self.ox, y + self.oy, w, h, seed, "stone", course=course, light=1, grain=grain, deep=deep)
        self.cv.p = old

    # ---------------------------------------------------- joined from those
    def post(self, x, top, r=1.7, p=0.0, foot=0.5, ramp="wood"):
        self.rod(x, foot, x, top, r, p, ramp, 2.4)
        self.rod(x, top + 0.8, x, top, r, p, ramp, 3.1, r1=r * 0.7)
        self.mark(x - 1, top + 4, 1, max(3, (foot - top) * 0.3), -0.7)

    def planks(self, x, y, w, h, p, ramp, tone, rows=2, deep=6.0, seed=1):
        """Boards laid across, one over another."""
        for k in range(rows):
            hh = h / rows
            self.b(x, y + k * hh, w, hh - 0.3, p + rnd(k, 1, seed, 0.2), ramp, tone + rnd(k, 2, seed, 0.35), deep, 0.6)
            self.mark(x + 2 + h2(k, 3, seed) * w * 0.4, y + k * hh + hh / 2, w * 0.3, 1, -0.7)

    def top(self, x, y, w, p, ramp, tone, deep=8.0, thick=3.0):
        """A table's top: its lit surface and front edge."""
        self.flat(x, y, w, deep * 0.4, p, ramp, tone + 0.2, run=2.4)
        self.b(x, y + deep * 0.4, w, thick, p, ramp, tone - 0.3, 3, 0.5)
        self.mark(x + w * 0.2, y + 1, w * 0.4, 1, -0.6)

    def coil(self, x, y, r, p, ramp="crimson"):
        for k, rr in enumerate((r, r * 0.7)):
            q = [(x + rr * 0.8 * math.cos(a), y + rr * math.sin(a)) for a in [i * math.pi / 5 for i in range(11)]]
            for a, b in zip(q, q[1:]):
                self.rod(*a, *b, 0.9, p + k * 0.6, ramp, 2 + k * 0.7, n=5)

    def board(self, x, y, w, h, p, ramp="wood", tone=2.5, seed=1):
        self.planks(x, y, w, h, p, ramp, tone, max(1, round(h / 6)), 2.0, seed)

    def paper(self, x, y, w, h, p, tone=3.2):
        self.b(x, y, w, h, p, "cream", tone, 0.6, 0.0)

    def words(self, x, y, text, ramp="bark", tone=0):
        for g in text:
            rows = FONT[g].split()
            for j, row in enumerate(rows):
                for i, on in enumerate(row):
                    if on == "1":
                        self.ink(x + i, y + j, 1, 1, ramp, tone)
            x += len(rows[0]) + 1


THINGS: dict = {}


def thing(x0, y0, x1, y1):
    """One picture, `x0..x1` by `y0..y1` round the point it stands on."""
    def keep(fn):
        def paint(cv, seed):
            fn(Pen(cv, -x0, -y0))
        w, h = x1 - x0, y1 - y0
        assert w % 2 == 0 and h % 2 == 0, fn.__name__
        AT[fn.__name__] = (x0, y0)
        shapes.MORE[DIR + fn.__name__] = (w, h, paint, "")
        return fn
    return keep


# ============================================================ round the fire
@thing(-18, -28, 18, 4)
def chest(k):
    k.planks(-13, -14, 26, 14, 8, "wood", 2.2, 3, 12, 3)
    k.b(-14.5, -20, 29, 6, 9, "wood", 2.8, 14, 1.4)
    for x in (-11, 8.6):
        k.b(x, -20.4, 2.4, 20.6, 9.8, "iron", 2, 14, 0.4)
    k.b(-2.4, -16, 4.8, 6, 10, "iron", 2.4, 1, 0.6)
    k.b(-0.7, -13.6, 1.4, 2, 10.6, "ink", 0, 0.6, 0)
    k.lump(4.8, -7, 8.4, 2, 1.8, "crimson", 2.4, 0.8)      # a stencilled apple
    k.lump(5.6, -9.2, 8.6, 1, 0.7, "leaf", 2, 0.6)


@thing(-12, -20, 12, 4)
def camp_chair(k):
    for s in (-1, 1):
        for p in (0, 7):
            k.rod(-7 * s, 0, 6 * s, -11, 0.9, p + (s > 0), "honey", 2.6 - 0.3 * (s < 0), n=8)
    k.b(3, -5.6, 3, 2, 8.6, "cream", 3, 1, 0.3)
    k.cv.cloth(12 - 8.5, 12 + 8.5, 20 - 16, 20 - 11, lambda X, Y: 8 - (20 - 11 - Y) * 2.2 - 1.4 * abs(1 - abs((X - 12) / 8.5)) ** 0.5, ("sage", 3.0), step=1, thick=2)


@thing(-22, -38, 24, 4)
def gear_rack(k):
    for x in (-16, 16):
        k.post(x, -31, 1.9)
        k.rod(x, -5, x - 5, 0, 1, 3, "wood", 2, n=6)
        k.rod(x, -5, x + 5, 0, 1, 3, "wood", 2, n=6)
    k.rod(-20, -30, 20, -30, 2, 2, "honey", 2.6, n=12)
    k.rod(-16, -9, 16, -9, 1.2, 1, "wood", 2.2, n=8)


def _lantern(k, x, y, w=7, h=7):
    k.rod(x + w / 2, y - 4, x + w / 2, y - 2, 0.6, 3, "iron", 2)
    k.b(x, y, w, h, 4, "glass", 2.6, 5, 0)
    for u in (0, w / 2 - 0.4, w - 0.9):
        k.b(x + u, y, 0.9, h, 4.8, "iron", 1.8, 1, 0.2)
    k.b(x - 1, y + h, w + 2, 2, 5.4, "iron", 2.2, 7, 0.5)
    k.rod(x + w / 2, y + 0.5, x + w / 2, y - 2.6, w * 0.68, 2, "iron", 2.4, r1=1)


@thing(-8, -38, 16, 4)
def lantern(k):
    k.post(0, -33, 1.8)
    k.rod(-2, -31, 8, -31, 1.1, 2.4, "wood", 2.6, n=8)
    k.rod(1, -26, 6, -30, 0.8, 1.8, "wood", 2.2, n=6)
    _lantern(k, 3, -24)
    k.tuft(-5)


@thing(-52, -70, 54, 8)
def wall_tent(k):
    x, i = -43, 0
    while x < 43:                                       # its plank floor
        k.flat(x, -7, 6.8, 4, 12, "honey", 2.4 + rnd(i, 1, 4, 0.4))
        k.b(x, -3.2, 6.7, 4, 12, "wood", 2 + rnd(i, 2, 4, 0.3), 5, 0.5)
        x += 7.1
        i += 1
    ridge_tent(k.cv, 52, 70 - 6, 37, 24, 21, 34, "canvas", 5, door=(8, 10, 32), flap=6, tone=2.75, inside=_bed)
    k.rod(22, -44, 22, -58, 2, -14, "iron", 2.3, n=12)
    k.rod(22, -57, 22, -60, 3.6, -14, "iron", 2.6, n=12, r1=1)


@thing(-40, -36, 40, 4)
def hammock(k):
    for s in (-1, 1):
        x = 32 * s
        for d, p in ((-5, 4), (5, -2)):
            k.rod(x + d, 0, x, -31, 1.3, p, "honey", 2.5, n=8, r1=1.1)
    k.rod(-34, -30, 34, -30, 1.3, 0, "wood", 2.4, n=10)
    y = lambda x: -26 + math.sin((x + 30) / 60 * math.pi) * 12
    n = 26
    for i in range(n):                                  # woven strips, sagging
        a, b = -28 + 56 * i / n, -28 + 56 * (i + 1) / n
        k.sheet([(a, y(a) - 3.6, 0), (b, y(b) - 3.6, 0), (b, y(b) + 1.6, 5), (a, y(a) + 1.6, 5)], "navy", 2.6 if i % 4 else 3.6, 1.2)
    for s in (-1, 1):
        for d in (-3, 1):
            k.rod(28 * s, y(28 * s) + d, 32 * s, -29, 0.5, 2, "cream", 2.4, n=5)


@thing(-14, -34, 14, 4)
def chalk_peg(k):
    k.post(0, -30, 1.8)
    k.b(-11, -27.5, 22, 3.6, 3, "wood", 2.7, 2, 0.8)
    for x in (-7, 6):
        k.rod(x, -24, x, -21.6, 0.6, 5, "iron", 2.6, n=6)
    k.rod(-6.5, -13, -6.5, -20, 3.6, 5, "azure", 1.9, n=12, r1=4)     # Wren's teal bag
    k.rod(-6.5, -19.4, -6.5, -21, 4.1, 5, "cream", 3.2, n=12)
    k.b(-10, -16.6, 7, 1, 9, "azure", 3, 1, 0.2)


@thing(-18, -24, 18, 4)
def bird_bath(k):
    k.rod(0, 0, 0, -10, 4.6, 3, "stone", 2.6, n=8, r1=3.6)
    k.b(-6, -2.6, 12, 3, 7, "stone", 2.8, 8, 0.9)
    k.rod(0, -8, 0, -13, 10, 3, "stone", 2.7, n=14, r1=13.6)
    k.lump(0, -13.6, 3, 13.4, 2.6, "stone", 3.5, 11, n=14)
    k.lump(0, -14.6, 5, 10.4, 1.9, "glass", 2.1, 8, n=14)
    k.ink(-6, -15, 6, 1, "glass", 4)
    k.lump(9, -14.6, 9, 2, 0.8, "leaf", 1.6, 1)


def _round(k, x, y, r, p, seed):
    r *= 0.94 + 0.1 * h2(int(x), int(y), seed)
    k.disc(x, y, r, p, "bark", 2, 14, n=9)
    k.disc(x, y, r - 0.7, p + 0.2, "honey", 3 + rnd(int(x), int(y), seed, 0.4), 1, n=9)
    k.disc(x + 0.3, y, r * 0.5, p + 0.4, "honey", 2.2, 1, n=8)
    k.disc(x + 0.3, y, r * 0.2, p + 0.6, "honey", 3.2, 1, n=6)


@thing(-24, -30, 34, 4)
def woodpile(k):
    for row in range(3):
        for i in range(5 - row):
            _round(k, -16 + i * 8 + row * 4, -4 - row * 6.8, 4.1, 7 + rnd(i, row, 2, 1), 3)
    k.rod(23, 0, 23, -8, 5.4, 4, "bark", 2.2, n=12)
    k.lump(23, -8.2, 4, 5.3, 1.8, "honey", 3, 5, n=12)
    k.rod(22, -9, 29, -22, 0.9, 8, "honey", 3, n=6)     # the axe
    k.b(18.6, -12.4, 6.4, 3.6, 9, "iron", 2.8, 1.4, 0.6)


@thing(-20, -40, 20, 8)
def pot_crane(k):
    for s in (-1, 1):
        k.rod(16 * s, 4, 0, -35, 1.1, 6, "iron", 2.6 - 0.4 * (s > 0), n=8)
    k.lump(0, -35, 7, 2, 1.8, "iron", 2.8)
    k.rod(0, -34, 0, -27, 0.5, 4, "iron", 2.4, n=5)
    k.rod(0, -17.4, 0, -25, 5, 4, "iron", 1.9, n=14, r1=6.2)
    k.rod(0, -24.6, 0, -26, 6.8, 4, "iron", 2.6, n=14)
    for s in (-1, 1):
        k.rod(6 * s, -25, 0, -31, 0.6, 5, "iron", 2.6, n=5)


@thing(-12, -20, 12, 4)
def dutch_oven(k):
    k.rod(0, -1, 0, -8.6, 6.8, 4, "iron", 1.9, n=16, r1=7.6)
    k.rod(0, -8.4, 0, -11, 8.6, 4, "iron", 2.6, n=16, r1=8.2)
    k.lump(0, -11.6, 4, 7.6, 1.6, "iron", 2.2, 6, n=12)
    for i, x in enumerate((-5, -1.6, 2, 5)):
        k.lump(x, -12.2 + (i % 2), 6 + (i % 2) * 2, 1.5, 1, "orange", 2.6 if i % 2 else 1.6, 1.4, n=6)
    k.rod(-2, -13.6, 2, -13.6, 0.7, 4, "iron", 2.8, n=6)
    for x in (-5, 5):
        k.rod(x, 0.6, x, -2, 0.9, 8, "iron", 2, n=6)


@thing(-20, -26, 20, 4)
def bear_box(k):
    k.b(-15.5, -17, 31, 16, 8, "sage", 2.1, 16, 0.9)
    k.b(-15.8, -19, 31.6, 3.2, 9, "sage", 2.9, 17, 0.8)
    k.b(-0.4, -15.4, 0.9, 13, 8.7, "ink", 0, 0.6, 0)
    for x in (-13.6, 1.6):
        k.b(x, -14.6, 12, 11.8, 8.8, "sage", 2.4, 1, 0.5)
    for x in (-4.6, 2.4):
        k.b(x, -10.4, 3, 4, 9.8, "iron", 3, 1, 0.6)
    k.b(5.4, -14, 7, 3.4, 9.6, "gold", 2.4, 0.5, 0)
    for x in (-13, 10):
        k.b(x, -1.4, 3, 2, 8, "iron", 1.4, 14, 0.3)


@thing(-26, -52, 32, 4)
def guardian_sign(k):
    k.post(0, -22, 2.3)
    k.board(-22, -36, 44, 14, 4, "wood", 1.7, 5)
    k.words(-18, -34, "THE", "cream", 4)
    k.words(-19, -28, "GUARDIAN", "cream", 4)
    k.lump(17, -29, 5, 2.6, 2.4, "leaf", 2, 1)
    k.lump(14.6, -27, 5.2, 2, 1.8, "leaf", 1.4, 1)
    k.rod(18, -36, 18, -50, 0.6, 3, "wood", 2.4, n=6)
    k.sheet([(19, -50, 3), (28, -47, 4.4), (28, -46, 4.4), (19, -43, 3)], "green", 2.8)
    k.tuft(-6)
    k.tuft(1, seed=4)


@thing(-36, -40, 36, 4)
def string_lights(k):
    for x in (-30, 30):
        k.post(x, -37, 1.9)
        k.tuft(x - 4)


@thing(-24, -32, 24, 4)
def field_table(k):
    for x in (-15, 13):                                 # cedar legs
        k.b(x, -15, 2.8, 15, 5, "cedar", 2, 3, 0.6)
        k.b(x + 1.4, -15, 2.4, 13, -4, "cedar", 1.4, 3, 0.6)
    k.top(-19, -20.4, 38, 8, "cedar", 2.5, 11, 3)
    k.b(-13, -25.6, 12, 6, 4, "wood", 2.4, 6, 0.6)          # the plant press
    k.b(-12.6, -23.6, 11.2, 2, 4.6, "cream", 3, 6, 0.2)
    for x in (-10.6, -4.6):
        k.b(x, -26, 1.4, 6.6, 5.2, "bark", 2, 7, 0.3)
    k.flat(2, -21, 13, 3, 7.4, "cream", 3.2, 2.4)
    for x, r, t in ((5, "leaf", 2), (8.4, "rose", 1), (11.6, "gold", 2)):
        k.ink(x, -20, 2, 1, r, t)


@thing(-24, -32, 24, 4)
def workbench(k):
    for x in (-17, 14):
        k.b(x, -17, 3.4, 17, 6, "bark", 3, 4, 0.7)
        k.b(x + 1, -17, 3, 15, -4, "bark", 2, 4, 0.7)
    k.b(-16, -7, 32, 3, 5, "wood", 2.2, 9, 0.6)
    k.b(-6, -11, 9, 4.4, 2, "canvas", 2, 5, 1)
    k.top(-21, -22, 42, 9, "wood", 2.6, 12, 3.4)
    k.b(-18.4, -26.4, 7, 4, 8, "iron", 2.6, 4, 0.7)          # the vise
    k.b(-17, -23, 4, 5, 10.4, "iron", 2.2, 2, 0.6)
    k.rod(-18.6, -20.4, -11.6, -20.4, 0.5, 12, "iron", 3, n=5)
    k.coil(9, -23.6, 3, 5)
    k.rod(-5, -21, 3, -22.4, 0.8, 7, "honey", 3, n=6)
    k.b(-7.6, -23.4, 3.4, 4, 7.6, "iron", 2.2, 1.5, 0.6)


@thing(-14, -24, 16, 6)
def hearth_kettle(k):
    for i, x in enumerate((-5, -1.6, 1.8, 5)):
        k.lump(x, -0.6, 7 + (i % 2), 2.2, 1.5, "orange", 1.4 + (i % 2) * 1.3, 1.6, n=6)
    k.rod(0, -3, 0, -9, 7, 3, "cedar", 2.5, n=16, r1=6.4)
    k.lump(0, -9, 3, 6.4, 3.4, "cedar", 2.7, 6, n=14)
    k.rod(0, -11.6, 0, -13, 3.4, 3, "cedar", 2.9, n=12)
    k.lump(0, -14, 3, 1.2, 1, "iron", 2.4)
    k.rod(5.6, -6.6, 11, -12, 1.5, 3, "cedar", 2.6, n=8, r1=0.9)
    q = [(6.6 * math.cos(a), -11 - 7.6 * math.sin(a)) for a in [i * math.pi / 7 for i in range(8)]]
    for a, b in zip(q, q[1:]):
        k.rod(*a, *b, 0.6, 3, "iron", 2.4, n=5)


# =================================================================== the yard
@thing(-46, -42, 48, 4)
def kitchen_garden(k):
    for x in range(-40, 42, 6):                         # pickets behind
        k.b(x - 1, -37, 3, 13, -6, "cream", 2.7 + rnd(x, 1, 2, 0.4), 1, 0.7)
    for y in (-34, -28):
        k.b(-41, y, 83, 1.6, -7, "cream", 2.2, 1, 0.3)
    for x in (-34, 2):                                  # two raised beds
        k.b(x + 1, -21, 30, 9, 2, "dirt", 0.4, 2, 0)
        for i in range(34):
            k.lump(x + 3 + h2(i, 1, x) * 26, -20 + h2(i, 2, x) * 7.4, 2.4, 1.4 + h2(i, 3, x), 0.8, "dirt", 0.9 + h2(i, 4, x) * 0.9, 1, n=6)
        k.b(x, -22.6, 32, 2, 1, "wood", 2.2, 2, 0.5)
        for u in (x, x + 30):
            k.b(u, -22, 2, 13, 5, "wood", 2.4, 4, 0.5)
        k.planks(x, -13, 32, 6.4, 7, "wood", 2.2, 2, 3, x)
        k.b(x - 0.4, -14, 2.8, 8, 8, "wood", 2.8, 3, 0.5)
        k.b(x + 29.6, -14, 2.8, 8, 8, "wood", 2.8, 3, 0.5)
    for x in (-41, 40):
        for y in range(-24, 1, 6):
            k.b(x - 1, y - 7, 3, 9, 4 + (y + 24) * 0.8, "cream", 2.7, 1.4, 0.7)


@thing(-38, -28, 38, 8)
def rock_garden(k):
    k.lump(0, -6, -12, 32, 11, "stone", 2.6, 4, n=22)           # crushed granite, seen from above
    for i in range(150):
        a, r = h2(i, 1, 6) * 2 * math.pi, h2(i, 2, 6) ** 0.5
        k.lump(29 * r * math.cos(a), -6 + 9 * r * math.sin(a), 4 + 2 * r * math.sin(a), 1.4 + h2(i, 3, 6), 0.9, "stone", 2.3 + h2(i, 4, 6) * 1.2, 1.2, n=5)
    for i, (x, y, r) in enumerate(((-26, -9, 7), (22, -10, 8), (4, -16, 6), (-14, -14, 4), (31, -3, 3.4))):
        k.lump(x, y, 6, r * 1.15, r * 0.95, "stone", 3 + rnd(i, 1, 3, 0.3), r, n=7)
        k.lump(x + r * 0.2, y - r * 0.7, 6 + r * 0.4, r * 0.4, r * 0.2, "gold", 1.3, 1, n=6)
    for x, y, c, t in ((-12, -5, "rose", 1.6), (10, -3, "lupine", 1.4), (-2, -1, "cream", 3.2)):
        k.lump(x, y, 9, 5, 2.8, "leaf", 1.1, 3, n=9)
        for i in range(7):
            k.lump(x - 4 + h2(i, 1, x) * 8, y - 2 + h2(i, 2, x) * 2.6, 12, 0.9, 0.8, c, t, 0.8, n=5)


@thing(-38, -72, 38, 4)
def food_pole(k):
    for x in (-30, 30):
        k.post(x, -66, 2.2)
        k.tuft(x - 5)
        k.rod(x, -52, x - math.copysign(10, x), -63, 1.1, 1, "wood", 2.2, n=8)
    k.rod(-34, -64.6, 34, -64.6, 2.3, 2, "honey", 2.6, n=12)
    k.disc(0.5, -61, 2.6, 4, "iron", 2.6, 2)
    k.rod(0, -60, 0, -44, 0.5, 4, "canvas", 2, n=5)
    k.rod(1.6, -61, 28.6, -20, 0.5, 3, "canvas", 2, n=5)
    k.b(26, -21, 6, 1.6, 4, "iron", 2.4, 1, 0.3)
    k.lump(0, -36.4, 4, 6, 7.4, "azure", 1.8, 5, n=10)      # the food sack
    k.rod(0, -43, 0, -46, 2, 4, "azure", 2.2, n=8, r1=3)
    k.rod(-2, -43, 2, -43, 0.8, 6, "canvas", 2.8, n=5)


@thing(-32, -34, 32, 4)
def root_cellar(k):
    k.lump(0, -8, -16, 28, 19, "leaf", 0.9, 14, n=20)          # the mound
    for i in range(120):
        a, r = h2(i, 1, 8) * math.pi, h2(i, 2, 8) ** 0.4
        x, y = 27 * r * math.cos(a), -8 - 18 * r * math.sin(a)
        if y < -1:
            P.tuft(k.cv, x + k.ox, y + k.oy + 3, -8 + 6 * (1 - r), i, 4.4)
    k.stones(-15, -26, 30, 26, 5, 6, 10, 3)
    k.b(-10.4, -22.4, 20.8, 22.4, 5.6, "ink", 0, 1, 0)
    k.b(-12, -26, 24, 4, 8, "wood", 2.6, 6, 0.8)
    for i in range(4):
        k.b(-9 + i * 4.5, -21.6, 4.2, 21.6, 6.4 + rnd(i, 1, 2, 0.15), "wood", 2.2 + rnd(i, 2, 2, 0.4), 1, 0.5)
    for y in (-19, -6):
        k.b(-9, y, 11, 1.8, 7.4, "iron", 2.2, 1, 0.3)
    k.lump(5.6, -11, 7.4, 1.2, 1.2, "iron", 2.8)
    k.flat(-10, -1, 20, 2.4, 10, "stone", 3)


# =========================================================== the gear tent's
@thing(-8, -48, 14, 4)
def rope_hooks(k):
    k.post(0, -42, 2.1)
    for i in range(3):
        y = -35 + i * 11
        k.rod(1, y, 6, y, 0.8, 3, "iron", 2.6, n=6)
        k.rod(6, y, 6, y - 2.6, 0.7, 3, "iron", 2.9, n=6)
    k.tuft(-6)


def _piton(k, x, y, p, seed):
    k.b(x - 0.8, y, 3.4, 2.2, p + 0.6, "iron", 2.8, 1.4, 0.4)
    n = 6 + h2(seed, 1, 3) * 3
    k.sheet([(x, y + 2, p), (x + 2, y + 2, p), (x + 1.4, y + 2 + n, p), (x + 0.6, y + 2 + n, p)], "iron", 2 + h2(seed, 2, 3), 1)


@thing(-22, -40, 22, 4)
def iron_board(k):
    for x in (-14, 14):
        k.post(x, -33, 1.8)
    k.board(-18, -32, 36, 16, 3, "wood", 2.5, 7)
    for i in range(6):
        _piton(k, -15 + i * 4.6, -29.6, 4.4, i)
    k.coil(14, -23.6, 2.8, 4.4, "iron")


def _notice(k, w=28, h=22, y=-36):
    for x in (-w / 2 + 4, w / 2 - 4):
        k.post(x, y - 1, 1.8)
    k.board(-w / 2 - 0.5, y, w + 1, h, 2.4, "wood", 2.2, 9)
    for a, b, ww, hh in ((-w / 2 - 1, y - 1, w + 2, 2), (-w / 2 - 1, y + h - 1, w + 2, 2), (-w / 2 - 1, y, 2, h), (w / 2 - 1, y, 2, h)):
        k.b(a, b, ww, hh, 4.6, "honey", 2.6, 2, 0.5)


@thing(-18, -42, 18, 4)
def topo_board(k):
    _notice(k)
    for i in range(3):                                  # three pencil topos
        x = -11 + i * 8
        k.paper(x, -33 + (i % 2), 6.6, 16, 3.4)
        for y in range(14):
            k.ink(x + 3 + round(1.4 * math.sin(y * 0.55 + i)), -32 + (i % 2) + y, 1, 1, "bark", 0)
        for y in (3, 8):
            k.ink(x + 2, -31 + y, 2, 1, "crimson", 2)


@thing(-12, -28, 12, 4)
def haul_bag(k):
    k.rod(0, 0, 0, -16, 6.4, 3, "khaki", 1.7, n=14, r1=6.9)
    k.rod(0, -15.6, 0, -18.4, 7.2, 3, "khaki", 2.3, n=14, r1=5)
    k.lump(0, -18.4, 3, 5, 1.4, "khaki", 1.2, 4)
    for x in (-4, 3):
        k.b(x, -17, 1.8, 16, 9.8, "bark", 2, 1, 0.3)
    k.b(-6, -9, 12, 1.4, 10, "bark", 2.4, 1, 0.3)
    k.b(0, -14, 4.4, 4, 10.6, "crimson", 2.4, 0.6, 0.4)
    for s in (-1, 1):
        k.rod(4 * s, -18, 0, -23, 0.7, 3, "bark", 2.4, n=5)


@thing(-12, -28, 12, 4)
def guide_slate(k):
    for s in (-1, 1):
        k.rod(5 * s, 0, 2 * s, -22, 0.9, 1, "wood", 2.4, n=6)
    k.b(-8, -21, 16, 11, 3, "slate", 0.4, 1, 0)
    for a, b, w, h in ((-9, -22.4, 18, 2), (-9, -11, 18, 2), (-9, -22, 2, 12), (7, -22, 2, 12)):
        k.b(a, b, w, h, 4.4, "honey", 2.6, 2, 0.5)
    for x, y, w in ((-5, -19, 7), (-5, -16, 10), (-5, -13, 5)):
        k.ink(x, y, w, 1, "cream", 3)


@thing(-10, -24, 12, 4)
def chalk_bucket(k):
    k.rod(0, 0, 0, -8.6, 4.4, 3, "tin", 1.8, n=14, r1=5.6)
    k.rod(0, -8, 0, -9.4, 6, 3, "tin", 2.6, n=14)
    k.lump(0, -9.6, 3, 5, 1.6, "cream", 3.3, 4, n=10)
    k.rod(1, -9, 6, -17, 0.9, 4, "honey", 2.7, n=6)
    k.b(4.4, -20, 4, 3.4, 5.4, "khaki", 3, 2, 0.6)


@thing(-16, -22, 16, 4)
def tent_trunk(k):
    k.b(-11.5, -11.6, 23, 11.6, 7, "sage", 2, 11, 0.8)
    k.b(-12.4, -15.6, 24.8, 4.4, 8, "sage", 2.7, 13, 1.2)
    for x in (-12.6, 9.8):
        for y in (-15.8, -3.2):
            k.b(x, y, 2.8, 3.2, 8.8, "gold", 1.6, 2, 0.6)
    k.b(-1.6, -13, 3.2, 4.4, 9, "iron", 2.8, 1, 0.5)
    k.ink(-8, -7, 5, 1, "cream", 3)
    k.ink(-8, -5, 9, 1, "cream", 2)


@thing(-18, -38, 18, 4)
def rescue_litter(k):
    side = [(-12, 0), (-11, -8), (-8.6, -28), (-5, -32), (4, -32), (7.6, -28), (11, -8), (12, 0)]
    k.rod(0, 0, 0, -34, 1.3, -4, "wood", 2.2, n=8)
    k.sheet([(-8, -29, 1), (7, -29, 1), (10.6, -1, 5), (-10.6, -1, 5)], "orange", 1.9, 0.6)
    for y in range(-27, 0, 5):
        w = 8 + (y + 28) * 0.13
        k.rod(-w, y, w, y, 0.6, 3 + (y + 28) * 0.14, "iron", 2.9, n=5)
    for a, b in zip(side, side[1:]):
        k.rod(*a, *b, 1.1, 5, "iron", 2.9, n=6)
    k.rod(0, -31, 0, 0, 0.6, 4.6, "iron", 2.6, n=5)
    for y in (-22, -10):
        k.b(-10, y, 20, 2, 7, "crimson", 2.4, 1, 0.3)


@thing(-8, -42, 18, 4)
def sar_peg(k):
    k.post(0, -36, 2.1)
    k.rod(1, -29, 7, -29, 0.9, 3, "wood", 2.4, n=6)
    k.lump(6.6, -26.4, 5, 6.2, 5.2, "gold", 2, 5.4, n=14)       # the helmet
    k.b(-0.2, -25.6, 14, 2, 9.4, "gold", 1.4, 8, 0.6)
    k.b(5.6, -31.4, 2, 5, 9.8, "cream", 3, 6, 0.4)
    k.b(2.4, -16, 7, 9, 5, "khaki", 1.4, 4, 0.8)
    k.b(3.4, -14.6, 5, 3, 5.6, "iron", 1.8, 1, 0.3)
    k.rod(8, -16, 10, -23, 0.4, 4, "iron", 2.4, n=4)
    k.rod(5.6, -16, 1, -20, 0.5, 5, "bark", 2, n=4)


@thing(-18, -36, 18, 4)
def ice_pegs(k):
    for x in (-11, 11):
        k.post(x, -30, 1.8)
    k.rod(-14, -27, 14, -27, 1.6, 2, "honey", 2.6, n=10)
    for x in (-7, -1, 5):
        k.rod(x, -27, x, -24.6, 0.6, 4, "honey", 3, n=5)


@thing(-28, -46, 28, 4)
def drying_line(k):
    for x in (-22, 22):
        k.post(x, -41, 2)
        k.tuft(x - 4)
    y = lambda x: -36 + 5 * math.sin((x + 20) / 40 * math.pi)
    q = list(range(-20, 21, 4))
    for a, b in zip(q, q[1:]):
        k.rod(a, y(a), b, y(b), 0.45, 1, "cream", 2.4, n=4)
    for x, n, t in ((-13, 12, 1.8), (-11, 15, 2.6), (-9.4, 10, 2.2)):   # a rope draped over it
        k.rod(x, y(x) - 0.4, x + 0.4, y(x) + n, 0.9, 2.6, "crimson", t, n=6)
    k.b(-2, y(0) - 0.6, 4.4, 7, 2.6, "cream", 2.6, 1.4, 0.6)          # a sock
    k.b(-2, y(0) + 5.6, 7, 3, 2.8, "cream", 2.6, 1.4, 0.8)
    k.sheet([(7, y(7) - 0.6, 2), (16, y(16) - 0.6, 2), (15.4, y(12) + 8, 4), (7.8, y(12) + 7, 1.4)], "crimson", 2.2, 0.6)
    for x, yy in ((9, -30), (12, -28), (10.4, -26)):
        k.ink(x, yy, 1, 1, "cream", 3)


@thing(-16, -34, 16, 4)
def anvil(k):
    k.rod(0, 0, 0, -11, 9.6, 3, "bark", 2.4, n=16, r1=9)
    k.lump(0, -11.4, 3, 9, 2.4, "honey", 2.7, 8, n=16)
    k.b(-9.4, -4.6, 19, 1.6, 12.8, "iron", 2.2, 2, 0.3)
    k.b(-6, -15, 12, 3.4, 8, "iron", 2.1, 8, 0.8)
    k.b(-3, -19, 6, 4.4, 6.6, "iron", 1.7, 5, 0.6)
    k.b(-8.4, -23.4, 14.8, 4.8, 8, "iron", 2.5, 7, 0.9)
    k.rod(6, -21.4, 12.4, -22.4, 2.4, 5, "iron", 2.5, n=10, r1=0.5)
    k.rod(-5, -25.4, 3, -25, 0.6, 5, "tin", 3, n=5)
    k.lump(3.6, -25, 5, 1.2, 1.2, "tin", 3)


@thing(-8, -42, 18, 4)
def wall_hammer(k):
    k.post(0, -36, 2.1)
    k.rod(1, -30, 6, -30, 0.8, 3, "wood", 2.4, n=6)
    k.rod(5, -30, 7.4, -24, 0.5, 4, "crimson", 2.4, n=5)
    k.rod(7, -25, 7, -11, 1.4, 4, "honey", 2.7, n=8, r1=1.1)
    k.b(3, -13, 8, 4.4, 6, "iron", 2.4, 4, 0.7)
    k.b(10.4, -14, 2.8, 6.4, 6.4, "iron", 2.8, 5, 0.6)
    k.rod(3.4, -10.8, 0, -10.2, 1.6, 4, "iron", 2.4, n=8, r1=0.4)


@thing(-6, -64, 8, 4)
def range_pole(k):
    for i in range(7):
        c = ("crimson", 2.4) if i % 2 == 0 else ("cream", 3)
        k.rod(0.5, -59 + i * 8, 0.5, -51 + i * 8 if i < 6 else -3, 1.9, 2, *c, n=10)
    k.rod(0.5, -3, 0.5, 1, 1.9, 2, "iron", 2.6, n=10, r1=0.6)


@thing(-18, -42, 18, 4)
def glacier_chart(k):
    _notice(k)
    k.paper(-12, -34, 24, 18, 3.4)
    crest = [(-11, -22), (-7, -28), (-3, -24), (2, -31), (6, -26), (11, -29)]
    for (ax, ay), (bx, by) in zip(crest, crest[1:]):
        for i in range(bx - ax):
            k.ink(ax + i, round(ay + (by - ay) * i / (bx - ax)), 1, 1, "bark", 0)
    for x, y in ((-8, -25), (-2, -22), (1, -27), (5, -23), (8, -25)):
        k.ink(x, y, 2, 2, "navy", 3)
    k.ink(-10, -33, 12, 1, "bark", 1)
    for y in (-19, -17):
        k.ink(-10, y, 20, 1, "cream", 1)


@thing(-8, -44, 16, 4)
def candle_lantern(k):
    k.post(0, -38, 2.1)
    k.rod(1, -33, 8, -33, 0.9, 3, "wood", 2.4, n=6)
    k.rod(7, -33, 7, -29, 0.4, 3, "iron", 2.4, n=4)
    k.rod(7, -18, 7, -27, 3.4, 3, "tin", 1.7, n=12)
    k.rod(7, -26.6, 7, -30, 4, 3, "tin", 2.3, n=12, r1=0.8)
    k.rod(7, -17.4, 7, -19, 3.9, 3, "tin", 2.2, n=12)
    for x, y in ((5, -25), (7, -23), (8, -25), (6, -21), (8, -21)):
        k.ink(x, y, 1, 1, "gold", 3)


@thing(-14, -52, 14, 4)
def canyon_staff(k):
    k.post(-3, -18, 1.7)
    k.rod(-3, -17, -7, -24, 1, 0, "wood", 2.4, n=6)
    k.rod(-3, -17, 1, -24, 1, 0, "wood", 2.2, n=6)
    k.rod(7, 0, 2, -24, 1.5, 4, "shake", 2.6, n=8, r1=1.4)
    k.rod(2, -24, -3.4, -47, 1.4, 4, "shake", 3, n=8, r1=1.2)
    k.lump(-3.4, -47, 4, 1.8, 1.8, "shake", 3)
    for y, x in ((-10, 4.8), (-30, 0.6), (-38, -1.2)):
        k.lump(x, y, 5.4, 1, 1.4, "shake", 1.4, 0.6, n=6)


@thing(-20, -34, 20, 6)
def smoke_rack(k):
    for x in (-12, 12):
        k.rod(x + math.copysign(1.4, x), 0, x, -28, 1.2, 4, "wood", 2.4, n=7)
        k.rod(x - math.copysign(1, x), -2, x, -28, 1.1, -6, "wood", 1.9, n=7)
    for y, p in ((-26, 4), (-26, -4)):
        k.rod(-15, y, 15, y, 1.1, p, "honey", 2.6, n=8)
    for x in range(-11, 13, 4):
        k.rod(x, -27.4, x, -25, 0.7, 5, "honey", 2.2, n=5)
    for i, x in enumerate((-9, -2, 5)):                 # split trout, going gold
        k.sheet([(x, -24.6, 5.4), (x + 4.2, -24.6, 5.4), (x + 4.6, -17, 6.2), (x - 0.2, -17, 6.2)], "orange", 2 + rnd(i, 1, 2, 0.3), 1)
        k.sheet([(x + 1, -17, 6), (x + 3.4, -17, 6), (x + 4.6, -13.6, 6), (x, -13.6, 6)], "gold", 1.2, 0.8)
        k.mark(x + 2, -24, 1, 6, 0.9)
    for i in range(6):
        a = math.pi * 2 * i / 6
        k.lump(8 * math.cos(a), -2 + 2 * math.sin(a), 4 + 5 * math.sin(a), 3, 2.2, "stone", 2.7 + rnd(i, 1, 3, 0.4), 2.4, n=6)
    k.lump(0, -2, 5, 4, 1.4, "orange", 1.2, 2)


@thing(-14, -54, 18, 4)
def dip_net(k):
    k.post(0, -36, 2.1)
    k.rod(1, -28, 8, -28, 0.8, 3, "wood", 2.4, n=6)
    k.rod(8, 0, 8, -39, 1, 4, "honey", 2.7, n=7)
    q = [(8 + 5.4 * math.cos(a), -44 + 5.4 * math.sin(a)) for a in [i * math.pi / 6 for i in range(13)]]
    k.lump(8, -42.6, 1, 4.6, 5.4, "canvas", 1.9, 4, n=10)
    for a, b in zip(q, q[1:]):
        k.rod(*a, *b, 0.7, 4, "iron", 2.9, n=5)
    k.rod(-6, 0, -6, -8, 3.2, 5, "glass", 2.3, n=12)
    k.rod(-6, -7.6, -6, -10, 3.5, 5, "iron", 2.8, n=12)
    k.b(-8, -5.6, 4, 2.6, 8.6, "cream", 3.1, 0.5, 0)


@thing(-14, -36, 14, 4)
def scope_log(k):
    k.post(0, -18, 1.8)
    k.board(-9, -31, 18, 17, 3, "cedar", 2.4, 4)
    k.paper(-6, -28, 12, 12, 4.2)
    for y in (-25, -23, -21, -19):
        k.ink(-4, y, 8, 1, "slate", 2)
    k.ink(1, -26, 1, 8, "crimson", 2)
    for x in (-5, 4):
        k.lump(x, -27, 5, 0.9, 0.9, "iron", 3, n=6)


@thing(-12, -40, 12, 4)
def rim_compass(k):
    k.b(-2.4, -21, 4.8, 21.4, 4, "wood", 2.4, 5, 1.2)
    k.b(-5.4, -24.6, 10.8, 4, 6.4, "wood", 2.8, 9, 0.9)
    k.disc(0, -30.4, 5.8, 4, "gold", 1.9, 3, n=16)
    k.disc(0, -30.4, 4.2, 4.6, "cream", 3, 1, n=14)
    k.sheet([(-2.6, -28.4, 5.2), (0, -31.4, 5.2), (2.8, -32.6, 5.2), (0, -29.6, 5.2)], "crimson", 2.4, 0.4)
    k.lump(0, -30.4, 5.4, 0.9, 0.9, "iron", 1.6, n=6)
    k.b(-3, -25.6, 6, 1.6, 5, "gold", 1.6, 3, 0.4)


@thing(-14, -22, 14, 4)
def polish_slate(k):
    k.planks(-10, -5.6, 20, 5.8, 7, "wood", 2.2, 1, 9, 3)
    k.b(-7.4, -14.6, 14.8, 9.6, 5, "stone", 2.9, 7, 1.4)
    k.sheet([(-6, -13.6, 5.3), (1, -13.6, 5.3), (-2.4, -10, 5.3), (-6, -10, 5.3)], "stone", 4.2, 0.3)
    k.paper(-4, -9.4, 8, 3.4, 5.6)
    k.ink(-3, -8, 6, 1, "bark", 1)


# ======================================================= what the feasts leave
@thing(-6, -52, 6, 4)
def snow_stake(k):
    for i in range(8):
        k.b(-2.2, -47 + i * 6, 4.4, 6 if i < 7 else 5.6, 2, *(("crimson", 2.3) if i % 2 == 0 else ("cream", 3)), 3, 0.5)


@thing(-20, -44, 20, 4)
def cider_press(k):
    for x in (-13, 10.4):
        k.b(x, -31, 3, 31, 4, "wood", 2, 4, 0.8)
    k.b(-15, -33.6, 30, 4.6, 5, "wood", 2.6, 6, 0.9)
    k.b(-15, -3, 30, 3, 7, "wood", 2.2, 9, 0.7)
    k.rod(0, -18, 0, -38, 1.2, 3, "iron", 2.4, n=8)
    k.rod(-10, -38, 10, -38, 1, 3, "iron", 2.8, n=7)
    k.rod(0, -3.6, 0, -16, 8.4, 3, "honey", 1.2, n=14)
    for i in range(7):                                  # its slats
        a = math.pi * (i + 0.5) / 7
        k.b(-8.6 * math.cos(a) - 1.1, -17, 2.2 - 0.6 * abs(math.cos(a)), 13.6, 3.6 + 8.6 * math.sin(a), "honey", 2.4 + rnd(i, 1, 2, 0.4), 1.4, 0.5)
    for y in (-14.6, -6.6):
        k.rod(0, y, 0, y + 1.6, 9.6, 3, "iron", 2.3, n=16)
    k.b(-1.6, -3.4, 3.2, 2, 12, "wood", 2.8, 4, 0.5)


@thing(-34, -24, 34, 4)
def long_table(k):
    for x in (-23, 19):
        k.rod(x - 2, 0, x + 3, -10, 1.3, 7, "wood", 2.3, n=7)
        k.rod(x + 5, 0, x, -10, 1.3, 6, "wood", 2, n=7)
    k.rod(-20, -5, 21, -5, 1, 3, "wood", 2, n=6)
    for i in range(3):
        k.flat(-29, -16.4 + i * 1.7, 58, 1.8, 3 + i * 3.4, "honey", 2.4 + rnd(i, 1, 5, 0.4), run=2)
    k.b(-29, -11.4, 58, 2.6, 10, "honey", 2, 3, 0.5)
    for i in range(4):
        k.mark(-24 + h2(i, 1, 5) * 40, -15 + i, 8, 1, -0.7)


@thing(-14, -54, 14, 4)
def old_skis(k):
    for s in (-1, 1):
        k.sheet([(-6 * s - 1.7, -45, 1 + s), (-6 * s + 1.7, -45, 1 + s), (4 * s + 1.7, 0, 5 + s), (4 * s - 1.7, 0, 5 + s)], "honey" if s < 0 else "wood", 2.8, 1.2)
        k.sheet([(-9.4 * s - 0.6, -48, 5 + s), (-9.4 * s + 0.6, -48, 5 + s), (-6 * s + 1.7, -45, 1 + s), (-6 * s - 1.7, -45, 1 + s)], "honey" if s < 0 else "wood", 3.2, 1.2)
        k.b(-1 * s - 2.4, -21, 4.8, 3, 6 + s, "bark", 2.2, 2, 0.5)
    k.rod(-4, -31, 4, -31, 0.7, 5, "crimson", 2.4, n=5)


@thing(-14, -30, 14, 4)
def second_chair(k):
    for x in (-9, 6.4):
        k.b(x, -23, 2.6, 21, -4, "wood", 2.3, 2.4, 0.6)
        k.b(x, -9, 2.6, 9, 7, "wood", 2.4, 2.4, 0.6)
    for i in range(3):
        k.b(-7.6, -22 + i * 4, 15.2, 2.6, -2.6, "honey", 2.6 + rnd(i, 1, 2, 0.3), 1.4, 0.6)
    k.top(-9.6, -11.6, 19.2, 8, "honey", 2.6, 8, 2.4)


@thing(-10, -40, 10, 4)
def trail_post(k):
    k.b(-4, -33, 8, 33.4, 4, "cedar", 2.2, 7, 1.1)
    k.sheet([(-4, -36, -3), (4, -36, -3), (4, -32.6, 4.2), (-4, -32.6, 4.2)], "cedar", 2.8, 1)
    k.words(-1, -29, "T", "cream", 3)
    k.words(-1, -22, "H", "cream", 3)
    k.mark(2, -14, 1, 8, -0.8)
    k.tuft(-8, seed=2)
    k.tuft(2, seed=5)


@thing(-30, -20, 32, 4)
def sedge_trough(k):
    k.b(-26, -14, 52, 5, 0, "dirt", 0.3, 2, 0)
    for i in range(40):
        k.lump(-23 + h2(i, 1, 4) * 46, -13 + h2(i, 2, 4) * 3.4, 1, 1.5, 0.8, "dirt", 0.5 + h2(i, 3, 4) * 0.8, 1, n=5)
    k.b(-27, -15, 54, 1.6, -3, "wood", 2.4, 2, 0.4)
    k.planks(-27, -10, 54, 10, 7, "wood", 2.3, 2, 3, 6)
    for x in (-27.4, 24.8):
        k.b(x, -14, 2.8, 14.4, 7.8, "wood", 2.8, 10, 0.6)
    k.paper(18, -8.6, 6, 5, 8)
    k.ink(19, -7, 4, 1, "bark", 1)


@thing(-26, -8, 26, 4)
def grafted_row(k):
    """The turned earth round three young trees (the trees are drawn)."""
    for x in (-18, 0, 18):
        k.lump(x, 0, 1, 7, 2.4, "dirt", 1.1, 5, n=10)
        for i in range(7):
            k.lump(x - 5 + h2(i, 1, x) * 10, -1 + h2(i, 2, x) * 2.4, 5, 1.3, 0.9, "dirt", 1.6 + h2(i, 3, x) * 0.8, 1, n=5)


# ================================================================= the porch
@thing(-14, -34, 14, 4)
def porch_chair(k):
    for x in (-8.6, 6):
        k.rod(x + 1.3, 0, x + 1.3, -28, 1.4, -2, "cedar", 2.5, n=8)
        k.rod(x + 1.3, 0, x + 1.3, -9, 1.4, 8, "cedar", 2.6, n=8)
        k.lump(x + 1.3, -28.6, -2, 1.7, 1.6, "cedar", 3)
        k.rod(x + 1.3, -3.4, x + 1.3, -3.2, 0.9, 3, "cedar", 2, n=6)
    for y in (-25.6, -20.6, -15.6):
        k.b(-7, y, 14, 2.6, -0.6, "cedar", 2.9, 1.4, 0.7)
    k.rod(-7, -4, 7, -4, 0.8, 8, "cedar", 2.2, n=6)
    k.flat(-9, -12.4, 18, 3.8, 9, "khaki", 2.8, 2.4)         # woven rawhide
    k.b(-9, -8.8, 18, 2.2, 9, "khaki", 2, 3, 0.6)
    for x in (-6, -2, 2, 6):
        k.mark(x, -12, 1, 6, -0.8)


@thing(-14, -44, 18, 4)
def mailbox(k):
    k.b(-2.2, -26, 4.4, 26.4, 2, "wood", 2.4, 4, 0.8)
    k.b(-1, -20, 1, 12, 2.6, "wood", 1.6, 0.6, 0)
    k.b(-7, -28, 14, 2.4, 5, "wood", 2.8, 9, 0.6)
    k.b(-8, -33, 16, 5.6, 7, "tin", 2, 11, 0.4)
    k.rod(-8, -33, 8, -33, 4.4, 2.6, "tin", 2.4, n=16)
    k.b(-7, -31.6, 14, 1, 7.6, "tin", 1, 0.4, 0)
    k.b(8, -40, 1.4, 10, 5, "iron", 2, 1, 0.3)
    k.b(8.4, -40, 6, 4, 5.4, "crimson", 2.6, 0.8, 0.5)
    k.tuft(-6)
    k.tuft(1, seed=3)


@thing(-24, -32, 24, 4)
def porch_bench(k):
    for x in (-18.6, 15.6):
        k.b(x, -25, 3, 24, -3, "wood", 2.2, 2.4, 0.7)
        k.b(x, -11, 3, 11, 7, "wood", 2.4, 2.4, 0.7)
    for i, y in enumerate((-25, -20)):
        k.b(-20.6, y, 41.2, 3.4, -1.4, "honey", 2.6 + 0.3 * i, 1.4, 0.7)
        k.mark(-12 + i * 9, y + 1, 9, 1, -0.7)
    k.top(-21, -14.4, 42, 8.6, "honey", 2.5, 10, 2.6)


@thing(-22, -14, 22, 8)
def stone_steps(k):
    for i in range(3):
        x, w = -18 + i * 1.2, 36 - i * 2.4
        k.flat(x, -11 + i * 5.4, w, 3.6, 8 + i * 7, "stone", 3.4 + rnd(i, 1, 3, 0.25))
        k.b(x, -7.5 + i * 5.4, w, 2.2, 8 + i * 7, "stone", 2 + rnd(i, 2, 3, 0.3), 6, 0.6)
        k.mark(x + 5 + h2(i, 3, 3) * 18, -9.5 + i * 5.4, 4, 1, -0.7)


@thing(-12, -16, 12, 4)
def boot_scraper(k):
    k.b(-8, -4.6, 16, 5, 6, "stone", 2.9, 8, 1.3)
    for x in (-5, 3.4):
        k.b(x, -10, 1.8, 6.4, 3, "iron", 2.4, 1.6, 0.4)
    k.b(-5.4, -11.4, 10.8, 2.2, 3.4, "iron", 2.8, 1, 0.4)


@thing(-28, -48, 34, 4)
def homestead_sign(k):
    k.b(-2.2, -32, 4.4, 32.4, 1, "bark", 2.4, 4, 0.9)
    pts = [(-24, -42), (20, -42), (27, -36), (20, -30), (-24, -30)]
    k.b(-24, -42, 44, 12, 4, "bark", 2.4, 3, 0.9)           # routed, in the camps' brown and cream
    k.cv.add([(x + k.ox, y + k.oy, 4) for x, y in pts[1:4]], [[2, 1, 0]], "bark", 2.4)
    for a, b in ((pts[1], pts[2]), (pts[2], pts[3])):
        k.rod(*a, *b, 0.6, 3.8, "bark", 2.8, n=5)
    k.words(-20, -38, "THE GUARDIAN"[4:], "cream", 3)
    k.tuft(-7)
    k.tuft(2, seed=6)

