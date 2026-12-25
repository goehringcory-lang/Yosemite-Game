#!/usr/bin/env python3
"""The Yosemite Museum's displays: dioramas, models and big pictures that stand
in the room, one to an exhibit (data/park/museum.json), modelled for solid.py.

Three kinds of picture come from here:

    exhibit_<id>       the display itself, furniture like any other (bake.py)
    states             the same display doing something: the reservoir full, the
                       bench of ages gone back to the ice. MuseumDisplay lays
                       them over the display, so they are the same size.
    minis              small things that move about on a display: a stagecoach,
                       a car, a climber

    python museum_displays.py [names]    bakes the states and minis into
                                         assets/sprites/museum/show_<name>.png
    python museum_displays.py --out DIR [names]   into DIR, to look at first
                                         (exhibit_<id> works here too)

Each display has a scene for each page of its caption, left to right; where
they are (for the spotlight) is in data/park/museum.json's "spots".
"""
from __future__ import annotations

import math
import os
import subprocess
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from seats import BRASS, DARK, HONEY, IRON, LEATHER, OAK, PAPER, STEEL, WALNUT, WAX, WHITE, book, rnd  # noqa: E402
from solid import ROOT, Model, kit, mat  # noqa: E402

import pictures  # noqa: E402  (tools/hubs/ahwahnee32)

SPRING, SUMMER, FALL, WINTER = 0, 1, 2, 3
GRANITE, PALE, DUSK = mat("a8a49e", "stone"), mat("c4bcae", "stone"), mat("77757a", "stone")
GRASS, SAGE, NEEDLE, NEEDLE2 = mat("7d9a4a", "cloth"), mat("97a566", "cloth"), mat("2f5a3a", "cloth"), mat("41704a", "cloth")
EARTH, DUST, SNOW, WATER = mat("8a6a48", "cloth"), mat("b8976a", "cloth"), mat("eef2f6", "cloth"), mat("4a86a8", "gloss")
CANVAS, BARK, CINNAMON = mat("e6dcc2", "cloth"), mat("6a4632", "wood"), mat("a85f3c", "wood")
SKIN, BLUE, KHAKI, GREEN = mat("d8a07a", "cloth"), mat("36517c", "cloth"), mat("b89a62", "cloth"), mat("33513f", "gloss")
GILT, BLACK, EMBER = mat("d8a63b", "metal"), mat("26242a", "cloth"), mat("ff9a3c", "glow")


# ------------------------------------------------------------ what they stand on

def label(M, x, z, w=26, y=-1.6):
    """The brass plate on a display's front."""
    M.box(x - w / 2, x + w / 2, y, y + 1.2, z - 3, z + 3, BRASS, ch=0.4)
    for i, n in enumerate((0.62, 0.44)):
        M.box(x - w * n / 2, x + w * n / 2, y - 0.3, y + 0.2, z + 0.6 - i * 2.2, z + 1.3 - i * 2.2, mat("5a3b26"), ch=0.05)


def plinth(M, w, d, z, top=None, ch=1.2):
    """A walnut stand, its front in panels, with a cloth or a ground on top."""
    M.box(3, w - 3, 1, d - 1, 0, z - 3, WALNUT, ch=0.6)
    M.box(1.5, w - 1.5, -0.6, d + 0.4, 0, 4, DARK, ch=ch)
    M.box(1, w - 1, -1.2, d + 0.8, z - 4, z, WALNUT, ch=ch)
    n = max(2, round(w / 46))
    pw = (w - 12) / n
    for i in range(n):
        M.box(6 + i * pw + 2, 6 + (i + 1) * pw - 2, 0.2, 1.2, 6.5, z - 6, DARK, ch=0.4)
        M.box(6 + i * pw + 4, 6 + (i + 1) * pw - 4, -0.2, 1, 8.5, z - 8, WALNUT, ch=0.6)
    label(M, w / 2, z / 2 + 1)
    if top is not None:
        M.box(3.4, w - 3.4, 1, d - 1.4, z - 0.4, z + 0.8, top, ch=0.3)


def case(M, w, h, back, z=26, d=36, top=GRASS):
    """A diorama: a stand, a painted sky behind (back, RGB), a frame round the
    front and a lamp box over it. Returns the ground's height."""
    plinth(M, w, d, z, top)
    zt = h - d - 5
    M.box(3, w - 3, d - 1, d + 2, z, zt, WALNUT, ch=0.4)
    a = np.dstack([back, np.full(back.shape[:2], 255, np.uint8)])
    M.decal(a, 6, h - 1 - (zt + d - 5), lit=False)
    for x in (1.5, w - 6):
        M.box(x, x + 4.5, -0.6, 3, z, h - 8, WALNUT, ch=0.9)
    M.box(0.6, w - 0.6, -1.6, 5, h - 13, h - 5, WALNUT, ch=1.6)
    M.box(4, w - 4, -2.2, -1, h - 11, h - 9.6, GILT, ch=0.2)
    return z + 0.8


def back_size(w, h, z=26, d=36):
    return w - 12, (h - d - 5) - z + 6


def scenery(shot, w, h, old=False):
    return (pictures.silver if old else pictures.oil)(shot, w, h)


# --------------------------------------------------------------- small things

def pine(M, x, y, z, h, m=None, seed=0):
    m = m or (NEEDLE, NEEDLE2)[int(rnd(int(x), int(y), seed) * 2)]
    M.cyl(x, y, z, z + h * 0.3, h * 0.045 + 0.3, BARK, seg=6)
    for i in range(4):
        t = i / 4
        r = h * 0.21 * (1 - t * 0.78)
        M.lathe(x, y, [(r, z + h * (0.14 + t * 0.62)), (r * 0.62, z + h * (0.24 + t * 0.62)), (0.15, z + h * (0.44 + t * 0.56))], m, flat=0.75, seg=9, lump=0.12, smooth=False)


def oak(M, x, y, z, h, m=None):
    M.tube([(x, y, z), (x + 0.4, y, z + h * 0.5)], h * 0.06, BARK, seg=6)
    for i, (dx, dz, r) in enumerate(((0, 0.72, 0.3), (-0.2, 0.58, 0.22), (0.22, 0.56, 0.23))):
        M.ball(x + dx * h, y - 0.5 * i, z + dz * h, r * h, m or mat("5f8a42", "cloth"), r * h * 0.7, r * h * 0.7, lump=0.12, seg=10)


def sequoia(M, x, y, z, h, r=None):
    r = r or h * 0.075
    M.lathe(x, y, [(r * 1.7, z), (r * 1.15, z + h * 0.08), (r, z + h * 0.3), (r * 0.7, z + h * 0.8), (r * 0.2, z + h)], CINNAMON, flat=0.8, seg=12, lump=0.08)
    for i in range(9):
        t = 0.5 + i * 0.058
        s = 1 if i % 2 else -1
        M.ball(x + s * r * 1.3, y - 0.8 + i % 3, z + h * t, r * (1.9 - t * 0.9), (NEEDLE2, NEEDLE)[i % 2], r, r * 1.05, lump=0.15, seg=9)


def boulder(M, x, y, z, r, m=GRANITE, seed=1, tall=0.7):
    keep, M.rng = M.rng, np.random.default_rng(seed)
    M.ball(x, y, z + r * 0.25, r, m, r * 0.7, r * tall, lump=0.13, sq=0.75, seg=11)
    M.rng = keep


def person(M, x, y, z, coat, legs=mat("4a3a34", "cloth"), hat=None, h=17, arms="down", brim=True, skirt=False):
    """A small carved figure: painted wood, no face to speak of."""
    u = h / 17
    if skirt:
        M.lathe(x, y, [(3.4 * u, z), (2.6 * u, z + 5 * u), (1.7 * u, z + 9 * u)], legs, flat=0.75, seg=12)
    else:
        for s in (-1, 1):
            M.tube([(x + s * 1.25 * u, y, z), (x + s * 0.9 * u, y, z + 8 * u)], 1.05 * u, legs, seg=7)
    M.lathe(x, y, [(2.0 * u, z + 7.4 * u), (2.3 * u, z + 9 * u), (2.6 * u, z + 12 * u), (1.0 * u, z + 13.4 * u)], coat, flat=0.7, seg=12)
    for s in (-1, 1):
        a, b = (x + s * 2.5 * u, y, z + 12 * u), {
            "down": (x + s * 3.1 * u, y - 0.6, z + 7.4 * u), "out": (x + s * 5.4 * u, y - 1.6, z + 10.4 * u),
            "up": (x + s * 3.8 * u, y - 0.6, z + 16.4 * u), "fore": (x + s * 1.6 * u, y - 3.4, z + 9.6 * u)}[arms]
        M.tube([a, b], 0.95 * u, coat, r1=0.75 * u, seg=6)
        M.ball(*b, 0.9 * u, SKIN, seg=6)
    M.ball(x, y, z + 15 * u, 1.9 * u, SKIN, 1.7 * u, 2.0 * u, seg=10)
    if hat is not None:
        if brim:
            M.lathe(x, y + 0.5 * u, [(3.1 * u, z + 16.6 * u), (3.1 * u, z + 17.1 * u)], hat, flat=0.55, seg=14)
        M.lathe(x, y + 0.5 * u, [(2.0 * u, z + 16.6 * u), (1.8 * u, z + 18.6 * u), (0.8 * u, z + 19.4 * u)], hat, flat=0.7, seg=12)
    else:
        M.ball(x, y + 0.4, z + 15.8 * u, 2.05 * u, mat("5a3b2a", "cloth"), 1.7 * u, 1.7 * u, seg=9)


def horse(M, x, y, z, m=mat("7a4a30", "cloth"), way=1, h=16, saddle=None):
    u = h / 16
    for dx, dy in ((-5, 0), (-3.8, 2), (3.8, 0), (5, 2)):
        M.tube([(x + dx * u * way, y + dy, z), (x + dx * 0.9 * u * way, y + dy, z + 7 * u)], 0.8 * u, m, r1=1.2 * u, seg=6)
    M.ball(x, y + 1, z + 9 * u, 7 * u, m, 2.6 * u, 3 * u, seg=14)
    M.tube([(x + 5 * u * way, y + 1, z + 10 * u), (x + 8 * u * way, y + 0.6, z + 15 * u)], 2.1 * u, m, r1=1.4 * u, seg=8)
    M.tube([(x + 7.6 * u * way, y + 0.6, z + 15.6 * u), (x + 11 * u * way, y + 0.4, z + 13.2 * u)], 1.5 * u, m, r1=0.9 * u, seg=8)
    dark = mat("2c2220", "cloth")
    M.tube([(x + 4.6 * u * way, y + 1, z + 12.6 * u), (x + 7.4 * u * way, y + 0.8, z + 17 * u)], 0.8 * u, dark, seg=5)
    M.tube([(x - 6.6 * u * way, y + 1, z + 10.6 * u), (x - 8.4 * u * way, y + 1, z + 4.6 * u)], 0.9 * u, dark, seg=5)
    if saddle is not None:
        M.ball(x - 0.3 * u * way, y + 0.8, z + 11.4 * u, 2.9 * u, saddle, 2.9 * u, 1.3 * u, seg=10)


def rider(M, x, y, z, coat, hat, way=1, h=16, m=mat("7a4a30", "cloth")):
    horse(M, x, y, z, m, way, h, mat("5a3b26", "cloth"))
    u = h / 16
    person(M, x - 0.4 * u * way, y + 0.4, z + 4.4 * u, coat, KHAKI, hat, 16.5 * u, "fore")


def sheep(M, x, y, z, way=1, u=1.0):
    dark = mat("4a3e38", "cloth")
    for dx in (-1.8, 1.8):
        M.tube([(x + dx * u, y, z), (x + dx * u, y, z + 2.6 * u)], 0.5 * u, dark, seg=5)
    M.ball(x, y, z + 4.2 * u, 3.5 * u, mat("ece4d2", "cloth"), 2.2 * u, 2.3 * u, lump=0.08, seg=10)
    M.ball(x + 3.8 * u * way, y - 0.3, z + 4.8 * u, 1.35 * u, dark, 1.0 * u, 1.2 * u, seg=8)


def tent(M, x, y, z, w=20, d=13, h=13, m=CANVAS, lit=False, floor=OAK):
    """A wall tent, its door to the front."""
    M.box(x - w / 2 - 0.6, x + w / 2 + 0.6, y - 1.6, y + d, z, z + 1.2, floor, ch=0.2)
    eave = h * 0.46
    M.plate([(x - w / 2, z + 1), (x + w / 2, z + 1), (x + w / 2, z + eave), (x, z + h), (x - w / 2, z + eave)], y, y + d, m)
    M.plate([(x - w * 0.17, z + 1), (x + w * 0.17, z + 1), (x + 0.4, z + h * 0.74), (x - 0.4, z + h * 0.74)], y - 0.5, y + 0.4, mat("f2b04a", "glow") if lit else mat("6b5a48", "cloth"))
    for s in (-1, 1):
        n = 6
        M.sheet(lambda u, v, s=s: (x + s * (w / 2 + 1.4) * v, y - 0.8 + (d + 1.6) * u, z + h + 0.6 - (h - eave + 1) * v), n, 3, m, smooth=False)


def view_camera(M, x, y, z, u=1.0, tall=18):
    """A plate camera on its tripod, a dark cloth over its back."""
    for dx, dy in ((-7, -2), (7, -2), (0, 6)):
        M.tube([(x + dx * u, y + dy * u, z), (x, y, z + tall)], 0.9 * u, HONEY, seg=6)
    b = z + tall
    M.box(x - 6 * u, x + 6 * u, y - 4 * u, y + 6 * u, b, b + 1.6 * u, HONEY, ch=0.3)
    M.box(x - 5.6 * u, x + 5.6 * u, y + 2 * u, y + 5 * u, b + 1.6 * u, b + 13 * u, mat("8a4a2a", "gloss"), ch=0.5)
    for i in range(4):  # the bellows
        s = 4.9 - i * 0.45
        M.box(x - s * u, x + s * u, y + (1.0 - i * 1.3) * u, y + (2.0 - i * 1.3) * u, b + (7.2 - s) * u, b + (7.2 + s) * u, mat("6a1f1c", "cloth"), ch=0.3)
    M.box(x - 4 * u, x + 4 * u, y - 5 * u, y - 3.8 * u, b + 2 * u, b + 12 * u, mat("8a4a2a", "gloss"), ch=0.4)
    M.disc(x, b + 7 * u, y - 8 * u, y - 4.6 * u, 2.6 * u, BRASS)
    M.disc(x, b + 7 * u, y - 8.4 * u, y - 7.6 * u, 1.8 * u, mat("1d2430", "gloss"))
    M.cushion(x - 6.4 * u, x + 6.4 * u, y + 3.6 * u, y + 9 * u, b + 4 * u, b + 15 * u, BLACK, sq=0.5)


def framed(M, x0, x1, z0, z1, y, art, h, frame=GILT, stand=True, mat_=None, b=3):
    """A picture on an easel; art is RGB, the size of the opening."""
    if stand:
        for s in (0.18, 0.82):
            M.tube([(x0 + (x1 - x0) * s, y - 2, 0 if stand is True else stand), (x0 + (x1 - x0) * (s * 0.7 + 0.15), y + 3, z1 + 4)], 1.2, OAK, seg=6)
    M.box(x0 - b, x1 + b, y, y + 3, z0 - b, z1 + b, frame, ch=1.0)
    if b > 2:
        M.box(x0 - 1.2, x1 + 1.2, y - 0.5, y + 1, z0 - 1.2, z1 + 1.2, mat_ or mat("8a5a2c", "wood"), ch=0.2)
    M.box(x0, x1, y - 0.8, y + 1, z0, z1, PAPER, ch=0.02)
    a = np.dstack([art, np.full(art.shape[:2], 255, np.uint8)])
    M.decal(a, round(x0), round(h - 1 - (z1 + y - 0.8)), lit=False)


def hat(M, x, y, z, r=9, m=KHAKI):
    """A campaign hat with its four dents."""
    M.lathe(x, y, [(r, z), (r * 1.02, z + 0.7), (r * 0.6, z + 1.3)], m, flat=0.62, seg=26)
    M.lathe(x, y, [(r * 0.58, z + 1), (r * 0.56, z + r * 0.42), (r * 0.4, z + r * 0.72), (r * 0.1, z + r * 0.88)], m, flat=0.72, seg=8, smooth=False)
    M.lathe(x, y, [(r * 0.6, z + 1.1), (r * 0.59, z + 2.6)], mat("5a3b26", "cloth"), flat=0.72, seg=20)


def lantern(M, x, y, z, u=1.0):
    M.cyl(x, y, z, z + 2 * u, 3 * u, IRON, seg=12)
    M.cyl(x, y, z + 2 * u, z + 8 * u, 2.4 * u, mat("ffd98a", "glow"), seg=12)
    for s in (-1, 1):
        M.tube([(x + s * 2.7 * u, y - 0.6, z + 1.6 * u), (x + s * 2.7 * u, y - 0.6, z + 9 * u)], 0.4 * u, IRON, seg=5)
    M.lathe(x, y, [(3 * u, z + 8 * u), (1.2 * u, z + 10.6 * u), (1.2 * u, z + 11.6 * u)], IRON, seg=12)
    M.tube([(x + math.cos(a) * 3 * u, y, z + 11 * u + math.sin(a) * 3.4 * u) for a in np.linspace(0, math.pi, 7)], 0.4 * u, IRON, seg=5)


def campfire(M, x, y, z, u=1.0):
    for i in range(7):
        a = i * math.tau / 7
        M.ball(x + math.cos(a) * 3.6 * u, y + math.sin(a) * 1.9 * u, z + 0.6, 1.2 * u, DUSK, seg=6)
    for i in range(3):
        M.tube([(x - 2.6 * u + i * 1.4, y - 0.8, z + 0.8), (x + 1.6 * u - i, y + 0.8, z + 2.6 * u)], 0.6 * u, BARK, seg=5)
    M.lathe(x, y, [(1.8 * u, z + 1), (1.5 * u, z + 3 * u), (0.2, z + 6.6 * u)], EMBER, seg=8, flat=0.7, lump=0.15)
    M.lathe(x, y - 1, [(0.9 * u, z + 1), (0.8 * u, z + 2.4 * u), (0.1, z + 4.4 * u)], mat("ffe28a", "glow"), seg=7, flat=0.7)


def land(M, w, d, z, fn, m, nu=48, nv=14, x0=5, y0=1.5):
    """Ground that rises and falls: fn(x, y) is its height over z."""
    M.sheet(lambda u, v: (x0 + (w - 2 * x0) * u, y0 + (d - y0 - 1) * v, z + fn(x0 + (w - 2 * x0) * u, y0 + (d - y0 - 1) * v)), nu, nv, m, smooth=True)


def strip(M, pts, half, z, m, lift=0.25):
    """A flat ribbon on the ground through (x, y): a road, a river."""
    v, f = [], []
    for i, (x, y) in enumerate(pts):
        a, b = pts[max(i - 1, 0)], pts[min(i + 1, len(pts) - 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        n = math.hypot(dx, dy) or 1
        hh = z(x, y) if callable(z) else z
        v += [(x - dy / n * half, y + dx / n * half, hh + lift), (x + dy / n * half, y - dx / n * half, hh + lift)]
        if i:
            f.append([2 * i - 2, 2 * i - 1, 2 * i + 1, 2 * i])
    M.add(v, f, m)


# ------------------------------------------------------ the people of Ahwahnee
#
# Places and things only: nobody is modeled, no ceremony, and nothing inside
# the roundhouse. The words with these wait on tribal review.

def acorn(M, x, y, z, u=1.0, way=1):
    M.ball(x, y, z + 1.5 * u, 2.0 * u, mat("b8803c", "gloss"), 1.5 * u, 1.5 * u, seg=9)
    M.ball(x - 1.5 * u * way, y, z + 1.7 * u, 1.3 * u, mat("6a4a2c", "cloth"), 1.7 * u, 1.7 * u, lump=0.1, seg=8)


def low_fire(M, x0, x1, y0, y1, z, n, seed):
    """A line of ankle-high flame through grass."""
    for i in range(n):
        x, y, t = x0 + rnd(i, 1, seed) * (x1 - x0), y0 + rnd(i, 2, seed) * (y1 - y0), 2.4 + rnd(i, 3, seed) * 4
        M.lathe(x, y, [(1.4, z), (1.1, z + t * 0.4), (0.1, z + t)], (EMBER, mat("ffc84a", "glow"), mat("e8602a", "glow"))[i % 3], seg=6, flat=0.6, lump=0.15)


def homeland(w, h, k=0):
    """The Valley's meadow and a black oak, and the obsidian that came over
    the crest. k: fall, with acorns down and a low fire in the grass."""
    M = Model()
    bw, bh = back_size(w, h)
    grass = mat("b39a4e", "cloth") if k else GRASS
    z = case(M, w, h, scenery(("raft_half_dome", 640, 400, 620, 16.4 if k else 10.0, FALL if k else SPRING, 0.4), bw, bh), top=grass)
    # the river, the wet meadow and its flowers
    strip(M, [(6, 27), (18, 24), (30, 25), (40, 20), (38, 14), (26, 10), (18, 5), (20, 1)], 3.6, z, WATER, 0.5)
    for i in range(34):
        x, y = 7 + rnd(i, 1, 21) * 48, 3 + rnd(i, 2, 21) * 26
        M.tube([(x, y, z), (x + rnd(i, 3, 21) * 2 - 1, y, z + 3 + rnd(i, 4, 21) * 3)], 0.35, mat("c8b060", "cloth") if k else SAGE, seg=4)
        if not k and i % 3 == 0:
            M.ball(x, y - 0.4, z + 5, 0.9, mat(("e8c84a", "7a6ac0", "f0ece0")[i // 3 % 3], "cloth"), seg=6)
    for x, y, t in ((9, 31, 22), (17, 32, 28), (w - 10, 31, 27), (w - 19, 32, 21)):
        pine(M, x, y, z, t)
    # the black oak
    leaf = ("d8a03a", "c8842c", "e0b450") if k else ("5f8a42", "6f9a4a", "547c3c")
    x = 68
    M.tube([(x, 18, z), (x + 1, 18, z + 15), (x - 1, 18, z + 26)], 3.4, BARK, r1=2.0, seg=9)
    for bx, bz in ((-13, 33), (12, 34), (-7, 40), (8, 41)):
        M.tube([(x, 18, z + 15), (x + bx * 0.6, 17.6, z + bz * 0.72), (x + bx, 17, z + bz)], 1.5, BARK, r1=0.7, seg=6)
    for i, (dx, dz, r) in enumerate(((-15, 31, 8), (14, 32, 8), (-8, 38, 9), (8, 39, 9), (0, 33, 9), (0, 43, 7.4))):
        M.ball(x + dx, 17 - i % 3, z + dz, r, mat(leaf[i % 3], "cloth"), r * 0.7, r * 0.72, lump=0.14, seg=12)
    if k:
        for i in range(9):
            acorn(M, 54 + rnd(i, 1, 31) * 28, 4 + rnd(i, 2, 31) * 9, z, 1.0, 1 if i % 2 else -1)
        low_fire(M, 8, 50, 11, 15, z, 15, 9)
    # obsidian from east of the crest, on a slab of granite
    boulder(M, w - 27, 11, z - 3, 17, PALE, 12, 0.34)
    glass = mat("1c1a24", "gloss")
    for x, y, t, a in ((w - 35, 9, 11, -2), (w - 26, 11, 15, 2), (w - 17, 9, 9, 1)):
        M.lathe(x, y, [(4.2, z + 3), (5.0, z + 6), (3.2, z + 3 + t * 0.7), (0.4, z + 3 + t)], glass, seg=6, flat=0.7, lump=0.12, smooth=False)
    return M


def battalion(w, h):
    """1851: a miner's tools, the lake that already had a name, and a shelf
    with the soldiers' two books and room for all that isn't written down."""
    M = Model()
    plinth(M, w, 34, 20, mat("4a4650", "cloth"))
    z = 20.8
    # pick, shovel and pan
    M.tube([(9, 20, z), (15, 24, z + 46)], 1.1, HONEY, seg=6)
    M.tube([(4, 23, z + 40), (14, 23.4, z + 45), (25, 23, z + 39)], 1.3, IRON, seg=7)
    M.tube([(30, 20, z + 8), (25, 24, z + 42)], 1.0, HONEY, seg=6)
    M.plate([(27, z), (34, z), (33.4, z + 11), (27.4, z + 11)], 18, 19.4, STEEL)
    M.lathe(18, 9, [(11, z + 4), (10.4, z + 4.2), (7, z + 1), (0.2, z + 0.8)], mat("6a6468", "metal"), flat=0.62, seg=22)
    for i in range(8):
        M.ball(14 + rnd(i, 1, 4) * 8, 7 + rnd(i, 2, 4) * 3, z + 2, 0.7, GILT, seg=5)
    # the lake among its domes, snow still on them
    x0, x1 = 42, 92
    M.box(x0, x1, 3, 30, z, z + 4, WALNUT, ch=0.8)
    M.box(x0 + 2, x1 - 2, 4, 29, z + 3.4, z + 4.8, mat("8fa06a", "cloth"), ch=0.2)
    lake = [(x0 + 5, 13), (x0 + 9, 7), (x0 + 22, 5), (x0 + 37, 6.4), (x0 + 44, 11), (x0 + 40, 17), (x0 + 24, 19), (x0 + 10, 18)]
    M.add([(x, y, z + 5.2) for x, y in lake], [list(range(len(lake)))], mat("3f86b0", "gloss"))
    for x, y, r, t, q in ((x0 + 12, 25, 13, 1.0, 1), (x0 + 38, 26, 14, 1.35, 2), (x0 + 24, 23, 8, 0.8, 3)):
        boulder(M, x, y, z + 2, r, GRANITE, q, t)
        for i in range(4):  # snow left in the hollows
            M.ball(x + r * (-0.45 + 0.3 * i), y - r * 0.45, z + 2 + r * t * (0.95 - 0.16 * abs(i - 1)), r * 0.2, SNOW, r * 0.16, r * 0.09, lump=0.12, seg=8)
    for x, y, t in ((x0 + 4, 20, 13), (x0 + 18, 20, 10), (x0 + 31, 20, 11), (x0 + 46, 19, 14), (x0 + 47, 8, 8)):
        pine(M, x, y, z + 4.6, t)
    # two books at one end of a long shelf, and the rest of it empty
    x0, x1 = 99, w - 6
    M.box(x0, x1, 18, 28, z, z + 40, WALNUT, ch=0.8)
    for zz in (4, 22):
        M.box(x0 + 2, x1 - 2, 17, 19, z + zz, z + zz + 14.4, DARK, ch=0.2)
        M.box(x0 + 1, x1 - 1, 12, 19, z + zz - 1.6, z + zz, HONEY, ch=0.3)
    M.box(x0 + 3, x0 + 5.6, 12.6, 17, z + 22, z + 33, mat("7a2f2a", "cloth"), ch=0.3)
    M.box(x0 + 6, x0 + 8.8, 12.6, 17, z + 22, z + 32, mat("2f4a5e", "cloth"), ch=0.3)
    return M


def remaining(w, h):
    """The petition of about 1891, the roundhouse at Wahhoga seen from
    outside among its trees, and a meadow in the care of a low fire."""
    M = Model()
    bw, bh = back_size(w, h)
    z = case(M, w, h, scenery(("story_el_cap_meadow", 640, 360, 700, 15.6, FALL, 0.4), bw, bh), top=mat("9a9a50", "cloth"))
    for x, y, t in ((44, 31, 30), (53, 33, 34), (84, 33, 33), (93, 31, 27), (w - 10, 32, 30), (8, 32, 26)):
        pine(M, x, y, z, t)
    oak(M, 39, 26, z, 27, mat("d0983a", "cloth"))
    # the roundhouse: granite blocks under a wide roof of poles
    cx, cy = 69, 21
    M.lathe(cx, cy, [(20, z), (20, z + 5)], PALE, flat=0.55, seg=28, lump=0.03)
    M.lathe(cx, cy, [(24, z + 5), (23.6, z + 6.4), (5, z + 21), (0.4, z + 22)], mat("9a6a3a", "wood"), flat=0.55, seg=30)
    for i in range(22):
        a = math.pi + math.pi * (i + 0.5) / 22
        M.tube([(cx + math.cos(a) * 24, cy + math.sin(a) * 13.4, z + 6), (cx + math.cos(a) * 5, cy + math.sin(a) * 2.8, z + 21.4)], 0.6, mat(("7a4e2a", "b07c46")[i % 2], "wood"), seg=5)
    # the petition, on a slope by itself
    M.box(9, 33, 6, 9, z, z + 6, WALNUT, ch=0.5)
    M.box(8, 34, 5, 7, z + 5, z + 33, WALNUT, ch=0.8)
    M.box(10, 32, 4.2, 5.4, z + 7, z + 31, mat("f0e2ba"), ch=0.1)
    cv = np.zeros((24, 22, 4), np.uint8)
    for i in range(8):
        cv[3 + i * 2, 3:3 + (12, 16, 15, 16, 14, 16, 15, 9)[i]] = (128, 92, 62, 255)
    for i in range(3):
        cv[20, 3 + i * 6:7 + i * 6] = (74, 50, 36, 255)
    M.decal(cv, 10, h - 1 - round(z + 31 + 4.2), lit=False)
    # the burn, and what the crew carries
    low_fire(M, w - 40, w - 8, 11, 17, z, 15, 5)
    for i in range(12):
        M.ball(w - 40 + rnd(i, 1, 6) * 32, 19 + rnd(i, 2, 6) * 5, z + 0.3, 2.6, mat("4a4038", "cloth"), 1.4, 0.5, seg=7)
    M.cyl(w - 19, 6, z, z + 6, 5, BARK, flat=0.7, seg=12)
    M.lathe(w - 19, 6, [(5.4, z + 6), (5.4, z + 6.7), (4.2, z + 7), (3.9, z + 9.4), (2.2, z + 11.2), (0.2, z + 11.6)], mat("e0b030", "gloss"), flat=0.8, seg=18)
    M.tube([(w - 33, 4, z), (w - 29, 8, z + 24)], 0.8, HONEY, seg=6)
    M.box(w - 37, w - 29, 3, 4.4, z, z + 3.4, STEEL, ch=0.3)
    return M


# ------------------------------------------------------- a park for all time

def word_gets_out(w, h):
    """Ayres's easel, Watkins's great plate camera and Bierstadt's canvas."""
    M = Model()
    plinth(M, w, 34, 18, mat("7a2f2a", "cloth"))
    z = 18.8
    falls = ("raft_yosemite_falls", 600, 470, 340, 11.0, SPRING, 0.1)
    art = scenery(falls, 28, 34, True).astype(float) @ np.array([0.34, 0.33, 0.33])
    art[8:23, 14] = 255  # the falls
    paper = (np.array([[232, 218, 184]]) * (0.42 + 0.58 * art[..., None] / 255.0)).astype(np.uint8)  # pencil on cream paper
    # the artist's folding easel and stool
    for s, dx in ((-1, 5), (1, -5)):
        M.tube([(26 + s * 15, 8, z), (26 + s * 3, 17, z + 60)], 1.3, OAK, seg=6)
    framed(M, 12, 40, z + 17, z + 51, 11, paper, h, mat("e8dcb8", "cloth"), stand=False, b=1)
    M.box(8, 44, 7.6, 11.5, z + 13, z + 15.6, OAK, ch=0.4)
    M.cyl(45, 6, z, z + 8, 3.6, HONEY, seg=12)
    for i in range(4):
        M.tube([(44 + i * 0.8, 6, z + 8), (42.6 + i * 1.9, 6, z + 14 - i % 2)], 0.45, (BLACK, HONEY, mat("a03a2a"), BLACK)[i], seg=5)
    # the camera the size of a crate, and its glass plates
    view_camera(M, 76, 15, z, 1.55, 25)
    for i in range(5):
        M.box(58 + i * 2.6, 59.4 + i * 2.6, 4, 7, z, z + 12, mat("a8c8c8", "gloss") if i % 2 else HONEY, ch=0.1)
    # the golden canvas
    gold = scenery(("vista_tunnel_view", 500, 330, 760, 18.0, SUMMER, 0.5), 54, 40)
    framed(M, w - 63, w - 9, z + 14, z + 54, 14, gold, h, b=5, stand=z)
    M.box(w - 60, w - 12, 9.6, 14, z + 6, z + 9, OAK, ch=0.4)
    for x in (w - 66, w - 6):  # a velvet rope before it
        M.cyl(x, 3, z, z + 13, 0.9, BRASS, seg=8)
        M.ball(x, 3, z + 14, 1.5, BRASS, seg=8)
    M.tube([(w - 66 + 60 * t, 3, z + 12 - 16 * t * (1 - t)) for t in np.linspace(0, 1, 13)], 0.9, mat("8a2a2a", "cloth"), seg=6)
    return M


def grant(w, h):
    """The signed Grant, the report nobody printed, and the Guardian's post
    among the big trees."""
    M = Model()
    plinth(M, w, 34, 18, mat("33513f", "cloth"))
    z = 18.8
    # the Act on its slope, a flag of 1864 behind (35 stars)
    M.plate([(8, z), (50, z), (50, z + 4), (8, z + 4)], 5, 14, WALNUT)
    M.box(9, 49, 12, 14, z + 4, z + 40, WALNUT, ch=0.8)
    M.box(12, 46, 11.2, 12.4, z + 7, z + 37, mat("f0e2ba"), ch=0.1)
    cv = np.zeros((30, 34, 4), np.uint8)
    ink = (96, 66, 44, 255)
    cv[3:5, 9:25] = ink
    for i in range(6):
        cv[8 + i * 2, 4:4 + (26, 24, 26, 22, 26, 15)[i]] = (150, 112, 74, 255)
    for i, x in enumerate(range(16, 30)):  # the signature
        cv[24 + (0, 1, -1, 0, 1, 0, -1, 0, 0, 1, 0, -1, 0, 0)[i], x] = ink
    cv[23:28, 4:9] = (170, 44, 34, 255)
    cv[24:27, 5:8] = (206, 74, 54, 255)
    M.decal(cv, 12, h - 1 - round(z + 37 + 11.2), lit=False)
    M.cyl(44, 5, z, z + 4, 2.6, mat("22324a", "gloss"), seg=10)
    M.tube([(44, 5, z + 4), (49, 7, z + 17)], 0.7, WHITE, r1=1.6, seg=5)
    M.cyl(5.5, 16, z, z + 66, 0.9, BRASS, seg=8)
    M.ball(5.5, 16, z + 67, 1.8, BRASS, seg=8)
    for i in range(11):
        r = mat("a8342c" if i % 2 == 0 else "ece4d2", "cloth")
        M.sheet(lambda u, v, i=i: (6.5 + 34 * u, 16 + 1.6 * math.sin(u * 7 + 0.6), z + 63 - i * 1.7 - 1.7 * v - 2.4 * u), 12, 1, r)
    M.sheet(lambda u, v: (6.5 + 14 * u, 15.4 + 1.6 * math.sin(u * 2.9 + 0.6), z + 63 - 9 * v - 1.0 * u), 6, 2, mat("2c3f6a", "cloth"))
    for i in range(8):
        M.ball(9 + (i % 4) * 3, 14.6 + 0.8 * math.sin(i % 4), z + 60.4 - (i // 4) * 4, 0.6, WHITE, seg=5)
    # a little bookcase, one report left lying flat on its shelf
    x0, x1 = 60, 88
    M.box(x0, x1, 20, 30, z, z + 40, WALNUT, ch=0.6)
    for k in range(2):
        M.box(x0 + 2.4, x1 - 2.4, 19, 20.6, z + 3 + k * 18, z + 18 + k * 18, mat("2c1f1a", "wood"), ch=0.1)
        M.box(x0 + 1, x1 - 1, 15.6, 20, z + 1.4 + k * 18, z + 3 + k * 18, WALNUT, ch=0.2)
    for i in range(7):
        t = 9 + (i * 5) % 4
        M.box(x0 + 3 + i * 3, x0 + 5.7 + i * 3, 16.4, 20, z + 21, z + 21 + t, mat(("6a2e2a", "2f4a34", "8a6a34", "2c3f6a", "5a3b26", "7a4a2c", "33513f")[i], "cloth"), ch=0.3)
    book(M, x0 + 6, 15.4, z + 3, 15, 5, 3, "8a7a5a")
    M.box(x0 + 5, x0 + 23, 15, 20.6, z + 7, z + 8.2, mat("8f8a84", "cloth"), ch=0.2)
    for a, b in (((x0 + 3, z + 17), (x0 + 13, z + 4)), ((x0 + 6, z + 17), (x0 + 4, z + 6))):  # cobweb
        M.tube([(a[0], 15.2, a[1]), (b[0], 15.2, b[1])], 0.2, mat("cfc8bc"), seg=4)
    # the Guardian and the grove
    M.lathe(w - 28, 16, [(25, z), (24, z + 1.6), (18, z + 2.4)], SAGE, flat=0.58, seg=26, lump=0.05)
    for x, y, t in ((w - 44, 23, 62), (w - 27, 27, 72), (w - 11, 22, 56)):
        sequoia(M, x, y, z + 1.6, t, 4.4)
    person(M, w - 34, 7, z + 2, mat("4a4f5e", "cloth"), mat("4a3a34", "cloth"), mat("3a2e2a", "cloth"), 19, "fore")
    M.ball(w - 34, 5.6, z + 17, 1.6, WHITE, 1, 2.2, seg=8)
    lantern(M, w - 17, 7, z + 2, 0.85)
    return M


def muir(w, h, k=0):
    """A flock in the meadow, five stakes across a glacier and a campfire
    under the peaks. k: how far the ice has carried the stakes."""
    M = Model()
    bw, bh = back_size(w, h)
    z = case(M, w, h, scenery(("vista_lembert_dome", 900, 240, 800, 9.0, SUMMER, 0.5), bw, bh))
    # the glacier comes down the middle between two shoulders
    def ice(x, y):
        snout = max(0.0, y - 4 - 0.012 * (x - 76) ** 2)
        return 7.5 * (1 - math.exp(-snout * 0.45)) + 0.42 * snout - 0.004 * (x - 76) ** 2 + 0.5 * math.sin(y * 1.1 + 0.02 * (x - 76) ** 2)
    M.sheet(lambda u, v: (52 + 48 * u, 2 + 32 * v, z + max(0.1, ice(52 + 48 * u, 2 + 32 * v))), 30, 26, mat("dcecf4", "gloss"))
    for i in range(4):  # crevasses
        M.tube([(62 + q * 4, 12 + i * 5 + 0.02 * (q * 4 - 14) ** 2, z + ice(62 + q * 4, 12 + i * 5 + 0.02 * (q * 4 - 14) ** 2)) for q in range(8)], 0.4, mat("7fb4d2", "gloss"), seg=4)
    for x, y, r, s in ((50, 14, 8, 1), (52, 26, 11, 2), (101, 13, 8, 3), (100, 26, 12, 4), (47, 31, 9, 6), (56, 5, 4, 7), (96, 5, 4, 8), (104, 6, 5, 9)):
        boulder(M, x, y, z, r, GRANITE, s, 1.0)
    for i in range(5):
        x = 60 + i * 8
        y = 21 - k * (0.8, 3.2, 5.6, 3.4, 0.9)[i]
        M.tube([(x, y, z + ice(x, y) - 1), (x, y, z + ice(x, y) + 9)], 0.75, mat("8a4a2a", "wood"), seg=6)
        M.box(x - 0.2, x + 3.4, y - 0.3, y + 0.3, z + ice(x, y) + 6, z + ice(x, y) + 9, mat("c23a28", "cloth"), ch=0.1)
    # the flock, and the young shepherd with his journal
    for i, (x, y) in enumerate(((11, 9), (19, 5), (22, 13), (13, 18), (32, 8), (29, 19), (38, 15))):
        sheep(M, x, y, z, 1 if i % 3 else -1, 0.95)
    person(M, 41, 6, z, mat("6b5a3e", "cloth"), mat("4a4f5e", "cloth"), mat("7a5a3a", "cloth"), 18, "fore")
    M.box(39.4, 42.6, 1.8, 3, z + 8.4, z + 11, mat("8a2f2a"), ch=0.1)
    for x, y, t in ((10, 30, 24), (22, 31, 28), (34, 30, 22), (w - 12, 29, 27), (w - 25, 31, 22)):
        pine(M, x, y, z, t)
    # two men and a fire
    campfire(M, w - 29, 11, z, 1.15)
    person(M, w - 39, 13, z, mat("5a5148", "cloth"), mat("4a3a34", "cloth"), mat("4a3a2e", "cloth"), 17, "fore")
    person(M, w - 18, 13, z, mat("2f3a52", "cloth"), mat("4a3a34", "cloth"), None, 17, "out")
    M.tube([(w - 45, 6, z + 1.6), (w - 33, 4, z + 1.6)], 1.7, BARK, seg=8)
    return M


def roads(w, h):
    """The stage road down the cliffs, the crews' tools and wall, and Half
    Dome with Anderson's rope up its back."""
    M = Model()
    bw, bh = back_size(w, h)
    z = case(M, w, h, scenery(("vista_tunnel_view", 560, 300, 900, 9.0, SPRING, 0.4), bw, bh), top=EARTH)
    # the road: a shelf along the slope, held up with dry stone
    M.sheet(lambda u, v: (5 + 60 * u, 14 + 20 * v, z + (14 * (1 - u) + 16 * v + 1.5 * math.sin(u * 9 + v * 4)) * min(1, (1 - u) * 3.2)), 24, 8, SAGE, smooth=True)
    shelf = lambda t: (6 + 60 * t, 11 - 2 * math.sin(t * 3), z + 14 * (1 - t) + 0.6)
    pts = [shelf(t) for t in np.linspace(0, 1, 16)]
    v = []
    for x, y, zz in pts:
        v += [(x, y - 5, zz), (x, y + 5, zz)]
    M.add(v, [[2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1] for i in range(15)], DUST)
    for i in range(34):  # its wall
        t = rnd(i, 1, 9)
        x, y, zz = shelf(t)
        tall = zz - z
        M.ball(x, y - 5, z + rnd(i, 2, 9) * max(tall - 1.6, 0.4) + 1, 2.7, (GRANITE, PALE, DUSK)[i % 3], 1.2, 1.8, lump=0.12, sq=0.6, seg=8)
    for x, y, t in ((12, 30, 22), (27, 31, 26), (44, 30, 20), (56, 28, 17)):
        pine(M, x, y, z + (12 if x < 50 else 5), t)
    # the crews' tools against a stretch of fresh wall
    for r in range(4):
        for i in range(5):
            M.cushion(70 + i * 6.2 + (r % 2) * 2, 76 + i * 6.2 + (r % 2) * 2, 14, 20, z + r * 4.4, z + r * 4.4 + 4.6, (GRANITE, PALE, DUSK)[(i * 2 + r) % 3], sq=0.5, seg=12)
    M.tube([(74, 5, z), (80, 13, z + 23)], 0.9, HONEY, seg=6)
    M.tube([(74.4, 12, z + 21), (80, 12.6, z + 23.6), (86, 12, z + 21)], 0.9, STEEL, seg=6)
    M.tube([(96, 5, z), (91, 13, z + 20)], 0.9, HONEY, seg=6)
    M.box(93.4, 98.6, 3.4, 5, z, z + 6, STEEL, ch=0.5)
    M.cyl(85, 6, z, z + 8, 3.6, OAK, seg=12)  # black powder
    for t in (1.4, 6):
        M.cyl(85, 6, z + t, z + t + 1, 3.9, IRON, seg=12)
    # the dome, cut off sheer on its left
    cx = w - 28
    n = 18
    M.sheet(lambda u, vv: (max(cx - 14, cx + 25 * math.cos(math.pi * u) * math.cos(vv * math.pi / 2)), 22 - 9 * math.sin(math.pi * u) * math.cos(vv * math.pi / 2), z + 56 * math.sin(vv * math.pi / 2) ** 0.92), 28, n, PALE)
    up = [(cx + 23 * math.cos(q) - 1, 12.6 + 8 * math.sin(q), z + 56 * math.sin(q) ** 0.92 + 1) for q in np.linspace(0.16, 1.35, 12)]
    M.tube(up, 0.5, mat("5a3b26"), seg=5)
    for p in up[1:-1]:
        M.ball(*p, 1.1, IRON, seg=6)
    M.tube([(cx + 3, 20, z + 55), (cx + 3, 20, z + 67)], 0.5, OAK, seg=5)
    M.box(cx + 3, cx + 9, 19.6, 20.2, z + 62.4, z + 66.6, mat("c23a28", "cloth"), ch=0.1)
    for x, y, t in ((w - 47, 10, 13), (w - 41, 5, 11), (w - 12, 4, 12)):
        pine(M, x, y, z, t)
    return M


def national_park(w, h):
    """The new park on a map table, a cavalry camp and the sheep on their way
    out."""
    M = Model()
    bw, bh = back_size(w, h)
    z = case(M, w, h, scenery(("glacier_point", 2280, 330, 1000, 10.0, SUMMER, 0.35), bw, bh))
    # the map: the old line and the new, on an easel of its own
    M.tube([(12, 14, z), (18, 22, z + 50)], 1.1, OAK, seg=6)
    M.tube([(44, 14, z), (38, 22, z + 50)], 1.1, OAK, seg=6)
    M.box(9, 47, 16, 18, z + 10, z + 46, OAK, ch=0.6)
    M.box(11, 45, 15.2, 16.4, z + 12, z + 44, mat("ecdcb0"), ch=0.05)
    pts = [(5, 6), (12, 3), (22, 4), (28, 9), (30, 17), (26, 25), (17, 28), (8, 24), (4, 15)]
    from PIL import Image, ImageDraw
    im = Image.new("RGBA", (34, 32))
    dr = ImageDraw.Draw(im)
    dr.polygon(pts, fill=(140, 168, 96, 255), outline=(60, 92, 52, 255))
    dr.line([(6, 10), (14, 8), (22, 9), (28, 11)], fill=(74, 134, 168, 255))
    dr.line([(4, 19), (11, 18), (18, 17), (25, 20)], fill=(74, 134, 168, 255))
    dr.rectangle((10, 16, 16, 19), fill=(214, 166, 59, 255), outline=(150, 60, 34, 255))
    dr.rectangle((13, 24, 15, 26), fill=(214, 166, 59, 255), outline=(150, 60, 34, 255))
    dr.line([(24, 6), (26, 8), (24, 9)], fill=(120, 110, 100, 255))
    cv = np.asarray(im)
    M.decal(cv, 11, h - 1 - round(z + 44 + 15.2), lit=False)
    # the Army's camp
    for x, y in ((66, 20), (88, 22)):
        tent(M, x, y, z, 21, 11, 17)
    M.cyl(77, 14, z, z + 48, 0.8, OAK, seg=7)
    for i in range(7):
        M.sheet(lambda u, v, i=i: (78 + 15 * u, 14 + math.sin(u * 6), z + 47 - i * 1.4 - 1.4 * v - u), 7, 1, mat("a8342c" if i % 2 == 0 else "ece4d2", "cloth"))
    M.sheet(lambda u, v: (78 + 6 * u, 13.4 + math.sin(u * 2.4), z + 47 - 5 * v), 3, 1, mat("2c3f6a", "cloth"))
    horse(M, 60, 6, z, mat("6a4030", "cloth"), 1, 15, mat("3a3a4a", "cloth"))
    person(M, 79, 6, z, BLUE, mat("7a90b0", "cloth"), KHAKI, 17)
    campfire(M, 92, 7, z, 0.9)
    # the boundary, and a trooper seeing the flock over it
    for i in range(4):
        M.box(w - 47, w - 45, 4 + i * 8, 6 + i * 8, z, z + 9, OAK, ch=0.3)
        M.box(w - 47.4, w - 44.6, 3.6 + i * 8, 6.4 + i * 8, z + 7, z + 9.2, mat("c23a28"), ch=0.2)
    rider(M, w - 34, 19, z, BLUE, KHAKI, 1, 17, mat("8a5a3a", "cloth"))
    for i, (x, y) in enumerate(((w - 13, 24), (w - 18, 13), (w - 12, 6), (w - 27, 7), (w - 36, 5))):
        sheep(M, x, y, z, 1, 1.0)
    pine(M, w - 10, 32, z, 26)
    pine(M, w - 50, 32, z, 24)
    return M


def buffalo_soldiers(w, h):
    """A trooper's kit of 1903 on its stand, the labeled trail and the hat."""
    M = Model()
    plinth(M, w, 34, 20, mat("2c4a5e", "cloth"))
    z = 20.8
    # the coat on a form, belt and haversack; carbine beside it
    M.cyl(27, 16, z, z + 14, 1.4, BRASS, seg=8)
    M.lathe(27, 16, [(8, z), (8, z + 1), (3, z + 2.4)], WALNUT, flat=0.6, seg=18)
    M.lathe(27, 16, [(9.4, z + 12), (8.6, z + 18), (8.2, z + 24), (10, z + 34), (10.6, z + 39), (7, z + 43), (3.4, z + 44.6), (3.6, z + 47)], BLUE, flat=0.62, seg=24)
    for s in (-1, 1):
        M.tube([(27 + s * 9.4, 16, z + 40), (27 + s * 13, 15, z + 30), (27 + s * 12, 13, z + 18)], 3.1, BLUE, r1=2.4, seg=10)
        M.lathe(27 + s * 12, 13, [(2.7, z + 17.6), (2.7, z + 19.4)], mat("d8a63b", "cloth"), seg=10)
        for i in range(2):  # chevrons
            M.tube([(27 + s * 13.6 - 2.4, 11.6, z + 31 - i * 2.4), (27 + s * 13.6, 11.2, z + 29.4 - i * 2.4), (27 + s * 13.6 + 2.4, 11.6, z + 31 - i * 2.4)], 0.55, mat("e8b840"), seg=4)
    for i in range(5):
        M.ball(27, 9.6 + (0.9 if i in (0, 1) else 0), z + 17 + i * 5.2, 0.95, BRASS, seg=7)
    M.lathe(27, 16, [(8.9, z + 22), (8.9, z + 25)], mat("6a4a2c", "gloss"), flat=0.64, seg=24)
    M.box(25, 29, 9.6, 11, z + 21.6, z + 25.4, BRASS, ch=0.4)
    M.tube([(47, 14, z), (45, 20, z + 54)], 1.0, mat("4a4a52", "metal"), seg=7)
    M.tube([(47, 14, z), (46.2, 16, z + 26)], 2.0, WALNUT, r1=1.4, seg=8)
    # the arboretum's trail: a labeled tree, a bridge, a marked path
    M.lathe(78, 17, [(25, z), (24, z + 1.6), (19, z + 2.6)], GRASS, flat=0.58, seg=26, lump=0.05)
    strip(M, [(56, 10), (66, 7), (78, 9), (88, 14), (98, 14)], 2.6, z + 2.4, DUST, 0.5)
    pine(M, 62, 25, z + 2, 46)
    oak(M, 92, 25, z + 2, 38)
    pine(M, 78, 29, z + 2, 38)
    for x, y in ((66, 14), (87, 20)):
        M.box(x - 0.8, x + 0.8, y, y + 1.4, z + 2, z + 12, OAK, ch=0.2)
        M.box(x - 5, x + 5, y - 0.8, y + 0.4, z + 9, z + 15, HONEY, ch=0.3)
        M.box(x - 3.4, x + 3.4, y - 1.1, y - 0.6, z + 12.4, z + 13.2, mat("4a2a1a"), ch=0.05)
        M.box(x - 2.6, x + 2.6, y - 1.1, y - 0.6, z + 10.6, z + 11.2, mat("4a2a1a"), ch=0.05)
    M.tube([(75, 2, z + 1), (80, 7, z + 17)], 0.8, HONEY, seg=6)  # a trail crew's shovel
    M.box(73, 77.6, 1, 2.4, z, z + 6, STEEL, ch=0.5)
    # the hat, on a turned block with its own small mirror-lit step
    x = w - 24
    M.box(x - 18, x + 18, 10, 27, z, z + 16, WALNUT, ch=1)
    M.box(x - 16, x + 16, 9.4, 11, z + 3, z + 13, DARK, ch=0.4)
    M.cyl(x, 18, z + 16, z + 24, 8, HONEY, r1=7, flat=0.7, seg=20)
    hat(M, x, 18, z + 24, 17)
    for s in (-1, 1):
        M.tube([(x + s * 8, 13, z + 25), (x + s * 3, 10, z + 18)], 0.5, mat("d8a63b", "cloth"), seg=5)
        M.ball(x + s * 3, 10, z + 17, 1.2, mat("d8a63b", "cloth"), seg=6)
    return M


def hetch_hetchy(w, h, k=0):
    """The valley before the dam, a working model: k fills it."""
    M = Model()
    bw, bh = back_size(w, h)
    z = case(M, w, h, scenery(("hetch_hetchy", 700, 250, 900, 15.0, SPRING, 0.35), bw, bh))
    mid = lambda y: w / 2 + 7 * math.sin(y * 0.16)
    level = (0, 7, 15)[k]

    def rise(x, y):
        d = abs(x - mid(y))
        wall = min(max((d - 26) / 13, 0), 1)
        return 0.4 + 24 * wall ** 0.6 + 0.25 * y * wall + 1.2 * math.sin(x * 0.7 + y) * wall
    land(M, w, 35, z, rise, PALE, 70, 22)
    M.sheet(lambda u, v: (5 + (w - 10) * u, 1.5, z + rise(5 + (w - 10) * u, 1.5) * v), 70, 6, DUSK)
    # Kolana's horn on the right, the falls' cliff on the left
    M.lathe(w - 28, 22, [(15, z + 8), (13, z + 22), (9, z + 34), (4, z + 41), (1, z + 43)], GRANITE, flat=0.6, seg=14, lump=0.08)
    M.lathe(28, 26, [(15, z + 8), (14, z + 26), (12, z + 33), (6, z + 35)], PALE, flat=0.5, seg=13, lump=0.07)
    M.tube([(36, 17.4, z + 30), (37, 16, z + 18), (38.4, 14, z + 4)], 1.0, WHITE, r1=1.7, seg=6)
    if level == 0:
        M.box(mid(0) - 24, mid(0) + 24, 2, 33, z, z + 1, SAGE, ch=0.2)
        strip(M, [(mid(y) + 7 * math.sin(y * 0.4), y) for y in range(3, 34, 2)], 2.2, z + 1, WATER, 0.4)
        for i in range(16):
            y = 5 + rnd(i, 1, 4) * 26
            s = 1 if i % 2 else -1
            x = mid(y) + s * (11 + rnd(i, 2, 4) * 9)
            (oak if i % 3 == 0 else pine)(M, x, y, z + 1, 8 + rnd(i, 3, 4) * 5)
    else:
        M.sheet(lambda u, v: (8 + (w - 16) * u, 7 + 27 * v, z + level + 0.25 * math.sin(u * 60 + v * 14)), 60, 12, WATER)
    if k:
        # O'Shaughnessy Dam, bowed upstream, spillway and all
        n = 22
        tall = 20
        v, f = [], []
        for i in range(n + 1):
            u = i / n
            x = w / 2 - 42 + 84 * u
            y = 3.2 + 4.5 * math.sin(math.pi * u)
            v += [(x, y - 2.6, z), (x, y, z + tall), (x, y + 2.4, z + tall), (x, y + 2.4, z)]
            if i:
                a, b = 4 * (i - 1), 4 * i
                f += [[a, b, b + 1, a + 1], [a + 1, b + 1, b + 2, a + 2], [a + 2, b + 2, b + 3, a + 3]]
        M.add(v, f, mat("d6cebe", "stone"))
        for i in range(12):
            x = w / 2 - 38 + i * 6.9
            u = (x - w / 2 + 42) / 84
            y = 3.2 + 4.5 * math.sin(math.pi * u)
            M.box(x - 0.5, x + 0.5, y - 0.6, y + 0.6, z + tall, z + tall + 2.4, mat("8a8478", "stone"), ch=0.1)
        for x in (w / 2 - 9, w / 2, w / 2 + 9):
            M.tube([(x, 4.4, z + 8), (x, 1.6, z + 2)], 1.1, WHITE, r1=1.8, seg=6)
    return M


def rangers(w, h):
    """The first rangers' gear, Clare Hodges on patrol, and a naturalist's
    press and campfire circle."""
    M = Model()
    plinth(M, w, 34, 18, mat("33513f", "cloth"))
    z = 18.8
    # a ranger cabin's porch wall: hat, badge, lantern, a rolled blanket
    M.box(5, 45, 22, 25, z, z + 48, HONEY, ch=0.4)
    for i in range(1, 8):
        M.box(5, 45, 21.6, 22.2, z + i * 6 - 0.4, z + i * 6 + 0.3, OAK, ch=0.05)
    for x in (4, 43):
        M.box(x, x + 3.4, 20, 26, z, z + 52, OAK, ch=0.6)
    M.box(1, 50, 14, 27, z + 50, z + 54, mat("4f6a4a", "wood"), ch=0.6)
    hat(M, 17, 19, z + 30, 8.6)
    # the badge, a big one
    M.plate([(28, z + 42), (33, z + 43.6), (38, z + 42), (38, z + 33), (33, z + 28.6), (28, z + 33)], 20, 21.4, GILT)
    M.disc(33, z + 36.8, 19.4, 20.4, 3.0, mat("b8842a", "metal"))
    M.plate([(31, z + 35.4), (35, z + 35.4), (33, z + 39)], 18.8, 19.6, mat("2f5a3a"))
    lantern(M, 12, 13, z + 8, 1.0)
    M.box(6, 26, 9, 20, z, z + 8, OAK, ch=0.6)
    M.rod(27, 42, 13, z + 4, 4, mat("a8342c", "cloth"))
    for x in (30, 38):
        M.rod(x, x + 1.4, 13, z + 4, 4.3, mat("5a3b26"))
    # Clare Marie Hodges, on patrol
    M.box(58, 104, 7, 27, z, z + 7, GRANITE, ch=2)
    M.lathe(81, 17, [(22, z + 6.6), (20, z + 8)], GRASS, flat=0.42, seg=22)
    horse(M, 80, 16, z + 7.6, mat("8a5636", "cloth"), 1, 33, mat("5a3b26", "cloth"))
    person(M, 79, 14.6, z + 18.6, mat("6f7a52", "cloth"), mat("4f4634", "cloth"), mat("c8a870", "cloth"), 31, "fore")
    M.ball(79, 16.4, z + 45, 4.4, mat("6a4028", "cloth"), 2.6, 3.6, seg=10)
    M.tube([(82, 10, z + 38), (92, 11, z + 40), (99, 14, z + 37)], 0.5, mat("3a2a22"), seg=5)
    # a plant press with its sheets, and logs round a fire
    x0 = w - 45
    M.box(x0, w - 5, 20, 31, z, z + 20, WALNUT, ch=0.8)
    M.box(x0 + 2, w - 7, 21, 30, z + 20, z + 22, HONEY, ch=0.3)
    for i in range(4):
        M.box(x0 + 3, w - 8, 21.4, 29.6, z + 22 + i * 1.5, z + 23.2 + i * 1.5, (PAPER, mat("cdbb8c"))[i % 2], ch=0.1)
    M.box(x0 + 2, w - 7, 21, 30, z + 28, z + 30, HONEY, ch=0.3)
    for x in (x0 + 9, w - 15):
        M.box(x, x + 2.6, 20.4, 30.6, z + 19.8, z + 30.6, mat("7a3a26", "cloth"), ch=0.2)
    M.box(x0 + 6, x0 + 32, 31, 32.4, z + 28, z + 56, PAPER, ch=0.1)
    M.box(x0 + 4.6, x0 + 33.4, 32, 33.4, z + 26.6, z + 57.4, WALNUT, ch=0.5)
    for i, (dx, c) in enumerate(((11, "d8542a"), (19, "7a5aa8"), (27, "e8b840"))):  # pressed flowers
        M.tube([(x0 + dx, 30.6, z + 32), (x0 + dx + 1, 30.6, z + 46 + i % 2 * 3)], 0.5, NEEDLE2, seg=5)
        for s in (-1, 1):
            M.ball(x0 + dx + s * 2, 30.4, z + 37 + s, 1.9, NEEDLE2, 0.5, 0.9, seg=7)
        for q in range(5):
            a = q * math.tau / 5
            M.ball(x0 + dx + 1 + math.cos(a) * 1.9, 30.3, z + 48 + i % 2 * 3 + math.sin(a) * 1.9, 1.3, mat(c, "cloth"), 0.5, 1.2, seg=6)
    campfire(M, w - 25, 9, z, 1.1)
    for x, y in ((w - 38, 8), (w - 12, 8)):
        M.tube([(x - 5, y + 3, z + 1.8), (x + 5, y - 3, z + 1.8)], 1.8, BARK, seg=8)
    return M


def crowds(w, h):
    """Camp Curry's tents, a motorcar out of the Wawona Tunnel, and a counter
    that never stops."""
    M = Model()
    bw, bh = back_size(w, h)
    z = case(M, w, h, scenery(("story_curry", 760, 560, 1000, 18.6, SUMMER, 0.3), bw, bh))
    for i, (x, y) in enumerate(((15, 22), (35, 24), (25, 9), (46, 11))):
        tent(M, x, y, z, 18, 10, 14.5, lit=True, floor=OAK)
    for i, x in enumerate((8, 27, 51)):
        pine(M, x, 32, z, 30 - i * 3)
    person(M, 13, 5, z, mat("a8505a", "cloth"), mat("5a4a6a", "cloth"), None, 15, "out", skirt=True)
    # the tunnel's mouth in its cliff, and the road out of it
    cx = 86
    boulder(M, cx - 21, 30, z, 9, GRANITE, 3, 2.2)
    boulder(M, cx + 20, 31, z, 9, PALE, 5, 2.4)
    boulder(M, cx + 2, 40, z + 12, 17, GRANITE, 6, 1.5)
    M.box(cx - 20, cx + 20, 24, 33, z, z + 34, GRANITE, ch=5)
    ring = [(cx + 11 * math.cos(a), z + 9 + 11.5 * math.sin(a)) for a in np.linspace(0, math.pi, 13)]
    M.plate([(cx + 13.4 * math.cos(a), z + 9 + 14 * math.sin(a)) for a in np.linspace(0, math.pi, 13)] + [(cx - 13.4, z), (cx + 13.4, z)], 21.4, 24, PALE)
    M.plate(ring + [(cx - 11, z), (cx + 11, z)], 20.9, 22, mat("1a1618", "glow"))
    M.box(cx - 10, cx + 10, 1.4, 22, z, z + 0.7, mat("6a666c", "cloth"), ch=0.1)
    for i in range(4):
        M.box(cx - 0.6, cx + 0.6, 2.6 + i * 5, 5 + i * 5, z + 0.6, z + 1.0, mat("e8d9a0"), ch=0.05)
    # a brass turnstile and its drums
    x = w - 25
    M.box(x - 19, x + 19, 12, 25, z, z + 34, WALNUT, ch=1)
    M.box(x - 17, x + 17, 11, 12.6, z + 17, z + 31, BRASS, ch=0.5)
    M.box(x - 15.4, x + 15.4, 10.4, 11.6, z + 19, z + 29, mat("1d1a1c"), ch=0.1)
    M.box(x - 14, x + 14, 11.2, 12.4, z + 4, z + 12, mat("33513f"), ch=0.3)
    M.lathe(x, 18, [(15, z + 34), (15, z + 36), (6, z + 38.6), (2, z + 44)], BRASS, flat=0.5, seg=20)
    M.ball(x, 18, z + 46, 2.6, BRASS, seg=10)
    for i, (c, l) in enumerate((("4a6a8a", "4a3a34"), ("c8a040", "3f5a4a"), ("8a4a6a", "2c3a5a"))):
        person(M, x - 13 + i * 12, 4.5, z, mat(c, "cloth"), mat(l, "cloth"), None, 14, ("down", "out", "up")[i])
    return M


def pictures_(w, h, k=0):
    """Monolith, as big as the photographer felt it; the camera and its red
    filter; a print in the tray. k: the sky gone black."""
    M = Model()
    plinth(M, w, 34, 18, mat("2a2a30", "cloth"))
    z = 18.8
    pw, ph = 62, 66
    face = scenery(("story_diving_board", 760, 700, 1000, 15.6, WINTER, 0.0), pw, ph, True)
    a = face.astype(np.float64)
    lum = a.mean(-1)
    # the sky: whatever joins the top edge, near its own tone
    from scipy import ndimage
    seen = pictures._seen(("story_diving_board", 760, 700, 1000, 15.6, WINTER, 0.0), pw, ph)
    blue = (seen[..., 2] > seen[..., 0] * 1.12) & (seen[..., 2] > 0.35)
    lab, _ = ndimage.label(blue)
    top = [t for t in np.unique(lab[0]) if t]
    sky = np.isin(lab, top)
    grade = np.linspace(0, 1, ph)[:, None] * np.ones((1, pw))
    for tone, on in (((30 + 26 * grade) if k else (176 + 34 * grade), sky),):
        for c in range(3):
            a[..., c] = np.where(on, np.round(tone / 8) * 8, a[..., c] if k else np.minimum(a[..., c] * 0.86 + 34, 236))
    M.box(31, 105, 27, 30, z, z + 8, WALNUT, ch=0.6)
    framed(M, 37, 37 + pw, z + 5, z + 5 + ph, 22, a.astype(np.uint8), h, mat("26242a", "gloss"), stand=False, mat_=mat("f0ece2"), b=5)
    view_camera(M, 21, 11, z, 1.35, 27)
    # the filter in its brass ring, on a stand of its own
    M.cyl(39, 5, z, z + 8, 0.8, BRASS, seg=8)
    M.disc(39, z + 13, 4, 6, 5.2, BRASS)
    M.disc(39, z + 13, 3.4, 5, 4.0, mat("c22a20", "gloss"))
    # the darkroom: a red lamp, a tray, prints drying on a line
    x0 = w - 42
    for x in (x0 + 2, w - 9):
        for y in (8, 24):
            M.box(x, x + 3, y, y + 3, z, z + 18, OAK, ch=0.3)
    M.box(x0, w - 5, 6, 29, z + 18, z + 20, OAK, ch=0.5)
    M.box(x0 + 4, x0 + 24, 9, 21, z + 20, z + 23, WHITE, ch=0.6)
    M.box(x0 + 6, x0 + 22, 11, 19.4, z + 22.6, z + 23.2, mat("6a4a4a", "gloss"), ch=0.1)
    M.box(x0 + 9, x0 + 19, 12, 18, z + 23, z + 23.6, mat("e8e2d4"), ch=0.05)
    M.cyl(w - 13, 20, z + 20, z + 30, 3.4, IRON, seg=12)
    M.disc(w - 13, z + 26, 15.6, 17.6, 2.4, mat("ff5a3a", "glow"))
    for x in (x0 + 1, w - 7):
        M.tube([(x, 27, z + 20), (x, 27, z + 54)], 0.8, OAK, seg=6)
    M.tube([(x0 + 1 + (w - 8 - x0) * t, 27, z + 52 - 6 * t * (1 - t)) for t in np.linspace(0, 1, 9)], 0.35, mat("cfc8bc"), seg=4)
    for i, shot in enumerate((("story_el_cap_meadow", 700, 560, 980, 17.0, WINTER, 0.6), ("vista_half_dome", 700, 300, 900, 17.0, WINTER, 0.5))):
        x = x0 + 5 + i * 16
        M.box(x, x + 13, 25.6, 26.4, z + 33, z + 50, mat("f0ece2"), ch=0.05)
        M.decal(np.dstack([scenery(shot, 11, 13, True), np.full((13, 11), 255, np.uint8)]), round(x + 1), round(h - 1 - (z + 48 + 25.6)), lit=False)
        M.box(x + 5.6, x + 7.4, 25, 26.6, z + 49, z + 52, HONEY, ch=0.2)
    return M


def walls(w, h, k=0):
    """El Capitan, taller than you are: the Nose, the rack at its foot, and a
    bed hung on the Dawn Wall."""
    M = Model()
    plinth(M, w, 30, 18, mat("7d9a4a", "cloth"))
    z = 18.8
    tall = h - 18 - 30
    nose = w * 0.44

    def front(x, t):
        """How far the wall stands back at x, t of the way up."""
        lean = 5 * t
        return 9 + 0.16 * abs(x - nose) ** 1.12 + lean + 0.8 * math.sin(x * 0.21 + t * 2) + 0.35 * math.sin(x * 0.9 + t * 9)
    edge = lambda x: tall * (0.93 + 0.05 * math.sin((x - 10) * 0.05) - 0.0009 * max(0, x - w * 0.62) ** 2 - 0.0011 * max(0, w * 0.26 - x) ** 2)
    n = 40

    def wall(u, v):
        x = 7 + (w - 14) * u
        if v > 0.93:
            q = (v - 0.93) / 0.07
            return x, front(x, 0.93) + 8 * q, z + edge(x)
        t = v / 0.93
        return x, front(x, t), z + edge(x) * t
    M.sheet(wall, 56, n, mat("d3c4a6", "stone"), smooth=False)
    for i, (x0, sway, c) in enumerate(((0.30, 1.5, "b4a488"), (0.40, 1.0, "bfae90"), (0.55, 2.0, "a89a84"), (0.66, 1.2, "b8a68a"), (0.78, 1.6, "a89a84"), (0.18, 1.4, "bcaa8e"))):  # water streaks and cracks
        pts = [(w * x0 + sway * math.sin(t * 9 + i), front(w * x0, t) - 0.3, z + edge(w * x0) * t) for t in np.linspace(0.96 - 0.08 * (i % 3), 0.18 + 0.1 * (i % 2), 14)]
        M.tube(pts, 0.9, mat(c, "stone"), r1=0.4, seg=4)
    # the dark patch shaped like a continent
    for dx, dt, r in ((0, 0.5, 6), (5, 0.55, 5), (-3, 0.56, 5), (2, 0.44, 4), (4, 0.39, 2.4)):
        x = w * 0.72 + dx
        M.ball(x, front(x, dt) + 0.6, z + edge(x) * dt, r, mat("8a8078", "stone"), 1.2, r * 0.8, lump=0.15, seg=10)
    # the route up the Nose, its rope and bolts
    pts = [(nose - 2 + 2.2 * math.sin(t * 11), front(nose, t) - 0.9, z + edge(nose) * t) for t in np.linspace(0.04, 0.98, 20)]
    M.tube(pts, 0.6, mat("d8542a"), seg=5)
    for p in pts[2::3]:
        M.ball(p[0], p[1] - 0.4, p[2], 1.2, STEEL, seg=6)
    # the portaledge, its fly and two climbers at supper
    x, t = w * 0.68, 0.70
    y, zz = front(x, t) - 6, z + edge(x) * t
    M.box(x - 10, x + 10, y, y + 7, zz, zz + 1.4, mat("c8452e", "cloth"), ch=0.3)
    for s in (-1, 1):
        M.tube([(x + s * 9.6, y + 0.6, zz + 1), (x, y + 6, zz + 19)], 0.4, BLACK, seg=4)
        M.tube([(x + s * 9.6, y + 6.6, zz + 1), (x, y + 6, zz + 19)], 0.4, BLACK, seg=4)
    for s, c in ((-1, "2f7a8a"), (1, "e0a83a")):
        M.ball(x + s * 4.4, y + 3.4, zz + 4.4, 2.3, mat(c, "cloth"), 1.7, 3.2, seg=10)
        M.ball(x + s * 4.4, y + 3.2, zz + 9, 1.8, SKIN, 1.6, 1.8, seg=8)
        M.ball(x + s * 4.4, y + 3.4, zz + 10, 2.1, mat("e8e2d4" if s < 0 else "a8342c", "gloss"), 1.8, 1.4, seg=8)
        M.tube([(x + s * 4, y + 1.6, zz + 1.8), (x + s * 4.8, y - 1, zz - 3.6)], 1.0, mat("3a3f4a", "cloth"), seg=6)
    M.cushion(x - 3, x + 3, y + 0.6, y + 5, zz - 10, zz - 3, mat("e0a83a", "cloth"), sq=0.5)
    # the rack at the foot: pitons gone, nuts and cams
    for i in range(8):
        pine(M, 9 + i * (w - 18) / 7 + (3 if i % 2 else 0), 13 - (i % 2) * 2, z, 13 + rnd(i, 3, 1) * 9)
    M.box(w * 0.5 - 27, w * 0.5 + 27, 2, 4, z + 13, z + 15, OAK, ch=0.4)
    for s in (-1, 1):
        M.box(w * 0.5 + s * 26 - 1.2, w * 0.5 + s * 26 + 1.2, 1.6, 4.4, z, z + 16, OAK, ch=0.4)
    for i in range(9):
        x = w * 0.5 - 22 + i * 5.5
        c = ("c23a28", "e0a83a", "3a6aa8", "4a8a4a", "8a4aa0")[i % 5]
        M.tube([(x, 1.4, z + 14.4), (x, 1.2, z + 7)], 0.6, mat(c), seg=5)
        if i % 3 == 2:
            M.box(x - 1.3, x + 1.3, 0.4, 2, z + 3.6, z + 7.4, STEEL, ch=0.5)
        else:
            for s in (-1, 1):
                M.disc(x + s * 1.3, z + 5.4, 0.2, 1.8, 1.9, STEEL)
    return M


def changed_minds(w, h, k=0):
    """A summer night at the bear pits, a grove that needed fire, and what
    counting frogs turned up. k: the fire creeping through the grove."""
    M = Model()
    bw, bh = back_size(w, h)
    night = scenery(("story_curry", 760, 460, 1000, 19.4, SUMMER, 0.2), bw, bh)
    z = case(M, w, h, night, top=mat("46583c", "cloth"))
    # the feeding platform under its floodlights
    M.box(9, 45, 17, 30, z, z + 6, OAK, ch=0.5)
    for i in range(16):
        M.ball(13 + rnd(i, 1, 2) * 28, 18 + rnd(i, 2, 2) * 7, z + 7, 1.9, mat(("c23a28", "e8c060", "6a8a4a", "e8e2d4", "a86a3a")[i % 5], "cloth"), 1.4, 1.2, seg=7)
    for x in (6, 48):
        M.cyl(x, 29, z, z + 40, 1, IRON, seg=7)
        s = 1 if x < 20 else -1
        M.lathe(x + s * 4, 27, [(1.4, z + 40), (4.2, z + 35)], IRON, seg=12)
        M.ball(x + s * 4, 24.4, z + 35, 3.4, mat("fff0b8", "glow"), 1.6, 2.2, seg=10)
    for x, y, zz, s, c in ((19, 13, z, 1, "7a5238"), (36, 14, z, -1, "9a683c"), (28, 22, z + 6, 1, "63422e")):
        fur = mat(c, "cloth")
        M.ball(x, y, zz + 5.4, 6.4, fur, 3.4, 4, lump=0.05, seg=14)
        M.ball(x + s * 6.6, y - 0.6, zz + 6.6, 2.7, fur, 2.4, 2.5, seg=10)
        M.ball(x + s * 9, y - 1, zz + 5.8, 1.3, mat("b08a60", "cloth"), 1, 1, seg=7)
        for q in (-1, 1):
            M.ball(x + s * 6 + q * 1.4, y - 0.4, zz + 9, 0.9, fur, seg=6)
        for dx in (-4, 3.6):
            M.tube([(x + dx, y - 1, zz), (x + dx, y, zz + 4)], 1.5, fur, seg=7)
    for i, (x, c) in enumerate(((9, "a8505a"), (15, "4a6a8a"), (22, "c8a040"), (30, "5a7a5a"), (37, "8a4a3a"), (44, "d8c8a4"))):  # the crowd on the benches
        person(M, x, 4 + (i % 2), z, mat(c, "cloth"), mat("4a3a34", "cloth"), None if i % 3 else mat("6a5238", "cloth"), 12)
    # three old sequoias, seedlings, and low fire
    for x, y, t in ((62, 25, 48), (80, 28, 53), (96, 23, 46)):
        sequoia(M, x, y, z, t, 4.6)
        M.plate([(x - 2.4, z), (x + 2, z), (x, z + 11)], y - 5, y - 3.6, mat("241a18", "cloth"))
    if k:
        for i in range(30):
            x = 53 + rnd(i, 1, 8) * 50
            y = 6 + rnd(i, 2, 8) * 14
            t = 2.5 + rnd(i, 3, 8) * 5
            M.lathe(x, y, [(1.5, z), (1.2, z + t * 0.4), (0.1, z + t)], (EMBER, mat("ffc84a", "glow"), mat("e8602a", "glow"))[i % 3], seg=6, flat=0.6, lump=0.15)
    for i in range(9):
        pine(M, 55 + i * 5.6, 5 + (i * 7) % 6, z, 5 + (i * 3) % 4, NEEDLE2)
    # the counting: a tank of lake water with frogs, a clipboard
    x0, x1 = w - 41, w - 8
    M.box(x0, x1, 9, 27, z, z + 5, WALNUT, ch=0.6)
    M.box(x0 + 1.4, x1 - 1.4, 10, 26, z + 5, z + 16, mat("5a9ab0", "gloss"), ch=0.4)
    M.box(x0 + 1, x1 - 1, 9.6, 10.4, z + 16, z + 17.4, IRON, ch=0.2)
    M.box(x0 + 1, x1 - 1, 25.6, 26.4, z + 16, z + 17.4, IRON, ch=0.2)
    for i, (x, y) in enumerate(((x0 + 9, 17), (x0 + 20, 13), (x0 + 26, 21))):
        M.lathe(x, y, [(4.6, z + 16.2), (4.6, z + 16.8)], mat("5f8a42", "cloth"), flat=0.6, seg=14)
        frog(M, x, y - 0.6, z + 16.8, 0.8, mat("a89040", "cloth"))
    for x, y in ((x0 + 8, 9.6), (x0 + 21, 9.6)):  # a trout through the glass
        M.ball(x, y, z + 10, 3.4, mat("d8a07a", "gloss"), 0.6, 1.2, seg=9)
        M.plate([(x + 3, z + 10), (x + 5.4, z + 11.6), (x + 5.4, z + 8.4)], y - 0.2, y + 0.3, mat("b8805a", "gloss"))
    M.box(x0 + 4, x0 + 17, 29.4, 30.6, z + 17, z + 36, HONEY, ch=0.4)
    M.box(x0 + 5, x0 + 16, 28.8, 29.8, z + 18, z + 33.4, PAPER, ch=0.05)
    for i in range(5):
        for q in range(4):
            M.box(x0 + 6.4 + q * 2, x0 + 7.1 + q * 2, 28.4, 29, z + 19.4 + i * 2.8, z + 21.2 + i * 2.8, mat("4a3a34"), ch=0.02)
    return M


def frog(M, x, y, z, u=1.0, m=mat("7a7a38", "cloth"), red=False):
    M.ball(x, y, z + 1.9 * u, 3.4 * u, m, 2.4 * u, 1.9 * u, seg=10)
    M.ball(x + 2.6 * u, y - 0.4, z + 3.0 * u, 1.9 * u, m, 1.7 * u, 1.4 * u, seg=9)
    for s in (-1, 1):
        M.ball(x + 2.9 * u, y - 0.6 + s * 1.1 * u, z + 4.2 * u, 0.75 * u, mat("e8c84a", "gloss"), seg=6)
        M.tube([(x - 2.6 * u, y + s * 1.8 * u, z + 1.4 * u), (x - 0.4 * u, y + s * 2.9 * u, z + 1.2 * u), (x - 3 * u, y + s * 2.9 * u, z + 0.4 * u)], 0.9 * u, mat("c2492e", "cloth") if red else m, seg=6)
        M.tube([(x + 1.6 * u, y + s * 1.6 * u, z + 1.8 * u), (x + 2.8 * u, y + s * 2.4 * u, z + 0.3 * u)], 0.6 * u, m, seg=5)


def wild(w, h):
    """The wilderness line on a relief of the park, a bighorn on her rock, and
    the frog that came back."""
    M = Model()
    plinth(M, w, 34, 18, mat("8a7a5a", "cloth"))
    z = 18.8
    # nearly all of it: the wild country green, the roads two thin threads
    M.box(6, 48, 6, 30, z, z + 4, WALNUT, ch=0.8)

    def high(x, y):
        q = (x - 8) / 38
        return 2 + 10 * q + 3.5 * math.sin(x * 0.8 + y * 0.3) * q + 3 * math.sin(y * 0.55 + x * 0.35) * (0.4 + q)
    M.sheet(lambda u, v: (8 + 38 * u, 8 + 20 * v, z + 4 + max(0.6, high(8 + 38 * u, 8 + 20 * v))), 40, 22, mat("5f8a4a", "cloth"), smooth=False)
    for pts in ([(8 + i * 3.4, 23 + 2 * math.sin(i * 0.8)) for i in range(11)], [(8 + i * 2.4, 12 + 1.6 * math.sin(i)) for i in range(9)]):
        M.tube([(x, y, z + 4.6 + max(0.6, high(x, y))) for x, y in pts], 0.7, mat("e8c060"), seg=5)
    for i in range(5):  # snow on the crest
        x, y = 40 + (i % 2) * 4, 10 + i * 4
        M.ball(x, y, z + 4 + max(0.6, high(x, y)), 2.6, SNOW, 1.8, 1.2, lump=0.15, seg=8)
    for x in (7, 47):
        M.cyl(x, 29, z + 4, z + 34, 0.7, BRASS, seg=7)
    M.box(5, 49, 29, 30.4, z + 26, z + 40, GREEN, ch=0.5)
    M.decal(digits("94%", (242, 226, 170)), 16, round(h - 1 - (z + 38 + 29)), lit=False)
    # the bighorn, life-size or near it, on a shoulder of granite
    cx = 86
    boulder(M, cx - 6, 18, z, 20, GRANITE, 4, 0.8)
    boulder(M, cx + 14, 15, z, 14, PALE, 7, 0.7)
    boulder(M, cx - 20, 11, z, 8, PALE, 9, 0.7)
    fur, pale = mat("a5825c", "cloth"), mat("efe6d2", "cloth")
    b = z + 17
    for dx, dy, zz in ((-10, 13, 0), (-7, 18, 0.6), (6, 12, -2), (9, 17, -1)):
        M.tube([(cx + dx, dy, b + zz - 3), (cx + dx * 0.95, dy, b + 5), (cx + dx * 0.85, dy + 0.4, b + 13)], 1.4, fur, r1=2.6, seg=8)
        M.ball(cx + dx, dy - 0.4, b + zz - 3, 1.7, mat("3a2e28"), 1.3, 1.3, seg=7)
    M.ball(cx - 1, 15, b + 16, 14, fur, 6.2, 7, sq=0.9, seg=20)
    M.ball(cx - 1, 13.6, b + 12, 11, pale, 5, 3.8, seg=16)
    M.ball(cx - 13.4, 15, b + 17, 4, pale, 4.4, 5, seg=10)
    M.tube([(cx + 9, 15, b + 19), (cx + 16, 14, b + 29)], 5.4, fur, r1=3.9, seg=12)
    M.ball(cx + 18, 13, b + 31, 5.0, fur, 4, 4.2, seg=14)
    M.tube([(cx + 20, 11, b + 31), (cx + 29, 9, b + 26)], 3.4, fur, r1=2.3, seg=10)
    M.ball(cx + 30, 8.6, b + 25.4, 2.5, pale, 2, 2, seg=8)
    M.ball(cx + 22.6, 7.4, b + 32, 1.0, mat("241c18", "gloss"), seg=7)
    for s, y in ((0, 10.2), (1, 17)):  # the curl of horn
        curl = [(cx + 14.5 - 6.4 * math.sin(a) * (1 - a * 0.04), y - 0.3 * a, b + 30.6 + 6.6 * math.cos(a) * (1 - a * 0.04)) for a in np.linspace(-0.5, 4.2, 18)]
        M.tube(curl, 2.3, mat("c8a878", "wood"), r1=0.7, seg=9)
    # the red-legged frog among sedges
    x = w - 24
    M.lathe(x, 16, [(18, z), (18, z + 9), (17, z + 10)], WALNUT, flat=0.62, seg=28)
    M.lathe(x, 16, [(15.6, z + 9), (15.6, z + 10.6)], WATER, flat=0.62, seg=28)
    boulder(M, x + 1, 14, z + 9.4, 8.6, DUSK, 2, 0.55)
    frog(M, x + 0.6, 13, z + 14.6, 2.3, mat("8a7a42", "cloth"), True)
    for i in range(16):
        a = i * 0.7
        px, py = x + math.cos(a) * 13, 16 + abs(math.sin(a)) * 7
        M.tube([(px, py, z + 10), (px + math.cos(a) * 2, py, z + 26 + rnd(i, 1, 5) * 14), (px + math.cos(a) * 5, py, z + 30 + rnd(i, 1, 5) * 15)], 0.75, (mat("8ab45a", "cloth"), mat("6a9a4a", "cloth"))[i % 2], r1=0.5, seg=5)
    return M


FONT = {"0": "111101101101111", "1": "010110010010111", "2": "111001111100111", "3": "111001011001111", "4": "101101111001001", "5": "111100111001111",
        "6": "111100111101111", "7": "111001001010010", "8": "111101111101111", "9": "111101111001111", "%": "101001010100101", ",": "000000000010100", " ": "0" * 15}


def digits(text, color, scale=2):
    a = np.zeros((5 * scale, (len(text) * 4 - 1) * scale, 4), np.uint8)
    for i, c in enumerate(text):
        for j, b in enumerate(FONT[c]):
            if b == "1":
                y, x = j // 3 * scale, (i * 4 + j % 3) * scale
                a[y:y + scale, x:x + scale] = (*color, 255)
    return a


def museum(w, h, k=0):
    """This building, small: granite below, dark timber above. k: its lamps
    lit."""
    M = Model()
    plinth(M, w, 36, 22, GRASS)
    z = 22.8
    pane = mat("ffd27a", "glow") if k else mat("4a5a66", "gloss")
    x0, x1, y0, y1 = 26, w - 26, 13, 31
    # the ground story: boulders set in courses
    M.box(x0, x1, y0, y1, z, z + 17, DUSK, ch=0.4)
    for r in range(4):
        for i in range(int((x1 - x0) / 6)):
            x = x0 + 3 + i * 6 + (r % 2) * 2.4
            if x < x1 - 1 and not (abs(x - w / 2) < 8 and r < 3):
                M.ball(x, y0, z + 2.4 + r * 4.3, 3.3, (GRANITE, PALE, DUSK, mat("938a80", "stone"))[(i * 3 + r * 5) % 4], 1.4, 2.2, sq=0.6, lump=0.1, seg=8)
    # the shingled upper story, under a broad roof
    M.box(x0 - 2, x1 + 2, y0 - 2, y1, z + 17, z + 36, mat("5f4030", "wood"), ch=0.4)
    for i in range(5):
        M.box(x0 - 2.2, x1 + 2.2, y0 - 2.6, y0 - 1.8, z + 18 + i * 2.7, z + 18.7 + i * 2.7, mat("4a3024", "wood"), ch=0.05)
    for i in range(6):
        x = x0 + 6 + i * (x1 - x0 - 12) / 5
        M.box(x - 3.2, x + 3.2, y0 - 3, y0 - 1.6, z + 20, z + 28, mat("3a261c", "wood"), ch=0.2)
        M.box(x - 2.4, x + 2.4, y0 - 3.4, y0 - 2.4, z + 20.8, z + 27.2, pane, ch=0.05)
        M.box(x - 0.3, x + 0.3, y0 - 3.7, y0 - 3.2, z + 20.8, z + 27.2, mat("3a261c"), ch=0.02)
    eave, ridge = z + 36, z + 50
    for s in (-1, 1):
        ym = (y0 + y1) / 2 - 1
        M.sheet(lambda u, v, s=s: (x0 - 7 + (x1 - x0 + 14) * u, ym + s * (1 - v) * 13, eave - 1 + (ridge - eave) * v + 0.3 * math.sin(v * 40)), 30, 14, mat("6a5a4a", "wood"), smooth=False)
    M.rod(x0 - 7, x1 + 7, (y0 + y1) / 2 - 1, ridge, 1.1, mat("4a3a2e", "wood"))
    M.box(w / 2 + 16, w / 2 + 23, 20, 27, z + 40, z + 62, GRANITE, ch=1)  # chimney
    # the door and its log porch
    M.box(w / 2 - 6, w / 2 + 6, y0 - 1.6, y0 + 1, z, z + 14, mat("3a261c", "wood"), ch=0.3)
    M.box(w / 2 - 4, w / 2 + 4, y0 - 2.2, y0 - 1, z, z + 12, pane if k else mat("7a4a2c", "wood"), ch=0.2)
    for s in (-1, 1):
        M.cyl(w / 2 + s * 11, 5, z, z + 17, 1.5, OAK, seg=9)
        x = w / 2 + s * 24
        M.box(x - 4, x + 4, y0 - 1.8, y0 - 0.6, z + 5, z + 13, mat("3a261c", "wood"), ch=0.2)
        M.box(x - 3, x + 3, y0 - 2.2, y0 - 1.2, z + 6, z + 12, pane, ch=0.05)
    M.box(w / 2 - 14, w / 2 + 14, 2.6, y0 + 1, z + 17, z + 19, mat("6a5a4a", "wood"), ch=0.4)
    strip(M, [(w / 2, 1.5), (w / 2, 6), (w / 2, 11)], 4.5, z, DUST, 0.4)
    for x, y, t in ((11, 26, 52), (22, 31, 40), (w - 12, 27, 56), (w - 22, 32, 44), (13, 10, 24), (w - 13, 10, 22)):
        pine(M, x, y, z, t)
    person(M, w / 2 - 22, 4, z, mat("7a4a5a", "cloth"), mat("4a3a34", "cloth"), None, 11, skirt=True)
    person(M, w / 2 + 25, 4, z, KHAKI, mat("4f5236", "cloth"), mat("a8895a", "cloth"), 12)
    return M


# ------------------------------------------------------------- rock and ice

def valley_carved(w, h, stage=4):
    """The Valley cut open on a walnut table: a block for each age
    (tools/museum/glacier.py)."""
    M = Model()
    d, tz = 44, 20
    for x in (8, w - 14):
        for y in (2, d - 7):
            M.box(x, x + 6, y, y + 6, 0, tz - 3, WALNUT, ch=0.8)
    M.box(10, w - 10, 3, 5, 4, 6.4, WALNUT)
    M.box(4, w - 4, 0, d, tz - 6, tz, WALNUT, ch=1.4)
    M.box(1.5, w - 1.5, -1.6, d + 1, tz, tz + 3, WALNUT, ch=1.2)
    label(M, w / 2, tz - 2.4, 40, -2.6)
    from PIL import Image
    block = np.asarray(Image.open(os.path.join(ROOT, "tools/blender/rooms/art/block_%d.png" % stage)).convert("RGBA"))

    def after(a):
        bh, bw = block.shape[:2]
        x, y = (w - bw) // 2, h - bh - (tz + 5)
        y0 = max(0, -y)
        on = block[y0:, :, 3] > 0
        a[y + y0:y + bh, x:x + bw][on] = block[y0:][on]
        return a
    M.after = after
    return M


def rockfall(w, h):
    """A cliff with a fresh scar and its rubble, trees laid flat by the blast,
    and the river's marks on a post."""
    M = Model()
    plinth(M, w, 34, 18, GRASS)
    z = 18.8

    def face(u, v):
        x = 6 + 62 * u
        t = min(v / 0.88, 1)
        top = 84 - 8 * u - 26 * max(0, u - 0.7) / 0.3 - 7 * max(0, 0.15 - u) / 0.15
        y = 17 + 6 * t + 1.2 * math.sin(x * 0.28 + t * 4) + 0.5 * math.sin(x * 0.9 + t * 11) + 5 * max(0, u - 0.7)
        if v > 0.88:
            y += 8 * (v - 0.88) / 0.12
        return x, y, z + top * t + 1.2 * math.sin(x * 1.3)
    M.sheet(face, 34, 26, GRANITE, smooth=False)
    # the scar the slab left, pale and clean
    M.sheet(lambda u, v: (24 + 24 * u + 3 * math.sin(v * 5), 15.6 + 5 * v, z + 44 + 34 * v + 3 * math.sin(u * 6)), 10, 10, mat("e6dece", "stone"), smooth=False)
    for i in range(26):
        x = 12 + rnd(i, 1, 3) * 62
        y = 3 + rnd(i, 2, 3) * 13
        boulder(M, x, y, z, 2.4 + rnd(i, 4, 3) * 5.4, (GRANITE, PALE, mat("d8d0c2", "stone"))[i % 3], i, 0.8)
    for x, t in ((10, 16), (22, 14), (40, 15), (56, 12)):
        pine(M, x, 27, z + 75 - x * 0.2, t)
    # the trees it blew down, all one way, and those still up
    for i in range(7):
        x, y = 70 + (i * 13) % 34, 6 + i * 3.4
        M.tube([(x, y, z + 1.4), (x + 22, y - 1, z + 2.6)], 1.3, BARK, r1=0.5, seg=6)
        for q in range(5):
            M.ball(x + 9 + q * 3, y - 0.5, z + 2.6, 2.6 - q * 0.36, (NEEDLE, NEEDLE2)[q % 2], 2, 1.9 - q * 0.25, lump=0.2, seg=8)
    for x, y, t in ((w - 42, 31, 36), (w - 30, 32, 42), (74, 31, 30)):
        pine(M, x, y, z, t)
    # the flood post
    x = w - 17
    M.box(x - 13, x + 13, 6, 26, z, z + 2, WATER, ch=0.4)
    M.box(x - 5, x + 5, 13, 18, z, z + 74, WHITE, ch=0.6)
    for i in range(18):
        M.box(x - 5.2, x - (1 if i % 5 else -2), 12.6, 13.4, z + 4 + i * 3.9, z + 4.9 + i * 3.9, BLACK, ch=0.05)
    for lvl, c in ((44, "3a6aa8"), (50, "3a6aa8"), (55, "3a6aa8"), (63, "c23a28")):
        M.box(x - 8, x + 13, 11.6, 12.8, z + lvl, z + lvl + 4.4, mat(c, "gloss"), ch=0.4)
    M.lathe(x, 15.5, [(7, z + 74), (5, z + 76), (0.5, z + 81)], mat("c23a28", "gloss"), seg=4, flat=0.8, smooth=False)
    return M


def rocks(w, h):
    """Four big blocks of the Valley's stone, polished on one face, each on
    its own post."""
    M = Model()
    plinth(M, w, 30, 16, mat("2c4a5e", "cloth"))
    z, n = 16.8, 4
    step = (w - 14) / n
    from PIL import Image
    for i, (c, art) in enumerate((("d2c8b6", "el_capitan"), ("aeaaa6", "half_dome"), ("c4bab0", "cathedral_peak"), ("5e5c62", "diorite"))):
        x = 7 + step * (i + 0.5)
        r = step / 2 - 2
        tall = (32, 27, 34, 25)[i]
        keep, M.rng = M.rng, np.random.default_rng(i + 3)
        M.lathe(x, 16, [(r, z), (r * 1.03, z + tall * 0.4), (r * 0.9, z + tall * 0.8), (r * 0.5, z + tall)], mat(c, "stone"), flat=0.66, seg=8, smooth=False, lump=0.1)
        M.rng = keep
        # the polished window, its grains true to the stone
        s = round(r * 1.25)
        im = Image.open(os.path.join(ROOT, "assets/sprites/museum/rock_%s.png" % art)).convert("RGB")
        im = np.asarray(im.crop((60, 60, 60 + s * 3, 60 + round(tall * 0.56) * 3)).resize((s, round(tall * 0.56)), Image.BOX)).astype(float)
        im = (im * 0.72 + im.mean((0, 1)) * 0.28).astype(np.uint8)
        zz = z + 4
        M.box(x - s / 2 - 1, x + s / 2 + 1, 3, 9, zz - 1, zz + im.shape[0] + 1, mat(c, "gloss"), ch=0.6)
        M.decal(np.dstack([im, np.full(im.shape[:2], 255, np.uint8)]), round(x - s / 2), round(h - 1 - (zz + im.shape[0] + 3)), lit=False)
        M.box(x - 7, x + 7, 0.6, 1.8, z, z + 3, BRASS, ch=0.2)
    return M


def rings(w, h):
    """A slice of a giant sequoia taller than you are, stood in a cradle; the
    dial's light runs over its rings (MuseumDisplay)."""
    M = Model()
    cx, cz, R = w / 2, 76, 68
    for s in (-1, 1):
        M.box(cx + s * R * 0.62 - 15, cx + s * R * 0.62 + 15, -3, 14, 3, 20, WALNUT, ch=1.4)
    M.box(5, w - 5, -2, 14, 0, 6, WALNUT, ch=1)
    label(M, cx, 3.4, 34, -3.4)
    M.disc(cx, cz, 0.6, 13, R, mat("5c3826", "wood"), seg=72, lump=0.03)
    cols = ("c67d44", "d9955a", "b96a38", "d08a50", "e0a468", "c67d44")
    n = 26
    for i in range(n):
        M.disc(cx, cz, 0.4 - i * 0.06, 3, (R - 5) * (1 - i / n) ** 0.86, mat(cols[(i * 5 + i // 4) % 6] if i < n - 1 else "8a4a2a", "wood"), seg=60, lump=0.008)
    for i, a in enumerate((0.35, 1.8, 3.6, 5.25)):  # it checked as it dried
        M.tube([(cx + math.cos(a) * 6, -1.6, cz + math.sin(a) * 6), (cx + math.cos(a + 0.05) * R * 0.8, -0.6, cz + math.sin(a + 0.05) * R * 0.8)], 0.5, mat("6b3a20"), seg=4)
    for i, (a, q) in enumerate(((2.4, 0.4), (2.55, 0.5), (2.3, 0.58), (2.5, 0.66), (4.3, 0.44), (4.4, 0.6), (0.9, 0.52))):  # fire scars
        M.ball(cx + math.cos(a) * R * q, -0.8, cz + math.sin(a) * R * q, 2.6, mat("2a1a16"), 0.6, 1.5, lump=0.2, seg=8)
    return M


def firefall(w, h):
    """Glacier Point by night in a tall case, with the red button."""
    M = Model()
    z, d = 26, 22
    plinth(M, w, d, z)
    bw, bh = w - 14, h - z - 8 - 14
    M.box(2, w - 2, d - 6, d, z, h - d - 4, WALNUT, ch=0.6)
    night = scenery(("story_curry", 756, 470, 460, 19.7, SUMMER, 0.0), bw, bh).astype(np.float64)
    night = np.clip(night * np.array([1.3, 1.45, 1.35]) + 6, 0, 255)
    for i in range(16):  # stars
        q, p = int(rnd(i, 1, 6) * bw), int(rnd(i, 2, 6) * 34)
        if night[min(p + 5, bh - 1), q].sum() < 260 and night[p, q, 2] > night[p, q, 0] * 2:
            night[p, q] = (222, 226, 240)
    M.decal(np.dstack([night.astype(np.uint8), np.full((bh, bw), 255, np.uint8)]), 7, 14, lit=False, oid=M.oid)
    for x in (1.5, w - 7):
        M.box(x, x + 5.5, -1, 3, z, h - 6, WALNUT, ch=1)
    M.box(0.6, w - 0.6, -2, 5, h - 14, h - 5, WALNUT, ch=1.8)
    M.box(5, w - 5, -2.6, -1.4, h - 11.4, h - 9.8, GILT, ch=0.2)
    for i, (x, t) in enumerate(((12, 20), (23, 14), (w - 14, 22), (w - 25, 15), (w - 35, 11), (34, 10))):
        pine(M, x, 7 + i % 3, z, t, mat("1f3a34", "cloth"))
    for i in range(7):  # the crowd in the meadow, heads up
        person(M, 40 + i * (w - 80) / 6, 3 + i % 2 * 2, z, mat(("5a4a6a", "3f5a6a", "6a4a3a")[i % 3], "cloth"), BLACK, None, 9)
    M.box(w / 2 - 12, w / 2 + 12, -3.4, -1.4, 6, 20, BRASS, ch=0.6)
    M.disc(w / 2, 13, -5.6, -3, 5.4, mat("8a2018", "gloss"))
    M.disc(w / 2, 13, -7.4, -4, 4.4, mat("d83a28", "gloss"))
    return M


def stereo(w, h, card=0, one=False):
    """A stereoscope on its stand before a screen; one: both prints run
    together, in color."""
    M = Model()
    z = 12
    plinth(M, w, 30, z, None)
    M.box(4, w - 4, 20, 24, z, h - 32, WALNUT, ch=1.4)
    M.box(8, w - 8, 19, 20.6, h - 32 - 82, h - 36, mat("c9a87a", "cloth"), ch=0.4)
    shot = (("raft_yosemite_falls", 600, 470, 600, 11.0, SPRING, 0.2), ("story_el_cap_meadow", 700, 560, 1000, 15.0, FALL, 0.3),
            ("vista_tunnel_view", 500, 330, 800, 16.0, SUMMER, 0.4), ("north_dome", 1170, 290, 800, 15.5, SUMMER, 0.3))[card]
    top = 14
    if one:
        pw, ph = w - 28, 70
        a = scenery(shot, pw, ph)
        M.decal(np.dstack([a, np.full((ph, pw), 255, np.uint8)]), 14, top + 6, lit=False, oid=M.oid)
    else:
        pw, ph = (w - 34) // 2, 62
        for i in range(2):
            s = (shot[0], shot[1] + i * 14, shot[2], round(shot[3] * 0.62), *shot[4:])
            grey = scenery(s, pw, ph, True)
            if card == 0:  # so small, the falls want a touch of white
                grey[14:40, pw // 2 + 1 - 2 * i] = 244
            a = np.dstack([grey * np.array([1, 0.95, 0.84]), np.full((ph, pw), 255)]).astype(np.uint8)
            for q in range(7):  # arched tops
                cut = round(7 - math.sqrt(max(0, 49 - (7 - q) ** 2)))
                if cut:
                    a[q, :cut, 3] = a[q, -cut:, 3] = 0
            M.decal(a, 14 + i * (pw + 6), top + 9, lit=False, oid=M.oid)
    # the viewer on its post, in front
    cx = w / 2
    M.lathe(cx, 8, [(9, z), (9, z + 1.4), (3, z + 3), (2, z + 12), (3.2, z + 14)], BRASS, flat=0.6, seg=18)
    M.box(cx - 13, cx + 13, 3, 15, z + 14, z + 24, mat("6a3a22", "gloss"), ch=2.4)
    M.box(cx - 14.4, cx + 14.4, 0.6, 4, z + 13, z + 25.6, mat("2f5a3a", "cloth"), ch=1.4)
    for s in (-1, 1):
        M.disc(cx + s * 6, z + 19.4, -0.6, 1, 4.2, BRASS)
        M.disc(cx + s * 6, z + 19.4, -1, 0, 3.0, mat("1d2430", "gloss"))
    return M


TRUTH = ("myth", "myth", "myth", "half", "half", "myth", "myth", "fact")


def myths(w, h, up=False):
    """Myth or fact?: eight oak doors on a blue board. up: all of them open."""
    M = Model()
    for x in (14, w - 20):
        M.box(x, x + 6, 5, 11, 0, 30, WALNUT)
        M.box(x - 5, x + 11, 1, 14, 0, 4, WALNUT)
    M.box(18, w - 18, 6, 8, 9, 13, WALNUT)
    top = h - 9
    M.box(1.5, w - 1.5, 2, 8, 16, top, WALNUT, ch=1.8)
    M.box(5, w - 5, 1.2, 3, 19.6, top - 3.6, mat("2c4a5e", "cloth"), ch=0.3)
    for i in range(8):
        x, zz, pw, ph = door(i, w, h)
        kind = TRUTH[i]
        if up:
            M.box(x, x + pw, 0.8, 1.8, zz, zz + ph, PAPER, ch=0.1)
            c = {"myth": "b83a24", "fact": "3f7a34", "half": "c8902a"}[kind]
            cx, cz = x + pw / 2, zz + ph / 2 - 1
            M.disc(cx, cz, 0.2, 1.4, 10.5, mat(c, "gloss"), seg=24)
            if kind == "myth":
                for s in (-1, 1):
                    M.tube([(cx - 5 * s, -0.6, cz - 5), (cx + 5 * s, -0.6, cz + 5)], 1.5, WHITE, seg=6)
            elif kind == "fact":
                M.tube([(cx - 5.4, -0.6, cz), (cx - 1.6, -0.6, cz - 4.4), (cx + 5.6, -0.6, cz + 5)], 1.5, WHITE, seg=6)
            else:
                M.plate([(cx + 9 * math.sin(a), cz + 9 * math.cos(a)) for a in np.linspace(0, math.pi, 13)], -0.8, 0.4, WHITE)
            M.box(x - 0.6, x + pw + 0.6, -5, 0.6, zz + ph - 1.6, zz + ph + 0.8, HONEY, ch=0.4)
        else:
            M.box(x, x + pw, 0, 1.8, zz, zz + ph, HONEY, ch=0.7, grain="x")
            oak_ = M.oid
            M.disc(x + pw / 2, zz + 4, -1.8, 0.2, 1.7, BRASS)
            cv = np.zeros((14, 10, 4), np.uint8)
            for yy, row in enumerate(("01110", "10001", "00001", "00110", "00100", "00000", "00100")):
                for xx, b in enumerate(row):
                    if b == "1":
                        cv[yy * 2:yy * 2 + 2, xx * 2:xx * 2 + 2] = (84, 44, 24, 255)
            M.decal(cv, round(x + pw / 2 - 5), round(h - 1 - (zz + ph - 4)), lit=False, oid=oak_)
        for q in (0.2, 0.8):
            M.box(x + pw * q - 2, x + pw * q + 2, -0.6, 0.8, zz + ph - 1.4, zz + ph + 1.4, BRASS, ch=0.2)
    return M


def door(i, w, h):
    """Door i's corner and size on the board, the first at the top left."""
    top = h - 9
    pw, ph = (w - 14) / 4 - 3, (top - 3.6 - 19.6) / 2 - 4
    return 8.5 + (i % 4) * (pw + 3), 21.6 + (1 - i // 4) * (ph + 4), pw, ph


# ------------------------------------------------------------------- minis

def mini_coach(w, h):
    M = Model()
    M.air = True
    red = mat("a8342c", "gloss")
    M.box(4, 17, 3, 8, 5, 12, red, ch=1.4)
    M.box(3, 18, 2.4, 8.6, 12, 13.4, mat("d8b878", "cloth"), ch=0.4)
    for x in (6, 11):
        M.box(x, x + 3.4, 2.6, 3.4, 7.6, 11, mat("2a2420"), ch=0.1)
    for x in (6.4, 15):
        M.disc(x, 3.4, 1.4, 2.6, 3.2, mat("d8a63b", "wood"), seg=14)
        M.disc(x, 3.4, 1.0, 2.0, 1.9, mat("5a3b26", "wood"), seg=12)
    person(M, 18, 5, 9, mat("3a4a5a", "cloth"), mat("3a2e2a", "cloth"), mat("3a2e2a", "cloth"), 9, "fore")
    for y in (3, 7):
        horse(M, 29, y, 0.4, mat("6a4030" if y < 5 else "8a6a50", "cloth"), 1, 10)
    M.tube([(20, 4, 7), (34, 4, 8.4)], 0.3, mat("3a2a22"), seg=4)
    return M


def mini_car(w, h):
    """A touring car of the 1920s, coming at you."""
    M = Model()
    M.air = True
    body = mat("2f4a6a", "gloss")
    M.box(4, w - 4, 4, 12, 3, 9, body, ch=1.2)
    M.box(5.4, w - 5.4, 7, 13, 9, 14, body, ch=0.8)
    M.box(6.4, w - 6.4, 6.4, 7.4, 9.6, 13.4, mat("bcd4dc", "gloss"), ch=0.2)
    M.box(4.6, w - 4.6, 6, 14, 14, 15.6, mat("d8c8a4", "cloth"), ch=0.6)
    M.box(w / 2 - 3, w / 2 + 3, 1.6, 4.4, 3, 9, STEEL, ch=0.6)
    for s in (3.4, w - 3.4):
        M.disc(s, 3.4, 2, 5, 3.0, BLACK, tall=1.0, seg=12)
        M.disc(s + (2.4 if s < 9 else -2.4), 7.6, 0.6, 2.4, 1.7, mat("ffe9a8", "glow"), seg=10)
    return M


def mini_climber(w, h):
    M = Model()
    M.air = True
    legs, shirt = mat("e8e2d4", "cloth"), mat("2f7a8a", "cloth")
    M.tube([(5, 2, 1), (4, 1.4, 5), (6, 2, 8)], 1.1, legs, seg=6)
    M.tube([(9.4, 2, 3.4), (10, 1.2, 6.6), (7.4, 2, 8.6)], 1.1, legs, seg=6)
    M.ball(6.8, 2, 11, 2.3, shirt, 1.6, 3, seg=10)
    M.tube([(5.4, 2, 12.6), (2.8, 1.6, 14), (3, 2, 17.4)], 0.9, shirt, seg=6)
    M.tube([(8.4, 2, 12.6), (10.8, 1.6, 12.6), (11, 2, 15.4)], 0.9, shirt, seg=6)
    M.ball(6.8, 1.6, 15.6, 1.9, mat("a8342c", "gloss"), 1.7, 1.8, seg=9)
    M.box(3.6, 10, 0.4, 1.4, 7.6, 9, mat("e0a83a"), ch=0.2)
    return M


def mini_sheep(w, h):
    M = Model()
    M.air = True
    sheep(M, w / 2 - 0.6, 2, 0.6, 1, 0.95)
    return M


# ------------------------------------------------------------------- lists

# id: (size, how)
DISPLAYS = {
    "homeland": ((132, 112), homeland), "battalion": ((132, 104), battalion), "remaining": ((132, 112), remaining),
    "word_gets_out": ((168, 112), word_gets_out), "grant": ((152, 126), grant), "muir": ((152, 124), muir), "roads": ((160, 124), roads),
    "national_park": ((156, 124), national_park), "buffalo_soldiers": ((152, 104), buffalo_soldiers), "hetch_hetchy": ((152, 120), hetch_hetchy),
    "rangers": ((156, 112), rangers), "crowds": ((160, 120), crowds), "pictures": ((156, 124), pictures_), "walls": ((132, 208), walls),
    "changed_minds": ((156, 124), changed_minds), "wild": ((156, 108), wild), "museum": ((148, 112), museum),
    "valley_carved": ((216, 172), valley_carved), "rockfall": ((148, 140), rockfall), "rocks": ((168, 74), rocks), "rings": ((148, 160), rings), "firefall": ((132, 188), firefall),
    "stereo": ((152, 132), stereo), "myths": ((168, 124), myths),
}
THINGS = {"exhibit_" + k: fn for k, (_, fn) in DISPLAYS.items()}


def _state(name, *args, **kw):
    size, fn = DISPLAYS[name]
    return size, lambda w, h: fn(w, h, *args, **kw)


SHOWS = {
    "homeland_fall": _state("homeland", 1),
    "muir_moved": _state("muir", 1), "hetch_hetchy_dam": _state("hetch_hetchy", 1), "hetch_hetchy_full": _state("hetch_hetchy", 2),
    "pictures_dark": _state("pictures", 1), "changed_minds_fire": _state("changed_minds", 1), "museum_lit": _state("museum", 1),
    "myths_open": _state("myths", True), **{"valley_carved_%d" % k: _state("valley_carved", k) for k in range(5)},
    **{"stereo_%d" % k: _state("stereo", k) for k in range(4)}, **{"stereo_%d_one" % k: _state("stereo", k, True) for k in range(4)},
    "coach": ((42, 24), mini_coach), "car": ((22, 24), mini_car), "climber": ((14, 20), mini_climber), "sheep": ((12, 11), mini_sheep),
}


def work(names, out):
    from PIL import Image

    import solid
    for name in names:
        size, fn = DISPLAYS[name[8:]] if name.startswith("exhibit_") else SHOWS[name]
        a = solid.picture(fn(*size), *size, line=name != "sheep")  # a rim would drown so small a thing
        folder = out or os.path.join(ROOT, "assets", "sprites", "museum")
        Image.fromarray(a, "RGBA").save(os.path.join(folder, ("" if name.startswith("exhibit_") else "show_") + name + ".png"), optimize=True)


if __name__ == "__main__":
    args = sys.argv[1:]
    out = ""
    if "--out" in args:
        i = args.index("--out")
        out = args[i + 1]
        del args[i:i + 2]
        os.makedirs(out, exist_ok=True)
    if "--work" in args:
        args.remove("--work")
        work(args, out)
    else:
        from bake import parallel
        parallel(os.path.abspath(__file__), args or list(SHOWS), *(["--out", out] if out else []))
