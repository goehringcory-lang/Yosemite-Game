"""Ruins, miners' works and stonework as solid things: what is left of the
Mountain House and the Great Sierra Mine, the log cabins, Sunrise's bath
house and stair, the outdoor stages. Same places as the painters'
(buildings32/structures.py and landmarks.py) had them."""
from __future__ import annotations

import math

import numpy as np

import parts as P
import kit as T
import shapes
from own import grass, log, rubble
from parts import h2, rnd

INK = T.INK


def flat(cv, x, y, w, h, p, c, run=1.4, thick=3.0, back=0.0) -> None:
    """Something you see the top of: row y + h is its near edge, at p."""
    x0, x1 = x + 0.4, x + w - 0.4
    cv.sheet([(x0, y + 0.3, p - h * run + back), (x1, y + 0.3, p - h * run + back), (x1, y + h - 0.4, p), (x0, y + h - 0.4, p)], c, thick=thick)
    cv.sheet([(x0, y - 0.5, p - h * run + 2.6), (x1, y - 0.5, p - h * run + 2.6), (x1, y + h, p + 2.4), (x0, y + h, p + 2.4)],
             ("snow", 2.5), thick=2, snow=True)
    cv.cover(x, y, w, h, p)


def flags(cv, x, y, w, h, p, seed, size=15, tone=3.0, lichen=0.0, rows=1) -> None:
    """Flat stones laid side by side, seen from above."""
    for j in range(rows):
        xx, i, yy, hh = x, 0, y + h * j / rows, h / rows
        cv.sheet([(x, yy, p - hh * 1.4 - 1.5), (x + w, yy, p - hh * 1.4 - 1.5), (x + w, yy + hh, p - 1.5), (x, yy + hh, p - 1.5)], ("stone", 0.4), thick=4)
        while xx < x + w:
            bw = min(size * 0.7 + h2(i, j, seed) * size * 0.7, x + w - xx)
            if x + w - xx - bw < size * 0.4:
                bw = x + w - xx
            t = tone + rnd(i, j, seed + 3, 0.55)
            flat(cv, xx, yy, bw - 0.7, hh - (0.7 if rows > 1 else 0), p + rnd(i, j, seed + 5, 0.5), ("stone", t))
            if h2(i, j, seed + 7) < 0.5:
                cv.mark(xx + 2 + h2(i, j, seed + 8) * max(1, bw - 7), yy + 1 + h2(i, j, seed + 9) * max(0, hh - 3), 3, 1, -0.7)
            if h2(i, j, seed + 11) < lichen:
                q = xx + 1 + h2(i, j, seed + 12) * max(1, bw - 6)
                cv.lump(q + 2.5, yy + 1.4, p - hh * 0.9, 3, 1.4, ("leaf", 1.9), deep=2, n=7)
            xx += bw
            i += 1


def broken(cv, outline, bottom, seed, course=8, p=2.0) -> None:
    """A fallen wall: whole blocks up to about the height `outline(x)` gives."""
    x0, x1 = outline[0][0], outline[-1][0]

    def top(x):
        for (ax, ay), (bx, by) in zip(outline, outline[1:]):
            if ax <= x <= bx:
                return ay + (by - ay) * (x - ax) / max(bx - ax, 1)
        return bottom
    yy, j = bottom, 0
    while yy > min(q[1] for q in outline):
        rh = course + round(rnd(j, 71, seed, 1.6))
        xx, i = x0 - int(h2(j, 3, seed) * 7), 0
        while xx < x1:
            bw = 9 + int(h2(i, j, seed) * 9)
            a, b = max(xx, x0), min(xx + bw, x1)
            if b - a > 2:
                t = max(yy - rh, min(top(a + 0.5), top(b - 0.5)) + 1, top((a + b) / 2) - 1.5)
                if yy - t > 3:
                    n = h2(i, j, seed + 5)
                    tone = 3.2 + (-0.9 if n < 0.1 else -0.45 if n < 0.3 else 0 if n < 0.72 else 0.45)
                    r = "shake" if h2(i, j, seed + 41) < 0.08 else "stone"
                    cv.block(a, t, b - a - 0.8, yy - t - 0.8, p + h2(i, j, seed + 6) * 1.6, (r, tone - (0.4 if r == "shake" else 0)),
                             deep=8, cut=1.0, tilt=(rnd(i, j, seed + 8, 0.9), rnd(i, j, seed + 9, 0.8)))
                    cv.sheet([(a, yy - rh, p - 1.5), (b, yy - rh, p - 1.5), (b, yy, p - 1.5), (a, yy, p - 1.5)], ("stone", 0.9), thick=4) \
                        if t <= yy - rh else None
                    if b - a > 7 and n > 0.35:
                        cv.mark(a + 2 + h2(i, j, seed + 11) * (b - a - 6), t + 2 + h2(i, j, seed + 13) * max(0, yy - t - 5), 3, 1, -0.7)
                    if t > yy - rh or top((a + b) / 2) > yy - rh * 1.8:    # the top of what still stands
                        cv.block(a, t - 1.5, b - a - 0.8, 2.6, p + 2, ("snow", 2.8), deep=8, cut=0.8, snow=True)
            xx += bw
            i += 1
        yy -= rh
        j += 1


def opening(cv, x, y, w, h, p) -> None:
    """A hole with the dark behind it."""
    cv.block(x, y, w, h, p, ("bark", 0), deep=1, cut=0)
    cv.block(x, y + h - 4, w, 4, p + 0.2, ("bark", 1), deep=1, cut=0)


# ------------------------------------------------------------- the miners
def log_cabin(cv, seed, roofless) -> None:
    W, B, rows, d, door = cv.W, cv.H - 2, 7, 8, 56
    cv.block(3, B - (rows if not roofless else 4) * d + 2, W - 6, (rows if not roofless else 4) * d - 2, -2.2, ("bark", 0.8), deep=2, cut=0)
    for j in range(rows):
        y = B - (j + 1) * d
        x1 = (W - 2, W - 2, W - 2, W - 2, 70, 58, 30)[j] if roofless else W - 2
        ramp = "wood" if (j + seed) % 3 else "shake"
        r = d / 2 + rnd(j, 1, seed, 0.3)
        cv.rod(3, y + d / 2, x1, y + d / 2, r, 0, (ramp, 2.4 + rnd(j, 2, seed, 0.4)), r1=r - 0.5, n=16)
        for k in range(5):
            cv.mark(8 + h2(k, j, seed) * (x1 - 24), y + 1.5 + h2(k, j, seed + 1) * 4, 5 + h2(k, j, seed + 2) * 9, 1, -0.8)
        for on, ex in ((True, 6), (x1 == W - 2, W - 7)):
            if on:
                q = 6 + (j % 2) * 1.2
                for rr, t, o in ((r - 0.2, 3.1, 0), (r * 0.6, 2.4, 0.3), (r * 0.28, 3.2, 0.5)):
                    cv.disc(ex, y + d / 2, rr, q + o, (ramp, t), deep=8 if not o else 1, n=14 if not o else 9)
    opening(cv, door, B - 31, 18, 31, 4.4)
    for x in (door - 2, door + 16):
        cv.block(x, B - 31, 4, 31, 6.4, ("wood", 2.5), deep=4, cut=0.9)
        cv.mark(x + 1, B - 24, 1, 9, -0.7)
    cv.block(door - 4, B - 35, 26, 5, 7.2, ("wood", 2.8), deep=5, cut=1)
    if roofless:                                        # rafters that came down
        for i, (x, y, n) in enumerate(((10, 25, 46), (26, 17, 40), (44, 13, 30))):
            cv.rod(x, y, x + n, y + 8 + i, 2.1, 5 + i * 2.5, ("shake", 2.4 + (i % 2) * 0.4), r1=1.8, n=8)
            cv.disc(x + n, y + 8 + i, 1.7, 6 + i * 2.5, ("shake", 3), deep=1, n=8)
    else:
        top = B - rows * d
        plane = P.Plane(4, W - 14, 4, top + 2, 15, 9)
        P.slab(cv, plane, "bark")
        P.shingles(cv, plane, "shake", seed, course=6, tile=6, lift=1.9)
        for i in range(5):                              # a few shakes gone
            hx, hy = 24 + h2(i, 1, seed) * 46, 8 + int(h2(i, 2, seed) * 3) * 6
            if hy < top - 5:
                cv.block(hx, hy, 5, 5, plane.at(hy) + 5.6, ("bark", 0.2), deep=1, cut=0)
        P.ridge_cap(cv, plane, "shake", seed, 12)
        P.blanket(cv, plane, seed)
    for x in (6, 24, W - 30, W - 12):
        grass(cv, x, cv.H - 1)


def mine_shaft(cv, seed) -> None:
    W, B = cv.W, cv.H - 1
    heap = [(48, 0), (62, 30), (74, 37), (86, 28), (101, 0)]
    for i in range(230):                                # the tailings, dumped loose
        u, v = h2(i, 1, seed), h2(i, 2, seed)
        x = 50 + u * 50
        for (ax, ah), (bx, bh) in zip(heap, heap[1:]):
            if ax <= x <= bx:
                hi = ah + (bh - ah) * (x - ax) / (bx - ax)
        y = B - 1 - v * max(hi - 2, 0)
        k = i % 7
        c = ("stone", 2.7) if k == 0 else ("cedar", 1.6 + h2(i, 3, seed) * 1.1)
        r = 2.4 + h2(i, 4, seed) * 2.2
        cv.lump(x, min(y, B - r * 0.7), 8 - v * 16, r * 1.15, r * 0.8, c, deep=r, n=6)
    opening(cv, 12, 34, 42, B - 38, 2)
    for x in (8, 52):                                   # the collar's timbers
        cv.block(x, 31, 6, B - 31, 7, ("wood", 2.4), deep=7, cut=1)
        cv.mark(x + 2, 38, 1, 10, -0.8)
    cv.p = 8
    log(cv, 5, 26, 56, "shake", 9, seed=seed)
    log(cv, 7, B - 7, 52, "wood", 7, seed=seed + 1)
    cv.p = 0
    for x in (5.5, 60.5):                               # the headframe
        cv.rod(x, B - 3, x, 5, 2.4, 14, ("shake", 2.3), n=10)
    cv.rod(9, 14, 25, 28, 1.2, 14, ("shake", 1.9), n=6)
    cv.rod(57, 14, 41, 28, 1.2, 14, ("shake", 1.9), n=6)
    cv.p = 15
    log(cv, 1, 6, 64, "shake", 8, seed=seed + 2)
    cv.p = 0
    for r, t, o in ((7, 2.2, 0), (5, 1.2, 0.4), (2, 2.8, 1.4)):       # the sheave
        cv.disc(33, 18, r, 22 + o, ("iron", t), deep=4 if not o else 1, n=16)
    cv.rod(33.5, 24, 33.5, B - 14, 0.9, 17, ("khaki", 3), n=6)
    cv.block(5, 5, 56, 3, 22, ("snow", 2.6), deep=8, cut=1, snow=True)


def great_sierra_cabin(cv, seed) -> None:
    """The mine company's stone cabin: one gable still up, the walls open."""
    B = cv.H - 8
    broken(cv, [(4, 30), (28, 2), (32, 2), (58, 30), (64, 38), (84, 38), (90, 34), (104, 34), (110, 39), (134, 40)], B, seed)
    opening(cv, 43, B - 35, 18, 35, 4.6)
    cv.block(39, B - 40, 26, 6, 7, ("shake", 2.6), deep=8, cut=1)       # the lintel
    cv.mark(44, B - 38, 12, 1, -0.8)
    opening(cv, 83, B - 29, 21, 16, 4.6)
    cv.block(80, B - 13, 28, 5, 7, ("stone", 3.6), deep=6, cut=1)
    opening(cv, 18, 25, 8, 10, 4.6)
    rubble(cv, 2, B - 3, 42, 9, seed, 11)
    rubble(cv, 64, B - 3, 72, 9, seed + 1, 17)
    for x in (30, 70, 124):
        grass(cv, x, cv.H - 2)


# ------------------------------------------------------------ Soda Springs
def soda_springs(cv, seed) -> None:
    W, B = cv.W, cv.H - 2
    cv.block(7, 16, W - 14, B - 22, -3, ("cedar", 2), deep=2, cut=0)     # the stained crust, in terraces
    for i in range(110):
        x, y = 12 + h2(i, 1, seed) * (W - 26), 22 + h2(i, 2, seed) * (B - 36)
        c = (("cedar", 2.5), ("cedar", 1.4), ("red", 2.4), ("gold", 1.2))[i % 4]
        cv.lump(x, y, -3, 3 + h2(i, 3, seed) * 5, 1.2 + h2(i, 4, seed) * 1.3, c, deep=1.0, n=7)
    for cx, cy, rx, ry in ((34, 34, 14, 8), (74, 48, 10, 6), (88, 30, 6, 4), (50, 56, 6, 3)):
        n = max(12, int(rx * 2))
        for k in range(n):                              # the rim the iron built
            a = 2 * math.pi * k / n
            cv.lump(cx + 0.5 + (rx + 1) * math.cos(a), cy + 0.5 + (ry + 1) * math.sin(a), -2.4, 2.1, 1.5, ("gold", 1.5 + rnd(k, 1, cx, 0.4)), deep=2, n=6)
        old, cv.raise_by = cv.raise_by, 0.1
        cv.cover(cx - rx, cy - ry, rx * 2 + 1, ry * 2 + 1, -1.6)
        for y in range(-ry, ry + 1):
            half = int(rx * math.sqrt(max(0, 1 - (y / (ry + 0.3)) ** 2)))
            cv.R(cx - half, cy + y, half * 2 + 1, 1, ("glass", 1 if y < -ry * 0.35 else 2))
            if y >= -ry * 0.35 and half > 4:
                cv.R(cx - half + 3, cy + y, max(1, half - 2), 1, ("glass", 3)) if y < ry * 0.5 else None
        for k in range(3):
            cv.R(cx - rx // 2 + k * rx // 2, cy - 1 + (k % 2) * 3, 2, 1, ("glass", 4))
        cv.raise_by = old
    for y in (3, 11):
        cv.p = 4
        log(cv, 1, y, W - 2, "wood", 9, seed=seed + y)
    for x in (7, W - 7):
        cv.rod(x, 19, x, B - 6, 3, 3, ("wood", 2.3), n=10)
    cv.p = 9
    log(cv, 1, B - 10, W - 2, "wood", 10, seed=seed + 5)
    cv.p = 0
    cv.block(2, 2, W - 4, 3, 12, ("snow", 2.6), deep=8, cut=1, snow=True)


# ------------------------------------------------------------ Sunrise
def panel_door(cv, x, y, w, h, c, p) -> None:
    cv.block(x, y, w, h, p, (c, 2.1), deep=2, cut=0.6)
    for yy, hh in ((y + 4, h * 0.36), (y + h * 0.36 + 8, h * 0.46)):
        cv.block(x + 2, yy, w - 4, hh, p + 0.1, (c, 0.8), deep=1, cut=0)
        cv.block(x + 3, yy + 1, w - 6, hh - 2, p + 0.8, (c, 2.2), deep=1, cut=0.6)


def bath_house(cv, seed) -> None:
    B = cv.H - 2
    P._masonry(cv, 42, 104, 84, B - 104, seed, "stone", course=9, light=1, grain=(10, 8), deep=8)
    for i, x in enumerate(range(46, 124, 6)):           # board and batten
        w = min(6, 124 - x)
        cv.block(x, 42, w - 0.4, 61, rnd(i, 1, seed, 0.3), ("shake", 2.1 + rnd(i, 2, seed, 0.4)), deep=2, cut=0.4)
        cv.block(x - 0.9, 42, 1.8, 61, 1.5, ("shake", 2.5), deep=2, cut=0.4) if i else None
        cv.mark(x + 2, 50 + h2(i, 3, seed) * 38, 1, 7, -0.6)
    cv.block(40, 101, 88, 5, 6, ("wood", 2.7), deep=8, cut=0.9)
    cv.block(57, 58, 32, 44, 2, ("ink", 0), deep=1, cut=0)
    cv.block(56, 56, 34, 4, 6, ("wood", 2.7), deep=5, cut=0.8)
    for x in (56, 87):
        cv.block(x, 59, 3, 43, 5, ("wood", 2.4), deep=4, cut=0.7)
    for x in (60, 74):
        panel_door(cv, x, 61, 12, 40, "navy", 3)
    for x in (70, 75.4):
        cv.lump(x, 83, 4.4, 1.1, 1.1, ("gold", 2.6))
    for x in (94, 110):
        P.pane(cv, x // 2, 31, 5, 7, "honey", True)
    plane = P.Plane(40, 128, 4, 42, 6, 11)
    P.slab(cv, plane, "tin")
    P.tin(cv, plane, "tin", seed)
    P.ridge_cap(cv, plane, "tin", seed, 40)
    P.blanket(cv, plane, seed)
    q = plane.at(28) + 5                                # the solar panel
    cv.sheet([(100, 11, plane.at(11) + 6), (118, 11, plane.at(11) + 6), (118, 28, q), (100, 28, q)], ("iron", 2.4), thick=2)
    cv.cover(100, 11, 18, 17, q)
    for i in range(3):
        for j in range(3):
            y = 12 + j * 5.2
            cv.sheet([(101.4 + i * 5.4, y, plane.at(y) + 6.3), (105.8 + i * 5.4, y, plane.at(y) + 6.3),
                      (105.8 + i * 5.4, y + 4.4, plane.at(y + 4.4) + 6), (101.4 + i * 5.4, y + 4.4, plane.at(y + 4.4) + 6)], ("navy", 1.1), thick=0.4)
    cv.rod(4, 41, 4, B - 1, 2, 4, ("iron", 2.4), n=12)
    for y in range(52, B - 4, 24):
        cv.rod(4, y, 4, y + 3, 2.8, 4, ("iron", 2), n=12)
    for i in reversed(range(7)):                        # stone treads, climbing east
        y, x = B - 10 - i * 8, 10 + i * 5
        p = 26 - i * 1.5
        flat(cv, x, y, 28, 4.6, p, ("stone", 3.2 + rnd(i, 1, seed, 0.3)), run=1.6)
        cv.block(x, y + 4.4, 28, 6.6 if i == 0 else 4.2, p - 0.6, ("stone", 2.6 + rnd(i, 2, seed, 0.4)), deep=16, cut=0.7)
        cv.mark(x + 4 + h2(i, 4, seed) * 14, y + 2, 4, 1, -0.7)


def retaining_wall(cv, seed) -> None:
    W, H = cv.W, cv.H - 1
    P._masonry(cv, 0, 6, W, H - 6, seed, "stone", course=10, light=1, grain=(11, 10), deep=6)
    flags(cv, 0, 1, W, 6, 5, seed + 2, size=20, tone=3.1, lichen=0.12)
    for i in range(9):
        grass(cv, 3 + i * 14 + int(h2(i, 4, seed) * 6), H)


def stone_stair(cv, seed) -> None:
    W, B = cv.W, cv.H - 2
    n, rise = 8, (B - 2) // 8
    for i in range(n):
        y = 2 + i * rise
        inset = 4 if i < 2 else 2 if i < 5 else 0
        x, w = 2 + inset, W - 4 - inset * 2
        p = 4 + i * 5
        at, k = 0.0, 0
        for cut in sorted((w / 3 + rnd(i, 1, seed, 5), 2 * w / 3 + rnd(i, 2, seed, 5), w)):
            t = 3.5 + rnd(i, k, seed + 3, 0.3)
            flat(cv, x + at, y, cut - at, 5.4, p + rnd(i, k, seed + 5, 0.4), ("stone", t))
            cv.block(x + at, y + 5.2, cut - at - 0.7, rise - 5.2, p - 0.8, ("stone", 1.5 + rnd(i, k, seed + 4, 0.25)), deep=8, cut=0.7)
            cv.mark(x + at + 2 + h2(i, k, seed + 6) * max(1, cut - at - 7), y + 2 + k % 2, 3, 1, -0.7)
            at = cut
            k += 1
        cv.mark(x, y + rise - 1, w, 1, -1.2)            # the dark under each lip


def spring_box(cv, seed) -> None:
    B = cv.H - 3
    P._masonry(cv, 2, 12, 32, B - 12, seed, "stone", course=8, light=1, grain=(8, 6), deep=10)
    for i in range(4):
        flat(cv, 1.5 + i * 8.3, 3, 8.2, 6, 8, ("wood", 2.2 + rnd(i, 1, seed, 0.4)), run=1.6)
        cv.block(1.5 + i * 8.3, 8.6, 7.8, 3.4, 8, ("wood", 2.0 + rnd(i, 1, seed, 0.4)), deep=9, cut=0.6)
    cv.rod(15, 7, 21, 7, 0.9, 7, ("iron", 2.4), n=6)
    cv.rod(33, 21, 42, 21, 1.5, 5, ("iron", 2.6), n=10)
    cv.lump(40, B - 1, 6, 7, 2.6, ("glass", 1.6), deep=5)
    cv.rod(41.5, 22, 41.5, B - 2, 0.9, 6, ("glass", 3), n=6)
    cv.lump(41.5, B - 1.4, 9, 3, 1.1, ("glass", 3), deep=2)
    grass(cv, 2, cv.H - 1)


# ------------------------------------------------------- Glacier Point
def amphi_stage(cv, seed) -> None:
    W, B = cv.W, cv.H - 2
    P._masonry(cv, 2, 24, W - 4, B - 24, seed, "stone", course=8, light=1, grain=(10, 8), deep=8)
    flags(cv, 2, 2, W - 4, 22, 6, seed, size=22, tone=3.0, rows=2)
    p = 14                                              # the lectern
    cv.block(39, 22, 10, 21, p, ("wood", 2.3), deep=8, cut=0.9)
    cv.block(41, 25, 6, 15, p + 0.6, ("wood", 1.8), deep=1, cut=0.6)
    cv.block(37, 41, 14, 3, p + 1.5, ("wood", 2.6), deep=10, cut=0.7)
    flat(cv, 35.5, 14, 17, 6, p + 3, ("honey", 2.6), run=1.2)
    cv.block(35.5, 19.6, 17, 2.4, p + 3, ("honey", 2.4), deep=4, cut=0.6)


def amphi_bench(cv, seed) -> None:
    W, B = cv.W, cv.H - 1
    for x in (6, W - 14):
        cv.block(x, 9, 8, B - 9, 3, ("stone", 2.6), deep=6, cut=1.2, tilt=(0.6, 0.4))
    r = 4.6
    cv.rod(2, 6, W - 2, 6, r, 3, ("honey", 2.3), n=18)
    for k in range(4):
        cv.mark(8 + h2(k, 1, seed) * (W - 26), 3 + h2(k, 2, seed) * 5, 6 + h2(k, 3, seed) * 7, 1, -0.8)
    cv.block(3, 1.2, W - 6, 2, 5, ("honey", 2.9), deep=6, cut=0.6)      # the hewn seat
    cv.block(2, -0.2, W - 4, 2.4, 6, ("snow", 2.6), deep=7, cut=0.8, snow=True)


# --------------------------------------------------------- Mountain House
def ruin_wall(cv, x, y, w, h, seed, gaps=()) -> None:
    """A broken granite footing: its sunlit top and a low south face."""
    top = max(3, h - 6)
    old, cv.p = cv.p, 5.0
    cv.cover(x, y, w, h, 5)
    P._masonry(cv, x, y + top, w, h - top, seed, "stone", course=7, light=1, grain=(7, 9), deep=5)
    flags(cv, x, y, w, top, 7, seed, size=12 if w > 20 else w, tone=3.0, lichen=0.16)
    cv.p = old


def ruin_stone(cv, x, y, r, seed) -> None:
    cv.lump(x, y - r * 0.2, 5, r * 1.3, r * 0.8, ("stone", 3), deep=r, n=7)


def hearth(cv, x, y, seed) -> None:
    old, cv.p = cv.p, 5.0
    P._masonry(cv, x + 3, y + 6, 28, 18, seed, "stone", course=8, light=1, deep=8)
    opening(cv, x + 11, y + 11, 13, 13, 8.6)
    cv.block(x + 9, y + 9, 17, 3, 9.4, ("stone", 2.7), deep=4, cut=0.8)
    for k in range(3):
        cv.block(x + 13 + k * 3.4, y + 20, 1.4, 4, 9.6, ("iron", 1.8), deep=1, cut=0.3)
    flat(cv, x, y, 34, 5, 11, ("stone", 3.2))
    cv.block(x, y + 4.8, 34, 2.6, 11, ("stone", 2.8), deep=6, cut=0.7)
    cv.p = old


def hotel_ruin(cv, seed) -> None:
    W, H = cv.W, cv.H
    cv.R(4, 6, W - 8, H - 18, ("khaki", 1))             # old duff and gravel
    for i in range(520):
        x, y = 6 + int(h2(i, 1, seed) * (W - 16)), 8 + int(h2(i, 2, seed) * (H - 24))
        cv.R(x, y, 2 + i % 3, 1, ("khaki", 2 if i % 4 else 0))
    for i in range(110):
        x, y = 8 + h2(i, 6, seed) * (W - 20), 12 + h2(i, 7, seed) * (H - 32)
        cv.lump(x, y, 1, 1.5 + h2(i, 8, seed) * 1.5, 1.1 + h2(i, 9, seed) * 0.7, ("shake" if i % 3 else "stone", 2.6), deep=1.4, n=6)
    for i in range(24):
        x, y = 12 + int(h2(i, 3, seed) * (W - 34)), 18 + int(h2(i, 4, seed) * (H - 36))
        for k in range(1 + i % 3):
            P.tuft(cv, x + k * 5, y + (k % 2) * 3, 2, seed + i + k, 7)
    ruin_wall(cv, 3, 3, W - 24, 13, seed + 1)
    ruin_wall(cv, W - 22, 7, 19, 9, seed + 2)
    for k, y in enumerate(range(16, H - 24, 9)):
        ruin_wall(cv, 3 + (k % 3 == 1), y, 11, 8, seed + 3 + k)
        if k != 4:
            ruin_wall(cv, W - 15, y, 11, 8, seed + 20 + k)
    for k, y in enumerate((16, 25, 34, 43)):
        ruin_wall(cv, 87, y, 8, 8, seed + 30 + k)
    for y in (16, 25, 34):
        ruin_wall(cv, 168, y, 8, 8, seed + y)
    ruin_wall(cv, 95, 42, 24, 11, seed + 40)
    ruin_wall(cv, 137, 42, 31, 11, seed + 41)
    for x, wd, k in ((3, 45, 0), (62, 27, 1), (90, 66, 2), (158, 42, 3), (203, 42, 4)):
        ruin_wall(cv, x, H - 23 + (k % 2), wd, 15, seed + 50 + k)
    hearth(cv, 195, 20, seed + 60)
    for i in range(3):                                  # the front step
        y = H - 9 + i * 3
        flat(cv, 103 - i * 4, y, 44 + i * 8, 2.2, 14 + i * 5, ("stone", 3.2 + rnd(i, 1, seed, 0.3)))
        cv.block(103 - i * 4, y + 2, 44 + i * 8, 1, 14 + i * 5, ("stone", 1.6), deep=5, cut=0.2)
    for i, (x, y, r) in enumerate(((52, H - 12, 6), (232, 52, 5), (60, 26, 4), (120, 30, 3))):
        ruin_stone(cv, x, y, r, seed + i)


# ============================================= Camp Curry's amphitheater
def curtain(cv, x, y, w, h, p) -> None:
    """Heavy red cloth in folds, with a gold band at its top."""
    cv.cloth(x, x + w, y, y + h, lambda X, Y: p + np.sin((X - x) * 2 * math.pi / 5.0) * 1.5, ("crimson", 1.9), step=0.8)
    cv.block(x, y - 0.5, w, 2, p + 2, ("gold", 2.2), deep=2, cut=0.5)



def amphitheater(cv, seed) -> None:
    W, mid, ground = cv.W, cv.W // 2, cv.H - 2
    cv.block(31, 1, W - 62, 42, 0, ("ink", 0), deep=3, cut=0)
    P.boards(cv, 16, 9, (W - 64) // 2, 17, "wood", seed)            # the stage house
    cv.block(mid - 26, 20, 52, 18, 3, ("wood", 1.4), deep=3, cut=0.8)
    cv.cloth(mid - 24, mid + 24, 21.5, 36.5, lambda X, Y: 4 + np.sin(X * 0.13) * 0.4, ("cream", 3.2), step=1.5)
    for x0 in (34, W - 54):
        curtain(cv, x0, 18, 20, 26, 5)
    cv.block(31, 1, W - 62, 16, 9, ("green", 1.6), deep=10, cut=1)
    cv.block(30, 0, W - 60, 2.6, 10.5, ("green", 2.6), deep=12, cut=0.7)
    cv.block(30, 15, W - 60, 2.2, 10.5, ("green", 2.2), deep=4, cut=0.6)
    cv.block(30, -1, W - 60, 3, 11, ("snow", 2.7), deep=12, cut=0.8, snow=True)
    text = "CAMP CURRY"
    P.letters(cv, (cv.w - T.text_width(text)) // 2, 2, text, ("cream", 4))
    flat(cv, 25, 43, W - 50, 5, 16, ("honey", 2.6))                 # the stage's lip
    x, k = 25, 0
    while x < W - 25:
        w = min(8, W - 25 - x)
        cv.block(x, 48, w - 0.6, 6.4, 16 + rnd(k, 1, seed, 0.3), ("honey", 1.7 + rnd(k, 2, seed, 0.4)), deep=12, cut=0.6)
        x += w
        k += 1
    old = cv.p
    for row in range(5):                                # log benches on their terraces
        y, cv.p = 56 + row * 14, 18.0 + row * 5
        for x0, x1 in ((6, mid - 7), (mid + 8, W - 6)):
            cv.cover(x0 - 5, y - 2, x1 - x0 + 10, 14, cv.p)
            P._masonry(cv, x0 - 5, y - 2, x1 - x0 + 10, 14, seed + row, "stone", course=7, deep=6)
            cv.rod(x0, y + 3, x1, y + 3, 3.4, cv.p + 5, ("honey", 2.2), n=16)
            cv.block(x0 + 1, y - 0.6, x1 - x0 - 2, 2, cv.p + 7.6, ("honey", 2.8), deep=6, cut=0.5)
            cv.block(x0, y - 2, x1 - x0, 2.4, cv.p + 8.5, ("snow", 2.7), deep=7, cut=0.8, snow=True)
            for i in range((x1 - x0) // 14):
                cv.mark(x0 + 3 + i * 14 + h2(i, row, seed) * 6, y + 2 + i % 3, 6, 1, -0.8)
    for i, y in enumerate(range(55, ground, 7)):        # the aisle's steps
        p = 27 + i * 2.8
        flat(cv, mid - 6, y, 12, 5, p, ("stone", 3.2 + rnd(i, 3, seed, 0.3)))
        cv.block(mid - 6, y + 4.8, 12, min(2.4, ground - y - 4.8), p, ("stone", 2), deep=4, cut=0.4)
    cv.p = old


for _n in ("log_cabin_0", "log_cabin_1"):
    shapes.OWN["tioga/" + _n] = lambda cv, seed, r=_n.endswith("0"): log_cabin(cv, seed, r)
shapes.OWN.update({
    "tioga/mine_shaft": mine_shaft,
    "tioga/great_sierra_cabin": great_sierra_cabin,
    "tuolumne/soda_springs": soda_springs,
    "tuolumne/sunrise_bath_house": bath_house,
    "tuolumne/sunrise_retaining_wall": retaining_wall,
    "tuolumne/sunrise_stone_stair": stone_stair,
    "tuolumne/sunrise_spring_box": spring_box,
    "glacier/amphi_stage": amphi_stage,
    "glacier/amphi_bench": amphi_bench,
    "glacier/hotel_ruin": hotel_ruin,
    "curry/amphitheater": amphitheater,
})
