"""The small tents pitched round Camp 4 and the backcountry, and the El Portal
dev house on its bank."""
from __future__ import annotations

import math
import os

import numpy as np
from PIL import Image

import parts as P
import shapes
import solid
from home import ridge_tent
from odd import flat
from parts import h2, rnd


# ==================================================================== tents
def _bed(cv, cx, foot, b) -> None:
    """A sleeping bag on its pad, seen through the door."""
    cv.block(cx - b * 0.55, foot - 5, b * 1.3, 4.6, 2.8, ("crimson", 1.9), deep=2, cut=1.4)
    cv.block(cx + b * 0.4, foot - 6.4, b * 0.36, 3.4, 3.2, ("cream", 2.2), deep=2, cut=1.2)


def pup(ramp, cx, foot, half, apex, deep):
    def paint(cv, seed):
        tall = foot - apex
        ridge_tent(cv, cx, foot, half, 0, tall, deep, ramp, seed, door=(1, half * 0.42, tall * 0.68), flap=half * 0.12, tone=2.6, inside=_bed)
    return paint


def tarp(cv, seed) -> None:
    """A blue tarp slung over a line, a bag and a mat under it."""
    def under(cv, cx, foot, b):
        cv.block(cx - 17, foot - 5, 34, 5, 6, ("green", 2), deep=3, cut=1)
        cv.block(cx - 13, foot - 11, 24, 6.4, 5, ("crimson", 2.1), deep=3, cut=2)
        cv.block(cx + 5, foot - 11.4, 7, 6, 5.6, ("cream", 2.6), deep=3, cut=1.6)
        cv.disc(cx + 19, foot - 5, 4.6, 6, ("gold", 2.2), deep=3, n=12)
        cv.disc(cx + 19, foot - 5, 2, 6.4, ("gold", 1.1), deep=1, n=9)
    ridge_tent(cv, 46, 56, 38, 0, 43, 26, "azure", seed, door=(4, 27, 31), flap=2, tone=2.3, inside=under)


def dome(ramp):
    """A three-season dome: a taut fly over crossed poles, a zipped door."""
    def paint(cv, seed):
        cx, foot, half, top = 36, 53, 31, 3
        tall = foot - top
        wide = lambda y: half * np.sqrt(np.clip(1 - (1 - np.clip((y - top) / tall, 0, 1)) ** 2.3, 0.004, 1))

        def depth(X, Y):
            w = wide(Y)
            u = np.clip((X - cx) / w, -1, 1)
            taut = np.minimum(np.abs(np.abs(u) - 0.58) * 3.4, 1)
            return np.sqrt(np.clip(1 - u * u, 0, 1)) * w * 0.72 - taut * 1.9 * np.clip((Y - top) / 14, 0, 1) + 2
        sides = lambda y: (cx - float(wide(y)), cx + float(wide(y)))
        at = lambda x, y: float(depth(np.array(float(x)), np.array(float(y))))
        t = min(2.0, P.top_of(ramp) - 1)
        cv.cloth(cx - half, cx + half, top, foot, depth, (ramp, t), edges=sides, step=1.0, thick=1.4)
        for s in (-1, 1):                               # pole sleeves
            pts = [(cx + s * 0.58 * float(wide(y)), y) for y in np.linspace(top + 0.5, foot, 12)]
            for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
                pa, pb = at(xa, ya) + 0.6, at(xb, yb) + 0.6
                cv.sheet([(xa - 1, ya, pa), (xa + 1, ya, pa), (xb + 1, yb, pb), (xb - 1, yb, pb)], (ramp, t - 1.2), thick=0.6)
        dw, dt = 12.5, 32                               # the door: an arch, its zip, a mesh window
        for y in range(foot - dt, foot):
            k = (foot - y) / dt
            w = dw * math.sqrt(max(0, 1 - k ** 2.2))
            for a, b, tone, up in ((-w - 1, w + 1, t - 1.4, 0.5), (-w, w, t - 0.55, 0.9)):
                p0, p1 = at(cx, y) + up, at(cx, y + 1) + up
                cv.sheet([(cx + a, y, p0 - 1), (cx + b, y, p0 - 1), (cx + b, y + 1, p1 - 1), (cx + a, y + 1, p1 - 1)], (ramp, tone), thick=0.3)
            if 7 < y - (foot - dt) < 14:                # mesh
                m = min(w - 3, 7)
                p0 = at(cx, y) + 1.2
                cv.sheet([(cx - m, y, p0 - 1), (cx + m, y, p0 - 1), (cx + m, y + 1, p0 - 0.6), (cx - m, y + 1, p0 - 0.6)], ("iron", 1), thick=0.2)
            p0, p1 = at(cx, y) + 1.3, at(cx, y + 1) + 1.3
            cv.sheet([(cx - 0.6, y, p0), (cx + 0.6, y, p0), (cx + 0.6, y + 1, p1), (cx - 0.6, y + 1, p1)], ("ink", 0), thick=0.3)
        cv.lump(cx, foot - dt * 0.42, at(cx, foot - dt * 0.42) + 2, 1.4, 1.2, ("cream", 3), n=8)
        for s in (-1, 1):
            cv.rod(cx + s * 21, 22, cx + s * 34, foot - 2, 0.45, 8, ("cream", 2.2), n=4)
            cv.rod(cx + s * 34, foot - 4, cx + s * 34.4, foot, 0.9, 9, ("iron", 2.2), n=6)
        cv.lump(cx, top, 3, 2, 1.4, ("iron", 2), n=8)
        cv.cloth(cx - half, cx + half, top - 1, top + tall * 0.6, lambda X, Y: depth(X, Y) + 1.8, ("snow", 2.4), edges=sides, step=1.2, snow=True)
    return paint


# ================================================================ dev house
def _boulder(cv, x, y, rx, ry, p, seed) -> None:
    """A half-buried stone, a few flat planes to it."""
    n = 9
    ring = lambda k, r, q, dy=0.0: [(x + rx * r * math.cos(2 * math.pi * i / n + seed) * (0.9 + 0.2 * h2(i, k, seed)),
                                     y + dy + ry * r * math.sin(2 * math.pi * i / n + seed) * (0.9 + 0.2 * h2(i, k + 5, seed)), q) for i in range(n)]
    pts = ring(1, 1.0, p) + ring(2, 0.82, p + ry * 0.7) + ring(3, 0.4, p + ry * 1.0, -ry * 0.15)
    faces = [[j * n + (i + 1) % n, j * n + i, j * n + n + i, j * n + n + (i + 1) % n] for j in range(2) for i in range(n)]
    faces += [list(range(2 * n, 3 * n))[::-1]]
    cv.add(pts, faces, "slate", [2.2 + rnd(i, 3, seed, 0.3) for i in range(len(faces))])
    cv.add([(a, b - 1.4, q + 1.4) for a, b, q in pts], [f for f in faces[n:]], "snow", 2.6, snow=True)


def dev_house(cv, seed) -> None:
    """A green clapboard house on its bank over the road: 200 x 188."""
    old = np.array(Image.open(os.path.join(solid.ROOT, "tools", "blender", "buildings", "dev_window.png")).convert("RGBA"))
    # the wall and its trim
    P.clapboard(cv, 18, 29, 64, 26, "siding")
    P._masonry(cv, 35, 107, 130, 6, 5, "slate", course=6, grain=(9, 9), deep=6)
    for x in (36, 160):
        cv.block(x, 58, 4, 50, 3, ("stucco", 3.2), deep=4, cut=0.8)
    # the bay window under its own little roof
    p = 6.0
    cv.block(46, 68, 42, 36, p - 2, ("siding", 2.4), deep=11, cut=0.8)
    for x, y, w, h, q in ((47, 72, 5, 23, p - 1.5), (55, 72, 12, 23, p), (70, 72, 12, 23, p), (83, 72, 4.6, 23, p - 1.5)):
        cv.block(x - 1.4, y - 1, w + 2.8, h + 2, q + 0.4, ("ink", 0), deep=2, cut=0)
        cv.cover(x, y, w, h, q + 0.4)
        P.glazing(cv, int(x), y, int(round(w)), h, False)
    for x, w in ((45, 2.4), (51.6, 3.4), (66.8, 3.4), (81.6, 3), (86.8, 2.4)):
        cv.block(x, 71, w, 25, p + 2.6, ("stucco", 3.4), deep=4, cut=0.8)
    cv.block(43.6, 68.6, 47, 3.6, p + 3.6, ("stucco", 3.5), deep=14, cut=0.8)
    cv.block(44, 95, 46, 3, p + 4.4, ("stucco", 3.5), deep=14, cut=0.8)
    for i in range(3):
        cv.block(54 + i * 10, 99, 7, 4, p - 1.6, ("siding", 1.3), deep=1, cut=0.6)
    cv.block(56, 92, 4, 3.4, p + 2.4, ("orange", 1.8), deep=2, cut=0.7)
    for k in range(4):
        cv.lump(56 + k * 1.3, 91 - (k % 2) * 1.4, p + 2.4, 1.3, 1.5, ("leaf", 2), n=6)
    bay = P.Plane(43, 91, 62, 70, 9, p + 4, run=1.2)
    P.slab(cv, bay, "slate")
    P.shingles(cv, bay, "slate", 3, course=4, tile=7, lift=1.2)
    P.blanket(cv, bay, 3, deep=2)
    # the window you see the desk through
    cv.block(98, 72, 32, 26, 3, ("bark", 0), deep=2, cut=0)
    cv.raise_by, was = 0.2, cv.raise_by
    cv.R(100, 74, 28, 22, ("bark", 1))
    cv.raise_by = was
    cv.pasted.append((old, 100, 74))
    for x, y, w, h in ((98, 72, 2.2, 26), (127.8, 72, 2.2, 26), (97, 71, 34, 3.2)):
        cv.block(x, y, w, h, 6.4, ("stucco", 3.4), deep=5, cut=0.7)
    cv.block(97, 96, 34, 2.6, 8, ("stucco", 3.4), deep=7, cut=0.7)
    cv.block(99, 99.6, 30, 4.6, 9, ("cedar", 1.8), deep=7, cut=0.8)
    for i in range(14):
        c = (("rose", 1), ("cream", 3), ("leaf", 1.4))[i % 3]
        cv.lump(100.5 + i * 2.1, 98.8 - (i % 2) * 0.9, 9, 1.4, 1.2, c, n=6)
    # the door, its lamp and its step
    X, Y, W, H = 140, 80, 14, 28
    cv.block(X - 1, Y - 1, W + 2, H + 1, 3, ("ink", 0), deep=2, cut=0)
    cv.block(X, Y, W, H, 4, ("honey", 2.2), deep=2, cut=0.5)
    for yy, hh in ((Y + 3, 9), (Y + 15, 10)):
        cv.block(X + 2, yy, W - 4, hh, 4.2, ("cedar", 1.0), deep=1, cut=0)
        cv.block(X + 3, yy + 1, W - 6, hh - 2, 5, ("cedar", 1.9), deep=1, cut=0.7)
    cv.lump(X + W - 3, Y + 14.4, 5.4, 1, 1, ("gold", 2.6))
    for x in (X - 2.4, X + W):
        cv.block(x, Y - 2, 2.4, H + 2, 6.4, ("stucco", 3.4), deep=5, cut=0.7)
    cv.block(X - 3, Y - 3, W + 6, 3, 7, ("stucco", 3.5), deep=6, cut=0.7)
    cv.block(158.4, 81, 2.6, 5, 5, ("iron", 1.6), deep=3, cut=0.4)
    cv.block(159, 82.6, 1.5, 2.4, 5.4, ("gold", 3), deep=1, cut=0)
    flat(cv, 137, 107.4, 20, 2.6, 15, ("slate", 2.9))
    cv.block(137, 109.8, 20, 2.6, 15, ("slate", 2.2), deep=9, cut=0.6)
    # the slate roof and its chimney
    plane = P.Plane(28, 172, 9, 58, 4, 9)
    P.slab(cv, plane, "slate")
    P.shingles(cv, plane, "slate", seed, course=5, tile=10, lift=1.2)
    P.weather(cv, plane, seed)
    P.moss(cv, 4, 18, 80, 8, 26, seed)
    P.ridge_cap(cv, plane, "slate", seed, 10)
    P.hip_caps(cv, plane, "slate", seed, course=5)
    cv.block(28, 56.4, 144, 2.4, 10.6, ("stucco", 3.3), deep=3, cut=0.6)
    P.blanket(cv, plane, seed)
    was, cv.p = cv.p, plane.at(26) + 3
    cv.cover(140, 4, 12, 22, cv.p)
    P._masonry(cv, 140, 4, 12, 22, 4, "slate", course=5, light=1, grain=(4, 4), deep=9)
    cv.block(138.4, 1.6, 15.4, 3.2, cv.p + 3, ("slate", 3.3), deep=12, cut=0.8)
    cv.rod(146, 2, 146, 0, 3, cv.p - 2, ("iron", 1.6), n=10)
    cv.block(138.4, 0.6, 15.4, 2.4, cv.p + 3.4, ("snow", 3), deep=12, cut=0.9, snow=True)
    cv.p = was

    # the bank: a lawn, then dirt down to the road
    def edges(y):
        a = 6 + 30 * max(0, (119 - y) / 11) ** 1.7 if y < 119 else 6 + 1.2 * math.sin(y * 0.2) + 5 * max(0, (y - 172) / 11) ** 2 + 3 * max(0, 1 - (y - 119) / 9) ** 2
        return a, 200 - a + 0.8 * math.sin(y * 0.33)
    lawn = lambda x, y: 14 + (y - 109) * 2.0 + np.sin(x * 0.11 + y * 0.3) * 0.9 + np.sin(x * 0.31 - y * 0.2) * 0.4 - 18 * np.clip(np.abs(x - 100) / 95, 0, 1) ** 6
    base = float(lawn(np.array(100.0), np.array(135.0)))
    dirt = lambda x, y: (base - 5 + (y - 134) * 0.55 + np.sin(x * 0.16 + np.sin(y * 0.2) * 1.4) * 1.5 + np.sin(x * 0.43 + y * 0.5) * 0.7
                         - 22 * np.clip(np.abs(x - 100) / 95, 0, 1) ** 5)
    clod = lambda x, y: rnd(int(x // 5), int(y // 3), 9, 0.6) + (-0.8 if h2(int(x // 3), int(y // 2), 4) < 0.13 else 0) - (y - 134) / 90
    cv.cloth(6, 194, 133, 183, dirt, ("dirt", 2.1), edges=edges, step=1.6, thick=8, tone=clod)
    cv.cloth(6, 194, 109, 135, lawn, ("lawn", 1.9), edges=edges, step=1.6, thick=3,
             tone=lambda x, y: rnd(int(x // 6), int(y // 3), 3, 0.35))
    cv.cloth(10, 190, 110, 134, lambda x, y: lawn(x, y) + 1.6, ("snow", 2.4), edges=lambda y: (edges(y)[0] + 2, edges(y)[1] - 2), step=2, snow=True)
    d = lambda x, y: float(dirt(np.array(float(x)), np.array(float(y))))
    g = lambda x, y: float(lawn(np.array(float(x)), np.array(float(y))))
    for i in range(64):                                 # grass over the lip, tufts on the lawn and bank
        x = 9 + h2(i, 1, 7) * 182
        if not 84 < x < 114:
            P.tuft(cv, x, 137 + h2(i, 2, 7) * 2, base + 1, i, 5)
    for i in range(26):
        x, y = 14 + h2(i, 3, 7) * 172, 113 + h2(i, 4, 7) * 18
        P.tuft(cv, x, y, g(x, y) + 0.5, i, 3.4)
    for i in range(16):
        x, y = 14 + h2(i, 5, 7) * 172, 144 + h2(i, 6, 7) * 34
        if not 80 < x < 118:
            P.tuft(cv, x, y, d(x, y) + 0.5, i + 40, 4)
    for i in range(90):
        x, y = 12 + h2(i, 7, 7) * 176, 140 + h2(i, 8, 7) * 40
        if not 84 < x < 115:
            cv.lump(x, y, d(x, y), 1.4 + h2(i, 9, 7) * 1.4, 1 + h2(i, 10, 7) * 0.6, ("dirt" if i % 4 else "slate", 2.6), deep=1.4, n=6)
    for i, (x, y, rx, ry) in enumerate(((18, 152, 8, 5), (62, 146, 6, 4), (40, 166, 10, 6), (30, 176, 6, 3), (66, 172, 5, 3.4), (158, 145, 7, 5),
                                        (134, 159, 9, 5), (120, 171, 6, 4), (176, 166, 9, 6), (150, 176, 7, 3))):
        _boulder(cv, x, y, rx, ry, d(x, y) - 0.6, i + 2)
    for i, (x, y, w) in enumerate(((143, 113, 9), (134, 117, 8), (124, 120, 8), (116, 123.5, 7), (104, 126.5, 7), (97, 130, 8))):
        flat(cv, x, y, w, 2.6, g(x, y + 2.6) + 1.2, ("slate", 2.9 + rnd(i, 1, 3, 0.3)), run=2)
    # the picket fence and its gate
    fp = base - 2
    for a, b in ((16, 88), (113, 185)):
        for yy in (124.5, 131):
            cv.block(a, yy, b - a, 1.8, fp, ("honey", 1.6), deep=1.4, cut=0.4)
        x, k = a + 1.4, 0
        while x < b - 1.5:
            cv.block(x, 120 + rnd(k, 1, 5, 0.4), 1.9, 13.6, fp + 1.4, ("honey", 2.2 + rnd(k, 2, 5, 0.4)), deep=1.2, cut=0.5)
            x += 3
            k += 1
        cv.block(a, 118.8, b - a, 1.8, fp + 2, ("snow", 3), deep=2.4, cut=0.6, snow=True)
    for i in range(4):
        cv.block(91.4 + i * 2.6, 122, 1.9, 11, fp - 5, ("cedar", 1.9), deep=1.2, cut=0.5)
    cv.block(90, 124, 12, 1.6, fp - 5.6, ("cedar", 1.6), deep=1, cut=0.4)
    for x in (13, 87.4, 108.8, 185):
        cv.block(x, 117.6, 3.4, 17, fp + 3, ("honey", 2.2), deep=3.4, cut=0.7)
        cv.block(x - 1, 116, 5.4, 2.2, fp + 4, ("honey", 2.9), deep=5.4, cut=0.6)
    # the stone stair down to the road
    for i in range(6):
        y, half = 134 + i * 8, 13.4 - i * 0.85
        q = base + 3 + i * 6
        flat(cv, 100 - half, y, half * 2, 2.8, q, ("slate", 3.0 + rnd(i, 1, 5, 0.25)), run=1.8)
        cv.block(100 - half, y + 2.6, half * 2, 5.6, q, ("slate", 2.0 + rnd(i, 2, 5, 0.25)), deep=9, cut=0.7)
        cv.mark(100 - half + 3 + h2(i, 3, 5) * 12, y + 5, 4, 1, -0.6)
    # the mailbox
    mp = d(81, 176) + 6
    cv.block(80.6, 172, 2, 11, mp, ("honey", 1.8), deep=2, cut=0.5)
    cv.block(78, 168, 8, 5, mp + 2, ("iron", 2.2), deep=9, cut=1.4)
    cv.block(85.6, 165.6, 1.4, 4, mp + 2, ("crimson", 3), deep=1, cut=0.3)


shapes.MORE.update({
    "tent": (64, 48, pup("orange", 32, 45, 25, 10, 18), ""),
    "lamon/camp_tent": (104, 88, pup("canvas", 53, 82, 42, 17, 32), "snow"),
    "buildings/camp4_tent_canvas": (96, 76, pup("canvas", 48, 70, 39, 14, 28), "snow"),
    "buildings/camp4_tent_tarp": (92, 64, tarp, "snow"),
    "buildings/camp4_tent_dome_0": (72, 56, dome("orange"), ""),
    "buildings/camp4_tent_dome_1": (72, 56, dome("green"), ""),
    "buildings/camp4_tent_dome_2": (72, 56, dome("azure"), ""),
    "buildings/camp4_tent_dome_3": (72, 56, dome("gold"), ""),
    "el_portal/dev_house": (200, 188, dev_house, "snow"),
})
