"""Counters, cases, desks, shelves, pianos, hearths and stoves, modelled for
solid.py (see seats.py for how a piece is laid out)."""
from __future__ import annotations

import math
import os

import numpy as np

from seats import (BRASS, CHINA, DARK, FLAME, GLASS, HONEY, IRON, LINEN, OAK, PAPER, PINE, STEEL, WALNUT, WHITE, banker, book, books, bottle, candle,
                   cup, flowers, jar, lampshade, plate, rnd, sheet_of)
from solid import Model, kit, mat

BOOKS = ["R", "P1", "W1", "O1", "B1", "A0", "P2", "T1", "W2", "L"]
GOODS = ["R", "O2", "P2", "W2", "N", "A1", "L", "S", "M1", "T3"]
STONE, STONE_LIT, STONE_DARK = mat("G3", "stone"), mat("G4", "stone"), mat("G2", "stone")
SOOT = mat("2a2024", "stone")
BRICK = [mat(c, "stone") for c in ("6b3a30", "5c322c", "7a4334")]


def old_art(name: str):
    """What was painted by hand and stays so: pictures, maps, print and flames,
    kept in art/ as the sprites they came from."""
    from PIL import Image
    return np.asarray(Image.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "art", name + ".png")).convert("RGBA")).copy()


# ------------------------------------------------------------------ fronts

def panelled(M, x0, x1, y, z0, z1, wood, n, thick=2.0, knob=False):
    """A cabinet front: rails and stiles with sunk panels between them."""
    M.box(x0, x1, y + 1.4, y + thick + 1.4, z0, z1, wood, ch=0.2)
    pw = (x1 - x0) / n
    s = min(3.0, pw * 0.13)
    M.box(x0, x1, y, y + 1.5, z1 - s, z1, wood, ch=0.4, grain="x")
    M.box(x0, x1, y, y + 1.5, z0, z0 + s, wood, ch=0.4, grain="x")
    for i in range(n + 1):
        a = x0 + i * pw
        M.box(max(x0, a - s * 0.7), min(x1, a + s * 0.7), y, y + 1.5, z0 + s, z1 - s, wood, ch=0.4, grain="z")
        if i < n:
            M.box(a + s * 1.4, a + pw - s * 1.4, y + 0.5, y + 1.6, z0 + s * 1.7, z1 - s * 1.7, wood._replace(lift=0.25), ch=1.1, grain="z")
            if knob:
                M.ball(a + pw - s * 1.4, y - 0.4, (z0 + z1) / 2, 1, BRASS, 0.8, 1)


def drawers(M, x0, x1, y, z0, z1, wood, rows, cols=1):
    M.box(x0, x1, y + 0.8, y + 2.5, z0, z1, wood._replace(lift=-1), ch=0.2)
    for r in range(rows):
        for c in range(cols):
            a, b = x0 + (x1 - x0) * c / cols, x0 + (x1 - x0) * (c + 1) / cols
            z = z0 + (z1 - z0) * r / rows
            zz = z0 + (z1 - z0) * (r + 1) / rows
            M.box(a + 0.6, b - 0.6, y - 0.3, y + 1.2, z + 0.5, zz - 0.4, wood, ch=0.7, grain="x")
            M.box((a + b) / 2 - 1.6, (a + b) / 2 + 1.6, y - 1.1, y, (z + zz) / 2 - 0.4, (z + zz) / 2 + 0.6, BRASS, ch=0.3)


def row_of_books(M, x0, x1, y, z, hi, seed, d=4):
    x, k = x0, 0
    while x < x1 - 1.5:
        w = 2.3 + 1.7 * rnd(k, 1, seed)
        hh = hi * (0.72 + 0.28 * rnd(k, 2, seed))
        lean = 0
        if rnd(k, 4, seed) > 0.93 and x + 7 < x1:
            lean, x = 14, x + 1
        w = min(w, x1 - x)
        c = BOOKS[int(rnd(k, 3, seed) * len(BOOKS))]
        M.box(x, x + w - 0.15, y + rnd(k, 5, seed) * 0.8, y + d, z, z + hh, mat(c, "cloth", 0.5), ch=0.45, turn=lean, grain="z")
        if w > 2.6:
            M.box(x + 0.3, x + w - 0.45, y - 0.1, y + 1, z + hh * 0.68, z + hh * 0.68 + 0.9, mat("O2"), ch=0.1, turn=0)
        x += w + (hh * 0.22 if lean else 0)
        k += 1


def row_of_goods(M, x0, x1, y, z, hi, seed, d=5):
    """Tins, jars, boxes and bottles standing on a shelf."""
    x, k = x0, 0
    while x < x1 - 3:
        kind = (0, 1, 2, 2, 3, 3, 3)[int(rnd(k, 1, seed) * 7)]
        w = 5.4 + 3.4 * rnd(k, 2, seed)
        hh = hi * (0.55 + 0.42 * rnd(k, 3, seed))
        c = GOODS[int(rnd(k, 4, seed) * len(GOODS))]
        w = min(w, x1 - x)
        cx = x + w / 2
        if kind == 0:
            bottle(M, cx, y + d / 2, z, ("P1", "A0", "B2", "W1")[k % 4], hi * 0.95, 1.7)
            w = 4.4
        elif kind == 1:
            jar(M, cx, y + d / 2, z, c, hh, w / 2 - 0.4)
        elif kind == 2:
            M.cyl(cx, y + d / 2, z, z + hh * 0.85, w / 2 - 0.3, mat("G4", "metal"), flat=0.42, seg=16)
            M.cyl(cx, y + d / 2, z + hh * 0.15, z + hh * 0.7, w / 2 - 0.1, mat(c, "gloss"), flat=0.42, seg=16, ch=0.1)
        else:
            M.box(x + 0.2, x + w - 0.2, y, y + d - 1, z, z + hh, mat(c, "cloth", 0.4), ch=0.35, grain="z")
            M.box(x + 1, x + w - 1, y - 0.2, y + 0.4, z + hh * 0.35, z + hh * 0.7, PAPER, ch=0.1)
        x += w + 0.3
        k += 1


# ------------------------------------------------------------ on a counter

def register(M, x, y, z):
    M.box(x - 7, x + 7, y, y + 6, z, z + 4, BRASS, ch=0.8)
    M.box(x - 6, x + 6, y + 2.4, y + 6, z + 4, z + 10.5, BRASS, ch=1.6)
    for j in range(2):
        for i in range(5):
            M.ball(x - 4.4 + i * 2.2, y + 1.3 - j * 1.0, z + 5.5 - j * 1.4, 0.75, WHITE, 0.6, 0.6)
    M.box(x - 4.5, x + 4.5, y + 2.1, y + 2.6, z + 7.6, z + 9.6, mat("B0"), ch=0.2)
    M.box(x - 1.5, x + 1.8, y + 1.9, y + 2.2, z + 7.8, z + 9.3, PAPER, ch=0.1)


def ledger(M, x, y, z, w=16):
    for s in (0, 1):
        M.sheet(lambda u, v: (x + (s + u) * w / 2, y + 7 * v, z + 0.6 + 1.3 * math.sin(math.pi * (u if s else 1 - u) * 0.8 + 0.3)), 8, 4, PAPER)
        for i in range(3):
            M.box(x + 1.2 + s * w / 2, x + w / 2 - 1.2 + s * w / 2, y + 1.6 + i * 1.8, y + 2 + i * 1.8, z + 1.6, z + 2.4, mat("G3"), ch=0.05)
    M.box(x - 0.6, x + w + 0.6, y - 0.6, y + 7.6, z, z + 0.5, mat("R", "cloth"), ch=0.1)
    M.tube([(x + w - 1, y + 2, z + 2), (x + w + 3, y + 6, z + 6)], 0.5, mat("B0"), seg=5)


def bell(M, x, y, z):
    M.cyl(x, y, z, z + 1, 3.4, DARK, flat=0.42)
    M.lathe(x, y, [(3, z + 1), (2.9, z + 2), (1.8, z + 4), (0.5, z + 4.6)], BRASS, flat=0.42)
    M.ball(x, y, z + 5, 0.8, BRASS)


def scale(M, x, y, z):
    M.box(x - 5, x + 5, y, y + 5, z, z + 5, mat("G1", "metal"), ch=1)
    M.disc(x, z + 3, y - 0.4, y, 1.9, WHITE)
    M.cyl(x, y + 2, z + 5, z + 7, 0.8, BRASS)
    M.lathe(x, y + 2, [(3, z + 7), (6, z + 8.4), (5.4, z + 8.2)], BRASS, flat=0.42)


def tray(M, x, y, z, w=20):
    M.box(x, x + w, y, y + 8, z, z + 0.8, STEEL, ch=0.2)
    for i in range(int(w / 5)):
        for j in range(2):
            M.ball(x + 2.6 + i * 5, y + 2.2 + j * 3.6, z + 2, 2.1, mat(("T1", "O1", "B3")[(i + j) % 3], "plain"), 1.6, 1.8, lump=0.06)


def mugs(M, x, y, z, n=4):
    for i in range(n):
        cup(M, x + i * 4.6, y + 2, z, CHINA, 2, 4)
        if i < n - 1:
            cup(M, x + 2.3 + i * 4.6, y + 3, z + 4, CHINA, 2, 4)


def boxes_on(M, x, y, z, n=4):
    for i in range(n):
        c = ("R", "O2", "P2", "W2", "A1")[i % 5]
        M.box(x + i * 5, x + i * 5 + 4.5, y, y + 5, z, z + 7 + i % 2, mat(c, "cloth"), ch=0.4)
        M.box(x + i * 5 + 0.8, x + i * 5 + 3.7, y - 0.2, y + 0.3, z + 2, z + 5, PAPER, ch=0.1)


# ------------------------------------------------------------- the counters

def counter(look):
    def make(w, h, top=13, back=14):
        M = Model()
        wood, topm = (HONEY, OAK)
        if look in ("grill", "serving"):
            topm = mat("G4", "metal")
        if look == "ahw_desk":
            wood = topm = DARK
        if look == "shop":
            wood, topm = DARK, WALNUT
        tz = h - back - top + (2 if look not in ("grill", "serving") else 0)
        d = top
        n = max(3, round(w / 46))
        M.box(3, w - 3, 2, d - 1, 0, tz, wood)
        M.box(2.4, w - 2.4, 0.2, 2, 0, 3, wood, ch=0.4)
        if look in ("shop", "store"):
            n = round(w / 30)
        z1 = tz - 0.5
        if look == "ahw_desk":
            import seats
            seats.band(M, 3, w - 3, 0.3, tz - 6, 3)
            z1 = tz - 11
        panelled(M, 2.5, w - 2.5, 0.2, 3, z1, wood, n)
        if look in ("grill", "serving"):
            M.box(1, w - 1, -1, d, tz, tz + 2.2, topm, ch=0.8)
            for x in range(18, int(w) - 6, 18):
                M.box(x, x + 0.7, -1.1, d, tz + 1.5, tz + 2.35, mat("G2"), ch=0.1)
        else:
            for i in range(2):
                M.box(1, w - 1, -1 + i * (d + 1) / 2, -1 + (i + 1) * (d + 1) / 2 - 0.15, tz, tz + 2.6, topm, ch=0.6)
        t = tz + (2.2 if look in ("grill", "serving") else 2.6)
        y = d - 8
        if look == "default":
            bell(M, 18, y + 1, t); ledger(M, w * 0.44, y - 1, t); boxes_on(M, w - 36, y, t, 3)
        elif look == "grill":
            mugs(M, 22, y, t); M.cyl(82, y + 2, t, t + 6, 3, STEEL); bottle(M, 92, y + 2, t, "W3", 9); banker(M, 118, y + 2, t); register(M, w - 24, y, t)
        elif look == "market":
            for i, c in enumerate(("R", "O2", "S", "W2")):
                jar(M, 16 + i * 9, y + 2, t, c, 11, 3.9)
            register(M, w - 22, y, t)
        elif look == "serving":
            mugs(M, 32, y, t, 6); tray(M, 68, y - 1, t, 46); sheet_of(M, 168, y, t, 28, 7); mugs(M, 210, y, t, 3)
            M.cyl(246, y + 3, t, t + 13, 5, STEEL, flat=0.42); M.ball(246, y + 3, t + 13.6, 2, STEEL); M.tube([(246, y, t + 3), (246, y - 3, t + 2.6)], 0.8, BRASS)
            M.box(258, 280, y, y + 6, t, t + 3.4, OAK)
        elif look == "snacks":
            mugs(M, 18, y, t); boxes_on(M, 90, y, t, 5); jar(M, 122, y + 2, t, "A1", 9, 3.4); register(M, w - 26, y, t)
        elif look == "ahw_desk":
            M.box(13, 29, y + 2, y + 4, t, t + 6, BRASS, ch=0.5); M.box(15, 27, y + 1.7, y + 2.2, t + 1.4, t + 4.6, mat("B0"), ch=0.2)
            ledger(M, 40, y - 1, t, 26); bell(M, 101, y + 1, t); banker(M, w - 28, y + 2, t)
        elif look == "shop":
            ledger(M, 18, y, t, 18); M.lathe(72, y + 3, [(5, t), (8, t + 1), (5, t + 3), (3, t + 2)], mat("A1", "cloth"), flat=0.42)
            M.lathe(108, y + 3, [(5, t), (8, t + 3), (7, t + 2.6)], STEEL, flat=0.42)
            for i in range(4):
                M.tube([(103 + i * 3, y + 2, t + 3), (105 + i * 3, y + 3, t + 5.5)], 0.7, mat(("W2", "R", "O2", "G4")[i], "metal"))
            M.tube([(146, y + 3, t), (148, y + 3, t + 12)], 0.8, OAK); M.tube([(141, y + 3, t + 12.6), (154, y + 3, t + 10.4)], 0.9, STEEL)
            M.box(172, 192, y + 2, y + 3.4, t, t + 10, mat("O3"), ch=0.5)
            cv = kit.Canvas(18, 7); kit.text(cv, 0, 0, "YMS", "B0"); M.decal(cv.a, 173, h - 1 - int(t + y + 2 + 8.6))
        elif look == "store":
            scale(M, 26, y, t); [jar(M, 82 + i * 11, y + 2, t, ("R", "N", "P3")[i], 12, 4.4) for i in range(3)]
            ledger(M, 125, y, t, 22); bell(M, 182, y + 2, t); tray(M, w - 48, y, t, 20)
        return M
    return make


def case(look):
    def make(w, h):
        M = Model()
        d, tz = 24, h - 32
        wood = WALNUT
        if look == "icecream":
            wood = mat("N", "gloss")
            M.box(1.5, w - 1.5, 0, d, 0, tz - 3, wood, ch=1.6); M.box(1.5, w - 1.5, 0, 1.8, tz - 5, tz, wood)
            M.box(6, w - 6, -0.6, 0.6, tz - 11, tz - 6, mat("R", "gloss"), ch=0.4)
            for i in range(int((w - 16) / 6)):
                M.ball(10 + i * 6, -0.8, tz - 8.5, 0.9, WHITE, 0.4, 0.9)
        else:
            panelled(M, 2, w - 2, 0, 2.5, tz - 1, wood, 3 if w > 120 else 2)
            M.box(1.5, w - 1.5, 0.4, d, 0, 3, wood)
            M.box(2, w - 2, 2, d, 2, tz - 3, wood)
        # the glazed tray on top, sunk between rails, goods lying on felt
        felt = {"museum": mat("P1", "cloth"), "books": mat("B2", "cloth"), "cones": mat("P1", "cloth"), "icecream": mat("G5", "gloss")}.get(look, mat("W0", "cloth"))
        M.box(3, w - 3, 1, d - 1, tz - 3, tz - 0.6, felt, ch=0.1)
        for a in ((1, w - 1, -0.8, 1.8), (1, w - 1, d - 2, d + 0.4)):
            M.box(a[0], a[1], a[2], a[3], tz - 1, tz + 1.6, wood if look != "icecream" else STEEL, ch=0.6)
        for x in (1, w - 3.6):
            M.box(x, x + 2.6, 1.6, d - 2, tz - 1, tz + 1.6, wood if look != "icecream" else STEEL, ch=0.6, grain="y")
        n = int((w - 14) / 14)
        z = tz - 0.6
        for i in range(n):
            x = 12 + (w - 24) * i / max(1, n - 1)
            y = 8 + 5 * (i % 2)
            if look == "museum":
                k = i % 4
                if k == 0:
                    M.lathe(x, y + 3, [(3.4, z), (4.6, z + 1), (4, z + 1.6), (2.4, z + 0.6)], mat("O2", "wood"), flat=0.42)
                elif k == 1:
                    M.ball(x, y + 3, z + 1.5, 3.6, mat("G3", "stone"), 2.6, 2, lump=0.12)
                elif k == 2:
                    M.box(x - 5, x + 5, y, y + 7, z, z + 0.8, PAPER, ch=0.1); M.box(x - 3.6, x + 3.6, y + 1.2, y + 5.8, z + 0.6, z + 1, mat("W2"), ch=0.05)
                else:
                    M.tube([(x - 5, y + 2, z + 1), (x, y + 5, z + 1), (x + 5, y + 3, z + 1)], 1, mat("T3"), r1=0.4)
                M.box(x - 2.4, x + 2.4, 3, 5, z, z + 0.4, PAPER, ch=0.05)
            elif look == "books":
                book(M, x - 5, 5 + 3 * (i % 2), z, 10, 12, 2, ("R", "P1", "W1", "O2", "L", "A0")[i % 6], 0)
                M.box(x - 3, x + 3, 9 + 3 * (i % 2), 13 + 3 * (i % 2), z + 1.8, z + 2.3, mat("O3"), ch=0.05)
            elif look == "cones":
                for q in range(2):
                    cx, cy = x + q * 6 - 3, 6 + ((i + q) % 2) * 9
                    r = 2 + (i % 3) * 0.9
                    M.ball(cx, cy, z + 1.4, r * 1.5, mat("B3"), r, 1.8, lump=0.2)
                    M.ball(cx - 0.4, cy, z + 2.2, r * 0.9, mat("T1"), r * 0.6, 1.4, lump=0.25)
                M.box(x - 2, x + 2, 2.6, 4.2, z, z + 0.4, PAPER, ch=0.05)
        if look == "icecream":
            for i, c in enumerate(("N", "B2", "S", "M3")):
                cx = 12 + (w - 24) * i / 3
                M.lathe(cx, d / 2, [(7.6, z - 0.4), (7.6, z + 0.8), (6.8, z + 0.9), (6.6, z)], STEEL, flat=1.05)
                M.ball(cx, d / 2, z + 0.2, 6.4, mat(c, "cloth"), 6.4, 2, lump=0.07)
        return M
    return make


def glass_case(w, h):
    """The Mountain Shop's case of cams and nuts, hung in a row behind glass."""
    M = Model()
    d = 7
    h -= 22  # the sprite has air over it
    M.box(2, w - 2, 0, d, 0, 5, DARK)
    panelled(M, 3, w - 3, 0, 5, 24, DARK, 5)
    M.box(3, w - 3, 2, d, 5, 24, DARK)
    M.box(3, w - 3, d - 1, d, 24, h - d - 2, mat("W1", "cloth", 0.5))
    M.box(1.5, w - 1.5, -0.6, d + 0.4, h - d - 4, h - d - 1.6, DARK)
    M.box(1.5, w - 1.5, -0.8, 2, 23, 25.4, DARK)
    for x in (1.5, w - 4):
        M.box(x, x + 2.5, -0.6, 2, 24, h - d - 3, DARK)
    for i in range(7):
        x, z, y = 13 + (w - 26) * i / 6, h - d - 7, 3
        sling = mat(("R", "O2", "P2", "W3", "L", "A1", "N")[i], "cloth", 0.6)
        M.box(x - 2.6, x + 2.6, y, y + 1, z - 4, z, sling, ch=0.3)
        M.box(x - 0.6, x + 0.6, y, y + 1, z - 10, z - 4, mat("G5", "gloss"), ch=0.1)
        for s in (-1, 1):
            M.box(x + s * 2.6 - 2.1, x + s * 2.6 + 2.1, y - 0.6, y + 1, z - 14.6, z - 9.6, mat("G5" if s < 0 else "G4", "gloss"), ch=1)
        M.box(x - 1.2, x + 1.2, y - 1, y, z - 12.6, z - 11.4, sling, ch=0.1)
    return M


# -------------------------------------------------------------------- desks

def desk(look):
    def make(w, h):
        M = Model()
        ahw = look == "ahw_lamp"
        wood = WALNUT if ahw else OAK
        d, tz = 13, h - 26
        ped = 27 if w > 82 else 24
        for a, b in ((2.5, 2.5 + ped), (w - 2.5 - ped, w - 2.5)):
            M.box(a, b, 1, d - 1, 2, tz, wood, ch=0.5, grain="z")
            drawers(M, a + 1, b - 1, 0, 2.5, tz - 5.5, wood, 2 if ahw else 3)
            M.box(a, b, 0, d - 1, 0, 2.4, wood)
        M.box(2.5 + ped, w - 2.5 - ped, d - 3, d - 1.5, 4, tz, wood._replace(lift=-1), ch=0.2)
        for a, b in ((3.5, 2 + ped), (w - 2 - ped, w - 3.5), (3.6 + ped, w - 3.6 - ped)):
            M.box(a, b, -0.4, 1.4, tz - 5, tz - 0.4, wood, ch=0.6)
            M.box((a + b) / 2 - 2, (a + b) / 2 + 2, -1.1, -0.2, tz - 3.2, tz - 2.2, BRASS, ch=0.2)
        M.box(1, w - 1, -1.2, d, tz, tz + 2.6, wood, ch=0.9)
        t = tz + 2.6
        M.box(w * 0.3, w * 0.66, 0.5, d - 4, t, t + 0.4, mat("P1", "cloth"), ch=0.1)
        if look != "telegraph" and look != "typewriter":
            sheet_of(M, w * 0.4, 2, t + 0.3, 12, 5.5)
            for i in range(2):
                M.box(w * 0.4 + 2, w * 0.4 + 9.5, 3.4 + i * 2, 3.8 + i * 2, t + 0.6, t + 0.8, mat("G2"), ch=0.02)
            M.tube([(w * 0.62, 3, t + 0.6), (w * 0.68, 8, t + 2)], 0.5, mat("B0"), seg=5)
        if look == "papers":
            M.cyl(11, 7, t, t + 3.4, 2.2, mat("W0", "gloss")); M.tube([(11, 7, t + 3), (13, 8, t + 10)], 0.6, WHITE)
            for i in range(3):
                sheet_of(M, w - 19 + i, 4 + i * 0.6, t + i * 0.7, 13, 6)
        elif look == "lamp":
            books(M, 7, 4, t, ("R", "W1"), 10, 5); banker(M, w - 14, 6, t)
        elif ahw:
            sheet_of(M, 9, 4, t, 9, 5); banker(M, w - 13, 6, t)
        elif look == "telegraph":
            sheet_of(M, 9, 3, t, 12, 6)
            M.box(30, 47, 3, 9, t, t + 1.8, DARK); M.rod(32, 45, 6, t + 4, 0.8, BRASS); M.cyl(35, 6, t + 1.8, t + 5.4, 1.6, BRASS); M.cyl(43, 6, t + 1.8, t + 5.4, 1.6, BRASS); M.cyl(46.5, 5, t + 3, t + 6, 1.7, mat("K0", "gloss"))
            M.tube([(47, 6, t + 2), (58, 8, t + 4), (70, 9, t + 8), (77, 10, t + 9)], 0.5, mat("B0"), seg=5)
            M.cyl(62, 5, t, t + 4, 2.4, mat("W2", "gloss"))
        elif look == "typewriter":
            sheet_of(M, 8, 3, t, 12, 6)
            K = mat("22202c", "gloss")
            M.box(35, 53, 2, 10, t, t + 3, K, ch=1.4); M.box(36, 52, 6, 10, t + 2, t + 7, K, ch=1.6)
            M.rod(33, 55, 9, t + 8, 1.6, K); M.box(38, 50, 9.4, 10, t + 7, t + 14, PAPER, ch=0.1)
            for r in range(2):
                for i in range(6):
                    M.ball(38 + i * 2.4 + r, 3 + r * 1.6, t + 3.6 + r, 0.75, WHITE, 0.6, 0.5)
            M.cyl(w - 12, 6, t, t + 5, 2.4, mat("R", "gloss"))
            for i in range(3):
                M.tube([(w - 12, 6, t + 4), (w - 14 + i * 2, 7, t + 10)], 0.5, (mat("O3"), mat("B2"), mat("W1"))[i], seg=5)
        elif look == "writing":
            M.cyl(14, 6, t, t + 3.6, 2.6, mat("W0", "gloss")); M.cyl(22, 6, t, t + 3, 2.2, mat("G2", "gloss"))
            for i in range(2):
                M.tube([(14 + i * 8, 6, t + 3), (17 + i * 8, 8, t + 11)], 0.8, WHITE, r1=0.3)
            M.box(w - 22, w - 9, 3, 9, t, t + 3.4, mat("T2", "cloth"), ch=0.3); M.box(w - 16.4, w - 14.8, 2.7, 9.2, t, t + 3.7, mat("R", "cloth"), ch=0.1)
        return M
    return make


def dresser(w, h, wood=OAK, ahw=False):
    M = Model()
    d, tz = 10, h - 34
    M.box(2.5, w - 2.5, 1, d, 2, tz, wood)
    for x in (4, w - 7):
        M.box(x, x + 3, 0.5, 3.5, 0, 3, wood)
    drawers(M, 3.5, w - 3.5, 0, 3, tz - 0.5, wood, 3, 2 if not ahw else 1)
    M.box(1.2, w - 1.2, -1, d + 0.5, tz, tz + 2.4, wood, ch=0.9)
    t = tz + 2.4
    if not ahw:
        M.box(5, w - 5, -1.2, 7, t, t + 0.4, WHITE, ch=0.1)
        for i in range(8):
            M.ball(7.5 + i * 5.9, -1.2, t - 0.6, 1.6, WHITE, 0.4, 1.2)
    cx = w / 2
    for s in (-1, 1):
        M.tube([(cx + s * 15, 7, t), (cx + s * 15.5, 7, t + 10), (cx + s * 14, 7, h - 11 - 2)], 1.2, wood, grain="z")
    mz = t + 9.5
    if ahw:
        M.box(cx - 12.5, cx + 12.5, 6, 8, t + 1, t + 19, wood, ch=1)
        M.box(cx - 10, cx + 10, 5.4, 6.4, t + 3, t + 17, mat("W3", "gloss"), ch=0.2)
    else:
        M.lathe(cx, mz, [(11.5, 5.6), (12.5, 6.4), (12.5, 8)], wood, axis="y", flat=0.42, seg=32)
        M.lathe(cx, mz, [(10, 5), (10, 5.7)], mat("W3", "gloss"), axis="y", flat=0.78, seg=32)
    g = M.oid
    a = np.zeros((h, w, 4), np.uint8)
    yy, xx = np.mgrid[0:h, 0:w]
    k = (xx + yy) % 23
    a[(k > 3) & (k < 7)] = (*kit.C["W5"], 255)
    a[k == 9] = (*kit.C["W5"], 255)
    M.decal(a, 0, 0, lit=False, oid=g)
    if ahw:
        sheet_of(M, w - 17, 3, t, 7, 4)
    else:
        bottle(M, 9, 3, t, "S", 6, 1.5); M.ball(w - 9, 4, t + 1, 2, mat("O2", "metal"))
    return M


def washstand(w, h):
    M = Model()
    d, tz = 9, 25
    M.box(3, w - 3, 1, d, 1.5, tz, OAK)
    panelled(M, 3, w - 3, 0, 2, tz - 1, OAK, 2, knob=True)
    M.box(1.5, w - 1.5, -1, d + 0.5, tz, tz + 2.2, mat("G5", "gloss"), ch=0.8)
    M.box(3, w - 3, d - 0.5, d + 0.6, tz + 2, tz + 11, OAK, ch=0.8)
    M.rod(6, w - 6, d - 1.6, tz + 11, 0.8, BRASS)
    M.box(25, 33, d - 2.8, d - 1, tz + 4, tz + 11.8, WHITE, ch=0.5); M.box(25, 33, d - 3, d - 2.6, tz + 5.5, tz + 7, mat("W2", "cloth"), ch=0.1)
    t = tz + 2.2
    M.lathe(16, 4, [(4, t), (8, t + 3), (9, t + 4), (7.6, t + 3.6), (6, t + 2)], CHINA, flat=0.42, seg=24)
    M.lathe(14, 5, [(2.6, t + 2), (4, t + 5), (2.3, t + 9), (3.2, t + 11)], CHINA, flat=0.42)
    M.tube([(17, 5, t + 9), (20.5, 5, t + 8), (18, 5, t + 5)], 0.7, CHINA)
    return M


# ------------------------------------------------------------------ shelves

def bookcase(curios):
    def make(w, h):
        M = Model()
        wood = WALNUT
        d, H = 7, h - 11
        M.box(2, w - 2, d - 1, d, 2, H, wood._replace(lift=-1.6), ch=0.2)
        for x in (1.5, w - 5.5):
            M.box(x, x + 4, -0.4, d, 0, H, wood, ch=0.8)
        M.box(0.8, w - 0.8, -1.4, d + 0.6, H, H + 3, wood, ch=1)
        M.box(2, w - 2, -0.8, d, H - 3.4, H, wood, ch=0.6)
        M.box(3, w - 3, 0, d, 0, 9, wood, ch=0.4)
        for a, b in ((6.5, w / 2 - 1), (w / 2 + 1, w - 6.5)):
            M.box(a, b, -0.9, 0.4, 2, 7.6, wood, ch=0.7); M.ball((a + b) / 2, -1.4, 4.8, 1, BRASS)
        rows = 4
        gap = (H - 3.4 - 9) / rows
        for r in range(rows):
            z = 9 + r * gap
            M.box(5, w - 5, 0, d, z - 0.2, z + 1.6, wood, ch=0.4)
            if curios and r in (3, 1):
                for i in range(6):
                    x = 10 + i * 9
                    k = (i + r) % 6
                    if k == 0: M.ball(x, 3, z + 5, 3.4, WHITE, 2.6, 3.2, lump=0.08)
                    elif k == 1: M.lathe(x, 3, [(2, z + 1.6), (3.2, z + 5), (1.6, z + 9)], mat("A0", "gloss"))
                    elif k == 2: M.box(x - 3, x + 3, 2, 3, z + 1.6, z + 10, BRASS, ch=0.4); M.box(x - 2, x + 2, 1.6, 2.2, z + 3, z + 8.6, mat("W3"), ch=0.1)
                    elif k == 3: M.ball(x, 3, z + 4, 2.8, mat("L", "gloss"), 2.2, 3.4, lump=0.25)
                    elif k == 4: M.ball(x, 3, z + 5, 2.6, mat("B3"), 2.2, 3.8, lump=0.18)
                    else: M.lathe(x, 3, [(1.6, z + 1.6), (0.7, z + 3), (2.6, z + 6), (2.2, z + 8.6)], BRASS)
            else:
                row_of_books(M, 6.5, w - 6.5, 1, z + 1.6, gap - 4.4, r * 7 + (3 if curios else 1))
        return M
    return make


def shop_shelf(seed):
    def make(w, h):
        M = Model()
        d, H = 8, h - 11
        M.box(2, w - 2, d - 1, d, 1, H, OAK._replace(lift=-2), ch=0.2)
        for x in (1.5, w - 5):
            M.box(x, x + 3.5, -0.4, d, 0, H + 1, OAK, ch=0.7)
        M.box(1, w - 1, -1, d + 0.4, H, H + 2.4, OAK, ch=0.8)
        gap = (H - 4) / 3
        for r in range(3):
            z = 3 + r * gap
            M.box(4, w - 4, -0.6, d, z - 1, z + 1.4, OAK, ch=0.5)
            row_of_goods(M, 6, w - 6, 1.4, z + 1.4, gap - 6, seed + r * 5)
        return M
    return make


def canisters(w, h):
    M = Model()
    H = h - 10
    for x in (1.5, w - 4.5):
        M.box(x, x + 3, 0, 7, 0, H + 2, WALNUT)
    for r in range(2):
        z = 4 + r * (H - 4) / 2
        M.box(3, w - 3, -0.6, 7, z - 2, z, WALNUT)
        for i in range(4):
            x = 12.5 + i * 18.3
            M.lathe(x, 3.4, [(6.4, z), (7.2, z + 1), (7.2, z + 12), (6.4, z + 13)], mat("2c3058", "gloss"), flat=0.42, seg=24)
            M.lathe(x, 3.4, [(7, z + 12.4), (6.6, z + 14.2), (2, z + 15)], IRON, flat=0.42, seg=24)
            M.ball(x, 3.4, z + 15.6, 1.2, IRON)
            M.box(x - 3.4, x + 3.4, -1.4, -0.6, z + 3.4, z + 8.4, mat("T3"), ch=0.2)
            M.box(x - 2, x + 2, -1.6, -1.2, z + 5.4, z + 6.4, mat("B1"), ch=0.05)
    return M


def pack_rack(w, h):
    """The Mountain Shop's rack of packs."""
    M = Model()
    H = h - 9
    for x in (1.5, w - 4.5):
        for y in (0, 6):
            M.box(x, x + 3, y, y + 2, 0, H + 1, OAK, ch=0.6)
    for r, cols in enumerate((("P2", "P1"), ("W2", "W1"), ("A1", "A0"))):
        z = 4 + r * (H - 4) / 3
        M.box(2, w - 2, -0.6, 8, z - 2, z, OAK, ch=0.5)
        for i, c in enumerate(cols):
            x0, x1 = 7 + i * (w / 2 - 5), w / 2 - 1 + i * (w / 2 - 5)
            m = mat(c, "cloth")
            zz = z + (H - 4) / 3 - 9
            M.cushion(x0, x1, 0.5, 7, z, zz, m, sq=0.4)
            M.cushion(x0 + 1, x1 - 1, 0, 7.4, zz - 5, zz + 1.6, m, sq=0.5)
            M.cushion(x0 + 4, x1 - 4, -0.9, 2, z + 2, z + 8, m, sq=0.4)
            for s in (x0 + 5, x1 - 5):
                M.box(s - 0.7, s + 0.7, -1, 0.4, z + 3, zz - 1, mat("K1", "cloth"), ch=0.1)
    M.box(1, w - 1, -0.6, 8.2, H, H + 2, OAK, ch=0.6)
    return M


# ------------------------------------------------------------------- pianos

def keyboard(M, x0, x1, y, z, d=5):
    M.box(x0, x1, y, y + d, z, z + 1.2, mat("N", "gloss"), ch=0.2)
    n = int((x1 - x0) / 2.2)
    for i in range(1, n):
        x = x0 + (x1 - x0) * i / n
        M.box(x - 0.16, x + 0.16, y - 0.05, y + d, z + 0.8, z + 1.3, mat("G2"), ch=0.02)
        if i % 7 not in (3, 0):
            M.box(x - 0.6, x + 0.6, y + d * 0.42, y + d, z + 1, z + 2.2, mat("K0", "gloss"), ch=0.15)


def upright(look):
    def make(w, h):
        M = Model()
        wood = WALNUT
        H = h - 11 - (8 if look == "organ" else 0)
        M.box(2, w - 2, 5, 10, 0, H, wood)
        M.box(3.5, w - 3.5, 4.2, 5.4, 4, 17, wood, ch=0.6)
        M.box(8, w - 8, 3.6, 4.6, 6, 15, wood, ch=0.9)
        M.box(1.2, w - 1.2, 3, 11, H, H + 2.2, wood, ch=0.9)
        # the key bed on its scrolled legs
        for x in (2, w - 6.5):
            M.box(x, x + 4.5, -3, 5, 19, 26, wood, ch=1)
            M.lathe(x + 2.2, -1, [(2, 0), (1.2, 4), (2, 10), (1.3, 15), (2.2, 19)], wood)
        M.box(3, w - 3, -2.4, 6, 18, 21, wood, ch=0.6)
        keyboard(M, 6.5, w - 6.5, -1.6, 21)
        M.box(6, w - 6, 3.4, 5, 21, 26, wood, ch=0.6)
        M.box(8, w - 8, 3, 5.2, 27, H - 2, wood, ch=0.8)
        mz = 28
        M.box(17, w - 17, 1.8, 3.4, mz - 1, mz + 0.4, wood, ch=0.3)
        for s in (-1, 1):
            M.box(w / 2 + s * 6.5 - 6, w / 2 + s * 6.5 + 6, 1.8, 2.4, mz, mz + 9, PAPER, ch=0.2)
            for r in range(3):
                M.box(w / 2 + s * 6.5 - 4.6, w / 2 + s * 6.5 + 4.6, 1.5, 1.9, mz + 1.8 + r * 2.4, mz + 2.3 + r * 2.4, mat("G1"), ch=0.02)
        if look == "parlor":
            for s in (-1, 1):
                x = w / 2 + s * 21
                M.box(x - 7, x + 7, 2.3, 3.2, 31, H - 3, mat("A0", "cloth"), ch=0.4)
                M.tube([(w / 2 + s * 30, 3, 29), (w / 2 + s * 32, 0, 29), (w / 2 + s * 32, 0, 32)], 0.7, BRASS)
                candle(M, w / 2 + s * 32, 0, 32, 5)
        if look == "organ":
            for i in range(6):
                for s in (-1, 1):
                    M.disc(w / 2 + s * (16 + (i % 6) * 2.6), 27, 2, 3.4, 0.95, WHITE, seg=10)
            for i in range(9):
                x = 9 + (w - 18) * i / 8
                M.lathe(x, 8, [(0.8, H + 2), (1.3, H + 4), (0.7, H + 6), (1, H + 8)], OAK, seg=8)
            M.box(4, w - 4, 5.5, 10, H + 8, H + 10, wood, ch=0.7)
            M.plate([(16, H + 9.5), (w / 2, H + 15), (w - 16, H + 9.5)], 6, 8, wood)
            for s in (-1, 1):
                M.box(w / 2 + s * 8 - 6.5, w / 2 + s * 8 + 6.5, 0.6, 4.4, 1, 7, mat("R", "cloth"), ch=0.7)
        else:
            for i in range(2 if look == "upright" else 3):
                M.ball(w / 2 - 4 + i * 4, 1.6, 2, 1.4, BRASS, 2.4, 0.8)
        return M
    return make


def grand(w, h):
    M = Model()
    K = mat("2b2836", "gloss")
    for x, y in ((9, 0), (w - 12, 0), (w / 2, 14)):
        M.lathe(x, y + 1, [(1.4, 0), (2.2, 2), (1.6, 8), (3, 16), (3, 20)], K)
        M.ball(x, y, 1, 1.5, BRASS)
    z = 19
    # the harp-shaped case, seen from the keys, its lid propped
    ring = [(3, -1), (w - 3, -1), (w - 3, 12), (w - 9, 17), (w - 24, 19), (w - 40, 23), (12, 24), (3, 20)]
    n = len(ring)
    v = [(x, y, z) for x, y in ring] + [(x, y, z + 7) for x, y in ring]
    M.add(v, [list(range(n))[::-1], [i + n for i in range(n)]] + [[i, (i + 1) % n, (i + 1) % n + n, i + n] for i in range(n)], K)
    M.box(6, w - 6, 5, 23, z + 6.6, z + 7.4, mat("O1", "metal"), ch=0.2)
    for i in range(24):
        M.box(9 + i * (w - 20) / 24, 9.5 + i * (w - 20) / 24, 6, 22, z + 7, z + 7.8, mat("O3", "metal"), ch=0.05)
    lid = [(4, 0), (w - 4, 0), (w - 4, 14), (w - 14, 24), (w - 34, 29), (14, 27), (4, 18)]
    t0 = 0.22
    v = [(x, 23 + zz * t0, z + 7.5 + zz * 0.55) for x, zz in lid]
    v = [(x, 12 + (zz * 0.35), z + 9 + zz * 0.62) for x, zz in lid]
    v2 = [(a, b + 0.9, c + 0.7) for a, b, c in v]
    n = len(lid)
    M.add(v + v2, [list(range(n)), [i + n for i in range(n)][::-1]] + [[i, (i + 1) % n, (i + 1) % n + n, i + n] for i in range(n)], K)
    M.tube([(w - 20, 8, z + 7), (w - 24, 15, z + 20)], 0.7, BRASS)
    M.box(4, w - 4, -5, 1, z + 1, z + 3, K, ch=0.5)
    for x in (3, w - 7):
        M.box(x, x + 4, -5.4, 1.5, z + 1, z + 7, K, ch=1)
    keyboard(M, 8, w - 8, -4.4, z + 3)
    for s in (-1, 1):
        M.box(w / 2 + s * 6.5 - 6, w / 2 + s * 6.5 + 6, 1.6, 2.2, z + 7, z + 15, PAPER, ch=0.2)
        for r in range(3):
            M.box(w / 2 + s * 6.5 - 4.6, w / 2 + s * 6.5 + 4.6, 1.3, 1.7, z + 8.6 + r * 2, z + 9 + r * 2, mat("G1"), ch=0.02)
    M.box(w / 2 - 6, w / 2 + 6, 1, 3, 3, 4.4, BRASS, ch=0.4)
    for s in (-1, 1):
        M.tube([(w / 2 + s * 4, 2, 4), (w / 2 + s * 4, 2, z)], 0.6, BRASS)
    return M


def pulpit(w, h):
    M = Model()
    M.box(3, w - 3, -1, 10, 0, 4, OAK, ch=1)
    M.box(6, w - 6, 1, 9, 4, 44, OAK, grain="z")
    panelled(M, 6, w - 6, 0, 5, 43, OAK, 1)
    M.box(w / 2 - 1.3, w / 2 + 1.3, -1, 0.6, 13, 34, BRASS, ch=0.4)
    M.box(w / 2 - 6, w / 2 + 6, -1, 0.6, 25, 27.6, BRASS, ch=0.4)
    M.box(3.5, w - 3.5, -1, 10, 43, 46, OAK, ch=1)
    v = [(3, -2, 46), (w - 3, -2, 46), (w - 3, 11, 51), (3, 11, 51)]
    M.add(v + [(x, y, z + 1.8) for x, y, z in v], [[3, 2, 1, 0], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], OAK)
    for s in (0, 1):
        M.sheet(lambda u, vv: (8 + (s + u) * 12, 0 + 9 * vv, 48.8 + 3.2 * vv + 1.3 * math.sin(math.pi * (u if s else 1 - u) * 0.8 + 0.3)), 8, 4, PAPER)
        for i in range(4):
            M.box(9.6 + s * 12, 18.4 + s * 12, 1.6 + i * 1.8, 2 + i * 1.8, 50.6 + i * 0.6, 51.2 + i * 0.6, mat("G3"), ch=0.05)
    M.box(19.4, 20.8, -2.2, 0, 44, 50, mat("R", "cloth"), ch=0.1)
    return M


# ---------------------------------------------------------- hearths and fire

def masonry(M, x0, x1, y, z0, z1, look, hole=None, seed=5, depth=3.0, lift=0.0):
    """A stone face: cut courses, or field stones fitted together. hole
    (x0, x1, top) is left open for the fire."""
    back = [(x0, x1, z0, z1)] if not hole else [(x0, hole[0], z0, z1), (hole[1], x1, z0, z1), (hole[0], hole[1], hole[2] - 3, z1)]
    for a, b, c, e in back:
        M.box(a, b, y + depth - 1, y + depth + 1, c, e, mat("G1" if look != "ahw" else "B3", "stone", lift - 0.4), ch=0.1)
    tones = {"ahw": ["T2", "T1", "T2", "O1", "T3"]}.get(look, ["G3", "G2", "G3", "G4", "G3", "G2"] if look != "rubble" else ["G3", "G2", "G4", "T1", "G3", "T2", "G2", "G4"])
    ch = {"ahw": 17, "rubble": 12.5}.get(look, 11)
    z, r = z0, 0
    while z < z1 - 1:
        hh = min(ch * (0.85 + 0.3 * rnd(r, 9, seed)), z1 - z)
        if z1 - z - hh < 4:
            hh = z1 - z
        x = x0 - rnd(r, 1, seed) * ch * 1.5
        k = 0
        while x < x1:
            ww = ch * ((1.5 + 1.6 * rnd(r, k, seed + 1)) if look != "rubble" else (0.9 + 0.9 * rnd(r, k, seed + 1)))
            a, b = max(x, x0), min(x + ww, x1)
            if x1 - b < 3:
                b = x1
            if hole and z < hole[2] and b > hole[0] and a < hole[1]:
                spans = [(a, min(b, hole[0])), (max(a, hole[1]), b)]
            else:
                spans = [(a, b)]
            for p, q in spans:
                if q - p > 2:
                    c = tones[int(rnd(r, k, seed + 2) * len(tones))]
                    out = rnd(k, r, seed + 3) * 0.9
                    m = mat(c, "stone", lift + (rnd(k, r, seed + 4) - 0.5) * 0.6)
                    if look == "rubble":
                        M.cushion(p + 0.3, q - 0.3, y - 1.5 - out, y + depth + 1, z + 0.3, z + hh - 0.3, m, sq=0.42, seg=20)
                    else:
                        M.box(p + 0.35, q - 0.35, y - out, y + depth, z + 0.35, z + hh - 0.35, m, ch=1.1)
            x += ww
            k += 1
        z += hh
        r += 1


def firebox(M, x0, x1, y, top, art, floor=4):
    """The brick-lined hole a fire burns in, its logs on irons, and the painted
    flames (art: the whole old picture) standing in it."""
    d = 13
    n = 0
    z = floor
    while z < top:
        x = x0 - (n % 2) * 4
        while x < x1:
            M.box(max(x, x0) + 0.2, min(x + 8, x1) - 0.2, y + d, y + d + 2, z + 0.2, z + 3.8, BRICK[int(rnd(n, int(x), 3) * 3)]._replace(lift=-0.4), ch=0.4)
            x += 8
        z += 4
        n += 1
    for x, s in ((x0, 1), (x1, -1)):
        M.box(min(x, x - s * 2), max(x, x - s * 2), y + 2, y + d + 1, floor, top, SOOT, ch=0.1)
    M.box(x0, x1, y, y + d + 1, floor - 3, floor, SOOT, ch=0.1)
    cx = (x0 + x1) / 2
    r = (x1 - x0) * 0.055 + 0.8
    ln = (x1 - x0) * 0.36
    bark = mat("4a2c1e", "wood")
    for yy, zz, s in ((y + 3, floor + 3 + r, 1), (y + 7, floor + 3 + r, 0.9), (y + 5, floor + 3 + r * 2.6, 0.7)):
        M.rod(cx - ln * s, cx + ln * s, yy, zz, r, bark, lump=0.08)
        for q in (-1, 1):
            M.lathe(zz, yy, [(r * 0.8, cx + q * ln * s - 0.3), (r * 0.8, cx + q * ln * s + 0.3)], mat("T2", "wood"), axis="x")
    for x in (cx - ln * 0.75, cx + ln * 0.75):
        M.box(x - 0.8, x + 0.8, y - 0.5, y + 9, floor + 1.4, floor + 3, IRON, ch=0.3)
        M.cyl(x, y, floor, floor + 11, 0.9, IRON)
        M.ball(x, y, floor + 12, 1.6, BRASS)
    if art is not None:
        a = art.copy()
        rr, gg, bb = (a[..., i].astype(int) for i in range(3))
        fire = (rr > 215) & (gg > 100) & (rr - bb > 60) & (gg < 235)
        a[..., 3] = np.where(fire, 255, 0)
        yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
        h = a.shape[0]
        row = h - 1 - (yy)
        a[(xx <= x0 + 1) | (xx >= x1 - 1) | (row > top + y + 4) | (row < floor + 2)] = 0
        M.fire = a
    return M


def hearth(look, name):
    def make(w, h, frame):
        M = Model()
        art = old_art(name)[:, frame * w:(frame + 1) * w]
        ahw = look == "ahw"
        if ahw:
            hx, top = (26, w - 26), h - 66
            lz, d = 14, 10
        elif look == "rubble":
            hx, top, lz, d = (30, w - 30), 53, 6, 7
        elif look == "small":
            hx, top, lz, d = (25, w - 25), 47, 6, 7
        else:
            hx, top, lz, d = (24, w - 24), 50, 6, 7
        H = h - d - 5
        masonry(M, 1 if not ahw else 5, w - 1 if not ahw else w - 5, d, lz, H, {"rubble": "rubble", "ahw": "ahw"}.get(look, "cut"), (hx[0], hx[1], top + 4), seed=len(look))
        # surround: jambs and a shallow arched lintel of paler stone
        for x in (hx[0] - 4, hx[1] - 1):
            M.box(x, x + 5, d - 2.4, d + 4, lz, top, STONE_LIT if not ahw else mat("T3", "stone"), ch=0.9, grain="z")
        n = 7
        for i in range(n):
            a = hx[0] - 5 + (hx[1] - hx[0] + 10) * i / n
            b = hx[0] - 5 + (hx[1] - hx[0] + 10) * (i + 1) / n
            M.box(a + 0.2, b - 0.2, d - 2.8 - (0.7 if i == 3 else 0), d + 4, top - 0.4, top + 7 + (2 if i == 3 else 0), STONE_LIT if not ahw else mat("T3", "stone"), ch=0.9)
        firebox(M, hx[0] + 1, hx[1] - 1, d - 1, top, art, floor=lz - 1)
        # the hearthstone
        M.box(0.5, w - 0.5, -0.5, d + 4, 0, lz - 1 if not ahw else 11, STONE_LIT if not ahw else mat("G4", "stone"), ch=1.4)
        if ahw:
            for x in range(20, w, 22):
                M.box(x, x + 0.8, -0.8, d - 2, 2, 11.2, mat("G1"), ch=0.05)
        # the mantel, on corbels
        mz = {"ahw": h - 50, "rubble": None, "small": 60}.get(look, 60)
        if mz:
            m0, m1 = (1, w - 1) if ahw else (9, w - 9)
            for x in (m0 + 5, m1 - 9):
                M.box(x, x + 4, d - 5, d + 1, mz - 6, mz, WALNUT, ch=1.4)
            M.box(m0, m1, d - 7, d + 1, mz, mz + 4.6, WALNUT, ch=1.1)
            t = mz + 4.6
            for x in (m0 + 10, m1 - 10):
                candle(M, x, d - 3, t, 8)
            cx = w / 2
            if look == "cut":
                M.plate([(cx - 6, t), (cx + 6, t), (cx + 5.6, t + 7), (cx, t + 10.5), (cx - 5.6, t + 7)], d - 4, d - 1, WALNUT)
                M.disc(cx, t + 5.2, d - 4.8, d - 4, 3.6, WHITE)
                M.box(cx - 0.3, cx + 0.3, d - 5.2, d - 4.6, t + 5, t + 8, mat("B0"), ch=0.05); M.box(cx, cx + 2, d - 5.2, d - 4.6, t + 4.9, t + 5.5, mat("B0"), ch=0.05)
            elif look == "small":
                M.box(cx - 6.5, cx + 6.5, d - 3.4, d - 2, t, t + 10, WALNUT, ch=0.7); M.box(cx - 4.6, cx + 4.6, d - 3.8, d - 3, t + 1.8, t + 8.2, mat("G3"), ch=0.1)
                M.ball(cx, d - 3.9, t + 4.6, 2, mat("G1"), 0.3, 2.6)
            else:
                M.box(cx - 10, cx + 10, d - 4, d - 2, t, t + 7, WALNUT, ch=0.7); M.box(cx - 8, cx + 8, d - 4.4, d - 3.6, t + 1.6, t + 5.4, mat("T3"), ch=0.1)
        if ahw:
            for i in range(7):
                x = 22 + i * 3.4
                M.tube([(x, 5, 11), (x, 5, 34)], 0.7, IRON, seg=6)
            M.rod(21, 44, 5, 34, 0.9, IRON)
            for i, x in enumerate((w - 24, w - 18, w - 12)):
                M.tube([(x, 4, 12), (x, 6, 44)], 0.7, IRON, seg=6); M.ball(x, 6, 45, 1.3, BRASS)
            M.cyl(w - 18, 4, 11, 13, 9, IRON, flat=0.45)
        return M
    return make


def forge(w, h, frame):
    M = Model()
    art = old_art("forge")[:, frame * w:(frame + 1) * w]
    masonry(M, 2, w - 2, 0, 0, 36, "cut", seed=9)
    d = 11
    M.box(0.8, w - 0.8, -1.2, d + 3, 36, 40, IRON, ch=0.8)
    M.box(4, w - 4, 1, d + 1, 39, 40.5, SOOT, ch=0.1)
    for i in range(46):
        M.ball(7 + rnd(i, 1, 4) * (w - 14), 2 + rnd(i, 2, 4) * d, 41 + rnd(i, 3, 4), 1.7, mat(("K1", "K0", "K1", "A0")[i % 4] if i % 9 else "A1"), lump=0.2, seg=8)
    M.box(5, w - 5, d + 2, d + 4, 40, 49, SOOT, ch=0.1)
    # the hood, gathering up to its brick flue
    z0, z1 = 47, 66
    q = [(1, -1, z0), (w - 1, -1, z0), (w * 0.67, 4, z1), (w * 0.33, 4, z1), (1, d + 4, z0), (w - 1, d + 4, z0), (w * 0.67, d + 4, z1), (w * 0.33, d + 4, z1)]
    M.add(q, [[0, 1, 2, 3], [4, 0, 3, 7], [1, 5, 6, 2]], IRON)
    M.box(0.4, w - 0.4, -1.8, 0.4, z0 - 1.6, z0 + 1.6, IRON, ch=0.5)
    for i in range(9):
        M.ball(5 + i * (w - 10) / 8, -2, z0, 0.9, STEEL, 0.5, 0.8)
    n = 0
    z = z1 - 1
    while z < h - 9:
        x = w * 0.34 - (n % 2) * 5
        while x < w * 0.66:
            a, b = max(x, w * 0.34), min(x + 10, w * 0.66)
            if b - a > 1:
                M.box(a + 0.3, b - 0.3, 3, 9, z + 0.3, z + 4.7, mat(("A0", "9a4a34", "b0583c")[int(rnd(n, int(x), 2) * 3)], "stone"), ch=0.6)
            x += 10
        M.box(w * 0.345, w * 0.655, 4, 9, z, z + 5, mat("T1", "stone"), ch=0.1)
        z += 5
        n += 1
    a = art.copy()
    rr, gg, bb = (a[..., i].astype(int) for i in range(3))
    yy, _ = np.mgrid[0:h, 0:w]
    a[..., 3] = np.where((rr > 215) & (gg > 100) & (rr - bb > 60) & (yy > 36) & (yy < 62), 255, 0)
    M.fire = a
    return M


def stove(w, h, frame):
    M = Model()
    I = mat("3a3b48", "metal")
    cx = w / 2 + 2
    for s in (-1, 1):
        M.tube([(cx + s * 9, 2, 14), (cx + s * 12.5, 0, 7), (cx + s * 13, 0, 0.8)], 1.8, I)
    M.tube([(cx + 8, 12, 14), (cx + 9, 12, 1)], 1.5, I)
    M.lathe(cx, 7, [(8, 10), (13, 13), (14.6, 20), (14.6, 26), (12.6, 33), (9, 37)], I, flat=0.5, seg=32)
    for z, r in ((13, 13.8), (29, 14.6)):
        M.lathe(cx, 7, [(r, z), (r + 0.8, z + 0.8), (r, z + 1.8)], mat("G2", "metal"), flat=0.62, seg=32)
    M.lathe(cx, 7, [(9, 36), (13.5, 38), (13.5, 40), (6, 42)], I, flat=0.62, seg=32)
    M.cyl(cx, 9, 41, h - 11, 5, I, flat=0.42, seg=20)
    M.lathe(cx, 9, [(5.8, 52), (6.4, 53), (5.8, 54)], I, flat=0.42)
    # the door and its grate
    M.box(cx - 8, cx + 8, -3.4, 0.6, 15, 28, mat("G1", "metal"), ch=1.2)
    M.box(cx - 6, cx + 6, -3.8, -3, 17, 26, mat("A2" if frame else "A1", "glow"), ch=0.1)
    for i in range(5):
        M.box(cx - 5.4 + i * 2.5, cx - 4.4 + i * 2.5, -4.5, -3.6, 16.6, 26.4, I, ch=0.1)
    M.ball(cx + 9, -3.6, 21.5, 1.3, BRASS)
    # the kettle keeps warm on its side shelf
    M.cyl(cx - 15, 7, 36, 37.4, 6, I, flat=0.42)
    M.lathe(cx - 15, 7, [(4.6, 37.4), (5.2, 40), (3, 44), (1, 45.4)], mat("W2", "gloss"), flat=0.42)
    M.tube([(cx - 19, 7, 41), (cx - 22.5, 7, 45)], 0.9, mat("W2", "gloss"))
    M.tube([(cx - 19, 7, 43), (cx - 17, 7, 49.4), (cx - 13, 7, 49.4), (cx - 11, 7, 43)], 0.6, I, seg=6)
    return M


STRIPS = {
    "hearth": hearth("cut", "hearth"), "hearth_small": hearth("small", "hearth_small"),
    "hearth_lodge": hearth("rubble", "hearth_lodge"), "hearth_ahw_great": hearth("ahw", "hearth_ahw_great"),
    "forge": forge, "stove": stove, "shop_stove": stove, "store_stove": stove,
}

CASEWORK = {
    "counter": counter("default"), **{"counter_" + k: counter(k) for k in ("grill", "market", "serving", "snacks", "ahw_desk")},
    "shop_counter": counter("shop"), "store_counter": counter("store"),
    "case": case("museum"), "case_books": case("books"), "case_cones": case("cones"), "case_icecream": case("icecream"), "glass_case": glass_case,
    "desk": desk("papers"), **{"desk_" + k: desk(k) for k in ("lamp", "telegraph", "typewriter", "writing", "ahw_lamp")},
    "dresser_mirror": dresser, "dresser_ahw_mirror": lambda w, h: dresser(w, h, WALNUT, True), "washstand": washstand,
    "bookcase": bookcase(False), "bookcase_curios": bookcase(True), "shelf": shop_shelf(3), "store_shelf": shop_shelf(11), "canisters": canisters,
    "curry/pack_rack": pack_rack,
    "piano": upright("upright"), "piano_organ": upright("organ"), "piano_parlor": upright("parlor"), "piano_ahw_grand": grand, "pulpit": pulpit,
}
