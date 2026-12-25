"""The buildings with a shape of their own, and the painters' odd helpers
(tall windows, hay, tent doors, granite piers) as solid things."""
from __future__ import annotations

import math

import numpy as np

import parts as P
import fine
import kit as T
import shapes
from parts import PORCH, h2, rnd, top_of

INK = T.INK
import camps  # noqa: E402
import landmarks as L  # noqa: E402
import special as S  # noqa: E402
import tents as N  # noqa: E402

D_ = shapes._odd


# ============================================================ small helpers
def tall_window(cv, cx, y, h, lit, trim="cream"):
    for sx in (cx - 6, cx + 4):
        P._shutter(cv, sx * 2, y * 2 - 2, 6, h * 2 + 4, "green")
    X, Y, W, H = (cx - 3) * 2, y * 2 - 2, 14, h * 2 + 2
    p = cv.p + 1
    cv.block(X, Y, W, H, p + 0.3, ("ink", 0), deep=2, cut=0)
    P.glazing(cv, X + 2, Y + 2, W - 4, H - 3, lit)
    cv.block(X + 6, Y + 2, 2, H - 2, p + 1.5, (trim, 2.9), deep=1, cut=0.5)
    cv.block(X, Y + H // 2 - 1, W, 2, p + 1.8, (trim, 2.9), deep=1, cut=0.5)
    for sx in (X, X + W - 2):
        cv.block(sx, Y, 2, H, p + 2.6, (trim, 2.9), deep=3, cut=0.6)
    cv.block(X - 1, Y - 1, W + 2, 3, p + 3.4, (trim, 3.1), deep=4, cut=0.7)
    cv.block(X - 1, Y + H, W + 2, 3, p + 4.6, (trim, 3.1), deep=5, cut=0.8)


def hay(cv, x, bottom, rows):
    for r in range(rows):
        X, Y = x * 2, (bottom - 6 - r * 6) * 2
        p = cv.p + 12 - r * 2
        cv.block(X, Y, 20, 12.6, p, ("gold", 1.4), deep=11, cut=1.6)
        for k in range(16):                             # stalks
            cv.mark(X + 1 + h2(k, r, x) * 16, Y + 1 + h2(k, r + 7, x) * 10, 2 + h2(k, 9, x) * 3, 1, 0.7 if k % 2 else -0.7)
        for k in (4, 14):
            cv.block(X + k, Y - 0.2, 1.4, 13, p + 0.5, ("bark", 2.4), deep=11, cut=0.3)


S.tall_window, S.hay = tall_window, hay


# ================================================================== canvas
def floor(cv, kind, x, y, w, ground, seed):
    X, Y, W, G = x * 2, y * 2, w * 2, ground * 2 + 2
    if kind in ("deck", "piers"):
        old = cv.eave_p
        P.deck(cv, x, y, w, "honey")
        cv.eave_p = old
    if kind == "deck":
        k, xx = 0, X + 1
        while xx < X + W - 2:                           # the skirt's upright boards
            bw = min(7, X + W - 1 - xx)
            cv.block(xx, Y + 5.8, bw - 0.6, G - Y - 5.8, PORCH + rnd(k, 3, seed, 0.3), ("wood", 1.7 + rnd(k, 4, seed, 0.5)), deep=3, cut=0.5)
            xx += bw
            k += 1
    elif kind == "piers":
        cv.block(X + 2, Y + 5.8, W - 4, G - Y - 5.8, 2, ("ink", 0), deep=2, cut=0)
        for i in range(3):
            px = X + 2 + i * (W - 16) // 2
            cv.block(px, Y + 5.8, 12, G - Y - 5.8, PORCH + 1.5, ("stone", 2.9), deep=9, cut=1.4, tilt=(0.6, 0))
    else:
        xx, k = X, 0
        while xx < X + W:                               # a laid stone pad
            bw = min(15 + round(h2(k, 1, seed) * 9), X + W - xx)
            if X + W - xx - bw < 7:
                bw = X + W - xx
            cv.block(xx, Y + 1, bw - 0.6, G - Y - 1, PORCH + 1 + rnd(k, 2, seed, 0.3), ("stone", 3.1 + rnd(k, 3, seed, 0.5)), deep=PORCH + 2, cut=1.1)
            xx += bw
            k += 1


def plank_door(cv, cx, bottom, h, color, w=9, screen=False, lit=False):
    x, y = cx - w // 2, bottom - h + 1
    X, Y, W, H = x * 2, y * 2, w * 2, h * 2
    p = cv.p + 3
    cv.block(X - 1, Y - 1, W + 2, H + 1, p, ("ink", 0), deep=2, cut=0)
    n = 4
    for i in range(n):
        cv.block(X + W * i / n, Y, W / n - 0.5, H, p + 1.2 + rnd(i, 1, cx, 0.15), (color, 2.1 + rnd(i, 2, cx, 0.35)), deep=1, cut=0.5)
    if screen:
        gh = H - 15
        cv.cover(X + 3, Y + 3, W - 6, gh, p + 1.2)
        cv.raise_by, old = 0.2, cv.raise_by
        cv.R(X + 3, Y + 3, W - 6, gh, ("iron", 0))
        for j in range(gh):
            for i in range(j % 2, W - 6, 2):
                cv.P(X + 3 + i, Y + 3 + j, ("iron", 1))
        for k in range(min(gh - 2, W - 9)):
            cv.P(X + W - 6 - k, Y + 4 + k, ("iron", 2))
        if lit:
            cv.Light(X + 3, Y + 3, W - 6, gh, Y + 3 + gh // 2)
        cv.raise_by = old
        q = p + 2.6
        for a, b, ww, hh in ((X, Y, 3, H), (X + W - 3, Y, 3, H), (X, Y, W, 3), (X, Y + gh + 3, W, 3), (X, Y + H - 3, W, 3)):
            cv.block(a, b, ww, hh, q, (color, 2.3), deep=1.4, cut=0.6)
    else:
        for yy in (Y + 4, Y + H - 7):
            cv.block(X + 1, yy, W - 2, 3.4, p + 2.4, (color, 2.5), deep=1.4, cut=0.6)
    cv.lump(X + W - 4, Y + H // 2 + 4, p + 3.4, 1.3, 1.3, ("gold", 2.4))
    f = p + 3.8
    for sx in (X - 3, X + W):
        cv.block(sx, Y - 2, 3, H + 2, f, ("honey", 2.6), deep=4, cut=0.7)
    cv.block(X - 4, Y - 4, W + 8, 3.4, f + 0.8, ("honey", 2.9), deep=5, cut=0.8)


def flap(cv, x, y, w, h, lit, ramp="canvas"):
    X, Y, W, H = x * 2, y * 2, w * 2, h * 2
    p = cv.p + 2.6
    cv.block(X - 1.5, Y - 1, W + 3, H + 2.5, p + 0.4, (ramp, 1.4), deep=2, cut=0.6)
    P.glazing(cv, X, Y, W, H, lit)
    cv.block(X + W // 2 - 0.5, Y, 1, H, p + 1.2, ("iron", 1), deep=1, cut=0.2)
    cv.rod(X - 2, Y - 3, X + W + 2, Y - 3, 3.0, p + 1.6, (ramp, 2.4), n=12)
    for tx in (X + 3, X + W - 5):
        cv.rod(tx, Y - 3, tx + 1.6, Y - 3, 3.3, p + 1.6, ("honey", 2), n=12)


def post3(cv, x, y, h):
    cv.block(x * 2, y * 2, 6, h * 2, cv.p + 4.6, ("honey", 2.5), deep=5, cut=0.9)
    for k in range(3, h * 2 - 6, 12):
        cv.mark(x * 2 + 2 + (k % 2), y * 2 + k, 1, 5, -0.6)


def collar(cv, x, y):
    X, Y = x * 2, y * 2
    cv.block(X - 8, Y, 18, 4, cv.front(X - 8, Y, 18, 4) - 2, ("iron", 2.2), deep=8, cut=0.6)


def towel(cv, x, b, a, z):
    X, B = x * 2, b * 2 + 1
    p = PORCH - 2
    for px in (X - 1, X + 18):
        cv.block(px, B - 18, 2, 18, p, ("honey", 2.4), deep=2, cut=0.5)
    cv.rod(X - 2, B - 18, X + 20, B - 18, 1.2, p, ("honey", 2.8), n=8)
    for i in range(6):
        c = (a, 2.1) if i % 2 == 0 else (z, 2.6)
        cv.sheet([(X + 3 + i * 2, B - 19.5, p + 1.6), (X + 5 + i * 2, B - 19.5, p + 1.6), (X + 5 + i * 2, B - 5, p + 2.2 + (i % 3) * 0.5),
                  (X + 3 + i * 2, B - 5 + (i % 2), p + 2.4)], c, thick=0.8)


def cooler(cv, x, b, a, z):
    X, B = x * 2, b * 2 + 1
    p = PORCH - 1
    cv.block(X + 1, B - 8, 18, 8, p, (a, 2), deep=9, cut=1.2)
    cv.block(X, B - 12, 20, 4.4, p + 0.8, ("cream", 2.9), deep=10, cut=1.2)
    cv.block(X + 8, B - 9, 4, 3, p + 1.6, ("iron", 2.4), deep=2, cut=0.5)


def pack(cv, x, b, a, z):
    X, B = x * 2, b * 2 + 1
    p = PORCH - 3
    cv.block(X + 3, B - 17, 14, 17, p, (a, 2), deep=8, cut=2.4)
    cv.block(X + 2.4, B - 18, 15, 6, p + 1, (a, 2.4), deep=9, cut=1.8)
    cv.block(X + 5, B - 8.4, 10, 7, p + 2, (a, 2.2), deep=3, cut=1.4)
    for sx in (X + 6, X + 12.6):
        cv.block(sx, B - 16, 1.4, 9, p + 2.2, ("honey", 2.2), deep=2, cut=0.3)
        cv.block(sx - 0.3, B - 9.4, 2, 1.6, p + 2.8, ("gold", 2.4), deep=1, cut=0.3)
    cv.rod(X + 1, B - 20, X + 19, B - 20, 2.7, p - 2, (z, 2.1), n=12)
    for sx in (X + 5, X + 13):
        cv.rod(sx, B - 20, sx + 1.4, B - 20, 3, p - 2, ("bark", 2), n=12)


def chair(cv, x, b, a, z):
    X, B = x * 2, b * 2 + 1
    p = PORCH - 6
    for px in (X, X + 16):
        cv.block(px, B - 21, 2.2, 21, p, ("honey", 2.5), deep=2, cut=0.6)
        cv.block(px, B - 8, 2.2, 8, p + 7, ("honey", 2.5), deep=2, cut=0.6)
        cv.block(px - 0.4, B - 12, 3, 1.8, p + 7.4, ("honey", 2.8), deep=8, cut=0.5)
    cv.cloth(X + 2, X + 16, B - 20, B - 12, lambda u, v: p + 1 - np.sin((u - X - 2) / 14 * math.pi) * 2, (a, 2.1), step=1)
    cv.block(X + 1, B - 9, 16, 2.4, p + 7, (a, 2.4), deep=8, cut=0.8)


def chest(cv, x, b, a, z):
    X, B = x * 2, b * 2 + 1
    p = PORCH - 1
    cv.block(X, B - 7, 20, 7, p, (a, 2), deep=9, cut=0.7)
    cv.block(X - 0.3, B - 10, 20.6, 3.6, p + 0.6, (a, 2.5), deep=10, cut=0.9)
    for sx in (X + 3, X + 15):
        cv.block(sx, B - 10.2, 1.6, 10, p + 1.2, ("iron", 2), deep=10, cut=0.3)
    cv.block(X + 8.4, B - 8, 3, 3.4, p + 1.4, ("gold", 2.2), deep=1, cut=0.5)
    q = p - 3                                           # a lantern on it
    cv.block(X + 7, B - 18, 7, 7, q, ("gold", 3), deep=6, cut=0)
    cv.raise_by, old = 0.1, cv.raise_by
    cv.R(X + 7, B - 18, 7, 7, ("gold", 2))
    cv.R(X + 8, B - 17, 4, 5, ("gold", 3))
    cv.raise_by = old
    for sx in (X + 6.6, X + 10, X + 13.4):
        cv.block(sx, B - 18, 0.9, 7, q + 0.7, ("iron", 1.7), deep=1, cut=0.2)
    cv.block(X + 6, B - 11.6, 9, 1.6, q + 1, ("iron", 2), deep=7, cut=0.4)
    cv.rod(X + 10.5, B - 18, X + 10.5, B - 21, 4.4, q - 3, ("iron", 2.3), r1=1.4, n=10)


def boots(cv, x, b, a, z):
    X, B = x * 2, b * 2 + 1
    p = PORCH - 1
    for i in (0, 9):
        cv.block(X + i + 1, B - 11, 5, 10, p, ("honey", 1.3), deep=5, cut=1.4)
        cv.block(X + i + 2, B - 4.6, 7.4, 3.8, p + 0.4, ("honey", 1.7), deep=5, cut=1.4)
        cv.block(X + i + 1, B - 1.2, 8.6, 1.2, p + 0.7, ("bark", 1), deep=5, cut=0.2)
        cv.block(X + i + 0.8, B - 12, 5.4, 2, p + 0.4, ("crimson", 2.6), deep=5, cut=0.6)


def _stick(cv, X, Y, p, k):
    cv.disc(X + 4, Y + 4, 3.9, p, ("honey", 2.7), deep=9, n=7)
    cv.disc(X + 4, Y + 4, 2.2, p + 0.3, ("honey", 2.0), deep=1, n=9)
    cv.disc(X + 4, Y + 4, 0.9, p + 0.5, ("honey", 3), deep=1, n=7)


def logs(cv, x, b, a, z):
    for k, (px, py) in enumerate(((x, b - 3), (x + 4, b - 3), (x + 2, b - 6))):
        _stick(cv, px * 2, py * 2 - 1, PORCH - 1 + rnd(k, 1, x, 0.6), k)


def wood(cv, x, b, a, z):
    for j, n in enumerate((3, 2, 1)):
        for i in range(n):
            _stick(cv, (x + i * 4 + j * 2) * 2, (b - 3 - j * 3) * 2 - 1, PORCH - 1 + rnd(i, j, x, 0.6), i)


N.floor, N.plank_door, N.flap, N.post3, N.collar = floor, plank_door, flap, post3, collar
N.THINGS.update(towel=towel, cooler=cooler, pack=pack, chair=chair, chest=chest, boots=boots, wood=wood, logs=logs)

_skirt = camps.skirt


def skirt(cv, camp, x, base, w, seed):
    X, B, W = x * 2, base * 2, w * 2
    if camp == "glen_aulin":                            # river cobbles
        i, n = X, 0
        while i < X + W:
            sw = min(6 + h2(n, 3, seed) * 4, X + W - i)
            tall = 8 + h2(n, 5, seed) * 2.5
            if sw > 3:
                cv.lump(i + sw / 2, B - tall / 2, 3, sw / 2 + 0.3, tall / 2, ("stone", 2.6 + rnd(n, 7, seed, 0.8)), deep=4)
            i, n = i + sw, n + 1
        cv.cover(X, B - 9, W, 9, 6)
    elif camp == "vogelsang":
        old, cv.p = cv.p, 3.5
        fine._masonry(cv, X, B - 10, W, 10, seed + 11, "stone", course=5, light=1, deep=5)
        cv.p = old
        i, k = X, 0
        while i < X + W:
            bw = min(9 + round(h2(k, 6, seed) * 6), X + W - i)
            cv.block(i, B - 12.4, bw - 0.6, 2.8, 5.6, ("stone", 3.4 + rnd(k, 2, seed, 0.4)), deep=6, cut=0.7)
            i, k = i + bw, k + 1
    elif camp == "merced_lake":
        k = 0
        for i in range(int(X), int(X + W), 7):
            cv.block(i, B - 10, min(6.4, X + W - i), 10, 3.4 + rnd(k, 1, seed, 0.2), ("wood", 2 + rnd(k, 2, seed, 0.5)), deep=3, cut=0.6)
            k += 1
        cv.block(X, B - 12.4, W, 2.6, 4.6, ("honey", 2.9), deep=5, cut=0.7)
    else:
        _skirt(cv, camp, x, base, w, seed)


camps.skirt = skirt


# ================================================================== granite
def _cap(cv, x, y, w):
    p = max(cv.front(x, y + 5, w, 3), 2) + 1.6
    cv.block(x, y, w, 5.2, p, ("stone", 3.6), deep=9, cut=1.2, tilt=(0.4, 0))
    cv.block(x, y - 1.6, w, 3, p + 0.4, ("snow", 3), deep=9, cut=1, snow=True)


L._cap = _cap


def log(cv, x, y, w, ramp="wood", d=9, ends=(True, True), seed=0):
    p = max(cv.front(x + w // 3, y, w // 3, d), cv.p)
    r = d / 2
    cv.rod(x, y + r, x + w, y + r, r, p + 1.5, (ramp, 2.2 + rnd(int(y), 1, seed, 0.3)), n=16)
    for k in range(w // 16):
        cv.mark(x + 6 + h2(k, y, seed) * max(1, w - 20), y + 2 + h2(k, y, seed + 1) * (d - 5), 4 + h2(k, y, seed + 2) * 9, 1, -0.8)
    for on, ex in zip(ends, (x + 4, x + w - 4)):
        if on:
            q = p + r + 3
            cv.disc(ex, y + r, r - 0.2, q, (ramp, 3), deep=6, n=14)
            cv.disc(ex, y + r, r * 0.6, q + 0.3, (ramp, 2.3), deep=1)
            cv.disc(ex, y + r, r * 0.28, q + 0.5, (ramp, 3.2), deep=1)


def rubble(cv, x, y, w, h, seed, n, ramp="stone"):
    for i in range(n):
        rx = x + h2(i, 1, seed) * max(1, w - 10)
        ry = y + h2(i, 2, seed) * max(1, h - 6)
        rw, rh = 5 + h2(i, 3, seed) * 5, 4 + h2(i, 4, seed) * 2
        cv.lump(rx + rw / 2, ry + rh / 2, 6 + (ry - y), rw / 2, rh / 2, (ramp, 2.7 + rnd(i, 5, seed, 0.6)), deep=4, n=6)


def grass(cv, x, y):
    P.tuft(cv, x, y, 8, x, 5)


D_.log, D_.rubble, D_.tuft = log, rubble, grass


def dome_tent(cv, seed, ramp):
    """Two crossed poles, taut nylon between them, a door tied back."""
    W, B = cv.W, cv.H - 3
    cx = W // 2 - 1
    H = B - 1
    wide = lambda y: 20.5 * np.sqrt(np.clip(1 - (1 - np.clip((y - 1) / H, 0, 1)) ** 2, 0.004, 1))

    def depth(X, Y):
        half = wide(Y)
        u = np.clip((X - cx - 0.5) / half, -1, 1)
        round_ = np.sqrt(np.clip(1 - u * u, 0, 1)) * half * 0.8
        # the fly is drawn tight over the poles and hollows between them
        ridge = np.abs(np.abs(u) - 0.62)
        return round_ - np.clip(ridge * 3.2, 0, 1) * 1.3 + 2
    cv.cloth(cx - 20, cx + 21, 1, B + 1, depth, (ramp, 2), edges=lambda y: (cx + 0.5 - float(wide(y)), cx + 0.5 + float(wide(y))), step=0.8, thick=1)
    for side in (-1, 1):                                # the poles in their sleeves
        pts = [(cx + 0.5 + side * 0.62 * float(wide(y)), y, float(depth(np.array(cx + 0.5 + side * 0.62 * wide(y)), np.array(float(y)))) + 0.4)
               for y in np.linspace(1.5, B, 9)]
        for (xa, ya, pa), (xb, yb, pb) in zip(pts, pts[1:]):
            cv.sheet([(xa - 0.6, ya, pa), (xa + 0.8, ya, pa), (xb + 0.8, yb, pb), (xb - 0.6, yb, pb)], (ramp, 0.7), thick=0.6)
    for y in range(12, B + 1):                          # the door
        half = min(7, y - 10)
        cv.R(cx - half + 1, y, half * 2 - 1, 1, ("bark", 0))
        if half > 3:
            cv.R(cx + 2, y, half - 2, 1, (ramp, 1 if (y + half) % 5 else 0))
    for y in range(12, B + 1):
        half = min(7, y - 10)
        cv.R(cx - half, y, 1, 1, (ramp, min(3, top_of(ramp))))
    for side in (-1, 1):
        x0 = cx + side * 17
        cv.rod(x0, 16, cx + side * 22, B, 0.4, 14, ("cream", 2.4), n=4)
        cv.rod(cx + side * 21.6, B - 2, cx + side * 21.6, B + 1, 0.8, 15, ("iron", 2.4), n=6)
    cv.cloth(cx - 20, cx + 21, 1, B * 0.62, lambda X, Y: depth(X, Y) + 1.6, ("snow", 2.4),
             edges=lambda y: (cx + 0.5 - float(wide(y)), cx + 0.5 + float(wide(y))), step=1.0, snow=True)


for _n, _v in list(D_.STRUCTURES.items()):
    if _v[0].__name__ == "dome_tent":
        D_.STRUCTURES[_n] = (dome_tent, *_v[1:])


# =================================================================== chapel
def chapel(cv, seed):
    """The Valley's 1879 chapel: board-and-batten, a steep gable, the bell
    tower standing out from its front under a shingled spire."""
    w, h = cv.w, cv.h
    cx, ground = w // 2, h - 3
    base = ground - 4
    apex, half = 36, 28
    X, B = cx * 2 + 1, base * 2
    # the nave's front, a board and a batten at a time
    foot = apex * 2 + half * 2
    x, i = -half * 2 - 1, 0
    while x < half * 2 + 1:
        bw = min(9, half * 2 + 1 - x)
        ya, yb = foot - (half * 2 - abs(x)), foot - (half * 2 - abs(x + bw))
        q = 0.8 + rnd(i, 1, seed, 0.2)
        cv.sheet([(X + x, ya, q), (X + x + bw, yb, q), (X + x + bw, B, q), (X + x, B, q)], ("wood", 2.1 + rnd(i, 2, seed, 0.4)), thick=3)
        ym = foot - (half * 2 - abs(x + bw))
        cv.block(X + x + bw - 1.4, ym + 1, 2, B - ym - 1, q + 1.2, ("wood", 2.5), deep=1.5, cut=0.5, cover=False)
        for k in range(3):
            cv.mark(X + x + 2 + h2(i, k, seed) * 5, foot + h2(i, k, seed + 1) * 70, 1, 5 + h2(i, k, seed + 2) * 8, -0.6)
        x += bw
        i += 1
    cv.cover(X - half * 2, 80, half * 4, B - 80, 2.2)
    # its roof, seen edge on
    for s in (-1, 1):
        x1, y1 = X + s * (half + 2.5) * 2, foot + 4
        x0, y0 = X, apex * 2 - 7
        for up, t, c, out in ((0, 5, ("cream", 3), 7), (-6.4, 5.6, ("green", 1.8), 9)):
            q = [(x0, y0 + up + 6, out), (x1, y1 + up, out), (x1, y1 + up + t, out), (x0, y0 + up + 6 + t, out)]
            cv.sheet(q if s > 0 else [q[1], q[0], q[3], q[2]], c, thick=26)
        n = 13
        for k in range(n):
            u = (k + 0.5) / n
            cv.block(x0 + (x1 - x0) * u - 3.4, y0 + (y1 - y0) * u - 3.2 + 3 * (1 - u), 6.8, 4.4, 10 + (k % 2) * 0.5, ("green", 1.9 + rnd(k, s, seed, 0.5)), deep=8, cut=0.9, cover=False)
        q = [(x0, y0 - 3, 11), (x1, y1 - 9, 11), (x1, y1 - 3, 11), (x0, y0 + 3, 11)]
        cv.sheet(q if s > 0 else [q[1], q[0], q[3], q[2]], ("snow", 2.8), thick=26, snow=True)
    T.corner_posts(cv, cx - half, apex + half + 5, half * 2 + 1, base - apex - half - 5, "cream")
    T.foundation(cv, 2, base, w - 4, 5, seed)
    for u in (cx - 18, cx + 18):
        S.arched(cv, u, 78, 21, True)
        cv.block(u * 2 - 9, 198, 20, 3, 5, ("cream", 3), deep=4, cut=0.8)
    # ---------------------------------------------------------- the tower
    tx, tw, out = cx - 10, 21, 8.0
    cv.p = out
    cv.cover(tx * 2, 62, tw * 2, B - 62, out)
    T.boards(cv, tx, 32, tw, base - 32, "honey", seed + 1, plank=4)
    for sx in (tx * 2, (tx + tw) * 2 - 6):
        cv.block(sx, 64, 6, B - 64, out + 3, ("cream", 2.8), deep=4, cut=0.9)
    for lx in (cx - 6, cx + 1):                         # the belfry's louvres
        X0 = lx * 2
        cv.block(X0, 76, 12, 24, out + 1.2, ("ink", 0), deep=1, cut=0)
        for j in range(78, 98, 4):
            cv.sheet([(X0 + 1, j, out + 1.4), (X0 + 11, j, out + 1.4), (X0 + 11, j + 3, out + 3), (X0 + 1, j + 3, out + 3)], ("bark", 3), thick=0.8)
        for a, b, ww, hh in ((X0 - 1, 75, 14, 2), (X0 - 1, 99, 14, 2.4), (X0 - 1, 75, 1.8, 26), (X0 + 11.2, 75, 1.8, 26)):
            cv.block(a, b, ww, hh, out + 3.4, ("honey", 2.7), deep=2, cut=0.5)
    for y in (66, 106):                                 # its mouldings
        cv.block(tx * 2 - 3, y, tw * 2 + 6, 3, out + 5.5, ("cream", 3), deep=6, cut=0.9)
        cv.block(tx * 2 - 1, y + 3, tw * 2 + 2, 2, out + 3.8, ("cream", 2.5), deep=4, cut=0.6)
    # the round window
    cv.disc(X, 127, 9, out + 3, ("cream", 3), deep=3, n=20)
    cv.disc(X, 127, 6.4, out + 3.2, ("ink", 0), deep=1, n=20)
    old, cv.raise_by = cv.raise_by, 0.2
    for dy in range(-6, 7):
        for dx in range(-6, 7):
            if dx * dx + dy * dy <= 34:
                c = ("cream", 2) if dx == 0 or dy == 0 else [("rose", 1), ("gold", 2), ("glass", 2), ("lupine", 1)][(dx > 0) + 2 * (dy > 0)]
                cv.R(int(X) + dx, 127 + dy, 1, 1, c)
                if dx and dy:
                    cv.Light(int(X) + dx, 127 + dy, 1, 1, 128)
    cv.raise_by = old
    T.door(cv, cx, base - 1, 22, "crimson", "cream", double=True)
    # the porch hood over it
    y0 = (base - 32) * 2
    for s in (-1, 1):
        q = [(X, y0, out + 14), (X + s * 27, y0 + 13, out + 14), (X + s * 27, y0 + 17, out + 14), (X, y0 + 4, out + 14)]
        cv.sheet(q if s > 0 else [q[1], q[0], q[3], q[2]], ("green", 2.2), thick=14)
        q = [(a, b - 2, c + 0.6) for a, b, c in q]
        cv.sheet(q if s > 0 else [q[1], q[0], q[3], q[2]], ("snow", 2.8), thick=14, snow=True)
    cv.sheet([(X, y0 + 4, out + 12.5), (X, y0 + 4, out + 12.5), (X + 23, y0 + 15, out + 12.5), (X - 23, y0 + 15, out + 12.5)], ("cream", 2.6), thick=2)
    cv.block(X - 25, y0 + 14, 50, 3, out + 14, ("cream", 3), deep=14, cut=0.8)
    cv.cover(X - 25, y0, 50, 17, out + 14)
    T.steps(cv, cx, base, ground, w=19)
    # ---------------------------------------------------------- the spire
    y0, y1 = 9, 64
    hw = lambda y: 1.5 + (y - y0) / (y1 - y0) * 21.5 + max(0, y - y1 + 9) * 0.35
    pf = lambda y: out + 4 - (y1 - y) * 0.42
    side = lambda s, k, back: (lambda y: (X + s * hw(y) * k, pf(y) - hw(y) * back))
    P.Facet(y0, y1, side(-1, 1, 0.75), side(-1, 0.46, 0)).lay(cv, "green", seed, 5, 6, 1.5)
    P.Facet(y0, y1, side(1, 0.46, 0), side(1, 1, 0.75)).lay(cv, "green", seed + 2, 5, 6, 1.5)
    P.Facet(y0, y1, side(-1, 0.46, 0), side(1, 0.46, 0)).lay(cv, "green", seed + 1, 5, 6, 1.5)
    cv.block(X - 23, y1, 46, 2.6, out + 6, ("cream", 2.8), deep=8, cut=0.7)
    cv.block(X - 1, 1, 2, 9, out - 18, ("gold", 2.6), deep=2, cut=0.5)
    cv.block(X - 3, 3, 6, 2, out - 18, ("gold", 2.6), deep=2, cut=0.5)


# =============================================================== the lodges
def sash(cv, x, y, w, h, lit, seed, bars=2, arch=False, sill=True):
    """A casement set back in its wall, on a granite sill."""
    p = cv.front(x, y, w, h)
    cv.block(x - 1, y - 1, w + 2, h + 2, p + 0.4, ("ink", 0), deep=1, cut=0)
    P.glazing(cv, x, y, w, h, lit)
    q = p + 1.4
    for i in range(1, bars):
        cv.block(x + i * w // bars - 0.6, y, 1.6, h, q, ("cedar", 1.8), deep=1, cut=0.4)
    cv.block(x, y + h * 2 // 5, w, 1.6, q, ("cedar", 1.8), deep=1, cut=0.4)
    if h > 50:
        for k in (0.62, 0.82):
            cv.block(x, y + h * k, w, 1.4, q, ("cedar", 1.8), deep=1, cut=0.4)
    if arch:
        for i, cut in enumerate((4, 2, 1)):
            cv.block(x, y + i, cut, 1, q + 0.6, ("cedar", 1.8), deep=1, cut=0)
            cv.block(x + w - cut, y + i, cut, 1, q + 0.6, ("cedar", 1.8), deep=1, cut=0)
    f = p + 2.6
    cv.block(x - 2, y - 2, 2, h + 3, f, ("cedar", 2.3), deep=3, cut=0.6)
    cv.block(x + w, y - 2, 2, h + 3, f, ("cedar", 2.3), deep=3, cut=0.6)
    cv.block(x - 2, y - 2, w + 4, 2.2, f + 0.6, ("cedar", 2.5), deep=3, cut=0.6)
    cv.block(x - 2, y + h + 0.6, w + 4, 2.8 if sill else 1.6, f + (1.6 if sill else 0.2), ("stone", 3.6) if sill else ("cedar", 2.4), deep=5, cut=0.8)


def timber(cv, x, y, w, h, seed):
    """Concrete cast and stained to look like redwood siding."""
    cv.block(x, y, w, h, cv.p - 0.5, ("cedar", 0.6), deep=3, cut=0)
    j, yy = 0, y
    while yy < y + h:
        hh = min(5, y + h - yy)
        xx, i = x, 0
        while xx < x + w:
            ln = min(40 + h2(i, j, seed) * 60, x + w - xx)
            cv.block(xx, yy, ln - 0.4, hh - 0.5, cv.p + 0.9, ("cedar", 1.9 + rnd(i, j, seed + 1, 0.45)), deep=2, cut=0.7, cover=False)
            xx += ln
            i += 1
        yy += 5
        j += 1
    cv.cover(x, y, w, h, cv.p + 0.9)
    for i in range(int(w * h // 150)):
        cv.mark(x + h2(i, 1, seed) * (w - 8), y + h2(i, 2, seed) * (h - 2), 3 + h2(i, 3, seed) * 6, 1, -0.5)


def beam(cv, x, y, w, h=5):
    cv.block(x, y, w, h - 0.4, cv.p + 3.2, ("wood", 2.5), deep=4, cut=0.9)
    for i in range(int(x) + 7, int(x + w) - 3, 16):
        cv.block(i, y + 1, 3, 2.6, cv.p + 4, ("cedar", 1.6), deep=2, cut=0.5)


_frieze_ = L._frieze


def frieze(cv, x, y, w):
    cv.block(x, y, w, 17, cv.p + 2.4, ("bark", 1), deep=4, cut=0.5)
    old, cv.raise_by = cv.raise_by, 0.3
    _frieze_(cv, x, y, w)
    cv.raise_by = old


def slates(cv, x0, x1, y0, y1, slope, seed, p):
    plane = P.Plane(x0, x1 + 1, y0, y1 + 1, (y1 - y0) / slope, p, run=0.95)
    P.slab(cv, plane, "sage")
    P.shingles(cv, plane, "sage", seed, 6, 9)
    P.hip_caps(cv, plane, "sage", seed)
    P.weather(cv, plane, seed)
    P.ridge_cap(cv, plane, "sage", seed, 11)
    cv.block(x0, y1 + 1, x1 - x0 + 1, 3.6, p + 0.6, ("cedar", 2.3), deep=4, cut=0.8)
    P.blanket(cv, plane, seed)
    return plane


def dormer(cv, cx, peak, base, half, seed, p, lit=True, window=True):
    """A steep timbered gable breaking the roof."""
    X, H = cx + 0.5, base - peak
    core = half - 7
    x, i = -core, 0
    while x < core:
        w = min(6, core - x)
        ya, yb = base - (core - abs(x)) * H / half, base - (core - abs(x + w)) * H / half
        cv.sheet([(X + x, ya, p), (X + x + w - 0.6, yb, p), (X + x + w - 0.6, base, p), (X + x, base, p)], ("cedar", 2 + rnd(i, 1, seed, 0.45)), thick=3)
        cv.block(X + x + w - 1, max(ya, yb) + 1, 1.6, base - max(ya, yb) - 1, p + 1, ("cedar", 2.3), deep=2, cut=0.4, cover=False)
        x += w
        i += 1
    for s in (-1, 1):
        for up, t, c, out in ((5.5, 4, ("wood", 2.6), 5), (0, 5.4, ("sage", 1.8), 6.4)):
            q = [(X, peak + up, p + out), (X + s * (half + 1), base + up, p + out), (X + s * (half + 1), base + up + t, p + out), (X, peak + up + t, p + out)]
            cv.sheet(q if s > 0 else [q[1], q[0], q[3], q[2]], c, thick=46)
        n = int(H // 5)
        for k in range(n):
            u = (k + 0.5) / n
            cv.block(X + s * half * u - 3, peak + H * u - 1, 6, 4.6, p + 7 + (k % 2) * 0.5, ("sage", 1.9 + rnd(k, s, seed, 0.6)), deep=8, cut=0.9, cover=False)
        q = [(X, peak - 3, p + 8), (X + s * (half + 2), base - 3, p + 8), (X + s * (half + 2), base + 4, p + 8), (X, peak + 4, p + 8)]
        cv.sheet(q if s > 0 else [q[1], q[0], q[3], q[2]], ("snow", 2.8), thick=46, snow=True)
    for y in range(peak, base):
        hw = (y - peak) * half / H
        cv.cover(X - hw, y, hw * 2, 1, p)
    old, cv.p = cv.p, p
    beam(cv, cx - core, base - 5, core * 2)
    if window:
        sash(cv, cx - 7, base - 23, 14, 15, lit, seed)
        beam(cv, cx - core * 0.42, base - 30, core * 0.84, 4)
    cv.p = old


def pier(cv, x, y, w, h, seed, p):
    old, cv.p = cv.p, p
    cv.cover(x, y, w, h, p)
    fine._masonry(cv, x, y, w, h, seed, "stone", course=11, light=1, grain=(9, 11), deep=p + 6 if p > 0 else 8)
    cv.p = old


def shrubs(cv, ground, skip, p):
    x, i = 14, 0
    while x < cv.W - 18:
        if skip[0] - 10 < x < skip[1] + 4:
            x = skip[1] + 6
            continue
        r = 9 + int(h2(i, 2, 41) * 6)
        if h2(i, 1, 41) < 0.14:                         # a clipped fir
            for j in range(12):
                y = ground - 24 + j * 3
                hw = 1.5 + j * 0.75
                for k in range(3 + j // 2):
                    cv.lump(x + rnd(j, k, i, hw), y + 2, p + 2 + rnd(j, k, i + 3, hw * 0.5), 2.6, 2, ("green", 1.7 + rnd(j, k, i + 5, 0.7)), n=6)
        else:                                           # leaves in clumps
            for k in range(int(r * 3.4)):
                a, q = h2(i, k, 43) * math.pi, math.sqrt(h2(i, k, 47))
                lx, ly = x + math.cos(a) * r * 1.15 * q, ground + 9 - math.sin(a) * r * 0.95 * q - 2
                cv.lump(lx, ly, p + 1 + (1 - q) * r * 0.7 + rnd(i, k, 7), 2.8 + h2(i, k, 9) * 1.4, 2.3, ("leaf", 1.2 + rnd(i, k, 51, 0.8)), n=6)
        x += r * 2 + 1 + int(h2(i, 3, 41) * 5)
        i += 1


def wing(cv, x, w, top, eave, ground, seed, gable, p):
    old, cv.p = cv.p, p
    stone_top = 280
    timber(cv, x + 2, eave + 6, w - 4, stone_top - 18 - eave - 6, seed)
    cols = (x + 17, x + w // 2 - 7, x + w - 31)
    rows = [eave + 15] if stone_top - eave < 90 else [eave + 13, eave + 47]
    for j, wy in enumerate(rows):
        for i, wx in enumerate(cols):
            sash(cv, wx, wy, 14, 19, h2(i + x, j, 3) < 0.4, seed)
        if len(rows) > 1 and j == 0:
            beam(cv, x + 2, wy + 25, w - 4)
    for px in (x + 8, x + w // 2 - 19, x + w // 2 + 16, x + w - 12):
        cv.block(px, eave + 6, 4, stone_top - 24 - eave, p + 3, ("wood", 2.5), deep=4, cut=0.8)
    fine._masonry(cv, x + 2, stone_top, w - 4, ground - stone_top, seed + 2, "stone", course=13, light=0, grain=(14, 16), deep=6)
    frieze(cv, x + 2, stone_top - 18, w - 4)
    slates(cv, x + 2, x + w - 3, top, eave, 2.6 if gable else 2.2, seed, p + 9)
    if gable:
        dormer(cv, x + w // 2, top - 9, eave + 2, 34, seed, p + 10)
        for wx in (x + 24, x + w - 40):
            sash(cv, wx, 304, 16, 30, h2(wx, 1, 9) < 0.5, seed)
    else:
        for i in range(3):
            sash(cv, x + 19 + i * 29, 305, 18, 62, h2(x + i, 2, 9) < 0.7, seed, bars=3, arch=True)
    cv.p = old


def ahwahnee(cv, seed):
    """Gilbert Stanley Underwood's hotel of 1927: granite piers, concrete cast
    to look like redwood, green slate and the great dining room windows."""
    ground = cv.H - 13
    wing(cv, 2, 112, 147, 208, ground - 22, 5, True, -26)
    wing(cv, cv.W - 114, 112, 147, 208, ground - 22, 11, True, -26)
    wing(cv, 110, 114, 127, 181, ground - 12, 7, False, -13)
    wing(cv, cv.W - 224, 114, 127, 181, ground - 12, 13, False, -13)
    cv.p = 0.0
    x0, x1 = 222, 673
    cv.cover(x0, 100, x1 - x0, ground - 100, 0)
    timber(cv, x0, 100, x1 - x0, 160, seed)
    cols = [262 + i * 32 for i in range(12)]
    for j, wy in enumerate((118, 154, 190, 226)):
        for i, wx in enumerate(cols):
            sash(cv, wx, wy, 16, 18, h2(i, j, 17) < 0.42, seed + i)
        if j < 3:
            beam(cv, x0, wy + 29, x1 - x0)
        for i, wx in enumerate(cols):
            if (i + j * 2) % 4 == 1 and j:              # little balconies
                cv.block(wx - 5, wy + 26, 26, 3, 10, ("wood", 2.4), deep=10, cut=0.7)
                for bx in range(wx - 5, wx + 20, 4):
                    cv.block(bx, wy + 20, 1.8, 6.4, 9.6, ("wood", 2.3), deep=1.6, cut=0.4)
                cv.block(wx - 6, wy + 18, 28, 2.4, 10.4, ("wood", 2.9), deep=3, cut=0.7)
    for px in [x - 9 for x in cols] + [cols[-1] + 23]:
        cv.block(px, 107, 3.4, 151, 4, ("wood", 2.5), deep=5, cut=0.8)
    main = slates(cv, x0 - 1, x1, 22, 101, 2.9, seed, 11)
    for cx, top in ((262, 20), (392, 8), (512, 8), (648, 16)):
        low = 78 if cx in (392, 512) else 76
        p = main.at(low) + 5
        pier(cv, cx - 13, top + 8, 26, low - top - 8, seed + cx, p)
        cv.block(cx - 17, top + 1, 34, 8, p + 4, ("stone", 3.4), deep=12, cut=1.6)
        cv.block(cx - 17, top - 0.6, 34, 3, p + 4.4, ("snow", 3), deep=12, cut=1.2, snow=True)
        for px in (cx - 5, cx + 5):
            cv.rod(px, top + 2, px, top - 7, 3.0, p - 2, ("cedar", 2.3), n=12)
    for cx in (316, 449, 581):
        dormer(cv, cx, 28, 102, 46, seed + cx, 13)
    for cx in (382, 515):
        dormer(cv, cx, 74, 102, 19, seed + cx, 13, window=False)
        cv.p = 13.0
        sash(cv, cx - 4, 90, 9, 8, cx == 382, seed)
        cv.p = 0.0
    fine._masonry(cv, x0, 276, x1 - x0, ground - 276, seed + 4, "stone", course=13, light=1, grain=(13, 15), deep=6)
    frieze(cv, x0, 258, x1 - x0)
    cv.block(450, 281, 196, 7, 4.5, ("stone", 3.6), deep=5, cut=1.2)        # the dining room's lintel
    for i, cx in enumerate((478, 525, 573, 620)):
        sash(cv, cx - 17, 297, 34, 90, True, seed + i, bars=4, arch=True)
    sash(cv, 259, 310, 13, 74, True, seed, bars=2, arch=True)
    for px in (222, 643):
        pier(cv, px, 101, 30, ground - 101, seed + px, 16)
        for ly in (195, 355):
            lamp(cv, px + 13, ly, 6, 9)
    # ------------------------------------------------------- porte-cochère
    cv.block(286, 316, 138, ground - 316, 3.4, ("bark", 0.4), deep=2, cut=0)
    door = 356
    for side, sx in enumerate((door - 36, door + 23)):
        sash(cv, sx, 334, 13, 60, True, seed + side, bars=2)
    cv.block(door - 19, 317, 39, ground - 317, 4, ("cedar", 1.4), deep=2, cut=0.5)
    sash(cv, door - 16, 320, 33, 12, True, seed, bars=5, sill=False)
    for k, lx in enumerate((door - 16, door + 1)):
        cv.block(lx, 337, 16, ground - 338, 5.4, ("wood", 2.3), deep=2, cut=0.8)
        sash(cv, lx + 3, 342, 10, 30, True, seed + k, sill=False)
        fine._panel(cv, lx + 3, 379, 10, ground - 383, "wood")
        cv.lump(door - 2 + k * 5, 376, 9, 1.4, 1.8, ("gold", 2.6))
    for lx in (300, 406):
        lamp(cv, lx + 1, 325, 6, 10)
    out = 30.0
    for px in (266, 424):
        pier(cv, px, 318, 20, ground - 318, seed + px, out - 4)
    cv.block(263, 296, 185, 17, out, ("wood", 2.2), deep=out + 2, cut=1)
    cv.block(263, 312, 185, 4.6, out - 2, ("cedar", 1.8), deep=6, cut=0.8)
    for i in range(272, 440, 15):                       # carved beam ends
        cv.block(i, 301, 9, 8, out + 5, ("wood", 1.6), deep=5, cut=1)
        cv.block(i + 2, 303, 5, 4.6, out + 5.8, ("gold", 1.6), deep=1, cut=0.6)
        cv.block(i + 3.4, 304.4, 2.2, 2, out + 6.4, ("crimson", 2.2), deep=1, cut=0.3)
    slates(cv, 260, 450, 246, 291, 3.2, seed + 3, out + 9)
    for i, y in enumerate(range(ground - 3, cv.H - 3, 4)):
        half = 44 + i * 5
        cv.block(door - half, y + 0.6, half * 2 + 1, 3.6, out + 2 + i * 5, ("stone", 3.4), deep=out + 4, cut=1)
        cv.mark(door - half, y + 3, half * 2 + 1, 1, -1.2)
    shrubs(cv, ground - 4, (door - 52, door + 52), out - 6)


def lamp(cv, x, y, w, h):
    p = max(P.stand(cv, x, y, w, h), 0) + 5
    cv.block(x, y, w, h, p, ("gold", 3), deep=5, cut=0)
    cv.raise_by, old = 0.1, cv.raise_by
    cv.R(x, y, w, h, ("gold", 2))
    cv.R(x + 1, y + 1, w - 3, h - 3, ("gold", 3))
    cv.Light(x, y, w, h, y + h // 2)
    cv.raise_by = old
    for sx in (x - 0.7, x + w - 0.4):
        cv.block(sx, y - 1, 1.1, h + 2, p + 0.6, ("iron", 1.6), deep=2, cut=0.3)
    cv.block(x - 1.4, y - 2.4, w + 2.8, 2.2, p + 1.4, ("iron", 2.2), deep=7, cut=0.6)
    cv.block(x - 1, y + h - 0.4, w + 2, 1.8, p + 1, ("iron", 1.8), deep=7, cut=0.5)


# ================================================= LeConte Memorial Lodge
def leconte(cv, seed):
    """John White's lodge of 1903: a steep shingled roof, hipped in three over
    the door, between two granite wings with tall stone parapets."""
    mid = cv.W // 2
    X, foot = mid + 0.5, 160
    fine._masonry(cv, mid - 46, 104, 93, foot - 104, seed + 9, "stone", course=10, light=1, grain=(10, 10))
    for side in (-1, 1):
        x = mid - 94 if side < 0 else mid + 42
        p = 3.0
        cv.p = p
        cv.cover(x, 84, 52, foot - 84, p)
        fine._masonry(cv, x, 108, 52, foot - 108, seed + side, "stone", course=9, light=1, grain=(9, 9), deep=14)
        for j, y in enumerate(range(84, 108, 8)):       # the parapet's steps
            half = 9 + (y + 8 - 84) * 17 // 24
            fine._masonry(cv, x + 26 - half, y, half * 2, 8, seed + 3 + j, "stone", course=8, light=1, grain=(8, 6), deep=12)
            _cap(cv, x + 25 - half, y - 1.4, 8)
            _cap(cv, x + 19 + half, y - 1.4, 8)
        _cap(cv, x + 16, 79, 21)
        halfmoon(cv, x + 26, 134, 14, True, p)
        for sx in (x + 1, x + 46):
            P._shutter(cv, sx, 119, 5, 16, "honey")
        cv.p = 0.0
    for wx in (mid - 37, mid + 20):
        sash(cv, wx, 128, 17, 21, True, seed, bars=3)
    # the Tudor-arched door in its granite surround
    n = 9
    arch = [(X + 17 * math.cos(math.pi * k / n), 130 - 14 * math.sin(math.pi * k / n)) for k in range(n + 1)]
    for k, ((xa, ya), (xb, yb)) in enumerate(zip(arch, arch[1:])):
        cv.lump((xa + xb) / 2, (ya + yb) / 2, 4, 4.2, 3.8, ("stone", 3.2 + rnd(k, 1, seed, 0.5)), deep=3)
    for side in (-1, 1):
        for y in range(130, foot, 8):
            cv.block(X + side * 17 - 3.5, y, 7, 7.4, 4.5 + rnd(y, side, seed, 0.4), ("stone", 3.2 + rnd(y, side, seed + 1, 0.4)), deep=5, cut=1.1)
    for i in range(-14, 14, 4):
        up = 130 - 13.5 * math.sqrt(max(0, 1 - ((i + 2) / 14.5) ** 2))
        cv.block(X + i, up, 3.5, foot - up, 2.4 + rnd(i, 1, seed, 0.2), ("wood", 2.2 + rnd(i, 2, seed, 0.4)), deep=2, cut=0.6)
    cv.block(X - 0.5, 118, 1, 42, 3, ("ink", 0), deep=1, cut=0)
    for wx in (mid - 9, mid + 3):
        sash(cv, wx, 130, 7, 12, True, seed, bars=2, sill=False)
    for s in (1, -13):                                  # strap hinges
        cv.block(X + s, 150, 12, 1.8, 3.4, ("iron", 1.6), deep=1, cut=0.4)
    for dx in (-3, 3):
        cv.lump(X + dx, 147, 5, 1.2, 1.8, ("gold", 2.4))
    # the great roof
    peak, eave = 18, 115
    flare = lambda y: max(0.0, y - (eave - 15))
    hw = lambda y: 4 + 52 * (y - peak) / (eave - peak) + flare(y) * 0.95
    pf = lambda y: 19 - (eave - y) * 0.42 + flare(y) * 0.25
    edge = lambda s, k, back: (lambda y: (X + s * hw(y) * k, pf(y) - hw(y) * back))
    for s in (-1, 1):
        a, b = edge(s, 1, 0.42), edge(s, 0.54, 0)
        P.Facet(peak, eave, a if s < 0 else b, b if s < 0 else a).lay(cv, "cedar", seed + s, 6, 7)
    P.Facet(peak, eave, edge(-1, 0.54, 0), edge(1, 0.54, 0)).lay(cv, "cedar", seed, 6, 7)
    for s in (-1, 1):                                   # hip boards
        y = eave - 1
        k = 0
        while y > peak + 4:
            up = y - 6
            (xa, pa), (xb, pb) = edge(s, 0.54, 0)(y), edge(s, 0.54, 0)(up)
            cv.sheet([(xb - 1.6, up, pb + 2.4), (xb + 1.6, up, pb + 2.4), (xa + 1.6, y, pa + 3.2), (xa - 1.6, y, pa + 3.2)], ("cedar", 2.4 + rnd(k, s, seed, 0.4)), thick=2)
            y = up
            k += 1
    w = hw(eave)
    cv.block(X - w, eave, w * 2, 3.4, 18, ("wood", 2.5), deep=14, cut=0.8)
    for x in range(int(X - w) + 6, int(X + w) - 6, 11):
        cv.block(x, eave + 3, 3.4, 4, 16, ("wood", 2.3), deep=14, cut=0.6)
    old, cv.p = cv.p, 0.0
    cv.cover(mid - 7, 4, 15, 18, -22)
    cv.p = -20.0
    fine._masonry(cv, mid - 7, 8, 15, 15, seed, "stone", course=5, light=1, grain=(5, 4), deep=12)
    cv.p = old
    cv.block(mid - 9, 3, 19, 5, -16, ("stone", 3.6), deep=18, cut=1.1)
    cv.smoke = (mid // 2, 3)
    # the porch, its low walls, and eight stone steps
    k, xx = 0, mid - 45
    while xx < mid + 45:
        bw = min(16 + round(h2(k, 1, seed) * 8), mid + 46 - xx)
        cv.block(xx, foot, bw - 0.6, 6, 26, ("stone", 3.2 + rnd(k, 2, seed, 0.4)), deep=26, cut=1)
        xx, k = xx + bw, k + 1
    for i in range(4):
        y, half = foot + 6.4 + i * 3, 30 + i * 3
        cv.block(X - half, y, half * 2, 3, 30 + i * 5, ("stone", 3.4), deep=30, cut=0.9)
        cv.mark(X - half, y + 2, half * 2, 1, -1.2)
    for side in (-1, 1):
        x = mid - 80 if side < 0 else mid + 45
        cv.p = 27.0
        cv.cover(x, foot, 36, 11, 27)
        fine._masonry(cv, x, foot, 36, 11, seed + side + 5, "stone", course=6, light=1, deep=8)
        cv.p = 0.0
        cv.block(x - 1, foot - 3.4, 38, 4, 30, ("stone", 3.6), deep=10, cut=1)


def halfmoon(cv, cx, base, r, lit, p):
    X = cx + 0.5
    n = 11
    pts = [(X, base, p + 1.4)] + [(X + (r + 0.5) * math.cos(math.pi * k / n), base - (r + 0.5) * math.sin(math.pi * k / n), p + 1.4) for k in range(n + 1)]
    cv.add(pts, [list(range(len(pts)))], "ink", 0)
    old, cv.raise_by = cv.raise_by, 0.2
    cv.cover(cx - r, base - r, r * 2 + 1, r, p + 1.4)
    for dy in range(1, r + 1):
        half = int(math.sqrt(r * r - dy * dy))
        for x in range(cx - half, cx + half + 1):
            line = 5 + (abs(x % 7 - 3) + abs(x % 11 - 5)) // 3
            cv.R(x, base - dy, 1, 1, ("glass", 1 if dy < line else 3 if (x + dy) % 13 < 3 else 2))
        if lit:
            cv.Light(cx - half, base - dy, half * 2 + 1, 1, base - r // 2)
    cv.raise_by = old
    for dx in (-r // 2, 0, r // 2):
        up = math.sqrt(r * r - dx * dx)
        cv.block(X + dx - 0.8, base - up, 1.6, up, p + 2.6, ("honey", 2.4), deep=1, cut=0.4)
    for k in range(n):                                  # its ring of stones
        a = math.pi * (k + 0.5) / n
        cv.lump(X + (r + 2.4) * math.cos(a), base - (r + 2.4) * math.sin(a), p + 2, 2.7, 2.7, ("stone", 3.2 + rnd(k, 1, cx, 0.5)), deep=2.6)
    cv.block(cx - r - 3, base, r * 2 + 7, 3.4, p + 5, ("stone", 3.6), deep=6, cut=0.9)


OWN = {
    "buildings/chapel": chapel,
    "ahwahnee/hotel": ahwahnee,
    "buildings/leconte_lodge": leconte,
}
shapes.OWN.update(OWN)
