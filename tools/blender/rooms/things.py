"""Everything else that stands in a room: lamps, plants, trunks, easels, racks,
tools and stores, the dressing pieces and the Guardian's camp in the cave,
modelled for solid.py (see seats.py for how a piece is laid out)."""
from __future__ import annotations

import math

import numpy as np

from casework import GOODS, boxes_on, old_art, panelled, row_of_goods
from seats import (BRASS, CHINA, DARK, FLAME, HONEY, IRON, LINEN, OAK, PAPER, PINE, STEEL, WALNUT, WAX, WHITE, _shop_table, book, bottle, candle, cup,
                   jar, lampshade, plate, rnd, sheet_of, splay)
from solid import Model, kit, mat

ROPE, SACK, STRAW = mat("T3", "cloth"), mat("d6b98a", "cloth"), mat("O2", "wood")
SHADE = mat("33211a", "glow")
ROCK = mat("807a78", "stone")


GLYPHS = {"W": ["10001", "10001", "10101", "10101", "01010"], "F": ["1111", "1000", "1110", "1000", "1000"]}


def letters(word, color, w=24):
    cv, x = kit.Canvas(w, 8), 0
    for ch in word:
        for yy, row in enumerate(GLYPHS[ch]):
            for xx, b in enumerate(row):
                if b == "1":
                    cv.px(x + xx, yy, color)
        x += len(GLYPHS[ch][0]) + 1
    return cv.a


def ground(M, cx, r, d=2.2, y=2):
    """The shadow a piece that can stand anywhere carries under it."""
    M.lathe(cx, y, [(r, 0), (r, 0.1)], SHADE, flat=d / r, seg=28)


def hoop(M, cx, cy, z, r, h, m=IRON, flat=0.45):
    M.lathe(cx, cy, [(r, z), (r + 0.35, z + 0.4), (r + 0.35, z + h - 0.4), (r, z + h)], m, flat=flat, seg=28)


def keg(M, cx, cy, z, r, h, m, flat=0.45, bulge=1.12, staves=9, open_top=False):
    """A cask: staves bowed out, two hoops, a head sunk in its top."""
    M.lathe(cx, cy, [(r, z), (r * (1 + (bulge - 1) * 0.75), z + h * 0.25), (r * bulge, z + h * 0.5), (r * (1 + (bulge - 1) * 0.75), z + h * 0.75), (r, z + h)], m, flat=flat, seg=28)
    for i in range(1, staves):
        a = math.pi + math.pi * i / staves
        M.tube([(cx + math.cos(a) * r * b, cy + math.sin(a) * r * b * flat - 0.05, z + h * t) for t, b in ((0.02, 1), (0.25, 1 + (bulge - 1) * 0.75), (0.5, bulge), (0.75, 1 + (bulge - 1) * 0.75), (0.98, 1))], 0.22, m._replace(lift=m.lift - 1.4), seg=4)
    for t in (0.14, 0.8):
        hoop(M, cx, cy, z + h * t, r * (1 + (bulge - 1) * 0.6), max(1.6, h * 0.07), flat=flat)
    if open_top:
        M.lathe(cx, cy, [(r * 0.86, z + h - 0.2), (r * 0.86, z + h + 0.15)], m._replace(lift=m.lift - 2), flat=flat, seg=28)


def bin_box(M, x0, x1, y0, y1, z0, z1, m, n=3):
    """A slatted box, open at the top."""
    hh = (z1 - z0) / n
    M.box(x0 + 1, x1 - 1, y0 + 1, y1, z0, z1 - hh * 0.8, m._replace(lift=m.lift - 1.6), ch=0.1)
    for i in range(n):
        M.box(x0, x1, y0, y0 + 1.4, z0 + i * hh + 0.15, z0 + (i + 1) * hh - 0.15, m, ch=0.4)
        for x in (x0, x1 - 1.4):
            M.box(x, x + 1.4, y0 + 1.4, y1, z0 + i * hh + 0.15, z0 + (i + 1) * hh - 0.15, m, ch=0.4, grain="y")
    M.box(x0, x1, y1 - 1.4, y1, z1 - hh, z1, m, ch=0.4)


def leaf(M, x, y, z, a, ln, w, m, droop=0.5, lean=0.3):
    """A long leaf: grows out at angle a, arching over."""
    dx, dz = math.cos(a), math.sin(a)
    def at(u, v):
        t = u
        px, pz = x + dx * ln * t, z + dz * ln * t - droop * ln * t * t
        wide = w * math.sin(math.pi * min(1, 0.12 + t * 0.88)) * (v - 0.5)
        return (px - dz * wide, y - lean * ln * t - abs(v - 0.5) * 0.8, pz + dx * wide)
    M.sheet(at, 8, 2, m)


# ------------------------------------------------------------- lamps, plants

def floor_lamp(iron):
    def make(w, h):
        M = Model()
        cx, m = w / 2, IRON if iron else BRASS
        if iron:
            for a in (-2.6, -1.57, -0.5):
                M.tube([(cx, 4, 7), (cx + math.cos(a) * 6, 4 + math.sin(a) * 2, 4), (cx + math.cos(a) * 10, 4 + math.sin(a) * 3, 0.8)], 1.1, m)
        else:
            M.lathe(cx, 4, [(8.5, 0), (9, 1), (5, 2.6), (1.8, 5)], m, flat=0.4)
        M.lathe(cx, 4, [(1.2, 4), (1.2, 18), (2.2, 19.5), (1.2, 21), (1.2, 40), (2.4, 42), (1.2, 44), (1.2, h - 26)], m, flat=0.8, seg=12)
        lampshade(M, cx, 4, h - 29, 12, 7.5, 20, mat("A2" if iron else "O3", "plain", 0.6))
        return M
    return make


def plant(kind):
    def make(w, h):
        M = Model()
        cx, tz = w / 2, 21
        pot = {"brass": BRASS, "fern": mat("W1", "gloss")}.get(kind, mat("b4552f", "plain"))
        M.lathe(cx, 5, [(6.5, 0), (7, 1), (9.4, tz - 5), (10.8, tz - 4.6), (10.8, tz - 0.6), (9.8, tz)], pot, flat=0.45, seg=28)
        M.lathe(cx, 5, [(9, tz - 0.4), (9, tz + 0.2)], mat("B0"), flat=0.42, seg=24)
        if kind == "fern":
            M.lathe(cx, 5, [(9.1, 9), (9.3, 11)], mat("O2"), flat=0.46, seg=28)
        gs = [mat(c, "cloth", 1.3) for c in (("P2", "P2", "2f7a3e", "P3") if kind != "rubber" else ("P1", "P2", "P2", "M0"))]
        n, ln, wd = {"rubber": (13, 23, 9), "fern": (22, 17, 3.6)}.get(kind, (24, 23, 4))
        for ring in range(2):
            for i in range(n // 2):
                a = math.pi * (0.04 + 0.92 * (i + 0.5 * ring) / (n / 2 - 0.5 * (1 - ring)))
                l = ln * (0.82 + 0.3 * rnd(i, ring, 3)) * (0.75 + 0.35 * math.sin(a)) * (1 - 0.22 * ring)
                leaf(M, cx, 6 - ring * 3, tz, a, l, wd, gs[(i * 3 + ring) % 4], droop=(0.35 if kind == "rubber" else 0.55) * (1.2 - math.sin(a)), lean=0.12 + 0.2 * ring)
        return M
    return make


# -------------------------------------------------------- stores and luggage

def barrels(w, h):
    M = Model()
    keg(M, 24, 8, 0, 18.5, 40, OAK, open_top=True)
    for i in range(9):
        M.ball(13 + (i % 5) * 5.4, 6 + (i // 5) * 4, 42 + (i % 3), 3.6, mat(("T2", "N", "T3")[i % 3], "cloth"), 2.6, 2, lump=0.1)
    keg(M, 55, 6, 0, 14, 32, OAK, open_top=True)
    M.lathe(55, 6, [(12, 31.8), (3, 34)], mat("T1"), flat=0.42)
    M.cushion(31, 44, -6, 1, 0, 14, mat("G5", "cloth"), sq=0.5)
    M.ball(37.5, -2, 15.6, 3.6, mat("G5", "cloth"), 2, 1.6)
    M.box(34, 41, -6.6, -5.6, 4, 9, mat("R"), ch=0.2)
    return M


def crates(w, h):
    M = Model()
    def crate(x0, x1, y0, z0, z1, m, tag):
        n = 3
        M.box(x0 + 0.6, x1 - 0.6, y0 + 0.8, y0 + 11, z0, z1 - 0.6, m._replace(lift=-0.9), ch=0.2)
        for i in range(n):
            hh = (z1 - z0) / n
            M.box(x0, x1, y0, y0 + 1.6, z0 + i * hh + 0.3, z0 + (i + 1) * hh - 0.3, m, ch=0.4)
            M.box(x0, x1, y0 + 1 + i * 3.4, y0 + 4.2 + i * 3.4, z1 - 0.6, z1 + 0.7, m, ch=0.4)
        for x in (x0, x1 - 3):
            M.box(x, x + 3, y0 - 0.9, y0 + 0.4, z0, z1, m, ch=0.4)
        M.box((x0 + x1) / 2 - 5, (x0 + x1) / 2 + 5, y0 - 0.5, y0 + 0.3, (z0 + z1) / 2 - 3, (z0 + z1) / 2 + 3, PAPER, ch=0.1)
        M.box((x0 + x1) / 2 - 3.6, (x0 + x1) / 2 + 3.6, y0 - 0.7, y0 - 0.2, (z0 + z1) / 2 - 0.8, (z0 + z1) / 2 + 0.6, mat(tag), ch=0.05)
    crate(1.5, 30, 1, 0, 23, HONEY, "R")
    crate(31, 62, 0, 0, 21, OAK, "W1")
    crate(11, 40, 3, 24.5, 45, PINE, "P2")
    return M


def trunk(wood, metal, labels=False):
    def make(w, h):
        M = Model()
        d, z = 11, 14
        M.box(2, w - 2, 0, d, 0, z, wood, ch=0.8)
        # a domed lid, its slats running along it
        n = 7
        for i in range(n):
            a0, a1 = math.pi * i / n, math.pi * (i + 1) / n
            y0, y1 = d / 2 - math.cos(a0) * (d / 2 + 0.5), d / 2 - math.cos(a1) * (d / 2 + 0.5)
            z0, z1 = z + 1 + math.sin(a0) * 7, z + 1 + math.sin(a1) * 7
            v = [(2, y0, z0), (w - 2, y0, z0), (w - 2, y1, z1), (2, y1, z1)]
            M.add(v, [[0, 1, 2, 3]], wood._replace(lift=0.15 * (i % 2)), grain="x")
        for x in (2, w - 2):
            M.add([(x, d / 2 - math.cos(math.pi * i / 8) * (d / 2 + 0.4), z + 0.8 + math.sin(math.pi * i / 8) * 7) for i in range(9)], [list(range(9))], wood)
        for x in (5, w / 2 - 14, w / 2 + 11, w - 8):
            M.box(x, x + 3, -0.6, 0.4, 0, z + 1, metal, ch=0.3, grain="z")
            M.tube([(x + 1.5, d / 2 - math.cos(a) * (d / 2 + 0.7), z + 1 + math.sin(a) * 7.2) for a in np.linspace(0, math.pi, 7)], 1.3, metal, seg=4)
        M.box(1.4, w - 1.4, -0.8, 0.4, z - 1, z + 1.4, metal, ch=0.4)
        M.box(w / 2 - 3, w / 2 + 3, -1.6, 0, z - 4, z + 2.6, BRASS, ch=0.6)
        M.box(w / 2 - 0.6, w / 2 + 0.6, -1.9, -1.4, z - 2.4, z - 0.6, mat("B0"), ch=0.1)
        for x in (2, w - 6):
            M.box(x - 0.3, x + 4.3, -0.9, 1, 0, 3.6, metal, ch=0.5)
        if labels:
            for i, (x, zz, c) in enumerate(((13, 5, "N"), (31, 4, "W3"), (35, 9, "O3"), (15, 10.4, "R"))):
                M.box(x, x + 6, -0.5, 0.2, zz - 2, zz + 2.2, mat(c), ch=0.1, turn=(i % 2) * 8 - 4)
        return M
    return make


def luggage(ahw):
    def make(w, h):
        M = Model()
        for x in (6, w - 6):
            M.disc(x, 3, -1, 1.4, 2.8, mat("K0", "gloss")); M.disc(x, 3, -1.4, -1, 1, BRASS)
        M.box(2.5, w - 2.5, -1, 12, 5, 7.6, BRASS, ch=0.8)
        M.tube([(4, 11, 7), (4, 11, h - 18), (7, 11, h - 13.4), (w - 7, 11, h - 13.4), (w - 4, 11, h - 18), (w - 4, 11, 7)], 1.3, BRASS)
        M.box(5, w - 5, 0.5, 10, 7.6, 22, mat("B3" if not ahw else "8a4a2a", "cloth"), ch=1.4)
        for x in (13, w - 16):
            M.box(x, x + 3, 0, 10.4, 7.4, 22.4, mat("B1", "cloth"), ch=0.2)
        M.box(w / 2 - 4, w / 2 + 4, -0.6, 0.6, 15.6, 17, BRASS, ch=0.3)
        M.box(w / 2 - 9, w / 2 - 4, 0, 0.8, 9.6, 13, mat("O3"), ch=0.1)
        M.box(9, w - 9, 1.4, 9, 22.4, 33, mat("W1", "cloth", 0.5), ch=1.3)
        M.tube([(w / 2 - 4, 1, 30), (w / 2 - 3, 0, 28), (w / 2 + 3, 0, 28), (w / 2 + 4, 1, 30)], 0.7, mat("B1"))
        M.box(w - 20, w - 14, 0.8, 1.8, 25, 28.6, mat("N"), ch=0.1)
        # a hatbox on top
        c = ("T2", "R") if not ahw else ("N", "L")
        M.cyl(w / 2, 5.4, 33, 43, 11, mat(c[0], "cloth"), flat=0.38, seg=28)
        M.cyl(w / 2, 5.4, 41, 45.5, 11.8, mat(c[1], "cloth"), flat=0.38, seg=28)
        return M
    return make


def cooler(w, h):
    M = Model()
    m = mat("N", "gloss")
    for x in (7, w - 11):
        M.box(x, x + 4, 1, 5, 0, 7, WALNUT)
    M.box(2.5, w - 2.5, 0, 10, 6, 40, m, ch=1.6)
    for x in (2, w - 5.5):
        for z in (6, 36.6):
            M.box(x, x + 3.5, -0.6, 1, z, z + 3.5, STEEL, ch=0.5)
    M.box(1.5, w - 1.5, -1, 10.6, 40, 45, m, ch=1.4)
    M.box(w / 2 - 6, w / 2 + 6, 3, 6, 45, 47.4, STEEL, ch=0.8)
    M.box(w / 2 - 2, w / 2 + 2, -1.8, 0, 37.6, 42, STEEL, ch=0.5)
    M.box(9, w - 9, -0.3, 0.6, 14, 33, mat("G5", "gloss"), ch=0.2)
    cv = kit.Canvas(40, 18)
    big = {"I": ["11111", "00100", "00100", "00100", "00100", "00100", "11111"], "C": ["01111", "10000", "10000", "10000", "10000", "10000", "01111"], "E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"]}
    for i, ch in enumerate("ICE"):
        for r, row in enumerate(big[ch]):
            for c, b in enumerate(row):
                if b == "1":
                    cv.rect(2 + i * 12 + c * 2, 2 + r * 2, 2, 2, "W2")
                    cv.px(2 + i * 12 + c * 2 + 1, 2 + r * 2 + 1, "W1")
    M.decal(cv.a, w / 2 - 19, h - 1 - 33)
    return M


def safe(w, h):
    M = Model()
    g = mat("1f5a3a", "gloss")
    for x in (3, w - 8):
        M.box(x, x + 5, 0, 9, 0, 4, IRON, ch=1)
    M.box(1.8, w - 1.8, 0, 10, 3, 39, g, ch=1.6)
    M.box(5, w - 5, -1, 0.6, 7, 35, g._replace(lift=0.4), ch=1.2)
    for a, b, c, e in ((7, w - 7, 32, 32.8), (7, w - 7, 9.4, 10.2)):
        M.box(a, b, -1.5, -0.8, c, e, BRASS, ch=0.1)
    for x in (7, w - 7.8):
        M.box(x, x + 0.8, -1.5, -0.8, 9.4, 32.8, BRASS, ch=0.1)
    M.disc(17, 16, -2.6, -1, 5, BRASS)
    M.disc(17, 16, -3, -2.4, 3, IRON)
    M.disc(17, 16, -3.6, -2.8, 1, BRASS)
    M.box(28, 31, -3, -1, 13, 22, BRASS, ch=0.8)
    for z in (12, 28):
        M.box(w - 5, w - 2.4, -1.8, 0, z, z + 5, BRASS, ch=0.6)
    M.box(11, 33, -1.35, -0.9, 22.8, 31.6, g._replace(lift=0.4), ch=0.05)
    M.decal(letters("WF", "O3"), 17, h - 1 - 28)
    return M


def anvil(w, h):
    M = Model()
    ST = mat("4a4b5a", "metal")
    M.lathe(w / 2, 6, [(12, 0), (11, 6), (11, 15)], WALNUT, flat=0.45, seg=22, lump=0.04)
    hoop(M, w / 2, 6, 9.6, 11, 2, flat=0.45)
    M.box(w / 2 - 9, w / 2 + 9, 2, 9, 15, 18, ST, ch=1)
    M.lathe(w / 2, 5.5, [(8, 17), (4.6, 20), (4.6, 23), (8, 26)], ST, flat=0.6)
    M.box(w / 2 - 12, w - 6, 1.5, 9, 25, 30, ST, ch=0.9)
    M.lathe(27.5, 5.4, [(0.8, 1.5), (2.4, 6), (3.6, 12.5)], ST, axis="x", flat=0.8)
    M.tube([(w / 2 + 14, 4, 28), (w / 2 + 14, 2, 14)], 0.8, OAK)
    return M


def log_box(w, h):
    M = Model()
    bin_box(M, 2, w - 2, 0, 11, 0, 13, OAK, 3)
    for i in range(7):
        x, z = 8 + (i % 4) * 13 + (6.5 if i > 3 else 0), 13 + (6.4 if i > 3 else 0)
        r = 4.9 + rnd(i, 1, 4) * 0.8
        M.lathe(x, z, [(r, 0.5), (r, 12)], mat("6a4a32", "wood"), axis="y", flat=0.8, seg=16, lump=0.05)
        M.lathe(x, z, [(r * 0.84, 0), (r * 0.84, 0.8)], mat("T2", "wood"), axis="y", flat=0.8, seg=16)
        M.lathe(x, z, [(r * 0.5, -0.2), (r * 0.5, 0.2)], mat("T1", "wood"), axis="y", flat=0.8, seg=12)
        M.lathe(x, z, [(r * 0.3, -0.4), (r * 0.3, 0)], mat("T2", "wood"), axis="y", flat=0.8, seg=10)
    return M


def plush_bin(w, h):
    M = Model()
    keg(M, w / 2, 7, 0, 18.5, 19, mat("O1", "wood"), flat=0.42, bulge=1.05, staves=12)
    for r in range(4):
        hoop(M, w / 2, 7, 2 + r * 4.6, 18.8, 2, mat(("O2", "T1")[r % 2], "wood"), flat=0.42)
    for i, (x, y, z) in enumerate(((10, 7, 22), (22, 9, 24), (34, 7, 22), (16, 3, 20), (28, 3, 20))):
        m = mat(("B2", "B3", "B1")[i % 3], "cloth")
        M.ball(x, y, z - 1, 5, m, 3.4, 4)
        M.ball(x, y - 1.4, z + 5.4, 4.3, m, 3, 3.2)
        for s in (-1, 1):
            M.ball(x + s * 3.1, y - 0.6, z + 8.4, 1.5, m, 0.8, 1.2)
            M.ball(x + s * 1.5, y - 4.2, z + 6, 0.62, mat("K0"), 0.4, 0.55)
        M.ball(x, y - 4, z + 4.4, 1.9, mat("T2", "cloth"), 1, 1.1)
        M.ball(x, y - 4.9, z + 5, 0.7, mat("K0"), 0.4, 0.5)
    M.box(w - 15, w - 8, -1.4, -0.6, 7, 12.4, PAPER, ch=0.2)
    M.box(w - 13, w - 10, -1.7, -1.2, 9, 10.2, mat("R"), ch=0.05)
    return M


# --------------------------------------------------------- racks and stands

def coat_rack(w, h):
    M = Model()
    cx = w / 2
    for a in (-2.7, -1.57, -0.44):
        M.tube([(cx, 4, 9), (cx + math.cos(a) * 7, 4 + math.sin(a) * 3, 4), (cx + math.cos(a) * 11, 4 + math.sin(a) * 4, 0.8)], 1.2, WALNUT)
    M.lathe(cx, 4, [(1.5, 6), (1.4, h - 10), (2.2, h - 8.5), (1, h - 6)], WALNUT, seg=12)
    for s in (-1, 1):
        M.tube([(cx, 4, h - 14), (cx + s * 7, 3, h - 13), (cx + s * 9, 3, h - 10)], 0.9, WALNUT)
    # a plaid wool shirt, a canvas coat, a ranger's hat on top
    def coat(x, w2, z0, z1, m):
        M.sheet(lambda u, v: (x + (u - 0.5) * w2 * (0.72 + 0.28 * min(1, v * 3)), 1.5 - 2.8 * math.sin(math.pi * u) + 0.7 * math.sin(u * 14), z1 - (z1 - z0) * v), 18, 8, m)
    coat(cx - 7, 13, h - 46, h - 14, mat("R", "cloth"))
    a = np.zeros((h, w, 4), np.uint8)
    a[::5] = a[:, ::4] = (*kit.C["B0"], 255)
    M.decal(a, 0, 0)
    coat(cx + 7.4, 13, h - 50, h - 16, mat("T2", "cloth"))
    M.box(cx + 4, cx + 10, -2.2, -1.2, h - 40, h - 35, mat("T1", "cloth"), ch=0.3)
    hat(M, cx, 3, h - 9, mat("B3", "cloth"))
    return M


def hat(M, x, y, z, m, r=8):
    M.lathe(x, y, [(r, z), (r, z + 0.6), (r * 0.62, z + 0.9), (r * 0.55, z + 4), (r * 0.3, z + 5.2)], m, flat=0.5, seg=24)
    M.lathe(x, y, [(r * 0.64, z + 0.8), (r * 0.62, z + 1.9)], mat("B0"), flat=0.5, seg=24)


def hat_stand(w, h):
    M = Model()
    cx = w / 2
    M.lathe(cx, 4, [(9, 0), (9, 1), (3, 2.6), (1.4, 4)], IRON, flat=0.42)
    M.cyl(cx, 4, 3, h - 11, 1.1, IRON)
    M.ball(cx, 4, h - 10, 1.8, BRASS)
    for r, (z, cols) in enumerate(((h - 20, ("T1", "T2")), (h - 41, ("P2", "W2")), (h - 60, ("R", "O2")))):
        M.rod(cx - 13, cx + 13, 4, z, 0.8, IRON)
        for s in (-1, 1):
            x = cx + s * 8.6
            m = mat(cols[(s + 1) // 2], "cloth")
            if r == 0:
                hat(M, x, 3, z + 1, m, 8)
            else:
                M.ball(x, 3.4, z + 4.4, 6.4, m, 3.4, 5.4)
                M.ball(x, -0.6, z + 2.2, 5.2, m, 3, 0.9)
                M.box(x - 2, x + 2, -0.6, 0.6, z + 5, z + 8.6, PAPER, ch=0.4)
    return M


def shirt_rack(w, h):
    M = Model()
    for x in (6, w - 6):
        M.tube([(x, 4, 4), (x, 4, h - 8)], 1.2, STEEL)
        M.tube([(x - 4.4, 2, 2), (x, 4, 6), (x + 4.4, 2, 2)], 1.3, STEEL)
        for s in (-1, 1):
            M.ball(x + s * 4, 1.6, 1.4, 1.5, mat("K0", "gloss"))
    M.rod(3, w - 3, 4, h - 8, 1.2, STEEL)
    for i, c in enumerate(("P1", "O2", "W2", "R", "N")):
        x = 14.6 + i * 12.7
        m = mat(c, "cloth")
        M.tube([(x, 4, h - 7), (x, 3, h - 11)], 0.5, STEEL, seg=6)
        M.sheet(lambda u, v: (x + (u - 0.5) * 11.4 * min(1, 0.45 + v * 4), 3 - 2.6 * math.sin(math.pi * u) + 0.6 * math.sin(u * 13 + i), h - 11 - 40 * v + (1.4 if v < 0.05 else 0) * (1 - abs(2 * u - 1))), 16, 10, m)
        M.box(x - 2, x + 2, -0.8, 0.4, h - 24, h - 20, mat("N" if c != "N" else "P2"), ch=0.2)
    return M


def card_rack(name, cols, rows):
    """A stand of postcards or folded maps, the cards as they were painted."""
    def make(w, h):
        M = Model()
        art = old_art(name)
        cx = w / 2
        M.lathe(cx, 4, [(9, 0), (9, 1.2), (3, 3), (1.6, 5)], WALNUT if name == "postcards" else IRON, flat=0.42)
        M.cyl(cx, 4, 4, h - 56, 1.7, WALNUT if name == "postcards" else IRON)
        wood = WALNUT if name == "postcards" else IRON
        M.box(2, w - 2, 2, 5, h - 52, h - 5, wood, ch=1)
        M.box(4, w - 4, 1.4, 2.4, h - 50, h - 7, wood._replace(lift=-1.2), ch=0.2)
        op = art[..., 3] > 0
        for r in range(rows):
            for c in range(cols):
                x0, x1 = 4.5 + (w - 9) * c / cols, 4.5 + (w - 9) * (c + 1) / cols
                z1 = h - 7.5 - 42 * r / rows
                z0 = h - 7.5 - 42 * (r + 1) / rows
                M.box(x0 + 0.5, x1 - 0.5, 0.4, 1.4, z0 + 1.6, z1 - 0.2, PAPER, ch=0.15, tilt=5)
                a = art.copy()
                M.decal(a, 0, 2, lit=True)
                M.box(x0 + 0.3, x1 - 0.3, -0.6, 1.2, z0 + 0.4, z0 + 2.2, wood, ch=0.3)
        return M
    return make


def easel(name):
    def make(w, h):
        M = Model()
        art = old_art(name)
        cx = w / 2
        for s in (-1, 1):
            M.tube([(cx + s * 4, 9, h - 9), (cx + s * 15, 6, 36), (cx + s * 19, 0, 1.2)], 1.5, WALNUT, grain="z")
        M.tube([(cx, 7, h - 9), (cx, 12, 1)], 1.4, WALNUT, grain="z")
        M.box(cx - 3.4, cx + 3.4, 3, 6, h - 14, h - 8, WALNUT, ch=0.7)
        # frame and canvas; the picture stays as it was painted
        gilt = name != "easel_photo"
        z0, z1 = 36.5, h - 13
        M.box(4, w - 4, 2.4, 4.4, z0, z1, mat("O1", "metal") if gilt else mat("K0"), ch=1.1)
        M.box(7, w - 7, 1.9, 2.8, z0 + 3, z1 - 3, PAPER, ch=0.1)
        M.decal(art, 0, 0, lit=False)
        M.box(3, w - 3, -0.6, 4, z0 - 3, z0 - 0.4, WALNUT, ch=0.6)
        if name != "easel_photo":
            M.lathe(13, 0, [(5, z0 - 0.4), (5, z0 + 0.4)], PINE, flat=0.42)
            for i, c in enumerate(("R", "O3", "W2")):
                M.ball(10.4 + i * 2.6, 0, z0 + 0.6, 0.9, mat(c), 0.7, 0.4)
        return M
    return make


def panel(w, h):
    M = Model()
    art = old_art("panel")
    for x in (11, w - 14):
        M.box(x, x + 3.4, 3, 6, 0, 24, WALNUT)
        M.box(x - 3, x + 6.4, 1, 8, 0, 2.6, WALNUT)
    M.box(1.6, w - 1.6, 1.4, 5, 20, h - 7, mat("P1", "gloss"), ch=1.2)
    M.box(4, w - 4, 0.8, 2, 23, h - 9, PAPER, ch=0.15)
    a = art.copy()
    M.decal(a, 0, 0)
    return M


def relief(name):
    """A plaster relief map in its walnut case: the country as painted, lit
    over a surface that rises where the paint is high ground."""
    def make(w, h):
        M = Model()
        art = old_art(name)
        d, tz = 25, 25
        for x in (9, w / 2 - 1.5, w - 12):
            M.box(x, x + 3.2, 1, 4, 0, 10, WALNUT)
        M.box(2, w - 2, 0.6, d, 8, tz - 2, WALNUT)
        panelled(M, 2, w - 2, -0.4, 9, tz - 3, WALNUT, 3)
        M.box(w / 2 - 13, w / 2 + 13, -1.4, 0, 13, 19, BRASS, ch=0.4)
        for i in range(2):
            M.box(w / 2 - 9 + i * 2, w / 2 + 9 - i * 3, -1.7, -1.2, 17 - i * 2.2, 17.6 - i * 2.2, mat("B1"), ch=0.05)
        for a, b, c, e in ((1, w - 1, -1.2, 1.4), (1, w - 1, d - 1.4, d + 1)):
            M.box(a, b, c, e, tz - 3, tz + 1.4, WALNUT, ch=0.7)
        for x in (1, w - 3.6):
            M.box(x, x + 2.6, 1.2, d - 1.2, tz - 3, tz + 1.4, WALNUT, ch=0.7, grain="y")
        from PIL import Image, ImageFilter
        lum = np.asarray(Image.fromarray(art[..., :3]).convert("L").filter(ImageFilter.GaussianBlur(1.4)), np.float32) / 255
        green = (art[..., 1].astype(int) > art[..., 0] + 8).astype(np.float32)
        green = np.asarray(Image.fromarray((green * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.6)), np.float32) / 255
        def at(u, v):
            x, y = 3.4 + (w - 6.8) * u, 1.6 + (d - 3.2) * v
            row = int(np.clip(h - 1 - (tz - 1 + y), 0, h - 1))
            up = 1.6 * lum[row, min(w - 1, int(x))] + 1.6 * (1 - green[row, min(w - 1, int(x))])
            return (x, y - up * 0.35, tz - 1.6 + up)
        M.sheet(at, int(w - 7), 22, mat("G4", "cloth"))
        M.decal(art, 0, 0)
        return M
    return make


def telescope(w, h):
    M = Model()
    cx = w / 2 + 3
    for x, y in ((cx - 11, 0), (cx + 11, 0), (cx + 1, 10)):
        M.tube([(cx, 5, 34), (x, y, 0.8)], 1.5, WALNUT, grain="z")
    M.tube([(cx - 5, 3, 16), (cx + 5, 3, 16)], 0.8, BRASS)
    M.lathe(cx, 5, [(3.4, 32), (3.8, 35), (2, 38)], BRASS)
    p0, p1 = np.array([cx + 13, 5, 34.0]), np.array([cx - 17, 5, h - 9.0])
    at = lambda t: tuple(p0 + (p1 - p0) * t)
    M.tube([at(0), at(0.16)], 2.2, BRASS, seg=12)
    M.tube([at(0.12), at(0.55)], 3.1, mat("O2", "metal"), seg=14)
    M.tube([at(0.5), at(0.94)], 4.1, mat("O2", "metal"), seg=14)
    M.tube([at(0.9), at(1)], 4.9, mat("O1", "metal"), seg=14)
    M.tube([at(0.49), at(0.53)], 4.4, IRON, seg=14)
    return M


def bear_carving(w, h):
    M = Model()
    m = mat("6e4428", "wood")
    cx = w / 2
    M.lathe(cx, 5, [(12, 0), (11.4, 4), (11.8, 15)], OAK, flat=0.42, seg=22, lump=0.05)
    M.lathe(cx, 5, [(11, 14.8), (11, 15.3)], mat("T2", "wood"), flat=0.42, seg=22)
    for s in (-1, 1):
        M.ball(cx + s * 6, 4, 19, 4.6, m, 4, 4.4, lump=0.05)
        M.ball(cx + s * 7, 0.6, 16.8, 3.2, m, 2.6, 1.8)
    M.ball(cx, 6, 27, 8.4, m, 5, 11, lump=0.05)
    M.ball(cx, 1.6, 26, 5, mat("9a6a42", "wood"), 1.6, 7)
    for s in (-1, 1):
        M.tube([(cx + s * 7, 5, 34), (cx + s * 9, 2, 28), (cx + s * 5.6, -0.6, 24)], 2.7, m, r1=2.1)
        M.ball(cx + s * 5.6, 5, 48.6, 2.6, m, 1.4, 2.4)
        M.ball(cx + s * 5.6, 3.8, 48.6, 1.3, mat("B1"), 0.6, 1.2)
        M.ball(cx + s * 2.8, -0.4, 44.4, 0.9, mat("K0", "gloss"), 0.5, 0.8)
    M.ball(cx, 5, 42.6, 7.2, m, 5, 6)
    M.ball(cx, 0, 40.6, 3.3, mat("9a6a42", "wood"), 2.6, 2.3)
    M.ball(cx, -2.6, 41.8, 1.4, mat("K0", "gloss"), 0.6, 0.9)
    return M


def column(w, h):
    from casework import masonry
    M = Model()
    H = h - 5
    masonry(M, 4, w - 4, 1, 9, H - 12, "cut", seed=17, depth=6)
    M.box(1, w - 1, -1.4, 9, 0, 10, mat("G4", "stone"), ch=1.4)
    import seats
    M.box(1, w - 1, -1.6, 4, H - 13, H, DARK, ch=0.8)
    seats.band(M, 2, w - 2, -1.8, H - 6.6, 3.4)
    return M


def workbench(w, h):
    M = Model()
    tz, d = 44, 15
    for x in (4, w - 10):
        for y in (0, d - 6):
            M.box(x, x + 6, y, y + 5, 0, tz, WALNUT)
    M.box(5, w - 5, 0.5, d - 1, 15, 18, WALNUT)
    for i in range(3):
        M.box(1, w - 1, -1.4 + i * 5.4, 3.8 + i * 5.4, tz, tz + 5, OAK, ch=0.8)
    M.box(24, 47, 2, 9, 18, 31, mat("B2", "cloth"), ch=1.2); M.box(32, 39, 1.2, 2.4, 29, 33, BRASS, ch=0.5)
    M.box(78, 103, 2, 9, 18, 34, mat("R", "metal"), ch=1); M.box(86, 95, 3, 6, 34, 36.6, STEEL, ch=0.6)
    t = tz + 5
    for r, z, c in ((19, 0, "W1"), (17, 2.4, "W2"), (13, 4.4, "W1")):
        M.tube([(33 + math.cos(a) * r, 6 + math.sin(a) * r * 0.36, t + 1.6 + z) for a in np.linspace(0, 2 * math.pi, 40)], 1.7, mat(c, "cloth"))
    M.tube([(60, 3, t + 1), (80, 5, t + 1)], 1, OAK); M.box(77, 83, 2, 7, t, t + 4, STEEL, ch=0.7)
    M.box(w - 23, w - 14, 3, 8, t, t + 6, BRASS, ch=0.8)
    M.box(w - 13, w - 2, -2.4, 4, t - 5, t + 2, STEEL, ch=0.9); M.tube([(w - 7, -3, t - 7), (w - 7, -3, t)], 0.8, STEEL)
    return M


# ------------------------------------------------------- the rooms' dressing

def lantern_body(M, cx, y, z, f):
    M.lathe(cx, y, [(4.6, z), (5, z + 1), (3.4, z + 4), (3, z + 5)], BRASS, flat=0.42)
    M.lathe(cx, y, [(3, z + 5), (4, z + 8), (3.6, z + 12), (2.4, z + 14)], mat("A2" if f else "ffdf9c", "glow"), flat=0.42)
    M.ball(cx, y - 2.2, z + 8.4, 1.2, mat("N", "glow"), 0.6, 2.8 + f * 0.6)
    M.lathe(cx, y, [(3.4, z + 14), (4, z + 15), (1.6, z + 17), (1.8, z + 18.4)], BRASS, flat=0.42)
    for s in (-1, 1):
        M.tube([(cx + s * 4.4, y, z + 1.4), (cx + s * 5, y, z + 8), (cx + s * 3.6, y, z + 15)], 0.5, BRASS, seg=6)
    M.tube([(cx - 3.4, y, z + 16), (cx - 2.6, y, z + 21), (cx + 2.6, y, z + 21), (cx + 3.4, y, z + 16)], 0.4, IRON, seg=5)


def on_table(what, pad):
    """What stands on a table already in the room: air under it, pad high."""
    def make(w, h, f):
        M = Model()
        if what == "lantern":
            lantern_body(M, w / 2, 2, pad, f)
        else:
            for s in (-1, 1):
                candle(M, w / 2 + s * 4.4, 2, pad, 11, 2.2)
        M.air = True
        return M
    return make


def lantern_crate(w, h, f):
    M = Model()
    ground(M, w / 2, 17)
    bin_box(M, 4, w - 4, 0, 9, 0, 17, HONEY, 3)
    M.box(4, w - 4, 0, 9, 16, 17.6, HONEY, ch=0.4)
    lantern_body(M, w / 2, 4, 17.6, f)
    return M


def candle_stand(w, h, f):
    M = Model()
    cx = w / 2
    M.lathe(cx, 3, [(6.4, 0), (6.6, 1), (2.4, 2.8), (1.2, 5), (1.1, 26), (2, 28), (1.1, 30), (1.1, h - 24), (4.6, h - 22.6), (4.4, h - 21.6)], IRON, flat=0.42)
    M.cyl(cx, 3, h - 21.6, h - 11, 1.9, WAX, flat=0.6)
    M.ball(cx + 0.3 * f, 2, h - 8.4, 1.5, FLAME, 1, 3)
    M.ball(cx, 1, h - 9, 0.7, mat("N", "glow"), 0.6, 1.6)
    return M


def tub(M, cx, r, h, m, fill, y=5, flat=0.45, staves=11):
    M.lathe(cx, y, [(r * 0.9, 0), (r, h)], m, flat=flat, seg=30)
    for i in range(1, staves):
        a = math.pi + math.pi * i / staves
        M.tube([(cx + math.cos(a) * r * q, y + math.sin(a) * r * q * flat, h * t) for t, q in ((0.03, 0.9), (0.97, 1))], 0.25, m._replace(lift=-1.4), seg=4)
    for t in (0.18, 0.72):
        hoop(M, cx, y, h * t, r * (0.9 + 0.1 * t), 2, flat=flat)
    M.lathe(cx, y, [(r * 0.88, h - 0.4), (r * 0.88, h + 0.1)], fill, flat=flat, seg=30)


def quench_tub(w, h):
    M = Model()
    ground(M, w / 2, w / 2 - 2)
    tub(M, w / 2, w / 2 - 4, 16, WALNUT, mat("W0", "gloss"))
    M.tube([(w / 2 - 6, 5, 17), (w / 2 + 2, 4, 17)], 0.8, mat("W3"))
    return M


def washtub(w, h):
    M = Model()
    ground(M, w / 2, w / 2 - 2)
    tub(M, w / 2, w / 2 - 4, 17, mat("G3", "metal"), mat("W2", "gloss"))
    for i in range(9):
        M.ball(10 + rnd(i, 1, 2) * 24, 3 + rnd(i, 2, 2) * 6, 17.4, 2.4, WHITE, 1.8, 1.2)
    M.box(24, 38, 6, 8, 12, h - 11, OAK, ch=0.6, tilt=8)
    for i in range(6):
        M.rod(26, 36, 8 + i * 0.4, 21 + i * 2.2, 0.8, STEEL)
    return M


def horseshoe_keg(w, h):
    M = Model()
    ground(M, w / 2, w / 2 - 2)
    keg(M, 16, 5, 0, 12.5, 27, OAK, open_top=True)
    for i, (x, y, z, t) in enumerate(((11, 5, 27, 0), (19, 6, 27, 1), (35, 0, 1, 0), (40, 2, 1, 1), (36, 3, 3, 2))):
        M.tube([(x + math.sin(a + t) * 4.4, y + 0.6 * i % 2, z + 4.4 - math.cos(a + t) * 4.4 if z > 20 else z + 0.6) if z > 20 else (x + math.sin(a + t) * 5, y + math.cos(a + t) * 2.4, z) for a in np.linspace(0.6, 5.7, 12)], 1.1, IRON if i % 2 else STEEL)
    return M


def wheel(M, cx, y, z, r, spokes, wood, rim=2.2, hub=4):
    M.tube([(cx + math.cos(a) * r, y, z + math.sin(a) * r) for a in np.linspace(0, 2 * math.pi, 49)], rim * 0.6, wood, seg=8)
    M.tube([(cx + math.cos(a) * (r + rim * 0.5), y + 0.4, z + math.sin(a) * (r + rim * 0.5)) for a in np.linspace(0, 2 * math.pi, 49)], 0.6, IRON, seg=6)
    for i in range(spokes):
        a = 2 * math.pi * (i + 0.5) / spokes
        M.tube([(cx, y, z), (cx + math.cos(a) * r, y, z + math.sin(a) * r)], 0.9, wood, seg=6)
    M.disc(cx, z, y - 2.4, y + 1.4, hub, wood)
    M.disc(cx, z, y - 3, y - 2, hub * 0.45, IRON)


def wagon_wheel(w, h):
    M = Model()
    ground(M, w / 2, 20)
    wheel(M, w / 2, 3, 27.5, 24.5, 12, OAK, 3, 5)
    return M


def spinning_wheel(w, h):
    M = Model()
    ground(M, w / 2, 28)
    wheel(M, 23, 4, 37, 16.6, 10, OAK, 1.9, 3)
    v = [(6, 2, 13), (58, 2, 20)]
    M.tube(v, 2.4, OAK, seg=4)
    for a, b in ((12, 6), (27, 32), (52, 57)):
        M.tube([(a, 2, 14 + (a > 40) * 5), (b, 1, 0.8)], 1.3, OAK)
    for y in (1, 7):
        M.tube([(23, y, 15), (23, y, 38)], 1.2, WALNUT)
    M.tube([(54, 4, 20), (54, 4, 47)], 1.3, WALNUT)
    M.ball(54, 3, 45, 5.2, mat("N", "cloth"), 3, 6.6, lump=0.05)
    M.tube([(52, 2, 39), (46, 2, 31), (40, 2, 30)], 0.4, WHITE, seg=5)
    return M


def checker_barrel(w, h):
    M = Model()
    ground(M, w / 2, w / 2 - 2)
    keg(M, w / 2, 7, 0, 14.6, 25, OAK)
    M.box(2.5, w - 2.5, -1, 14, 25, 27, WALNUT, ch=0.6)
    M.box(5, w - 5, 0.6, 12.4, 26.4, 27.5, mat("T3"), ch=0.05)
    a = np.zeros((h, w, 4), np.uint8)
    for r in range(6):
        for c in range(8):
            if (r + c) % 2:
                a[h - 1 - 40 + r * 2:h - 1 - 38 + r * 2, 5 + int(c * 3.75):5 + int((c + 1) * 3.75)] = (*kit.C["R"], 255)
    M.decal(a, 0, 0)
    for i, (x, y) in enumerate(((9, 3), (16, 5), (24, 3), (31, 9), (13, 10), (22, 11))):
        M.cyl(x, y, 27.5, 28.6, 1.5, mat("K0" if i % 2 else "N", "gloss"), flat=0.6)
    return M


def coffee_urn(w, h):
    M = _shop_small(w, h, 26, OAK)
    t = 28
    M.lathe(18, 5, [(7, t), (7, t + 1.6), (6, t + 2), (7.4, t + 5), (7.4, t + 15), (5, t + 18), (2, t + 19.6)], mat("G4", "metal"), flat=0.42)
    M.ball(18, 5, t + 21, 1.6, mat("K0"))
    M.tube([(18, 2, t + 5), (18, -0.6, t + 4)], 0.9, BRASS)
    for i in range(3):
        cup(M, 31 + i * 5, 3 + (i % 2) * 2, t, CHINA, 2, 4)
    M.tube([(25.6, 5, t + 13), (27.4, 5, t + 10), (25.6, 5, t + 7)], 0.8, WALNUT)
    return M


def _shop_small(w, h, tz, wood, d=12, shelf=True):
    M = Model()
    ground(M, w / 2, w / 2 - 2)
    for x in (4, w - 7.4):
        for y in (0, d - 4):
            M.box(x, x + 3.2, y, y + 3.2, 0, tz, wood)
    if shelf:
        M.box(5, w - 5, 0.6, d - 1, 6, 8, wood)
    M.box(6, w - 6, 0.6, 2, tz - 3.4, tz, wood)
    M.box(2, w - 2, -1, d, tz, tz + 2, wood, ch=0.6)
    return M


def specimen_table(w, h):
    M = _shop_small(w, h, 19, WALNUT, 13, False)
    for i, c in enumerate(("G4", "T1", "G2", "S", "G5")):
        x = 11 + i * 9.4
        M.ball(x, 5 + (i % 2) * 3, 23, 3.4 + (i % 3) * 0.6, mat(c, "stone"), 2.4, 2.8, lump=0.2, seg=9)
        M.box(x - 2.4, x + 2.4, 0, 1.6, 21, 21.4, PAPER, ch=0.05)
    M.disc(w - 24, 26, 5, 6, 4.4, BRASS); M.disc(w - 24, 26, 4.6, 5.2, 3.4, mat("W4", "gloss")); M.tube([(w - 21, 5, 23), (w - 18, 4, 21)], 0.9, WALNUT)
    M.box(w - 16, w - 7, 3, 9, 21, 28, mat("K1", "cloth"), ch=0.6)
    return M


def canvas_stack(w, h):
    M = Model()
    ground(M, w / 2, w / 2 - 3)
    for i, (x, ww, hh, c) in enumerate(((12, 46, 50, "T3"), (6, 42, 44, "N"), (17, 38, 36, "T2"), (4, 34, 29, "G5"))):
        y = 11 - i * 3
        M.box(x, x + ww, y, y + 1.6, 0, hh, HONEY, ch=0.3, tilt=5)
        M.box(x + 0.8, x + ww - 0.8, y - 0.5, y + 0.6, 0.8, hh - 0.8, mat(c, "cloth"), ch=0.5, tilt=5)
    M.cyl(w - 9, 1, 0, 9, 4, mat("G4", "metal"), flat=0.42)
    for i in range(4):
        M.tube([(w - 9, 1, 8), (w - 13 + i * 2.8, 1 + i % 2, 19 + i % 3)], 0.6, OAK, seg=5)
        M.ball(w - 13 + i * 2.8, 1 + i % 2, 20 + i % 3, 1, mat(("R", "W2", "O2", "B1")[i]), 0.7, 1.4)
    return M


def snowshoes(w, h):
    M = Model()
    ground(M, w / 2, w / 2 - 3)
    H = h - 10
    for x in (24, w - 5):
        M.tube([(x, 6, 0.8), (x, 8, H)], 1.5, OAK, grain="z")
    for z in (12, 30, 48):
        M.box(22, w - 3, 6, 8, z, z + 3, OAK, ch=0.5)
    M.box(33, w - 7, 3, 6, 22, 44, mat("P1", "cloth"), ch=1); M.box(33, w - 7, 2.4, 6.4, 30, 32, mat("O2", "cloth"), ch=0.2)
    for cx in (9.5, 24):
        ring = [(cx + math.sin(a) * 6.8 * (1 - 0.25 * max(0, -math.cos(a))), 3 - 0.0, 31 + math.cos(a) * 24) for a in np.linspace(0, 2 * math.pi, 40)]
        M.tube(ring, 1.1, HONEY)
        M.tube([(cx, 3, 7), (cx, 3, 1)], 1.4, HONEY)
        web = mat("T3")
        for i in range(-9, 10):
            z = 31 + i * 2.5
            half = 6.4 * math.sqrt(max(0, 1 - ((z - 31) / 24) ** 2))
            if half > 1.4:
                M.tube([(cx - half, 3.2, z - 1.2), (cx + half, 3.2, z + 1.2)], 0.3, web, seg=4)
                M.tube([(cx - half, 3.3, z + 1.2), (cx + half, 3.3, z - 1.2)], 0.3, web, seg=4)
        for z in (24, 38):
            M.box(cx - 6, cx + 6, 2.4, 3.6, z, z + 2, HONEY, ch=0.4)
    return M


def hymn_board(w, h):
    M = Model()
    art = old_art("hymn_board")
    ground(M, w / 2, 11)
    cx = w / 2
    M.lathe(cx, 3, [(8, 0), (8, 1.2), (2.4, 3), (1.4, 5)], WALNUT, flat=0.42)
    M.cyl(cx, 4, 4, 20, 1.6, WALNUT)
    M.box(cx - 9, cx + 9, 2.6, 5, 18, h - 7, WALNUT, ch=0.9)
    M.plate([(cx - 9, h - 8), (cx, h - 5), (cx + 9, h - 8)], 2.4, 5, WALNUT)
    M.box(cx - 7, cx + 7, 2, 3.2, 20, h - 9, PAPER, ch=0.1)
    M.decal(art, 0, 0)
    return M


def pail(w, h):
    M = Model()
    ground(M, w / 2, 9)
    M.lathe(w / 2, 4, [(6, 0), (8, 13), (8.6, 13.6), (8.2, 14.4)], mat("G3", "metal"), flat=0.42)
    M.lathe(w / 2, 4, [(7.4, 14), (7.4, 14.5)], mat("K1"), flat=0.42)
    M.tube([(w / 2 + math.cos(a) * 8, 4, 13.4 + math.sin(a) * 6) for a in np.linspace(0, math.pi, 12)], 0.6, STEEL)
    hoop(M, w / 2, 4, 5, 6.8, 1.2, STEEL, flat=0.42)
    return M


def oval_rug(cols):
    """A braided rug lying flat: ropes of wool wound round and round."""
    def make(w, h):
        M = Model()
        rx, ry = w / 2 - 2.5, h / 2 - 2.5
        k = 0
        r = 0.0
        while rx - r > 3 and ry - r > 1.5:
            n = 90
            # straight sides and round ends, as they are braided
            q = ry - r
            side, arc = 2 * (rx - ry), math.pi * q
            pts = []
            for t in np.linspace(0, 2 * (side + arc) + 4, n) % (2 * (side + arc)):
                if t < side:
                    x, y = -side / 2 + t, -q
                elif t < side + arc:
                    a = (t - side) / q - math.pi / 2
                    x, y = side / 2 + math.cos(a) * q, math.sin(a) * q
                elif t < 2 * side + arc:
                    x, y = side / 2 - (t - side - arc), q
                else:
                    a = (t - 2 * side - arc) / q + math.pi / 2
                    x, y = -side / 2 + math.cos(a) * q, math.sin(a) * q
                pts.append((w / 2 + x, h / 2 - 1 + y, 0.6))
            M.tube(pts, 1.75, mat(cols[k % len(cols)], "cloth"), seg=8)
            # the plait's strands
            step = max(2, int(3.4 * n / (math.pi * (rx + ry - 2 * r))))
            for i in range(0, n - 1, step):
                x, y, z = pts[i]
                M.ball(x, y, 1.6, 1.25, mat(cols[k % len(cols)], "cloth", 0.5 if i % (2 * step) else -0.7), 1, 0.8, seg=8)
            r += 3.1
            k += 1
        M.box(ry, w - ry, 2.5, h - 4, 0, 0.4, mat(cols[k % len(cols)], "cloth"), ch=0)
        return M
    return make


def sequoia_round(w, h):
    """A slice of a giant sequoia stood on edge in a cradle, its rings tagged."""
    M = Model()
    ground(M, w / 2, 40, 3)
    cx, cz, R = w / 2, 48, 42
    for s in (-1, 1):
        M.box(cx + s * 24 - 12, cx + s * 24 + 12, -2, 10, 3, 11, WALNUT, ch=1)
    M.box(5, w - 5, 0, 8, 0, 4, WALNUT, ch=0.8)
    M.disc(cx, cz, 0.6, 9, R, mat("5c3826", "wood"), seg=60, lump=0.035)
    cols = ["T2", "c67d44", "d9955a", "b96a38", "d9955a", "c67d44", "e0a468", "b96a38", "d08a50", "a85a30"]
    for i, c in enumerate(cols):
        r = (R - 5) * (1 - i / len(cols))
        M.disc(cx, cz, 0.4 - i * 0.12, 3, r, mat(c, "wood"), seg=54, lump=0.012)
    for i, a in enumerate((0.3, 1.9, 3.7, 5.2)):
        M.tube([(cx + math.cos(a) * 4, -1.0, cz + math.sin(a) * 4), (cx + math.cos(a + 0.05) * 35, -0.6, cz + math.sin(a + 0.05) * 35)], 0.4, mat("6b3a20"), seg=4)
    for x, z in ((-24, 12), (20, 17), (4, 0), (26, -14), (-12, -22)):
        M.box(cx + x - 4.4, cx + x + 4.4, -1.8, -0.9, cz + z - 2.6, cz + z + 2.6, PAPER, ch=0.1)
        M.box(cx + x - 3, cx + x + 3, -2.1, -1.6, cz + z - 0.4, cz + z + 0.5, mat("B2"), ch=0.05)
    return M


def strongbox(w, h):
    M = Model()
    ground(M, w / 2, 19)
    g = mat("P1", "wood", 0.5)
    M.box(3, w - 3, 0, 11, 0, 17, g, ch=0.8)
    M.box(2, w - 2, -0.8, 11.6, 17, 22, g, ch=1.1)
    for x in (6, w - 10):
        M.box(x, x + 4, -1.2, 12, 0, 22.5, BRASS, ch=0.4)
    M.box(w / 2 - 4, w / 2 + 4, -2, 0, 11, 20, BRASS, ch=0.7); M.box(w / 2 - 0.8, w / 2 + 0.8, -2.4, -1.8, 13, 16, mat("B0"), ch=0.1)
    M.box(12, w - 12, -0.4, 0.4, 1.6, 9.8, g, ch=0.05); M.decal(letters("WF", "O3"), w // 2 - 5, h - 1 - 9)
    M.lathe(w / 2, 5, [(5, 22.5), (6.4, 25.5), (4.4, 29.4), (2, 30.6), (3, 33)], SACK, flat=0.42, lump=0.04)
    M.lathe(w / 2, 5, [(2.3, 30), (2.3, 31.2)], mat("R"), flat=0.45)
    return M


def sack(M, cx, y, r, h, m=SACK, label=None):
    M.lathe(cx, y, [(r * 0.8, 0), (r, h * 0.18), (r * 0.98, h * 0.5), (r * 0.6, h * 0.76), (r * 0.26, h * 0.84), (r * 0.42, h)], m, flat=0.42, seg=24, lump=0.03)
    M.lathe(cx, y, [(r * 0.33, h * 0.81), (r * 0.33, h * 0.86)], mat("B2"), flat=0.5)
    if label:
        M.box(cx - r * 0.5, cx + r * 0.5, y - r * 0.44, y - r * 0.2, h * 0.24, h * 0.5, mat(label), ch=0.2)


def mail_sacks(w, h):
    M = Model()
    ground(M, w / 2, w / 2 - 2)
    sack(M, 40, 6, 15, 39, mat("T2", "cloth"), "W1")
    sack(M, 18, 3, 14, 29, SACK, "R")
    for i, (x, y) in enumerate(((32, -1), (40, -2), (47, 0))):
        M.box(x, x + 9, y, y + 4, 0.6 + i * 0.4, 1.2 + i * 0.4, PAPER, ch=0.05)
        M.box(x + 6, x + 8, y + 2, y + 3.2, 1.2 + i * 0.4, 1.4 + i * 0.4, mat("R"), ch=0.02)
    return M


def flour_sacks(w, h):
    M = Model()
    ground(M, w / 2, w / 2 - 2)
    sack(M, 38, 6, 14.5, 41, mat("N", "cloth"), "W2")
    sack(M, 17, 3, 14.5, 31, mat("G5", "cloth"), "W2")
    M.tube([(17, 4, 26), (9, 4, 42)], 1, OAK); M.ball(8, 4, 43, 2.6, STEEL, 1.4, 2)
    return M


def parcel_scale(w, h):
    M = Model()
    ground(M, w / 2, 20)
    M.box(4, w - 4, 0, 11, 0, 5, WALNUT, ch=0.8); M.box(5, w - 5, 0.6, 10.4, 5, 7, IRON, ch=0.6)
    M.box(w - 13, w - 9, 5, 9, 6, h - 14, IRON, ch=0.6)
    M.box(5, w - 5, 4.6, 6.4, h - 17, h - 14.4, BRASS, ch=0.4); M.disc(w - 8, h - 14, 3, 5, 3.6, BRASS); M.box(12, 16, 3.8, 6.8, h - 20, h - 13, IRON, ch=0.4)
    M.box(9, 28, 1, 8, 7, 18, SACK, ch=0.7); M.box(17.6, 19.4, 0.6, 8.4, 7, 18.4, mat("R"), ch=0.1); M.box(12, 24, 2, 7, 18, 25, mat("T1", "cloth"), ch=0.6)
    return M


def bread_rack(w, h):
    M = Model()
    ground(M, w / 2, w / 2 - 2)
    H = h - 11
    for x in (2, w - 5):
        M.box(x, x + 3, 0, 8, 0, H + 1, WALNUT)
    M.box(2, w - 2, 7, 8, 2, H, WALNUT._replace(lift=-1.6), ch=0.1)
    for r in range(3):
        z = 6 + r * 20
        M.box(3, w - 3, -0.6, 8, z - 2, z, WALNUT)
        for i in range(3 if r else 5):
            n = 3 if r else 5
            x = 7 + (w - 14) * (i + 0.5) / n
            m = mat(("c98a40", "b87434", "d89e50")[(i + r) % 3], "cloth")
            if r == 0:
                M.ball(x, 3, z + 3.4, 5.4, m, 3, 3.6)
            else:
                M.ball(x, 3, z + 4.4, 9, m, 3.4, 4.6)
                for q in (-4, 0, 4):
                    M.tube([(x + q - 1.6, 0.2, z + 7.4), (x + q + 1.6, -0.2, z + 5.2)], 0.6, mat("O3"), seg=5)
    M.box(1, w - 1, -0.6, 8.4, H, H + 2, WALNUT, ch=0.6)
    return M


def paint_table(w, h):
    M = _shop_small(w, h, 23, OAK, 12, False)
    t = 25
    sheet_of(M, 7, 2, t, 18, 8, mat("T3")); [M.ball(10 + i * 3.4, 4 + (i % 2) * 3, t + 0.8, 1.3, mat(("R", "O3", "W2", "P2", "N")[i]), 1, 0.5) for i in range(5)]
    M.cyl(41, 6, t, t + 10, 5, mat("W2", "gloss"), flat=0.42)
    for i in range(6):
        a = (i - 2.5) * 0.18
        M.tube([(41, 6, t + 8), (41 + math.sin(a) * 15, 6 + i % 2, t + 8 + math.cos(a) * 10)], 0.6, OAK, seg=5)
        M.ball(41 + math.sin(a) * 16, 6 + i % 2, t + 9 + math.cos(a) * 11, 1.1, mat(("R", "B1", "O2", "W1", "N", "P2")[i]), 0.8, 1.7)
    M.sheet(lambda u, v: (47 + 9 * u, -1.6 - 0.6 * math.sin(u * 9), t + 0.6 - 9 * v), 8, 5, mat("T2", "cloth"))
    return M


def coal_bin(w, h):
    M = Model()
    ground(M, w / 2, w / 2 - 2)
    bin_box(M, 3, w - 6, 0, 12, 0, 19, OAK, 3)
    for i in range(38):
        M.ball(8 + rnd(i, 1, 6) * 40, 3 + rnd(i, 2, 6) * 8, 17.5 + rnd(i, 3, 6) * 4, 2.8, mat(("K1", "K0", "343650")[i % 3], "gloss"), 2, 2, lump=0.3, seg=7)
    M.tube([(36, 5, 20), (54, 7, 38)], 1, HONEY); M.box(29, 38, 2, 7, 18, 22, STEEL, ch=0.8, turn=-20)
    return M


def bellows(w, h):
    M = Model()
    ground(M, w / 2, w / 2 - 4)
    for x in (14, w - 16):
        M.box(x, x + 3, 0, 9, 0, 18, WALNUT)
    M.box(12, w - 12, 0, 9, 7, 9, WALNUT)
    ring = lambda k: [(8, 0), (34, 13 * k), (54, 11 * k), (57, 0)]
    for z, m in ((17, OAK), (28, OAK)):
        n = 16
        up = 0 if z == 17 else 5
        pts = [(3, 5), (20, -1.5), (46, -3), (57, 2), (57, 8), (46, 12), (20, 11)]
        v = [(x, y, z + up * x / 57 * (1 if up else 0)) for x, y in pts] + [(x, y, z + 1.8 + up * x / 57 * (1 if up else 0)) for x, y in pts]
        k = len(pts)
        M.add(v, [list(range(k))[::-1], [i + k for i in range(k)]] + [[i, (i + 1) % k, (i + 1) % k + k, i + k] for i in range(k)], m)
    for q in range(4):
        z = 19.6 + q * 2.4
        f = 0.97 - 0.04 * (q % 2)
        pts = [(4, 5), (20, -1.2), (46, -2.6), (56, 2.2)]
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            M.tube([(x0, y0 + (q % 2), z + x0 / 57 * q), (x1, y1 + (q % 2), z + x1 / 57 * q)], 1.5, mat("8a4a34", "cloth"), seg=8)
    M.tube([(5, 5, 20), (-0.6 + 2, 5, 18)], 1.8, BRASS, r1=1)
    M.tube([(55, 5, 34), (61, 5, 33)], 1.2, OAK)
    return M


def packs_hung(w, h):
    M = Model()
    ground(M, w / 2, w / 2 - 2, 3)
    H = h - 12
    for x in (2, w - 5):
        M.box(x, x + 3, 2, 6, 0, H + 1, OAK)
        M.box(x - 1, x + 4, -1, 9, 0, 2.4, OAK)
    M.box(1, w - 1, 0, 8, H, H + 2.4, OAK, ch=0.7)
    M.box(4, w - 4, 3, 5, 20, 22, OAK)
    for i, c in enumerate(("R", "W2", "P2", "O2", "W1", "A1", "P1")):
        M.lathe(9 + i * 12.6, 4, [(4.6, H + 2.4), (5, H + 4), (5, H + 7), (3.6, H + 8.4)], mat(c, "cloth"), flat=0.5)
    for i, c in enumerate(("A1", "W2", "P2", "O2")):
        x = 16 + i * 20.6
        m = mat(c, "cloth")
        M.cushion(x - 8, x + 8, 0, 7, 12, H - 8, m, sq=0.4)
        M.cushion(x - 8.4, x + 8.4, -0.6, 7.4, H - 17, H - 6, m, sq=0.5)
        M.cushion(x - 5, x + 5, -2, 2, 15, 25, m, sq=0.4)
        for s in (-1, 1):
            M.box(x + s * 4.4 - 0.7, x + s * 4.4 + 0.7, -1.4, 0.4, 24, H - 9, mat("K1", "cloth"), ch=0.1)
        M.tube([(x - 2, 4, H - 7), (x, 4, H - 1), (x + 2, 4, H - 7)], 0.6, mat("K1"), seg=6)
    return M


def soup_table(w, h):
    M = Model()
    ground(M, w / 2, w / 2 - 2, 3)
    for x in (5, w - 9):
        for y in (0, 9):
            M.box(x, x + 3.4, y, y + 3.4, 0, 20, WALNUT)
    M.box(2, w - 2, -1, 13, 20, 22.4, OAK, ch=0.5)
    M.sheet(lambda u, v: (3 + (w - 6) * u, -1.6 + 0.4 * math.sin(u * 60), 22.6 - 9 * v), 80, 4, LINEN)
    a = np.zeros((h, w, 4), np.uint8); a[:, (np.arange(w) // 4) % 2 == 0] = (*kit.C["R"], 255)
    M.decal(a, 0, 0)
    M.box(2.4, w - 2.4, -1.4, 13, 22, 23.4, LINEN, ch=0.4)
    t = 23.4
    M.lathe(23, 6, [(11, t), (12.4, t + 2), (12.4, t + 16), (13, t + 17), (11.6, t + 17.4)], mat("G3", "metal"), flat=0.42)
    M.lathe(23, 6, [(11.2, t + 16.8), (11.2, t + 17.4)], mat("A1", "gloss"), flat=0.42)
    M.tube([(26, 6, t + 17), (36, 8, t + 23)], 0.9, OAK)
    for i in range(6):
        M.lathe(53, 6, [(6, t + i * 2.4), (9, t + 1.8 + i * 2.4), (8.4, t + 2.4 + i * 2.4)], CHINA, flat=0.42)
    M.ball(75, 6, t + 4, 9, mat("c98a40", "cloth"), 4, 4.6)
    return M


def pie_cart(w, h):
    M = Model()
    ground(M, w / 2, w / 2 - 2)
    for x in (8, w - 8):
        wheel(M, x, 0, 5.4, 4.4, 6, OAK, 1.4, 1.4)
    for x in (5, w - 8):
        M.box(x, x + 3, 1, 4, 5, 25, WALNUT)
    M.box(3, w - 3, 0, 11, 8, 10, OAK); M.box(1.5, w - 1.5, -1, 12, 24, 26.4, OAK, ch=0.6)
    for i in range(6):
        M.lathe(12 + i * 8, 4, [(3.4, 10), (3.6, 12.6)], CHINA, flat=0.42)
    t = 26.4
    for x, c in ((13, "c98a40"), (31, "b4552f")):
        M.lathe(x, 5, [(7, t), (8.6, t + 3), (8, t + 3.6)], STEEL, flat=0.42); M.lathe(x, 5, [(8, t + 3), (7, t + 5), (2, t + 6)], mat(c, "cloth"), flat=0.42)
        for q in (-3, 0, 3):
            M.tube([(x + q - 1, 2.6, t + 5.4), (x + q + 1, 6, t + 6)], 0.5, mat("O3"), seg=4)
    M.cyl(51, 5, t, t + 9, 7.4, mat("N", "cloth"), flat=0.42); M.cyl(51, 5, t + 3.6, t + 5, 7.6, mat("R", "cloth"), flat=0.42, ch=0.2)
    for i in range(4):
        M.ball(46.6 + i * 3, 5 + (i % 2), t + 10, 1.3, mat("R", "gloss"))
    return M


def butter_churn(w, h):
    M = Model()
    ground(M, w / 2, w / 2 - 2)
    M.lathe(14, 6, [(11, 0), (8.2, 28), (8.2, 30)], OAK, flat=0.42, seg=26)
    for z, r in ((4, 10.7), (15, 9.6), (25, 8.6)):
        hoop(M, 14, 6, z, r, 1.8, flat=0.42)
    M.cyl(14, 6, 30, 32.4, 9, WALNUT, flat=0.42); M.cyl(14, 6, 32, h - 10, 1.2, HONEY); M.rod(9, 19, 6, h - 10, 1.1, HONEY)
    M.lathe(35, 3, [(7, 0), (9.6, 5), (9.4, 13), (6.6, 18), (7.4, 20.4)], mat("T2", "gloss"), flat=0.42)
    M.lathe(35, 3, [(9.75, 8), (9.75, 10)], mat("W1"), flat=0.42); M.lathe(35, 3, [(6.4, 20), (6.4, 20.6)], mat("O3"), flat=0.42)
    return M


def ball_chain(w, h):
    M = Model()
    ground(M, 14, 12); ground(M, 31, 9, 1.4)
    M.ball(12, 5, 8.4, 10, mat("3c3d4a", "metal"), 6, 8.2)
    M.tube([(18, 3, 13), (21, 3, 15), (23, 3, 12)], 1, IRON)
    for i in range(6):
        x, z = 23 + i * 3, 10 - i * 1.6 if i < 5 else 1.6
        M.tube([(x + math.cos(a) * 2.2, 2 + (math.sin(a) * 1.3 if i % 2 else 0), max(1, z) + (0 if i % 2 else math.sin(a) * 1.6)) for a in np.linspace(0, 6.28, 10)], 0.6, STEEL, seg=5)
    return M


def gear_stand(w, h):
    M = Model()
    ground(M, w / 2, w / 2 - 2)
    bin_box(M, 5, w - 5, 0, 11, 0, 20, OAK, 3)
    for x, c in ((14, "A1"), (32, "W2")):
        M.lathe(x, 11, [(6, -2.4), (6.6, -1.8), (6.6, 0), (3, -0.2)], mat(c, "cloth"), axis="y"); M.lathe(x, 11, [(2.6, -2.8), (2.6, -2)], mat("B1"), axis="y")
    for i, x in enumerate((9, 17, 25, 36)):
        y = 4 + (i % 2) * 3
        top = h - 14 - (i % 3) * 3
        M.tube([(x, y, 16), (x + (i - 1.5) * 1.4, y, top)], 1.1, HONEY, grain="z")
        M.tube([(x + (i - 1.5) * 1.4 - 5, y, top - 1.6), (x + (i - 1.5) * 1.4, y, top + 1), (x + (i - 1.5) * 1.4 + 5, y, top)], 1, STEEL, r1=0.7)
    return M


def palm_stand(w, h):
    M = Model()
    ground(M, w / 2, 16)
    cx = w / 2
    for x in (cx - 12, cx + 9):
        M.box(x, x + 3, 1, 4, 0, 11, OAK)
    M.box(cx - 14.5, cx + 14.5, -1, 9, 10, 12.6, OAK, ch=0.7)
    M.lathe(cx, 4, [(8, 12.6), (11, 30), (12.6, 30.6), (12.6, 34), (11.6, 34.6)], mat("W1", "gloss", 0.3), flat=0.42)
    M.lathe(cx, 4, [(9.5, 21), (9.8, 22.6)], BRASS, flat=0.43); M.lathe(cx, 4, [(10.8, 34.2), (10.8, 34.8)], mat("B0"), flat=0.42)
    for i in range(11):
        a = math.pi * (0.02 + 0.96 * i / 10)
        ln = 33 * (0.85 + 0.2 * rnd(i, 1, 9)) * (0.8 + 0.12 * math.sin(a))
        g = mat(("P2", "2f7a3e", "M0", "P3")[i % 4], "cloth", 1.5)
        dr = 0.62 * (1.25 - math.sin(a))
        pt = lambda t: (cx + math.cos(a) * ln * t, 4 - 5 * t * (i % 3) / 2, 34 + math.sin(a) * ln * 1.05 * t - dr * ln * t * t)
        M.tube([pt(t) for t in np.linspace(0, 1, 9)], 0.6, g, seg=5)
        for k in range(3, 10):
            t = k / 9.5
            x, y, z = pt(t)
            for s in (-1, 1):
                l2 = 8.5 * math.sin(math.pi * min(1, t * 0.86 + 0.1))
                M.plate([(x, z), (x + (math.cos(a) * 0.5 - s * math.sin(a) * 0.8) * l2 * 0.5 + 0.8, z + (s * math.cos(a) * 0.5 - 0.3) * l2 * 0.5), (x + (math.cos(a) * 0.6 - s * math.sin(a)) * l2, z - 0.55 * l2 + s * math.cos(a) * l2 * 0.4)], y - 0.2, y + 0.2, g)
    return M


def trunk_stack(w, h):
    M = Model()
    ground(M, w / 2, w / 2 - 2, 3)
    z = 0
    for x0, x1, hh, c in ((4, w - 4, 18, "7a4a30"), (9, w - 11, 14, "2f6a46"), (18, w - 19, 9, "c4662e")):
        m = mat(c, "cloth")
        M.box(x0, x1, 0.6, 10, z, z + hh, m, ch=1.2)
        for x in (x0 + 4, x1 - 7):
            M.box(x, x + 3, 0, 10.4, z, z + hh + 0.4, BRASS if hh > 12 else mat("B1", "cloth"), ch=0.3)
        M.box(x0, x1, 0.2, 1, z + hh * 0.72, z + hh * 0.72 + 1, mat("B0"), ch=0.05)
        M.box((x0 + x1) / 2 - 3, (x0 + x1) / 2 + 3, -0.4, 0.8, z + hh * 0.6, z + hh * 0.92, BRASS, ch=0.4)
        z += hh + 0.3
    M.tube([(27, 5, z), (27, 5, z + 3), (35, 5, z + 3), (35, 5, z)], 0.8, mat("B0"))
    for x, zz, c in ((18, 5, "N"), (35, 3.4, "W3"), (18, 24, "O3")):
        M.box(x, x + 8, -0.2, 0.8, zz, zz + 5, mat(c), ch=0.1); M.box(x + 1.6, x + 6.4, -0.4, 0.2, zz + 2, zz + 3, mat("R"), ch=0.05)
    return M


# ---------------------------------------------------------------- the shops

def boot_bench(w, h):
    M = Model()
    tz = h - 24
    for x in (4, w - 8):
        for y in (0, 7):
            M.box(x, x + 4, y, y + 3.4, 0, tz, WALNUT)
    M.box(1, w - 1, -1, 11, tz, tz + 3, OAK, ch=0.7)
    t = tz + 3
    for x, c in ((14, "R"), (24, "R"), (38, "A0")):
        if x + 8 < w:
            m = mat(c, "cloth")
            M.box(x - 3, x + 5.4, 3, 7, t, t + 1.4, mat("B0"), ch=0.2)
            M.ball(x + 2.4, 5, t + 3, 4, m, 2.4, 2.4); M.cyl(x - 1, 5, t + 2, t + 8, 2.8, m, flat=0.6)
    M.box(w - 24, w - 6, 3, 8, t, t + 1.6, STEEL, ch=0.4); M.box(w - 24, w - 21, 3, 8, t, t + 5.4, STEEL, ch=0.4)
    return M


def crash_pad(w, h):
    M = Model()
    m = mat("W2", "cloth")
    d = 14
    M.cushion(1.5, w - 1.5, 0, d, 0, h - d - 3, m, sq=0.14)
    M.cushion(1.5, w - 1.5, 0.3, d, h - d - 12, h - d - 3, m, sq=0.14)
    for x in (w * 0.25, w * 0.75):
        M.box(x - 2.4, x + 2.4, -0.6, d - 0.6, 0, h - d - 2.2, mat("K1", "cloth"), ch=0.3)
    M.box(w / 2 - 10, w / 2 + 10, -0.8, 0.6, 4, 9.6, mat("O2"), ch=0.3)
    return M


def practice_wall(w, h):
    """The shop's plywood climbing board and its bolted holds."""
    M = Model()
    H = h - 8
    M.box(1.4, w - 1.4, 2, 6, 0, H, WALNUT, ch=1)
    M.box(1, w - 1, -1, 5, 0, 7, WALNUT, ch=0.8)
    ply = mat("d2ac6c", "wood")
    for r in range(3):
        for c in range(2):
            x0, x1 = 6 + c * (w - 12) / 2, 6 + (c + 1) * (w - 12) / 2
            z0, z1 = 8 + r * (H - 12) / 3, 8 + (r + 1) * (H - 12) / 3
            M.box(x0 + 0.3, x1 - 0.3, 0.8, 2.4, z0 + 0.3, z1 - 0.3, ply, ch=0.6, grain="x")
            for i in range(7):
                for j in range(5):
                    M.ball(x0 + 5 + i * (x1 - x0 - 10) / 6, 0.8, z0 + 5 + j * (z1 - z0 - 10) / 4, 0.55, mat("8a6238"), 0.2, 0.55, seg=6)
    cols = ["R", "W2", "O2", "P2", "L", "S", "A1", "N"]
    for i in range(30):
        t = i / 29
        x = 12 + (w - 24) * (0.5 + 0.42 * math.sin(i * 2.4)) 
        z = 22 + (H - 36) * t
        r = 3.6 + 2.4 * rnd(i, 1, 8)
        m = mat(cols[int(rnd(i, 2, 8) * 8)], "cloth")
        M.ball(x, 0, z, r, m, 2.6, r * 0.7, lump=0.16, seg=10)
        M.ball(x, -2.4, z, 0.7, mat("K0"), 0.4, 0.6, seg=6)
    M.box(9, 28, -0.4, 0.8, 11, 21, PAPER, ch=0.2)
    cv = kit.Canvas(18, 8)
    for ch, x in (("5", 0), (".", 6), ("7", 9)):
        g = {"5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"], ".": ["0"] * 6 + ["1"], "7": ["11111", "00001", "00010", "00100", "00100", "01000", "01000"]}[ch]
        for yy, row in enumerate(g):
            for xx, b in enumerate(row):
                if b == "1": cv.px(x + xx, yy, "B0")
    M.decal(cv.a, 12, h - 1 - 19)
    return M


def produce_table(w, h):
    M = Model()
    tz = h - 34
    for x in (5, w - 9):
        for y in (0, 9):
            M.box(x, x + 4, y, y + 3.4, 0, tz, WALNUT)
    M.box(8, w - 8, 4, 6, 6, 8, WALNUT)
    M.box(1, w - 1, -1, 14, tz, tz + 3, OAK, ch=0.7)
    t = tz + 3
    n = 3
    bw = (w - 8) / n
    for i, (c, r) in enumerate((("R", 2.9), ("O3", 2.7), ("P3", 3.2))):
        x0 = 4 + i * bw
        bin_box(M, x0 + 0.5, x0 + bw - 1, 0, 11, t, t + 11, HONEY, 2)
        for k in range(24):
            M.ball(x0 + 4 + (k % 6) * (bw - 9) / 5, 2 + (k // 6) * 2.6, t + 10.6 + (k // 6) * 0.9 + rnd(k, i, 2), r, mat(c, "gloss"), 2, 2.2, seg=10)
    return M


def rope_bin(w, h):
    M = Model()
    H = h - 24
    M.box(2, w - 2, 1, 12, 0, H - 2, OAK._replace(lift=-1), ch=0.2)
    n = 6
    for i in range(n):
        a, b = 1.5 + (w - 3) * i / n, 1.5 + (w - 3) * (i + 1) / n
        M.box(a + 0.15, b - 0.15, -0.6, 1.4, 0, H + (i % 2), OAK, ch=0.6, grain="z")
    M.box(1, w - 1, -1.2, 0, H * 0.24, H * 0.24 + 3, OAK, ch=0.4); M.box(1, w - 1, -1.2, 0, H * 0.72, H * 0.72 + 3, OAK, ch=0.4)
    for i, c in enumerate(("R", "W2", "O2", "P2")):
        x = 10 + i * (w - 20) / 3
        for q in range(2):
            M.tube([(x + math.cos(a) * (6.6 - q * 1.6), 5 + (i % 2) * 3 - q, H + 5 + math.sin(a) * (6 - q * 1.4)) for a in np.linspace(0, 6.28, 24)], 1.7, mat(c, "cloth", -0.4 * q))
    return M


def chalkboard(w, h):
    M = Model()
    art = old_art("store_chalkboard")
    for x in (6, w - 9):
        M.tube([(x + 1.5, 6, 30), (x + (-3 if x < w / 2 else 6), 1, 0.8)], 1.4, OAK, grain="z")
    M.box(2, w - 2, 3, 6, 21, h - 7, OAK, ch=1); M.box(6, w - 6, 2.4, 4, 25, h - 11, mat("1d3b30", "cloth"), ch=0.2)
    M.decal(art, 0, 0, lit=False)
    M.box(3, w - 3, 0.4, 4, 19.6, 22, OAK, ch=0.5); M.box(10, 17, 0.6, 2, 22, 23.4, WHITE, ch=0.3)
    return M


# ------------------------------------------------------- the Guardian's camp

def cave_candle(w, h, f):
    M = Model()
    cx = w / 2
    M.ball(cx, 4, 2, 9, ROCK, 5, 3, lump=0.1)
    M.lathe(cx, 3, [(4, 4.4), (3, 6), (2.6, 13), (2, 14.4)], WAX, flat=0.5, lump=0.05)
    M.ball(cx + 0.3 * f, 2.6, 18.6, 1.6, FLAME, 1, 3.4)
    M.ball(cx, 1.6, 17.6, 0.7, mat("N", "glow"), 0.5, 1.7)
    return M


def walking_stick(w, h):
    M = Model()
    M.tube([(4, 3, 1), (7, 4, 20), (10.4, 5, 42), (14.6, 6, h - 13)], 1.3, HONEY, r1=1.9, grain="x")
    M.ball(15, 6, h - 12, 2.6, OAK, 1.6, 2.4, lump=0.1)
    for z in (0, 2, 4):
        M.lathe(12.6 + z * 0.17, 5.4, [(2.4, h - 24 + z), (2.4, h - 23 + z)], mat("R" if z != 2 else "O2", "cloth"), flat=0.7)
    return M


def rock(M, x, y, z, r, m=None, ry=None, rz=None, seed=1):
    keep, M.rng = M.rng, np.random.default_rng(seed)
    M.ball(x, y, z, r, m or ROCK, ry or r * 0.55, rz or r * 0.6, lump=0.13, sq=0.75, seg=11)
    M.rng = keep


def tally_rock(w, h):
    M = Model()
    art = old_art("tally_rock")
    rock(M, w / 2, 7, 21, w / 2 - 3, mat("85807e", "stone"), 8, 22, seed=5)
    a = art.copy()
    lum = a[..., :3].astype(int).sum(-1)
    a[..., 3] = np.where((lum > 560) & (a[..., 3] > 0), 255, 0)
    M.decal(a, 0, 2, lit=False)
    for i in range(7):
        M.ball(8 + rnd(i, 1, 4) * (w - 16), 1 + rnd(i, 2, 4) * 2, 2 + rnd(i, 3, 4) * 3, 3, mat(("M0", "P3")[i % 2], "cloth"), 2, 1.6, lump=0.2)
    return M


def kindling(w, h):
    M = Model()
    for r, n in enumerate((4, 3, 2)):
        for i in range(n):
            x, z = 9 + r * 5.4 + i * 10.8, 5.4 + r * 8.6
            M.lathe(x, z, [(5.4, 1), (5.4, 11)], mat("6a4a36", "wood"), axis="y", flat=0.8, seg=14, lump=0.05)
            M.lathe(x, z, [(4.6, 0.4), (4.6, 1.4)], mat("d8a868", "wood"), axis="y", flat=0.8, seg=14)
            M.lathe(x, z, [(2.4, 0.1), (2.4, 0.8)], mat("b98448", "wood"), axis="y", flat=0.8, seg=12)
    for i in range(9):
        M.tube([(44 + rnd(i, 1, 3) * 6, 2 + i % 4, 1), (52 + rnd(i, 2, 3) * 11, 3 + i % 3, 18 + rnd(i, 3, 3) * 10)], 1.1, mat(("6a4a36", "8a6440")[i % 2], "wood"), r1=0.6)
    M.tube([(47, 0.6, 10), (57, 0.6, 9)], 1, ROPE)
    return M


def ferns(w, h):
    M = Model()
    for cx, s in ((14, 0), (34, 1)):
        for i in range(9):
            a = math.pi * (0.06 + 0.88 * i / 8)
            ln = 13 * (0.8 + 0.35 * rnd(i, s, 5))
            g = mat(("P2", "M0", "P3", "P1")[(i + s) % 4], "cloth")
            for k in range(1, 8):
                t = k / 7
                x, z = cx + math.cos(a) * ln * t, 1.5 + math.sin(a) * ln * t * 1.25 - 0.4 * ln * t * t
                M.ball(x, 4 - 2 * (i % 2), z, 2.5 * (1.15 - t), g, 0.7, 1.1 * (1.2 - t), seg=8)
    return M


def fire_ring(w, h):
    M = Model()
    M.lathe(w / 2, 13, [(26, 0), (26, 0.3)], mat("2a2422", "glow"), flat=0.38)
    for i in range(7):
        a = i * 0.9
        M.tube([(w / 2 + math.cos(a) * 14, 13 + math.sin(a) * 5, 1.2), (w / 2 - math.cos(a) * 3, 13, 4)], 1.8, mat("3a2c28", "wood"))
    n = 13
    for i in sorted(range(n), key=lambda k: -math.sin(2 * math.pi * k / n)):
        a = 2 * math.pi * i / n
        rock(M, w / 2 + math.cos(a) * 29, 13 + math.sin(a) * 11.4, 3.4, 6.6, mat(("8c8886", "7a7674", "969088")[i % 3], "stone"), 3.8, 4, seed=i)
    M.lathe(w / 2, 13, [(9, 7), (11.4, 9), (11.4, 17), (12.4, 18), (11, 18.6)], mat("3c3d4a", "metal"), flat=0.42)
    M.lathe(w / 2, 13, [(10, 18), (10, 18.7)], mat("K0"), flat=0.42)
    M.tube([(w / 2 + math.cos(a) * 11, 13, 17 + math.sin(a) * 11) for a in np.linspace(0, math.pi, 14)], 0.8, IRON)
    return M


def ledge(w, h):
    M = Model()
    for x in (16, w - 16):
        rock(M, x, 6, 6, 9, None, 5, 8, seed=x)
    M.box(1.5, w - 1.5, 0, 12, 13, 18, mat("8d8986", "stone"), ch=1.6)
    t = 18
    jar(M, 17, 6, t, "A2", 16, 6, mat("G4", "metal"))
    M.box(33, 43, 4, 8, t, t + 8, mat("G3", "metal"), ch=1)
    for i in range(3):
        M.cyl(49 + i * 4, 6, t, t + 6 + i, 1.5, BRASS)
    books_ = (("B2", 0), ("R", 3), ("P1", 6))
    for c, z in books_:
        book(M, 62, 3, t + z, 15, 6, 2.8, c)
    return M


def bough_bed(w, h):
    M = Model()
    g = [mat(c, "cloth") for c in ("P1", "P2", "P3", "28513a")]
    for i in range(150):
        x, y = 5 + rnd(i, 1, 6) * (w - 10), rnd(i, 2, 6) * 24 - 1.5
        a = rnd(i, 3, 6) * 6.28
        M.tube([(x - math.cos(a) * 5, y - math.sin(a) * 2, 2 + rnd(i, 4, 6) * 3), (x + math.cos(a) * 5, y + math.sin(a) * 2, 3 + rnd(i, 5, 6) * 3)], 1.3, g[i % 4], r1=0.6)
    M.cushion(22, w - 10, 2, 20, 4, 11, mat("9a9490", "cloth"), sq=0.24)
    for x in (56, 62, 68):
        M.box(x, x + 3, 1.6, 20.4, 8, 11.4, mat("R" if x != 62 else "K1", "cloth"), ch=0.2)
    M.cushion(8, 30, 4, 19, 6, 15, mat("8a6440", "cloth"), sq=0.5)
    M.tube([(9, 11, 11), (28, 11, 15.4)], 0.7, mat("B1"))
    return M


def mirror(w, h):
    M = Model()
    art = old_art("mirror")
    rock(M, w / 2, 9, 8, w / 2 - 3, mat("7f7b7c", "stone"), 9, 9, seed=8)
    M.box(4, w - 4, 1, 14, 0, 15, mat("85817f", "stone"), ch=2.4)
    M.box(10, w - 10, 4, 13, 15, 25, mat("918c88", "stone"), ch=1.6)
    M.box(15, w - 15, 0.4, 3, 17, 24, PAPER, ch=0.2)
    M.decal(art, 0, 0)
    M.box(16, w - 16, 6, 9, 27, h - 13, OAK, ch=1.4)
    for s in (-1, 1):
        for z in (29, h - 16):
            M.ball(w / 2 + s * 16, 5, z, 1.6, BRASS, 0.8, 1.6)
    M.tube([(w / 2 - 6, 7, h - 13.6), (w / 2, 7, h - 11), (w / 2 + 6, 7, h - 13.6)], 1, BRASS)
    M.box(20.5, w - 20.5, 5, 6.6, 31.5, h - 17.6, mat("W3", "gloss"), ch=0.2)
    M.decal(art, 0, 0, lit=False)
    return M


# ------------------------------------------------- the Yosemite Museum's exhibits

MUSEUM_PANELS = ("covered", "weavers", "word_gets_out", "grant", "muir", "roads", "national_park", "buffalo_soldiers", "hetch_hetchy", "rangers",
                 "crowds", "pictures", "walls", "changed_minds", "wild", "museum", "rockfall")


def museum_panel(name):
    """An exhibit panel in its gallery's color, wearing the print that
    tools/museum/panels.py made for it."""
    def make(w, h):
        M = Model()
        art = old_art("panel_" + name)
        for x in (11, w - 14):
            M.box(x, x + 3.4, 3, 6, 0, 24, WALNUT)
            M.box(x - 3, x + 6.4, 1, 8, 0, 2.6, WALNUT)
        edge = "".join("%02x" % v for v in art[2, 30, :3])
        M.box(1.6, w - 1.6, 1.4, 5, 20, h - 7, SACK if name == "covered" else mat(edge, "gloss"), ch=1.2)
        M.box(4, w - 4, 0.8, 2, 23, h - 9, PAPER, ch=0.15)
        M.decal(art.copy(), 0, 0)
        return M
    return make


def firefall_model(w, h):
    """The Firefall in a glazed box: the point, the bonfire, the red ribbon of
    coals down the cliff in the dark, and a button on the sill to work it."""
    M = Model()
    d = 15
    for x in (4, w - 8):
        for y in (0, d - 4):
            M.box(x, x + 4, y, y + 4, 0, 18, WALNUT)
    M.box(5, w - 5, 1, 3, 5, 8, WALNUT)
    M.box(1.5, w - 1.5, -1.5, d + 0.5, 17, 27, WALNUT, ch=1)
    M.box(3, w - 3, 1, d, 27, h - 19, WALNUT, ch=0.4)
    M.box(1.5, w - 1.5, -0.8, d + 0.6, h - 22, h - 17.6, WALNUT, ch=1.2)
    for x in (1.8, w - 5.4):
        M.box(x, x + 3.6, -0.4, 2, 26, h - 20, WALNUT, ch=0.6)
    # the plate, and the button that sets it off
    M.box(w / 2 - 9, w / 2 + 9, -2.2, -1, 18.6, 25.4, BRASS, ch=0.4)
    M.disc(w / 2, 22, -3.4, -1.8, 2.7, mat("R", "gloss"))
    # the night behind the glass
    x0, x1, z0, z1 = 6, w - 6, 27, h - 23
    cv = np.zeros((h, w, 4), np.uint8)
    rng = np.random.default_rng(3)
    foot = lambda x: 9 + 4 * math.sin(x * 0.3) + 2 * math.sin(x * 0.9 + 1)
    lip = x0 + int((x1 - x0) * 0.42)
    for z in range(z0, z1):
        for x in range(x0, x1):
            up = (z - z0) / (z1 - z0)
            c = (26, 34, 66) if up > 0.72 else (34, 44, 82)
            if up < 0.80 - max(0, x - lip) * 0.05 - (0.03 if (x // 3) % 2 else 0) and x <= lip + 9:
                shade = (x * 3 + z // 4 * 5) % 7
                c = [(58, 58, 84), (70, 70, 96), (50, 50, 76), (64, 62, 88), (82, 80, 104), (54, 54, 80), (60, 60, 86)][shade]
            if z - z0 < foot(x):
                c = (14, 24, 30) if (x + z) % 3 else (20, 34, 38)
            cv[h - 1 - z, x] = (*c, 255)
    for _ in range(9):
        cv[h - 1 - int(rng.integers(z1 - 22, z1 - 1)), int(rng.integers(lip + 8, x1 - 1))] = (214, 220, 240, 255)
    top = z0 + int((z1 - z0) * 0.80)
    for z in range(z0 + 11, top + 2):
        for dx, c in ((-2, (120, 40, 30)), (2, (120, 40, 30)), (-1, (226, 92, 34)), (1, (226, 92, 34)), (0, (255, 208, 110))):
            if abs(dx) == 2 and z % 3 == 0:
                continue
            cv[h - 1 - z, lip + 2 + dx] = (*c, 255)
    for dx in range(-5, 6):
        cv[h - 1 - (z0 + 11), lip + 2 + dx] = (255, 150, 60, 255)
        cv[h - 1 - (z0 + 10), lip + 2 + dx] = (170, 60, 34, 255)
    for i in range(12):  # the pane catching the room's light
        for k in (0, 1, 5):
            x, z = x1 - 15 + i + k, z1 - 14 + i
            if x < x1 and z < z1:
                r = h - 1 - z
                cv[r, x, :3] = np.minimum(255, cv[r, x, :3].astype(int) + 34)
    M.decal(cv, 0, 0, lit=False, oid=next_front(M))
    return M


def next_front(M):
    """A thin pane at the last shape's front, for flat art to lie on."""
    M.box(6, 66, 0.4, 1.4, 27, 79, mat("N", "gloss"), ch=0.1)
    return M.oid


def stereoscope(w, h):
    """A parlor stereoscope on a turned stand: the hood, the slide and a card
    in its wires, with a box of cards on the shelf below."""
    M = Model()
    cx = w / 2
    for a in (-1, 1):
        M.tube([(cx, 5, 9), (cx + a * 8, 3, 3.4), (cx + a * 13, 1, 1)], 1.8, WALNUT, grain="x")
    M.tube([(cx, 5, 9), (cx, 9, 1)], 1.8, WALNUT)
    M.lathe(cx, 5, [(3.4, 7), (4, 10), (2.2, 13), (3.2, 18), (2, 24), (2.6, 30), (4.4, 32)], WALNUT)
    M.lathe(cx, 5, [(13, 31.6), (14, 32.6), (14, 34.4), (13, 35)], WALNUT, flat=0.6)
    M.cyl(cx + 1, 5, 35, 41, 1.6, BRASS)
    # the slide, side on, with the hood at its left and the card at its right
    M.box(cx - 13, cx + 15, 3.4, 6.4, 40.4, 42.6, WALNUT)
    M.box(cx - 17, cx - 7, 0, 10, 40.6, 53, mat("6a3a22", "gloss"), ch=2.4)
    M.box(cx - 18.4, cx - 15.8, -0.6, 10.6, 42, 54.4, mat("P2", "cloth"), ch=1)
    M.disc(cx - 12, 47, -0.8, 0.2, 2.6, BRASS)
    M.disc(cx - 12, 47, -1, -0.4, 1.6, mat("B0", "gloss"))
    M.box(cx + 10, cx + 11.6, -2, 11, 42.6, 55, mat("c9a87a", "cloth"), ch=0.2)
    M.box(cx + 9.4, cx + 10.2, -0.6, 3.6, 45, 52.6, mat("G1"), ch=0.1)
    M.tube([(cx + 11, -1.6, 42), (cx + 11, -1.6, 50)], 0.6, BRASS)
    M.box(cx - 3.4, cx + 7, -0.6, 5, 35, 39.6, mat("P1", "gloss"), ch=0.6)
    return M


def flip_board(w, h):
    """Myth or fact?: eight little oak doors on a green board, two of them
    left open by the last visitor."""
    M = Model()
    for x in (9, w - 13):
        M.box(x, x + 4, 4, 8, 0, 30, WALNUT)
        M.box(x - 4, x + 8, 1, 11, 0, 3, WALNUT)
    M.box(12, w - 12, 5, 7, 9, 12, WALNUT)
    top = h - 9
    M.box(1.5, w - 1.5, 2, 7, 17, top, WALNUT, ch=1.4)
    M.box(4.5, w - 4.5, 1.2, 3, 20, top - 3, mat("2c4a5e", "cloth"), ch=0.2)
    cols, pw = 4, (w - 13) / 4
    ph = (top - 3 - 20 - 9) / 2
    for r in range(2):
        for i in range(cols):
            x, z = 6.5 + i * pw, 21.4 + r * (ph + 1.2)
            if (r, i) in ((1, 1), (0, 3)):
                M.box(x, x + pw - 1.6, 0.8, 1.6, z, z + ph, PAPER, ch=0.1)
                M.box(x + 2, x + pw - 4, 0.5, 1, z + ph / 2 - 1, z + ph / 2 + 1.4, mat("R" if i == 1 else "P2"), ch=0.1)
                M.box(x - 0.6, x + pw - 1, -3.4, 0.6, z + ph - 1, z + ph + 0.6, HONEY, ch=0.3)
            else:
                M.box(x, x + pw - 1.6, 0, 1.6, z, z + ph, HONEY, ch=0.5, grain="x")
                M.disc(x + pw / 2 - 0.8, z + 2.6, -1.2, 0.2, 1.1, BRASS)
                cv = kit.Canvas(5, 7)
                for yy, row in enumerate(("01110", "10001", "00001", "00110", "00100", "00000", "00100")):
                    for xx, b in enumerate(row):
                        if b == "1":
                            cv.px(xx, yy, "B0")
                M.decal(cv.a, round(x + pw / 2 - 3.2), h - 1 - round(z + ph - 1.6), oid=M.oid - 1)
    return M


def stamp_desk(w, h):
    """A little standing desk by the door: Museum cards, an ink pad and the
    stamp."""
    M = Model()
    tz, d = 27, 17
    for x in (4, w - 7.6):
        for y in (0, d - 4):
            M.box(x, x + 3.6, y, y + 3.6, 0, tz, OAK)
    M.box(5, w - 5, 0.8, d - 1, 5, 7, OAK)
    M.box(5, w - 5, 0.4, 2, tz - 8, tz, OAK)
    M.box(w / 2 - 9, w / 2 + 9, -0.4, 1, tz - 7, tz - 1.4, HONEY)
    M.disc(w / 2, tz - 4.2, -1.4, 0, 1.2, BRASS)
    M.box(1.5, w - 1.5, -1.4, d + 0.4, tz, tz + 2.2, OAK, ch=0.7)
    z = tz + 2.2
    for i in range(4):
        M.box(8 + i * 0.4, 20 + i * 0.4, 2 + i * 0.3, 11, z + i * 0.8, z + 0.8 + i * 0.8, PAPER, ch=0.05, turn=i * 1.5)
    M.box(25, 37, 3, 11, z, z + 2.4, mat("K1", "gloss"), ch=0.5)
    M.box(26.4, 35.6, 4, 10, z + 2.2, z + 2.8, mat("1f4a7a", "cloth"), ch=0.2)
    M.cyl(w - 17, 6, z, z + 2.6, 4.2, WALNUT, flat=0.6)
    M.lathe(w - 17, 6, [(1.6, z + 2.4), (1.4, z + 6), (2.8, z + 9), (2.4, z + 12), (0.6, z + 13)], HONEY)
    # a card stood up behind to say what it's for
    M.box(9, 33, 13, 14, z, z + 16, PAPER, ch=0.2)
    M.box(8, 34, 14, 15, z, z + 17, WALNUT, ch=0.4)
    M.disc(21, z + 9.4, 12.2, 13, 4.6, mat("37591d"))
    M.disc(21, z + 9.4, 11.8, 12.4, 3.4, PAPER)
    M.box(18.6, 23.4, 11.4, 12, z + 8, z + 9.6, mat("37591d"), ch=0.05)
    M.plate([(18, z + 9.6), (24, z + 9.6), (21, z + 11.8)], 11.4, 12, mat("37591d"))
    M.box(12, 30, 12.4, 13, z + 1.6, z + 2.8, mat("B2"), ch=0.05)
    return M


def touch_table(w, h):
    """Rocks to put your hands on: a low table with four blocks of the
    Valley's stone, polished on top, and a brass-rimmed glass."""
    M = Model()
    d, tz = 22, 19
    for x in (4, w - 8):
        for y in (0, d - 4):
            M.box(x, x + 4, y, y + 4, 0, tz, WALNUT)
    M.box(5, w - 5, 1, d - 1, 4, 6, WALNUT)
    M.box(4, w - 4, 0.4, 2, tz - 5, tz, WALNUT)
    M.box(1.5, w - 1.5, -1.4, d + 0.4, tz, tz + 2.4, WALNUT, ch=0.8)
    M.box(4, w - 4, 0.6, d - 2, tz + 2, tz + 2.8, mat("2c4a5e", "cloth"), ch=0.1)
    z, n = tz + 2.8, 4
    step = (w - 16) / n
    for i, (c, spots) in enumerate((("d8d2c4", ("a49c90", "f0ece0")), ("b4b0ac", ("4a464a", "e4e0d8")), ("c4bcb0", ("f0d8c4", "e8c8b0")), ("5c5a60", ("a8a6a8", "38363c")))):
        x = 8 + step * (i + 0.5)
        r, tall = step / 2 - 1.6 - (i % 2), 7 + (i * 3) % 4
        # broken blocks, a wide foot and a shouldered top, no two alike
        M.lathe(x, 10, [(r, z), (r * 1.02, z + tall * 0.45), (r * 0.8, z + tall * 0.9), (r * 0.42, z + tall)], mat(c, "stone"), flat=0.62, seg=7, smooth=False, lump=0.13)
        for k in range(10):
            a, q = k * 2.4 + i, r * 0.8 * math.sqrt((k + 0.5) / 10)
            M.ball(x + math.cos(a) * q, 10 - r * 0.62 + 0.6 + abs(math.cos(a)) * q * 0.4, z + 1.4 + (k * 37 % 10) / 10 * tall * 0.6, 1.2 if i == 2 else 0.75, mat(spots[k % 2], "stone"), 0.7, 0.6)
        M.box(x - 5, x + 5, 0.4, 1.4, z - 0.2, z + 2.2, PAPER, ch=0.1)
    # the glass, on a brass arm over the end of the table
    M.tube([(w - 6, 15, tz + 2), (w - 6, 15, z + 17), (w - 12, 9, z + 19)], 0.9, BRASS)
    M.disc(w - 17, z + 19, 7, 8.8, 6, BRASS)
    M.disc(w - 17, z + 19, 6.6, 7.4, 4.7, mat("c8e0e4", "gloss"))
    return M



THINGS = {
    "lamp": floor_lamp(False), "lamp_ahw": floor_lamp(True), "plant": plant("rubber"), "plant_ahw": plant("palm"), "plant_ahw_brass": plant("brass"), "plant_ahw_fern": plant("fern"),
    "barrels": barrels, "store_barrels": barrels, "crates": crates, "cooler": cooler, "store_cooler": cooler, "safe": safe, "anvil": anvil, "log_box": log_box, "plush_bin": plush_bin,
    "trunk": trunk(HONEY, STEEL), "trunk_dark": trunk(DARK, BRASS, True), "trunk_ahw": trunk(OAK, BRASS, True), "luggage": luggage(False), "luggage_ahw": luggage(True),
    "coat_rack": coat_rack, "hat_stand": hat_stand, "rack": shirt_rack, "postcards": card_rack("postcards", 3, 3), "spinner": card_rack("spinner", 3, 4), "postcard_rack": card_rack("postcards", 3, 3),
    **{k: easel(k) for k in ("easel", "easel_half", "easel_photo", "easel_two")}, "panel": panel,
    **{k: relief(k) for k in ("relief", "relief_glacier", "relief_high", "relief_tuolumne")},
    "telescope": telescope, "bear_carving": bear_carving, "column_ahw": column, "workbench": workbench, "curry/workbench": workbench,
    "quench_tub": quench_tub, "washtub": washtub, "horseshoe_keg": horseshoe_keg, "wagon_wheel": wagon_wheel, "spinning_wheel": spinning_wheel, "checker_barrel": checker_barrel,
    "coffee_urn": coffee_urn, "specimen_table": specimen_table, "canvas_stack": canvas_stack, "snowshoes": snowshoes, "hymn_board": hymn_board, "pail": pail,
    "rug_rag_oval": oval_rug(["B1", "A0", "P1", "T1", "R", "B2"]), "rug_rose_oval": oval_rug(["T1", "T3", "R", "T2", "P2"]), "rug_wool_oval": oval_rug(["B0", "P1", "T0", "B3", "P0", "T1"]),
    "sequoia_round": sequoia_round, "strongbox": strongbox, "mail_sacks": mail_sacks, "flour_sacks": flour_sacks, "parcel_scale": parcel_scale, "bread_rack": bread_rack,
    "paint_table": paint_table, "coal_bin": coal_bin, "bellows": bellows, "pack_rack": packs_hung, "soup_table": soup_table, "pie_cart": pie_cart, "butter_churn": butter_churn,
    "ball_chain": ball_chain, "gear_stand": gear_stand, "palm_stand": palm_stand, "trunk_stack": trunk_stack,
    "sequoia_slab": sequoia_round, "firefall_model": firefall_model, "stereoscope": stereoscope, "flip_board": flip_board, "stamp_desk": stamp_desk, "touch_table": touch_table,
    **{"panel_" + k: museum_panel(k) for k in MUSEUM_PANELS},
    "boot_bench": boot_bench, "crash_pad": crash_pad, "practice_wall": practice_wall, "produce_table": produce_table, "rope_bin": rope_bin, "store_chalkboard": chalkboard,
    "walking_stick": walking_stick, "tally_rock": tally_rock, "kindling": kindling, "ferns": ferns, "fire_ring": fire_ring, "ledge": ledge, "bough_bed": bough_bed, "mirror": mirror,
}
LIT = {"candle": cave_candle, "candle_stand": candle_stand, "lantern_crate": lantern_crate, "candles_on_26": on_table("candles", 26),
       "lantern_on_26": on_table("lantern", 26), "lantern_on_34": on_table("lantern", 34), "lantern_on_42": on_table("lantern", 42)}
