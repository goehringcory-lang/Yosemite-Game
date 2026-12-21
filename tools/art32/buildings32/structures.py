#!/usr/bin/env python3
"""The high country's odd structures at full size: ruins, the miners' log
cabins and shaft, dome tents, the Soda Springs enclosure, Sunrise's bath
house, the Glacier Point amphitheater and the Badger Pass lift pieces.

Each keeps its picture's size and footprint, so scenes need no change.

  python3 tools/art32/buildings32/structures.py [--out DIR] [name ...]
"""
from __future__ import annotations

import argparse
import os
import zlib

from PIL import Image

import fine
import kit as T

fine.install()
INK = T.INK
h2 = T.h2
SPRITES = os.path.join(T.ROOT, "assets", "sprites")


def poly(cv, pts, c):
    """Fill a polygon given in game pixels."""
    ys = [p[1] for p in pts]
    for y in range(min(ys), max(ys) + 1):
        xs = []
        for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1]):
            if ay != by and min(ay, by) <= y + 0.5 < max(ay, by):
                xs.append(ax + (bx - ax) * (y + 0.5 - ay) / (by - ay))
        xs.sort()
        for a, b in zip(xs[::2], xs[1::2]):
            cv.H_(round(a), y, round(b) - round(a), c)


def log(cv, x, y, w, ramp="wood", d=9, ends=(True, True), seed=0):
    """One round log lying along the wall, its sawn ends showing."""
    cv.R(x, y, w, d, INK)
    for i, t in enumerate((3, 3, 4, 3, 2, 2, 1)):
        cv.H_(x + 1, y + 1 + i, w - 2, (ramp, t if i != 2 else 3))
    for k in range(w // 18):                          # checks in the grain
        gx = x + 6 + int(h2(k, y, seed) * max(1, w - 18))
        gy = y + 3 + int(h2(k, y, seed + 1) * 3)
        cv.H_(gx, gy, 4 + int(h2(k, y, seed + 2) * 6), (ramp, 1))
    for on, ex in zip(ends, (x, x + w - 8)):
        if on:
            cv.R(ex, y, 8, d, INK)
            cv.R(ex + 1, y + 1, 6, d - 2, (ramp, 3))
            cv.R(ex + 2, y + 2, 4, d - 4, (ramp, 4))
            cv.R(ex + 3, y + 3, 2, d - 6, (ramp, 2))


def cap(cv, depth=4):
    """Mark each column's top pixels as where snow lies."""
    solid = cv.A > 0
    for x in range(cv.W):
        ys = solid[:, x].nonzero()[0]
        if len(ys):
            cv.RF[ys[0]:ys[0] + depth, x] = solid[ys[0]:ys[0] + depth, x]


def rubble(cv, x, y, w, h, seed, n, ramp="stone"):
    """Fallen blocks lying about."""
    for i in range(n):
        rx = x + int(h2(i, 1, seed) * max(1, w - 10))
        ry = y + int(h2(i, 2, seed) * max(1, h - 6))
        rw, rh = 5 + int(h2(i, 3, seed) * 5), 4 + int(h2(i, 4, seed) * 2)
        cv.R(rx + 1, ry, rw - 2, rh, INK)
        cv.R(rx, ry + 1, rw, rh - 2, INK)
        cv.R(rx + 1, ry + 1, rw - 2, rh - 2, (ramp, 3))
        cv.H_(rx + 2, ry + 1, rw - 4, (ramp, 4))
        cv.H_(rx + 2, ry + rh - 2, rw - 3, (ramp, 2))


def tuft(cv, x, y):
    for dx, n in ((0, 3), (2, 5), (4, 4), (6, 2)):
        cv.V_(x + dx, y - n, n, ("leaf", 2 if dx % 4 else 1))
        cv.P(x + dx, y - n, ("leaf", 3))


# ------------------------------------------------------------- the miners
def log_cabin(cv, seed, roofless):
    W, B = cv.W, cv.H - 2
    door_x = 56
    rows, d = 7, 8
    for j in range(rows):
        y = B - (j + 1) * d
        x0, x1 = 2, W - 2
        if roofless and j >= 4:                       # the upper logs broke off
            x1 = (W - 2, W - 2, W - 2, W - 2, 70, 58, 30)[j]
        log(cv, x0, y, x1 - x0, "wood" if (j + seed) % 3 else "shake", d + 1, (True, x1 == W - 2), seed + j)
    cv.R(door_x - 2, B - 33, 20, 33, INK)             # the empty doorway
    cv.R(door_x - 1, B - 32, 18, 3, ("wood", 3))
    cv.V_(door_x - 1, B - 29, 29, ("wood", 2))
    cv.V_(door_x + 16, B - 29, 29, ("wood", 1))
    cv.R(door_x + 1, B - 29, 15, 29, ("bark", 0))
    cv.R(door_x + 1, B - 6, 15, 6, ("bark", 1))
    if roofless:
        for i, (x, y, n) in enumerate(((10, 24, 46), (26, 16, 40), (44, 12, 30))):
            for k in range(n):                        # fallen rafters
                yy = y + k * (8 + i) // n
                cv.P(x + k, yy - 1, INK)
                cv.V_(x + k, yy, 3, ("shake", 3 if i != 1 else 2))
                cv.P(x + k, yy + 3, INK)
    else:
        top = B - rows * d
        poly(cv, [(6, top + 1), (20, 4), (74, 4), (88, top + 1)], ("shake", 2))
        for y in range(8, top, 5):                    # shakes, a few gone
            inset = int((top - y) * 14 / max(1, top - 4))
            cv.H_(7 + inset, y, 80 - 2 * inset, ("shake", 1))
            for x in range(9 + inset + (y % 2) * 3, 85 - inset, 7):
                cv.V_(x, y - 3, 3, ("shake", 1))
                if h2(x, y, seed) < 0.1:
                    cv.R(x + 1, y - 3, 4, 3, ("bark", 0))
        cv.H_(20, 4, 54, ("shake", 4))
        cv.H_(7, top, 80, ("shake", 3))
        cv.H_(7, top + 1, 80, INK)
    for x in (6, 24, W - 30, W - 12):
        tuft(cv, x, cv.H - 1)


def mine_shaft(cv, seed):
    W, B = cv.W, cv.H - 1
    # the tailings heap
    poly(cv, [(46, B), (62, 26), (74, 20), (86, 30), (102, B)], ("cedar", 0))
    poly(cv, [(52, B), (64, 29), (74, 23), (80, 34), (78, B)], ("cedar", 1))
    for i in range(34):
        x = 56 + int(h2(i, 1, seed) * 38)
        y = 32 + int(h2(i, 2, seed) * (B - 37))
        if abs(x - 75) < (y - 14) * 0.62:
            ramp = "stone" if i % 3 == 0 else "cedar"
            cv.R(x, y, 4, 3, (ramp, 2))
            cv.H_(x, y, 3, (ramp, 3))
    # the shaft's mouth, cribbed with timber
    cv.R(8, 30, 50, B - 30, INK)
    cv.R(13, 36, 40, B - 40, ("ink", 0))
    cv.R(13, B - 10, 40, 6, ("bark", 0))
    for x in (9, 52):
        cv.R(x, 31, 5, B - 31, ("wood", 2))
        cv.V_(x, 31, B - 31, ("wood", 3))
        cv.V_(x + 4, 31, B - 31, ("wood", 0))
    log(cv, 6, 27, 54, "shake", 9, seed=seed)
    log(cv, 8, B - 6, 50, "wood", 6, seed=seed + 1)
    # the headframe over it, with its sheave and rope
    for x in (3, 58):
        cv.R(x, 4, 5, B - 8, INK)
        cv.V_(x + 1, 5, B - 10, ("shake", 3))
        cv.V_(x + 2, 5, B - 10, ("shake", 2))
        cv.V_(x + 3, 5, B - 10, ("shake", 1))
    log(cv, 0, 7, 66, "shake", 7, seed=seed + 2)
    for k in range(16):
        for x, s in ((8 + k, 1), (57 - k, -1)):
            cv.R(x, 14 + k, 2, 2, ("shake", 1))
    cv.R(26, 11, 14, 14, INK)
    cv.R(28, 13, 10, 10, ("iron", 2))
    cv.R(31, 16, 4, 4, ("iron", 0))
    cv.H_(29, 13, 8, ("iron", 3))
    cv.V_(33, 24, B - 38, ("khaki", 3))
    cap(cv, 3)


def great_sierra_cabin(cv, seed):
    """The mine company's stone cabin: one gable still up, the walls open."""
    W, B = cv.W, cv.H - 8
    wall = [(4, B), (4, 30), (28, 3), (32, 3), (58, 30), (64, 38), (84, 38), (90, 34), (104, 34), (110, 39),
            (132, 40), (136, B)]
    poly(cv, wall, ("stone", 2))
    mask = cv.A > 0
    keep = cv.A.copy()
    fine._masonry(cv, 0, 0, W, B, seed, "stone", course=8, light=1, grain=(9, 8))
    cv.A[~mask] = keep[~mask]
    for x in range(W):                                # a lit broken edge
        ys = mask[:, x].nonzero()[0]
        if len(ys):
            cv.V_(x, int(ys[0]), 2, ("stone", 5))
    cv.R(4, 30, 3, B - 30, ("stone", 4))
    cv.Shade(108, 0, 30, B, -1)
    cv.R(42, B - 36, 20, 36, INK)                     # the doorway
    cv.R(44, B - 34, 16, 34, ("bark", 0))
    cv.R(40, B - 41, 24, 6, INK)
    cv.R(41, B - 40, 22, 4, ("shake", 2))
    cv.H_(41, B - 40, 22, ("shake", 4))
    cv.R(82, B - 30, 24, 18, INK)                     # a window's gap
    cv.R(84, B - 28, 20, 14, ("bark", 0))
    cv.R(80, B - 13, 28, 4, ("stone", 4))
    cv.R(17, 24, 10, 12, INK)
    cv.R(19, 26, 6, 8, ("bark", 0))
    rubble(cv, 2, B - 2, 40, 9, seed, 7)
    rubble(cv, 66, B - 2, 70, 9, seed + 1, 10)
    cap(cv)
    for x in (30, 70, 124):
        tuft(cv, x, cv.H - 2)


# -------------------------------------------------------------- dome tents
def dome_tent(cv, seed, ramp):
    W, B = cv.W, cv.H - 3
    cx = W // 2 - 1
    for y in range(2, B + 1):
        t = (y - 2) / (B - 2)
        half = round(20 * (1 - (1 - t) ** 2) ** 0.5)
        if half < 2:
            half = 2
        for x in range(cx - half, cx + half + 1):
            u = (x - cx) / max(1, half)
            tone = 3 if u < -0.45 else 2 if u < 0.4 else 1
            cv.P(x, y, (ramp, min(tone, len(T.RAMPS[ramp]) - 1)))
    for side in (-1, 1):                              # the crossed poles
        for y in range(3, B):
            t = (y - 2) / (B - 2)
            x = cx + side * round(13 * (1 - (1 - t) ** 2) ** 0.5)
            cv.P(x, y, (ramp, 0))
            cv.P(x - 1, y, (ramp, min(4 if side < 0 else 3, len(T.RAMPS[ramp]) - 1)))
    for y in range(11, B + 1):                        # the door, one flap tied back
        half = min(7, (y - 10))
        cv.H_(cx - half, y, half * 2 + 1, (ramp, 0))
        if y > 12:
            cv.H_(cx - half + 2, y, half * 2 - 3, ("bark", 0))
            cv.H_(cx + 2, y, max(0, half - 3), (ramp, 2))
    cv.H_(cx - 19, B, 39, (ramp, 0))
    for side in (-1, 1):                              # guy lines and pegs
        for k in range(5):
            cv.P(cx + side * (17 + k), 18 + k * 2, ("cream", 2))
        cv.R(cx + side * 21 - 1, B, 2, 3, ("iron", 1))


# ------------------------------------------------------------ Soda Springs
def soda_springs(cv, seed):
    """The log pen round the iron-stained seeps."""
    W, B = cv.W, cv.H - 2
    cv.R(8, 18, W - 16, B - 26, ("cedar", 2))         # the stained crust
    for i in range(150):
        x = 9 + int(h2(i, 1, seed) * (W - 26))
        y = 20 + int(h2(i, 2, seed) * (B - 36))
        cv.R(x, y, 3 + int(h2(i, 3, seed) * 7), 1 + int(h2(i, 4, seed) * 3),
             (("cedar", 3), ("cedar", 1), ("red", 3), ("gold", 1))[i % 4])
    for cx, cy, rx, ry in ((34, 34, 14, 8), (74, 48, 10, 6), (88, 30, 6, 4), (50, 56, 6, 3)):
        for y in range(-ry - 2, ry + 3):
            for x in range(-rx - 2, rx + 3):
                d = (x / rx) ** 2 + (y / ry) ** 2
                if d <= 1.5:
                    c = ("gold", 1) if d > 1.05 else ("glass", 1) if y < -ry * 0.3 else ("glass", 2) if d > 0.25 else ("glass", 3)
                    cv.P(cx + x, cy + y, c)
        for k in range(3):                            # bubbles rising
            bx, by = cx - rx // 2 + k * rx // 2, cy - 1 + (k % 2) * 3
            cv.P(bx, by, ("glass", 4))
            cv.P(bx + 1, by - 1, ("glass", 4))
    for y in (2, 10):                                 # the back wall's logs
        log(cv, 1, y, W - 2, "wood", 9, seed=seed + y)
    for x in (4, W - 10):                             # the side rails
        cv.R(x, 18, 6, B - 20, INK)
        cv.V_(x + 1, 18, B - 20, ("wood", 3))
        cv.R(x + 2, 18, 2, B - 20, ("wood", 2))
        cv.V_(x + 4, 18, B - 20, ("wood", 0))
    log(cv, 1, B - 9, W - 2, "wood", 10, seed=seed + 5)


# ------------------------------------------------------------ Sunrise
def bath_house(cv, seed):
    """Stone below, boards and a tin roof above, the stair up the west side."""
    B = cv.H - 2
    # stone footing and the boarded room
    fine._masonry(cv, 42, 104, 84, B - 104, seed, "stone", course=9, light=1, grain=(10, 8))
    cv.R(46, 42, 78, 62, ("shake", 2))
    for x in range(46, 124, 8):
        cv.V_(x, 42, 62, ("shake", 1))
        cv.V_(x + 1, 42, 62, ("shake", 3))
    cv.Shade(46, 42, 78, 8, -1)
    cv.Shade(114, 42, 10, 62, -1)
    cv.Shade(104, 104, 22, B - 104, -1)
    cv.R(40, 101, 88, 5, INK)
    cv.R(41, 102, 86, 3, ("wood", 3))
    cv.R(58, 60, 30, 42, INK)                         # two doors
    for x in (60, 74):
        cv.R(x, 62, 12, 39, ("navy", 2))
        cv.V_(x, 62, 39, ("navy", 3))
        cv.V_(x + 11, 62, 39, ("navy", 1))
        for y in (66, 84):
            cv.R(x + 2, y, 8, 13, ("navy", 1))
            cv.R(x + 3, y + 1, 6, 11, ("navy", 2))
    cv.P(69, 82, ("gold", 3))
    cv.P(76, 82, ("gold", 3))
    for x in (94, 110):
        fine.pane(cv, x // 2, 31, 5, 7, "honey", True)
    # the tin roof
    poly(cv, [(40, 42), (46, 6), (126, 6), (127, 42)], ("tin", 2))
    for x in range(48, 126, 7):
        cv.V_(x, 8, 33, ("tin", 1))
        cv.V_(x + 1, 8, 33, ("tin", 3))
    cv.R(46, 4, 81, 4, ("tin", 4))
    cv.R(40, 40, 87, 2, ("tin", 3))
    cv.H_(40, 42, 87, INK)
    for y in range(4, 42):
        cv.Roof(46 - (y - 4) * 6 // 38, y, 81 + (y - 4) * 6 // 38)
    cv.R(100, 12, 18, 16, INK)                        # the solar panel
    cv.R(102, 14, 14, 12, ("navy", 2))
    for x in (106, 111):
        cv.V_(x, 14, 12, ("navy", 0))
    cv.H_(102, 14, 14, ("navy", 4))
    # the water pipe and the stair
    cv.R(1, 40, 6, B - 40, INK)
    cv.V_(2, 41, B - 42, ("iron", 3))
    cv.R(3, 41, 2, B - 42, ("iron", 2))
    for y in range(52, B - 4, 24):
        cv.R(1, y, 6, 3, ("iron", 1))
    for i in range(7):                                # stone treads, climbing east
        y, x = B - 10 - i * 8, 10 + i * 5
        cv.R(x - 1, y - 1, 30, 11 if i else 12, INK)
        cv.R(x, y, 28, 4, ("stone", 5))
        cv.R(x, y + 4, 28, B - y - 4 if i == 0 else 5, ("stone", 3))
        cv.H_(x, y + 3, 28, ("stone", 4))


# ------------------------------------------------------- Glacier Point
def amphi_stage(cv, seed):
    W, B = cv.W, cv.H - 2
    fine._masonry(cv, 2, 24, W - 4, B - 24, seed, "stone", course=8, light=1, grain=(10, 8))
    cv.R(2, 2, W - 4, 22, ("stone", 4))               # the flat stone top
    for x in range(2, W - 4, 21):
        cv.V_(x + 18, 3, 20, ("stone", 2))
        cv.V_(x + 19, 3, 20, ("stone", 5))
    cv.H_(2, 2, W - 4, ("stone", 5))
    cv.H_(2, 12, W - 4, ("stone", 3))
    cv.R(2, 24, W - 4, 2, ("stone", 1))
    cv.Shade(W - 14, 24, 12, B - 24, -1)
    cv.R(35, 14, 18, 30, INK)                         # the lectern
    cv.R(36, 15, 16, 6, ("honey", 3))
    cv.H_(36, 15, 16, ("honey", 4))
    cv.R(38, 21, 12, 22, ("wood", 2))
    cv.V_(38, 21, 22, ("wood", 3))
    cv.V_(49, 21, 22, ("wood", 0))


def amphi_bench(cv, seed):
    W, B = cv.W, cv.H - 1
    for x in (6, W - 14):
        cv.R(x, 9, 9, B - 9, INK)
        cv.R(x + 1, 9, 7, B - 10, ("stone", 2))
        cv.V_(x + 1, 9, B - 10, ("stone", 3))
    log(cv, 1, 2, W - 2, "honey", 9, seed=seed)


# ----------------------------------------------------------- Badger lift
def lift_tower(cv, seed):
    W, B = cv.W, cv.H - 2
    cx = W // 2
    cv.R(cx - 11, B - 5, 22, 5, ("stone", 3))         # footing
    cv.H_(cx - 11, B - 5, 22, ("stone", 5))
    for y in range(9, B - 5):                         # the tapered steel tube
        half = 3 + (y > B - 30) * 2
        cv.H_(cx - half - 1, y, half * 2 + 2, INK)
        for i in range(half * 2):
            cv.P(cx - half + i, y, ("iron", 3 if i < 2 else 2 if i < half * 2 - 2 else 1))
    cv.R(cx - 4, 18, 8, 5, ("crimson", 3))
    cv.R(cx - 6, B - 32, 12, 3, ("iron", 3))
    for y in range(26, B - 34, 5):                    # ladder rungs
        cv.H_(cx + 3, y, 3, ("iron", 2))
    cv.R(1, 2, W - 2, 7, INK)                         # crossarm and sheaves
    cv.R(2, 3, W - 4, 2, ("iron", 3))
    cv.R(2, 5, W - 4, 3, ("iron", 2))
    for x in (2, W - 13):
        for k in range(2):
            cv.R(x + k * 6, 9, 5, 5, INK)
            cv.R(x + k * 6 + 1, 10, 3, 3, ("iron", 1))
            cv.P(x + k * 6 + 2, 11, ("iron", 3))


def lift_terminal(cv, seed):
    W, B = cv.W, cv.H - 2
    # the operator's hut on the left, the bullwheel's frame on the right
    ox = 52
    cv.R(ox, B - 14, 48, 14, INK)
    fine.boards(cv, (ox + 2) // 2, (B - 12) // 2, 22, 5, "wood", seed)
    for x in (ox + 4, ox + 40):                       # steel posts
        cv.R(x, 12, 6, B - 24, INK)
        cv.V_(x + 1, 13, B - 26, ("iron", 3))
        cv.R(x + 2, 13, 2, B - 26, ("iron", 2))
        cv.V_(x + 4, 13, B - 26, ("iron", 1))
    cv.R(ox + 1, 4, 46, 14, INK)                      # the drive housing
    cv.R(ox + 2, 5, 44, 12, ("green", 2))
    cv.H_(ox + 2, 5, 44, ("green", 4))
    cv.H_(ox + 2, 16, 44, ("green", 1))
    cv.R(ox + 8, 20, 32, 5, INK)                      # the bullwheel, edge on
    cv.H_(ox + 9, 21, 30, ("gold", 3))
    cv.H_(ox + 9, 23, 30, ("gold", 1))
    cv.R(2, 34, 44, B - 34, INK)                      # the hut
    fine.boards(cv, 2, 19, 20, (B - 40) // 2, "wood", seed + 1)
    fine.pane(cv, 4, 23, 7, 7, "honey", True)
    cv.R(29, 48, 13, B - 50, INK)
    cv.R(30, 49, 11, B - 51, ("green", 2))
    cv.P(38, 66, ("gold", 3))
    poly(cv, [(0, 38), (6, 28), (42, 28), (48, 38)], ("green", 2))
    cv.H_(6, 28, 36, ("green", 4))
    for x in range(9, 44, 7):
        cv.V_(x, 30, 7, ("green", 1))
    cv.H_(1, 37, 46, ("green", 1))
    cv.H_(1, 38, 46, INK)
    for y in range(28, 38):
        cv.Roof(6 - (y - 28) // 2, y, 36 + (y - 28))


def lift_rope(cv, seed):
    """The haul rope, up one side and down the other, with its chairs
    staggered between the sides. Row 0 is the bottom terminal's wheel."""
    cx, gap, top = cv.W // 2, 12, 16
    for side in (-gap, gap):
        cv.V_(cx + side, top, cv.H - top, ("iron", 1))
        cv.V_(cx + side + 1, top, cv.H - top, ("iron", 3))
    cv.R(cx - gap, top - 2, gap * 2 + 2, 2, ("iron", 1))
    for i, y in enumerate(range(top + 28, cv.H - 16, 20)):
        x = cx + (-gap if i % 2 == 0 else gap)
        cv.R(x - 1, y - 1, 4, 3, INK)                 # the grip
        cv.V_(x, y + 1, 6, ("iron", 3))
        cv.V_(x + 1, y + 1, 6, ("iron", 1))
        cv.R(x - 7, y + 6, 16, 10, INK)               # back rest and seat
        cv.R(x - 6, y + 7, 14, 3, ("navy", 3))
        cv.H_(x - 6, y + 7, 14, ("navy", 4))
        cv.R(x - 6, y + 11, 14, 3, ("navy", 2))
        cv.H_(x - 6, y + 14, 14, ("navy", 1))
        for bx in (x - 4, x + 5):                     # the foot bar's arms
            cv.V_(bx, y + 16, 2, ("iron", 1))
        cv.H_(x - 4, y + 17, 10, ("iron", 2))


# ------------------------------------------------- Sunrise's stonework
def retaining_wall(cv, seed):
    W, H = cv.W, cv.H - 1
    fine._masonry(cv, 0, 7, W, H - 7, seed, "stone", course=10, light=1, grain=(11, 10))
    fine._masonry(cv, 0, 1, W, 6, seed + 2, "stone", course=6, light=1, grain=(18, 8))
    cv.H_(0, 1, W, ("stone", 5))
    cv.H_(0, 7, W, ("stone", 1))
    cv.Shade(W - 18, 7, 18, H - 7, -1)
    for i in range(9):
        tuft(cv, 3 + i * 14 + int(h2(i, 4, seed) * 6), H)


def stone_stair(cv, seed):
    W, B = cv.W, cv.H - 2
    n, rise = 8, (B - 2) // 8
    for i in range(n):                              # top tread first
        y = 2 + i * rise
        inset = 4 if i < 2 else 2 if i < 5 else 0
        x, w = 2 + inset, W - 4 - inset * 2
        cv.R(x - 1, y - 1, w + 2, rise + 2, INK)
        cv.R(x, y, w, 5, ("stone", 4))              # the tread
        cv.H_(x, y, w, ("stone", 5))
        cv.R(x, y + 5, w, rise - 5, ("stone", 2))   # its riser
        cv.H_(x, y + 5, w, ("stone", 1))
        for k in range(1, 3):                       # joints between the slabs
            jx = x + k * w // 3 + int(h2(i, k, seed) * 9) - 4
            cv.V_(jx, y + 1, 4, ("stone", 2))
            cv.V_(jx + 1, y + 1, 4, ("stone", 5))
        for k in range(4):
            cv.P(x + 3 + int(h2(i, k + 5, seed) * (w - 6)), y + 2 + k % 2, ("stone", 3))


def spring_box(cv, seed):
    """The lidded stone box over the spring, and its spout."""
    B = cv.H - 3
    fine._masonry(cv, 2, 13, 32, B - 13, seed, "stone", course=8, light=1, grain=(8, 6))
    cv.R(1, 5, 34, 8, INK)
    cv.R(2, 3, 32, 8, ("wood", 2))
    cv.H_(2, 3, 32, ("wood", 4))
    cv.H_(2, 10, 32, ("wood", 0))
    for x in range(9, 32, 8):
        cv.V_(x, 4, 6, ("wood", 0))
    cv.R(15, 6, 6, 2, ("iron", 1))                  # the lid's handle
    cv.R(34, 19, 9, 4, INK)                         # the spout
    cv.R(34, 20, 8, 2, ("iron", 3))
    cv.V_(41, 22, B - 24, ("glass", 3))
    cv.V_(42, 23, B - 25, ("glass", 2))
    cv.R(33, B - 3, 14, 4, ("glass", 1))
    cv.H_(36, B - 2, 8, ("glass", 3))
    tuft(cv, 2, cv.H - 1)


STRUCTURES = {
    "tioga/log_cabin_0": (log_cabin, True),
    "tioga/log_cabin_1": (log_cabin, False),
    "tioga/mine_shaft": (mine_shaft,),
    "tioga/great_sierra_cabin": (great_sierra_cabin,),
    "tuolumne/glen_aulin_dome_tent_0": (dome_tent, "gold"),
    "tuolumne/glen_aulin_dome_tent_1": (dome_tent, "crimson"),
    "tuolumne/glen_aulin_dome_tent_2": (dome_tent, "navy"),
    "tuolumne/soda_springs": (soda_springs,),
    "tuolumne/sunrise_bath_house": (bath_house,),
    "glacier/amphi_stage": (amphi_stage,),
    "tuolumne/sunrise_retaining_wall": (retaining_wall,),
    "tuolumne/sunrise_stone_stair": (stone_stair,),
    "tuolumne/sunrise_spring_box": (spring_box,),
    "glacier/amphi_bench": (amphi_bench,),
    "badger_pass/lift_tower": (lift_tower,),
    "badger_pass/lift_terminal": (lift_terminal,),
    "badger_pass/lift_rope": (lift_rope,),
}


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("names", nargs="*")
    ap.add_argument("--out")
    a = ap.parse_args()
    for name, (paint, *more) in STRUCTURES.items():
        if a.names and name not in a.names and name.split("/")[-1] not in a.names:
            continue
        w, h = Image.open(os.path.join(SPRITES, name + ".png")).size
        cv = fine.Canvas(w // 2, h // 2)
        paint(cv, zlib.crc32(name.encode()) % 9973, *more)
        cv.finish()
        folder, leaf = os.path.split(name)
        for rel, made in ((f"{folder}/{leaf}.png", cv.picture), (f"{folder}/{leaf}_glow.png", cv.glow_picture),
                          (f"{folder}/seasons/{leaf}_snow.png", cv.snow_picture)):
            if rel != f"{folder}/{leaf}.png" and not os.path.exists(os.path.join(SPRITES, rel)):
                continue
            out = os.path.join(a.out or SPRITES, rel)
            os.makedirs(os.path.dirname(out), exist_ok=True)
            Image.fromarray(made(), "RGBA").save(out)
        print(name)


if __name__ == "__main__":
    main()
