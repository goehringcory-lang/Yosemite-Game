"""Your cabin at the homestead and the gear tent beside it, in the pieces the
game puts together as keepers' gifts come in (scripts/story/cabin.gd,
cabin_porch.gd, gear_tent.gd). Each piece is a picture of its own under
assets/sprites/homestead/; AT there says where its corner goes."""
from __future__ import annotations

import math

import numpy as np

import own
import parts as P
import shapes
from odd import flat
from parts import h2, rnd
from solid import COS, SIN, spot

DIR = "homestead/"


# ================================================================ the cabin
def _walls(cv, seed, chinked) -> None:
    """Lamon's squared-off pine logs, eight high, their ends crossing."""
    cv.block(20, 76, 160, 64, -2.2, ("shake", 2.4) if chinked else ("bark", 0), deep=2, cut=0)
    for j in range(8):
        cy = 80 + j * 8
        r = 4 + rnd(j, 1, seed, 0.25) - (0 if chinked else 0.25)
        cv.rod(16, cy, 184, cy, r, 0, ("wood", 2.3 + rnd(j, 2, seed, 0.4) - (0 if chinked else 0.25)), n=18)
        for i in range(8):
            cv.mark(22 + h2(i, j, seed) * 138, cy - 2 + h2(i, j, seed + 1) * 4, 5 + h2(i, j, seed + 2) * 12, 1, -0.8)
        if h2(j, 8, seed) < 0.6:
            cv.mark(24 + h2(j, 9, seed) * 150, cy - 1, 2, 2, -1.3)
        for k, ex in enumerate((17, 183)):
            q = 6 + ((j + k) % 2) * 1.4
            for rr, t, o in ((r, 3.2, 0), (r * 0.62, 2.5, 0.3), (r * 0.28, 3.3, 0.5)):
                cv.disc(ex, cy, rr, q + o, ("wood", t), deep=8 if not o else 1, n=14 if not o else 9)


def _cabin_roof(cv, seed, roof) -> None:
    plane = P.Plane(5, 195, 21, 83, 7, 13)
    ramp = "cedar" if roof == "new" else "shake"
    P.slab(cv, plane, "bark")
    P.shingles(cv, plane, ramp, seed, course=7, tile=9, lift=2.0 if roof == "new" else 2.5)
    P.hip_caps(cv, plane, ramp, seed, course=7)
    P.weather(cv, plane, seed)
    P.ridge_cap(cv, plane, ramp, seed, 13)
    # deep enough to bury the old roof's holes and patches
    P.blanket(cv, plane, seed, deep={"new": 3.4, "old": 7, "patched": 10}[roof])
    if roof == "new":
        return
    P.moss(cv, 5, 6, 90, 16, 38, seed)
    if roof == "old":                                   # holes, the rafters showing
        for x, y, w, h in ((40, 36, 22, 12), (118, 46, 26, 14), (88, 62, 16, 10)):
            n = 7
            top = [(x + w * i / n, y + rnd(i, x, seed, 1.6)) for i in range(n + 1)]
            low = [(x + w * i / n, y + h + rnd(i, y, seed, 2.0)) for i in range(n + 1)]
            for (xa, ya), (xb, yb), (xc, yc), (xd, yd) in zip(top, top[1:], low[1:], low):
                cv.sheet([(xa, ya, plane.at(ya) + 4.6), (xb, yb, plane.at(yb) + 4.6), (xc, yc, plane.at(yc) + 4.6), (xd, yd, plane.at(yd) + 4.6)],
                         ("ink", 0), thick=0.4)
            for rx in range(x + 4, x + w - 1, 8):
                cv.sheet([(rx, y + 1, plane.at(y) + 5.2), (rx + 2.4, y + 1, plane.at(y) + 5.2),
                          (rx + 2.4, y + h - 1, plane.at(y + h) + 5.2), (rx, y + h - 1, plane.at(y + h) + 5.2)], ("wood", 1.5), thick=0.6)
    else:                                               # a wagon sheet battened down over them
        x0, x1, y0, y1 = 34, 150, 35, 74
        cv.cloth(x0, x1, y0, y1, lambda X, Y: 13 - (83 - Y) * P.SLOPE + 5.2 + np.abs(np.sin((X - x0) / 116 * math.pi * 3)) * 1.6
                 + np.sin(X * 0.36 + Y * 0.3) * 0.5 + np.sin(X * 0.17 - Y * 0.35) * 0.5, ("canvas", 1.9), step=1.3, thick=2.5)
        for bx in (38, 80, 122, 146):
            cv.sheet([(bx, y0 - 1, plane.at(y0) + 7.4), (bx + 3, y0 - 1, plane.at(y0) + 7.4), (bx + 3, y1 + 1, plane.at(y1) + 7.4),
                      (bx, y1 + 1, plane.at(y1) + 7.4)], ("wood", 2.2), thick=2)
        for bx in (39, 81, 123, 147):
            for y in (y0 + 3, y1 - 4):
                cv.sheet([(bx, y, plane.at(y) + 7.8), (bx + 1.2, y, plane.at(y) + 7.8), (bx + 1.2, y + 1.2, plane.at(y) + 7.8), (bx, y + 1.2, plane.at(y) + 7.8)],
                         ("iron", 1), thick=0.4)


def _cabin_window(cv, cx, glass, seed) -> None:
    x = cx // 2 - 7
    if glass:
        for sx in (cx - 25, cx + 15):
            P._shutter(cv, sx, 95, 10, 25, "sage")
        P.pane(cv, x, 48, 13, 11, "honey", True)
    else:
        X, p = x * 2, cv.p + 3
        cv.block(X - 1, 95, 28, 24, p + 0.4, ("bark", 0), deep=3, cut=0)
        for i in range(4):
            cv.block(X, 96.2 + i * 5.6, 26, 5, p + 1.6 + rnd(i, cx, seed, 0.4), ("shake", 1.7 + rnd(i, cx, seed + 1, 0.5)), deep=1, cut=0.6)
            cv.mark(X + 3 + h2(i, cx, seed + 2) * 14, 98 + i * 5.6, 7, 1, -0.7)
        cv.sheet([(X, 97, p + 3.6), (X + 4, 95.5, p + 3.6), (X + 26, 116, p + 3.6), (X + 22, 118, p + 3.6)], ("shake", 2.5), thick=1.2)
        for q in ((X + 2, 97.5), (X + 23, 116)):
            cv.lump(*q, p + 3.8, 0.9, 0.9, ("iron", 1), n=6)
        for a, b, w, h in ((X - 3, 94, 3, 24), (X + 26, 94, 3, 24), (X - 4, 92, 34, 3.4)):
            cv.block(a, b, w, h, p + 3, ("wood", 2.5), deep=5, cut=0.7)
    cv.block(cx - 16, 118, 32, 4, cv.p + 7, ("honey", 2.7), deep=7, cut=0.9)
    cv.block(cx - 15, 116.6, 30, 2.2, cv.p + 7, ("snow", 3), deep=5, cut=0.8, snow=True)


def cabin(cv, seed, roof="new", loft=False, glass=True) -> None:
    """The whole front: 200 x 148, its foot's middle at (100, 140)."""
    seed = 31                                           # every state is the same cabin
    _walls(cv, seed, roof == "new")
    cv.p = 4.2
    own.plank_door(cv, 50, 69, 23, "honey", w=12)
    for cx in (53, 147):
        _cabin_window(cv, cx, glass, seed)
    cv.p = 0.0
    cv.eave_p = 13.0
    for k, x in enumerate(range(12, 190, 13)):          # rafter tails under the eave
        cv.block(x, 82, 3, 4, 11.5, ("wood", 2 + 0.3 * (k % 2)), deep=9, cut=0.6)
    _cabin_roof(cv, seed, roof)
    if loft:
        cv.eave_p = 4.0
        P.gable(cv, 50, 36, 19, "cedar" if roof == "new" else "shake", "wood", "honey", seed, window=True, lit=True)
    for x in (20, 74, 120, 176):
        if h2(x, 1, seed) < 0.8:
            P.tuft(cv, x, 141, 7, seed + x, 6)


def chimney(cv, seed) -> None:
    """Granite and river stone from the ground up: 36 x 146."""
    P._masonry(cv, 4, 92, 28, 50, seed, "stone", course=8, light=1, deep=20)
    for i in range(4):                                  # the shoulders
        cv.block(4 + i * 1.2, 90 - i * 3, 28 - i * 2.4, 4, 1.6 - i * 0.3, ("stone", 3.4 - 0.3 * (i % 2)), deep=20, cut=1)
    P._masonry(cv, 8, 10, 20, 72, seed + 1, "stone", course=7, light=1, deep=16)
    cv.block(5, 5, 26, 5.6, 4, ("stone", 3.6), deep=20, cut=1.2)
    cv.block(5, 3.6, 26, 3.2, 4.4, ("snow", 3), deep=20, cut=1.2, snow=True)
    P.tuft(cv, 5, 143, 5, seed, 6)
    P.tuft(cv, 22, 143, 5, seed + 1, 7)


def lean_to(cv, seed, chinked=True) -> None:
    """The kitchen on the east end: 80 x 92, the cabin's corner at (4, 88)."""
    seed = 47
    cv.block(4, 46, 62, 42, -2.2, ("shake", 2.4) if chinked else ("bark", 0), deep=2, cut=0)
    for j in range(5):
        cy = 52 + j * 8
        r = 4 + rnd(j, 1, seed, 0.25) - (0 if chinked else 0.25)
        cv.rod(4, cy, 68, cy, r, 0, ("wood", 2.2 + rnd(j, 2, seed, 0.4)), n=18)
        for i in range(3):
            cv.mark(8 + h2(i, j, seed) * 46, cy - 2 + h2(i, j, seed + 1) * 4, 5 + h2(i, j, seed + 2) * 9, 1, -0.8)
        for rr, t, o in ((r, 3.2, 0), (r * 0.62, 2.5, 0.3), (r * 0.28, 3.3, 0.5)):
            cv.disc(66, cy, rr, 6 + (j % 2) * 1.4 + o, ("wood", t), deep=8 if not o else 1, n=14 if not o else 9)
    cv.p = 4.2
    P.pane(cv, 14, 29, 9, 8, "honey", True)
    cv.block(26, 74, 22, 3.6, 10, ("honey", 2.7), deep=6, cut=0.8)
    cv.p, cv.eave_p = 0.0, 13.0
    plane = P.Plane(0, 76, 16, 50, 8, 13)
    P.slab(cv, plane, "bark")
    P.shingles(cv, plane, "cedar", seed, course=7, tile=9, lift=2)
    P.hip_caps(cv, plane, "cedar", seed, course=7)
    P.ridge_cap(cv, plane, "cedar", seed, 13)
    P.blanket(cv, plane, seed)
    P.stovepipe(cv, 27, 3, 17)
    P.tuft(cv, 44, 89, 6, seed, 6)


def latch(cv, seed) -> None:
    """Anderson's forged latch and strap hinges, for the door: 24 x 46."""
    for y in (9, 34):
        cv.block(1, y, 14, 2.4, 3, ("iron", 2.2), deep=1, cut=0.5)
        cv.lump(15, y + 1.2, 3, 1.6, 1.6, ("iron", 2.4), n=8)
    cv.block(17, 21, 2.6, 8, 3, ("iron", 2.4), deep=1, cut=0.6)
    cv.block(14, 23, 8, 1.8, 4, ("iron", 2.8), deep=1, cut=0.4)


FONT = {"T": "111 010 010 010 010", "H": "101 101 111 101 101", "E": "111 100 110 100 111", "G": "111 100 101 101 111",
        "U": "101 101 101 101 111", "A": "010 101 111 101 101", "R": "110 101 110 101 101", "D": "110 101 101 101 110",
        "I": "1 1 1 1 1", "N": "1001 1101 1011 1001 1001", " ": "0 0 0 0 0"}


def nameplate(cv, seed) -> None:
    """GUARDIAN, carved and painted, to fit between the porch posts: 40 x 14."""
    cv.block(1, 2, 37, 10, 3, ("wood", 3.4), deep=3, cut=1.1)
    cv.block(2.6, 3.4, 34, 7.2, 3.1, ("wood", 1.7), deep=1, cut=0.3)
    x = 4
    for g in "GUARDIAN":
        rows = FONT[g].split()
        for j, row in enumerate(rows):
            for i, on in enumerate(row):
                if on == "1":
                    cv.R(x + i, 5 + j, 1, 1, ("cream", 4))
        x += len(rows[0]) + 1


def window_box(cv, seed) -> None:
    """36 x 18."""
    cv.p = 0
    P.flower_box(cv, 2, 2, 14, 31)
    cv.block(3, 5, 30, 3, 9, ("snow", 3), deep=5, cut=1, snow=True)


def doorstep(cv, seed) -> None:
    """The flat stone at the door: 32 x 10."""
    flat(cv, 1, 1, 29, 5, 6, ("stone", 3.3))
    cv.block(1.4, 5.6, 28.4, 2.8, 6, ("stone", 2.4), deep=6, cut=0.9)


def porch_deck(cv, seed) -> None:
    """Anderson's deck: 188 x 24."""
    x, k = 2, 0
    while x < 186:
        w = min(8, 186 - x)
        t = 2.4 + rnd(k, 1, seed, 0.45)
        flat(cv, x, 2, w - 0.3, 13, 16 + rnd(k, 2, seed, 0.3), ("honey", t))
        if h2(k, 3, seed) < 0.6:
            cv.mark(x + 2 + h2(k, 4, seed) * 3, 4 + h2(k, 5, seed) * 5, 1, 4, -0.7)
        cv.mark(x + 3, 13, 1, 1, -1.4)
        x += w
        k += 1
    cv.block(2, 14.6, 184, 5, 16, ("honey", 1.9), deep=5, cut=0.8)
    for i in range(5):
        cv.mark(8 + h2(i, 6, seed) * 160, 16 + i % 3, 12, 1, -0.7)


def porch_steps(cv, seed) -> None:
    """Two plank steps: 36 x 12."""
    for i, (x, w) in enumerate(((1, 33), (3, 29))):
        flat(cv, x, 0.6 + i * 4, w, 2.4, 10 + i * 6, ("honey", 2.9))
        cv.block(x, 3 + i * 4, w, 1.8, 10 + i * 6, ("honey", 1.6), deep=5, cut=0.5)


def porch_front(cv, seed) -> None:
    """Posts to the eave and a rail either side of the steps: 188 x 82, the
    deck's edge at row 80."""
    for x in (6, 74, 114, 182):
        cv.rod(x, 5, x, 80, 3, 6, ("wood", 2.6), n=16)
        cv.block(x - 4, 3, 8, 4, 10, ("wood", 2.7), deep=8, cut=0.9)
        cv.block(x - 4, 76, 8, 4, 10, ("wood", 2.7), deep=8, cut=0.9)
        cv.mark(x - 1, 14 + h2(x, 1, seed) * 12, 1, 8, -0.7)
        cv.mark(x + 1, 44 + h2(x, 2, seed) * 14, 1, 7, -0.7)
        for s in (-1, 1):
            if 4 < x + s * 9 < 184:
                cv.rod(x + s * 2, 16, x + s * 10, 7, 1.4, 6, ("wood", 2.5), n=8)
    for a, b in ((8, 72), (116, 180)):
        for x in range(a + 5, b - 2, 8):
            cv.rod(x, 68, x, 79, 1.2, 6, ("wood", 2.7), n=8)
        cv.rod(a, 67.4, b, 67.4, 2.2, 7, ("wood", 2.9), n=12)
        cv.rod(a, 77, b, 77, 1.3, 6.5, ("wood", 2.5), n=8)
        cv.block(a, 64, b - a, 2.4, 9, ("snow", 3), deep=4, cut=0.9, snow=True)


# ============================================================ canvas on poles
def ridge_tent(cv, cx, foot, half, wall, rise, deep, ramp, seed, door=(9, 14), flap=5, tone=2.7, inside=None, lace=("crimson", 2.4)) -> None:
    """A ridge tent from the front, running back `deep`: side walls `wall`
    high, the ridge `rise` over them, its door between `door` (top and foot
    half widths) with a flap tied back on each side."""
    v = lambda x, y, d, out=0.0: (lambda q: (q[0], q[1] + d, q[2]))(spot(x, y, out))
    eave, top = foot - wall, foot - wall - rise
    n, m = 7, 8
    for s in (-1, 1):                                   # the roof's two slopes, sagging between the ridge and the wall
        pts = []
        for j in range(m + 1):
            for i in range(n + 1):
                a, b = i / n, j / m
                sag = math.sin(a * math.pi) * (1.4 + 0.8 * math.sin(b * math.pi * 3) ** 2) + math.sin(b * math.pi) * (1 - a) * 1.2
                pts.append(v(cx + s * (half + 1.5) * a, top + rise * a + sag, b * deep, 1.6))
        k = n + 1
        faces = [[j * k + i, j * k + i + 1, j * k + k + i + 1, j * k + k + i] for j in range(m) for i in range(n)]
        cv.add(pts, faces if s > 0 else [f[::-1] for f in faces], ramp, tone, True, world=True)
        up = [(x, y, z + 1.6) for x, y, z in pts]
        cv.add(up, faces if s > 0 else [f[::-1] for f in faces], "snow", 2.7, True, snow=True, world=True)
        lip = [v(cx, top - 1.4, 0, 2), v(cx + s * (half + 2), eave - 1.4, 0, 2), v(cx + s * (half + 2), eave + 1.6, 0, 2), v(cx, top + 1.6, 0, 2)]
        cv.add(lip, [[0, 1, 2, 3] if s < 0 else [3, 2, 1, 0]], "snow", 2.9, snow=True, world=True)
        if wall:                                        # its side wall, hardly seen
            cv.add([v(cx + s * half, eave, 0), v(cx + s * half, eave, deep), v(cx + s * half, foot, deep), v(cx + s * half, foot, 0)],
                   [[0, 1, 2, 3] if s < 0 else [3, 2, 1, 0]], ramp, tone, world=True)

    def edge(x):                                        # how high the front is at x
        return top + rise * min(abs(x - cx) / half, 1)
    x = cx - half
    w = 2 * half / 26
    for i in range(26):                                 # the front, in soft folds from the ridge
        xa, xb = x + i * w, x + (i + 1) * w
        f = lambda u: 0.7 * math.sin((u - cx) * 0.55) + 0.5 * math.sin((u - cx) * 0.21 + 1)
        cv.add([(xa, edge(xa), 0), (xb, edge(xb), 0), (xb, foot, f(xb) + 1.0), (xa, foot, f(xa) + 1.0)], [[3, 2, 1, 0]], ramp, tone, True)
    for y in range(int(top), int(foot)):
        hw = half * min((y - top) / max(rise, 1), 1)
        cv.cover(cx - hw, y, hw * 2, 1, 1)
    dt = foot - door[2] if len(door) > 2 else top + (foot - top) * 0.36
    a, b = door[0], door[1]
    cv.sheet([(cx - a, dt, 2), (cx + a, dt, 2), (cx + b, foot, 2), (cx - b, foot, 2)], ("bark", 0), thick=0.4)
    for y in range(int(dt), int(foot)):
        k = (y - dt) / (foot - dt)
        cv.cover(cx - a - (b - a) * k, y, 2 * (a + (b - a) * k), 1, 2)
    if inside:
        inside(cv, cx, foot, b)
    for s in (-1, 1):                                   # flaps rolled back and tied
        q = [(cx + s * a, dt, 2.4), (cx + s * (a + flap * 0.8), dt + 2, 5), (cx + s * (b + flap), foot, 7), (cx + s * b, foot, 2.6)]
        mid = (foot + dt) / 2 + 2
        tie = (cx + s * ((a + b) / 2 + flap * 0.45), mid, 6.5)
        cv.add([q[0], q[1], tie, (cx + s * (a + b) / 2, mid, 2.5), q[2], q[3]], [f if s < 0 else f[::-1] for f in ([0, 3, 2, 1], [3, 5, 4, 2])], ramp, tone - 0.1)
        cv.add([q[1], (q[1][0] + s * 1.6, q[1][1] + 2, 2), (tie[0] + s * 1.6, mid, 2), tie, q[2], (q[2][0] + s * 2, foot, 2)],
               [f if s < 0 else f[::-1] for f in ([0, 3, 2, 1], [3, 4, 5, 2])], ramp, tone - 0.6)
        cv.rod(tie[0] - 2, mid, tie[0] + 2, mid, 1.0, 7, lace, n=6)
    for s in (-1, 1):                                   # guy lines to their stakes
        gx = cx + s * (half + 8)
        cv.rod(cx + s * half, eave + (0 if wall else -6), gx, foot - 1, 0.45, 2, ("canvas", 2), n=4)
        cv.rod(gx, foot - 4, gx + s * 0.6, foot + 1, 0.9, 3, ("wood", 2), n=6)
    cv.rod(cx, top - 4, cx, top + 1, 1.6, 0.5, ("wood", 2.4), n=8)
    cv.mark(cx - half, foot - 2, half * 2, 2, -0.6)


def gear_tent(cv, seed) -> None:
    """124 x 78; its front's middle at (60, 66)."""
    ridge_tent(cv, 60, 66, 44, 22, 28, 34, "canvas", 5, door=(10, 14, 40), flap=8, tone=2.75)
    for x in (24, 34):
        cv.block(x, 52, 2, 14, 8, ("wood", 1.8), deep=2, cut=0.5)
    cv.block(18, 47, 23, 8, 9, ("wood", 2.8), deep=2, cut=1)       # GEAR, on a plank
    x = 21
    for g in "GEAR":
        for j, row in enumerate(FONT[g].split()):
            for i, on in enumerate(row):
                if on == "1":
                    cv.R(x + i, 49 + j, 1, 1, ("bark", 0))
        x += 5 if g != "R" else 4


def tent_floor(cv, seed) -> None:
    """The plank floor it stands on, and the step: 100 x 20."""
    x, k = 2, 0
    while x < 96:
        w = min(8, 96 - x)
        flat(cv, x, 1, w - 0.3, 6, 10 + rnd(k, 2, seed, 0.3), ("wood", 2.5 + rnd(k, 1, seed, 0.4)))
        cv.block(x, 6.8, w - 0.5, 4, 10, ("wood", 1.8 + rnd(k, 3, seed, 0.3)), deep=6, cut=0.6)
        x += w
        k += 1
    flat(cv, 35, 11, 28, 3, 18, ("honey", 2.7))
    cv.block(35, 13.8, 28, 2.6, 18, ("honey", 1.7), deep=6, cut=0.6)


for _roof in ("old", "patched", "new"):
    for _loft in (False, True):
        for _glass in (False, True):
            shapes.MORE[f"{DIR}cabin_{_roof}{'_loft' * _loft}{'_glass' * _glass}"] = (
                200, 148, lambda cv, seed, r=_roof, lo=_loft, g=_glass: cabin(cv, seed, r, lo, g), "snow lit")
shapes.MORE.update({
    DIR + "chimney": (36, 146, chimney, "snow"),
    DIR + "kitchen": (80, 92, lean_to, "snow lit"),
    DIR + "kitchen_old": (80, 92, lambda cv, seed: lean_to(cv, seed, False), "snow lit"),
    DIR + "latch": (24, 46, latch, ""),
    DIR + "nameplate": (40, 14, nameplate, ""),
    DIR + "window_box": (36, 18, window_box, "snow"),
    DIR + "doorstep": (32, 10, doorstep, ""),
    DIR + "porch_deck": (188, 24, porch_deck, ""),
    DIR + "porch_steps": (36, 12, porch_steps, ""),
    DIR + "porch_front": (188, 82, porch_front, "snow"),
    DIR + "gear_tent": (124, 78, gear_tent, "snow"),
    DIR + "tent_floor": (100, 20, tent_floor, ""),
})
