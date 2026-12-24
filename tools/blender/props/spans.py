"""Bridges, the railroad's track, Badger's chairlift and the boats. Pictures
that lie on the ground or tile keep every edge where it was, so what can be
walked on stays as it was."""
from __future__ import annotations

import numpy as np

from boards import stones
from kit import BOX, prop
from studio import *  # noqa: F403

DOWN = {"depth": 0.92, "outline": False, "crease": 3.0}
FRONT = {"depth": 0.2, "outline": False, "crease": 2.4}


def keep(x, y, w, h, only=None):
    """These pixels stay as the old picture had them."""
    a = BOX["old"].copy()

    def f(cv):
        m = np.zeros(cv.a.shape[:2], bool)
        m[y:y + h, x:x + w] = True
        if only is not None:
            m &= only
        cv.a[m] = a[m]
    after(f)


# ------------------------------------------------------------- footbridges
@prop("tuolumne/footbridge", "tuolumne/footbridge_72x88", "tuolumne/footbridge_72x120", "tuolumne/footbridge_72x248",
      whole=True, view=DOWN, up=True)
@prop("tuolumne/glen_aulin_creek_bridge", "tuolumne/glen_aulin_creek_bridge_72x48", "lyell/footbridge_ew",
      "lyell/footbridge_ew_64x48", whole=True, view=DOWN, up=False)
def footbridge(w, h, up):
    """Split planks over two log stringers, a peeled rail down each side."""
    D = DOWN["depth"]
    L, W = (h, w) if up else (w, h)

    def bar(a, c, la, lc, z, t, mat, bevel):    # along, across, in pixels of the picture
        if up:
            return box(c, (a - z) / D, z, lc, la / D, t, mat, bevel)
        return box(a, (c - z) / D, z, la, lc / D, t, mat, bevel)

    def rail(a, b, m):                          # flattened: a high rail's shade would cover the deck
        with at(0, 0, 1, scale=(1, 1, .4)):
            rod((*a, 0), (*b, 0), 2.7, m, sides=14)
    bar(-4, 1, L + 8, W - 2, -6, 1, Mat("darkwood", gain=.3), 0)
    a, k = -2.0, 0
    ax = "x" if up else "y"
    while a < L + 2:
        t = 7 + rnd(k, 1) * 3.2
        s = .7 * (rnd(k, 2) - .5)
        old_ = rnd(k, 5) > .7
        with at(0, 0, .5 * rnd(k, 3)):
            bar(a, 5 + s, t - 1.6, W - 10, -2, 2, Mat("wood", "grain", axis=ax, gain=(.7 if old_ else .86) + .2 * rnd(k, 4)), .8)
        for c in (10.6, W - 11.4):              # nail heads
            p = (c, (a + t / 2) / D, .5) if up else (a + t / 2, c / D, .5)
            ball(p, (.95, .95, .5), Mat("iron", "matte", gain=.5), 8)
        a += t
        k += 1
    n = max(1, round((L - 8) / 34))
    for c in (3.6, W - 3.8):
        for i in range(n + 1):                  # posts, then the rail pinned over them
            p = i * (L - 8) / n + 4
            q = (c, (p - 2.4) / D) if up else (p, (c - 2.4) / D)
            rod((*q, -4), (*q, 2.6), 3.7, "wood:z", sides=14)
            rod((*q, 2.6), (*q, 2.9), 2.9, "cut", sides=14)
        m = Mat("wood", "grain", axis="y" if up else "x", gain=1.0)
        q0, q1 = ((c, -8), (c, L / D + 8)) if up else ((-8, (c - 1) / D), (L + 8, (c - 1) / D))
        rail(q0, q1, m)

    def ends(cv):
        if up:
            cv.hl(0, 0, w, "ink")
            cv.hl(0, h - 1, w, "ink")
        else:
            cv.vl(0, 0, h, "ink")
            cv.vl(w - 1, 0, h, "ink")
    after(ends)


# ------------------------------------------------------------ road bridges
def parapet(x, w, h, D, step):
    """Dressed granite: a wall seen from above, capped stone by stone."""
    a, k = -3.0, 0
    box(x + 1, -6, -8, w - 2, h / D + 12, 12, Mat("stone", gain=.4), 0)
    while a < h + 3:
        t = step * (.8 + .4 * rnd(k, x))
        box(x + .7 + .5 * rnd(k, 1), (a - 6) / D, 1, w - 1.8, t / D - .8, 5, Mat("stone", gain=1.0 + .24 * rnd(k, 2)), 1.3)
        a += t
        k += 1
    for y in (6.6, h - 7.4):                    # end posts
        c = (y - 9) / D
        box(x + .4, c - 6.4 / D, -4, w - 1.2, 12.8 / D, 13, Mat("stone", gain=1.05), 1)
        box(x + 2, c - 4.6 / D, 8.6, w - 4.4, 9.2 / D, 1.6, Mat("stone", gain=1.28), .9)


def rim(cv, x, w, h):
    for q in (x, x + w - 1):
        cv.vl(q, 0, h, "ink")
    for q in (0, h - 1):
        cv.hl(x, q, w, "ink")


@prop("tuolumne/road_bridge", "tuolumne/road_bridge_92x216", whole=True, view=DOWN)
def road_bridge(w, h):
    for x in (0, 68):
        parapet(x, 14, h, DOWN["depth"], 20)
    after(lambda cv: [rim(cv, x, 14, h) for x in (0, 68)])
    keep(14, 0, 54, h)                          # the road is the ground's own asphalt
    keep(82, 0, 10, h)


@prop("wawona/road_bridge", whole=True, view=DOWN)
def wawona_road_bridge(w, h):
    for x in (0, 86):
        parapet(x, 14, h, DOWN["depth"], 16)
    after(lambda cv: [rim(cv, x, 14, h) for x in (0, 86)])
    keep(14, 0, 72, h)
    keep(100, 0, 6, h)


# --------------------------------------------------------- covered bridge
def shakes(w, z0, z1, rows, y=0.0):
    q = (z1 - z0) / rows
    for r in range(rows):
        a, k = -5 * rnd(r, 1), 0
        while a < w:
            t = 6 + 6 * rnd(r, k, 2)
            o = 1.4 * rnd(r, k, 3)
            with at(0, y + r * 1.2, z0 + r * q - o, (13, 0, 0)):
                box(a + .25, -2, -.6, t - .5, 1.6, q + 3.4, Mat("oldwood", "grain", axis="z", gain=.72 + .4 * rnd(r, k, 4), spots=("leaf", .06, 5)), .3)
            a += t
            k += 1


@prop("wawona/bridge_back", whole=True, view=FRONT)
@prop("wawona/seasons/bridge_back_snow", whole=True, view=FRONT, snow=True)
def covered_bridge(w, h, snow=False):
    """The far side of the covered bridge, looking in under its roof."""
    z = lambda row: h - row  # noqa: E731
    box(-4, 14, 0, w + 8, 2, 70, Mat("darkwood", gain=.5), 0)
    for k in range(33):                         # siding
        box(k * 7 - .4, 11, z(108), 6.5, 3, 60, Mat("darkwood", "grain", axis="z", gain=.72 + .26 * rnd(k)), .3)
    box(-4, 4, z(54), w + 8, 12, 6, Mat("char", gain=.35), 0)
    if snow:
        n = 40
        loft([(-3, w / 2 + 6, z(39), z(35)), (-1, w / 2 + 6, z(40), z(20)), (6, w / 2 + 6, z(40), z(3)), (12, w / 2 + 6, z(40), z(-2))],
             Mat("snow", "paint", gain=1.25, scale=.5), r=6, crown=0, cx=w / 2)
        shakes(w, z(44), z(36), 1, 3)
        for k in range(n):
            ball((w * (k + .5) / n, -2.4, z(39) + 1.6 * rnd(k, 1)), (4.4, 2.4, 3.2 + 1.8 * rnd(k, 2)), Mat("snow", "paint", gain=1.2), 14)
    else:
        shakes(w, z(43), z(-1), 6)
    box(-4, -1, z(47.4), w + 8, 8, 4.8, "wood", .7)
    for x in range(19, 200, 42):                # window frames
        for a, b, c, d in ((x - 1.4, z(61.4), 25, 2.6), (x - 2.4, z(80), 27, 2.8)):
            box(a, 8.6, b, c, 4, d, Mat("wood", gain=1.1), .4)
        for a in (x - 1.4, x + 20.6):
            box(a, 8.8, z(78), 2.6, 4, 17, "wood:z", .4)
    for x in range(2, 230, 42):                 # posts and braces
        for x2 in (x + 9, x + 40):
            rod((x2, 6, z(80)), (x + 25, 6, z(105)), 1.9, Mat("wood", "grain", axis="z", gain=.95), sides=4)
        box(x + .6, 1, z(108), 9, 9, 61, Mat("wood", "grain", axis="z", gain=1.05), 1)
        for v in (55.5, 101.5):
            ball((x + 5, .8, z(v)), (1.6, .8, 1.6), Mat("iron", "matte", gain=.7), 10)
    a = 0
    for k in range(5):
        t = w / 4
        box(k * t - 9, -3, -2, t - .6, 14, 12.6, Mat("wood", gain=1.0 + .14 * rnd(k)), .9)
    for x in range(19, 200, 42):
        keep(x + 2, 62, 18, 14)                 # the river seen through the windows


@prop("wawona/bridge_front", whole=True, view=FRONT)
def covered_bridge_front(w, h):
    box(-4, 5, 0, w + 8, 1, 18, Mat("darkwood", gain=.4), 0)
    for k in range(29):
        box(k * 8 - .4, 1, 2, 7.2, 3, 17.4, Mat("wood", "grain", axis="z", gain=.8 + .2 * rnd(k)), .5)
    for k in range(3):
        box(k * 96 - 21, -2, h - 8.2, 95.4, 6, 6, Mat("wood", gain=1.08 + .1 * rnd(k)), .9)
    for x in range(2, 230, 38):
        box(x + .6, -4, -1, 9.8, 8, h + .4, Mat("wood", "grain", axis="z", gain=1.12), 1.1)
        for v in (5, 18):
            ball((x + 5.4, -4.2, v), (1.5, .8, 1.5), Mat("iron", "matte", gain=.7), 10)

    def dark(cv):                               # nothing shows between the boards
        gap = cv.a[..., 3] == 0
        gap[:2] = False
        cv.a[gap] = rgba("ink")
        cv.hl(0, h - 1, w, "ink")
    after(dark)


# -------------------------------------------------------- Stoneman Bridge
ARCHES = (181, 321, 461)


@prop("ahwahnee/stoneman_bridge_back", "ahwahnee/stoneman_bridge_front", whole=True, view=FRONT)
def stoneman(w, h):
    """Granite over three arches, a gravel deck and a lantern on each pier.
    The near picture is the far one's lower rows, so one model makes both."""
    H = 288
    top = H - h
    z = lambda row: H - row  # noqa: E731
    g = lambda gain: Mat("stone", gain=gain)  # noqa: E731
    D = FRONT["depth"]
    # the face, course on course
    box(-4, 6, z(272), w + 8, 4, 160, g(.34), 0)
    edges = [270, 254, 237, 220, 203, 186, 168]
    for j, (lo, hi) in enumerate(zip(edges, edges[1:])):
        a, k = -30 * rnd(j, 1), 0
        while a < w:
            t = 26 + 22 * rnd(j, k, 2)
            box(a + .5, 1.4 * rnd(j, k, 3), z(lo) + .5, t - 1, 6, lo - hi - 1, g(.8 + .3 * rnd(j, k, 4)), 1.5)
            a += t
            k += 1
    for j, (lo, hi) in enumerate(((152, 140), (140, 128))):
        a, k = -20 * rnd(j, 5), 0
        while a < w:
            t = 20 + 18 * rnd(j, k, 6)
            box(a + .4, 1.2 * rnd(j, k, 7), z(lo) + .4, t - .8, 6, lo - hi - .8, g(.84 + .28 * rnd(j, k, 8)), 1.2)
            a += t
            k += 1
    for k in range(15):                         # string course
        box(k * 46 - 8, -4, z(166.6), 45.2, 9, 14, g(1.1 + .16 * rnd(k, 9)), 1.6)
    for cx in ARCHES:                           # the ring of cut wedges, and its keystone
        for k in range(13):
            a0, a1 = (math.pi * (k + .06) / 13, math.pi * (k + .94) / 13)
            pts = [(cx + r * math.cos(a), z(230) + r * math.sin(a)) for r, a in ((52, a0), (63.4, a0), (63.4, a1), (52, a1))]
            plate(pts, -3.2, 8, g(1.1 + .22 * rnd(cx, k)), 1)
        plate([(cx - 6, z(171.5)), (cx + 6, z(171.5)), (cx + 8.4, z(153.6)), (cx - 8.4, z(153.6))], -7, 10, g(1.3), 1.3)
    # deck: gravel between two copings
    for y0, dy in ((112, -6), (64, 40)):
        for k in range(24):
            box(k * 28 - 16, dy, z(y0 + 15) - dy * D, 27.3, 9, 14.4, g(1.12 + .16 * rnd(k, y0)), 1.7)
    for x in (16, 600):                         # piers and their lanterns
        stones(x + .6, z(82) - 8, 24, 58, 38, 8, 10)
        box(x - .8, 36, z(24.6) - 7.4, 27, 12, 6.4, g(1.2), 1.2)
        m = Mat("iron", "metal", gain=.7)
        box(x + 6, 38, z(18.6) - 7.6, 13, 8, 2, m, .3)
        box(x + 7, 39, z(17) - 7.8, 11, 6, 12, Mat("glow", light=.62), 0)
        for q in (6.4, 11.8, 17.2):
            box(x + q, 38.4, z(17) - 7.8, 1.4, 1, 12, m, 0)
        plate([(x + 3.4, z(12)), (x + 21.6, z(12)), (x + 15.4, z(7)), (x + 9.6, z(7))], 30, 10, m, .4)
    for x in (24, 592):
        rock((x + 12, -8, z(111.6)), (12, 4, 7), g(1.2), x, .12)
    for i in range(110):                        # ivy at the foot
        x = 512 * 0 + (rnd(i, 1) * 124 if i % 2 else 522 + rnd(i, 1) * 116)
        with at(x, -5, z(269) + 14 * rnd(i, 2) ** 2, (rnd(i, 3) * 50 - 10, 0, rnd(i, 4) * 60 - 30)):
            for q in range(4):
                ball((q * 2.2 - 3.4, 0, 1.4 * (q % 2)), (2.3, 1.1, 1.8), Mat("leaf", "leaf", gain=.95 + .5 * rnd(i, q)), 8)
    for x0 in (8, 24, 36, 58, 76, 84, 556, 572, 588, 608, 624):   # and hanging down
        n = 14 + int(36 * rnd(x0, 9))
        tube([(x0 + 1.4 * math.sin(j * .5), -6, z(130 + j)) for j in range(0, n, 2)], .55, Mat("leaf", "matte", gain=.7, thin=1.5), 5)
        for j in range(1, n, 4):
            ball((x0 + (2 if j % 8 == 1 else -2), -6.6, z(130 + j)), (1.8, .8, 1.5), Mat("leaf", "leaf", gain=1.2), 8)

    # through the arches, and the river below, are the ground's own colours
    yy, xx = np.mgrid[0:h, 0:w]
    yy = yy + top
    hole = np.zeros((h, w), bool)
    for cx in ARCHES:
        hole |= ((xx - cx) ** 2 + (yy - 230) ** 2 < 52.6 ** 2) & (yy <= 230)
    river = (yy >= 230) & (xx >= 128) & (xx <= 520)
    keep(0, 0, w, h, hole | river)
    if top == 0:
        keep(0, 80, w, 25)
        deck = BOX["old"].copy()

        def under(cv):                          # gravel right up to the near coping
            m = (cv.a[..., 3] == 0) & (yy >= 105) & (yy < 118)
            cv.a[m] = np.repeat(deck[100:101], h, 0)[m]
        after(under)
    keep(0, 278 - top, w, 10)


# ------------------------------------------------------------------- track
@prop("el_portal/track", whole=True, view={"depth": 0.9, "outline": False, "crease": 2.0})
def track(w, h):
    D = .9
    for i in range(900):                        # broken stone
        x, y = rnd(i, 1) * (w + 4) - 2, (3 + rnd(i, 2) * 18) / D
        s = 1.2 + .9 * rnd(i, 3)
        with at(x, y, -2.2, (rnd(i, 4) * 90, rnd(i, 5) * 90, rnd(i, 6) * 90)):
            box(-s, -s, -s, 2 * s, 2 * s, 2 * s, Mat("oldwood" if i % 4 == 0 else "stone", "stone", gain=.62 + .34 * rnd(i, 7)), .4)
    box(-4, 2.6 / D, -4, w + 8, 18.6 / D, 2, Mat("stone", gain=.45), 0)
    for k in range(17):                         # ties
        box(k * 12 + 2.3, 2.4 / D, -1, 6.6, 19 / D, 3, Mat("darkwood", "grain", axis="y", gain=.85 + .25 * rnd(k, 1)), .5)
    for p in (4, 14):                           # rails, spiked down
        box(-4, (p - 1) / D, 2, w + 8, 4.4 / D, .8, Mat("iron", "metal", gain=.6), 0)
        box(-4, p / D, 2.4, w + 8, 2.2 / D, 1.6, Mat("steel", "metal", gain=1.15), .4)
        for k in range(17):
            for s in (-1.6, 3.6):
                ball((k * 12 + 5.6, (p + s) / D, 2.4), (.9, .8, .7), "iron", 7)

    def trim(cv):
        cv.a[:2] = 0
        cv.a[22:] = 0
    after(trim)


# --------------------------------------------------------------- chairlift
LIFT = {"depth": 0.3, "crease": 2.4}


@prop("badger_pass/lift_rope", whole=True, view={"depth": .3, "crease": 2.4})
def lift_rope(w, h):
    z = lambda row: h - row  # noqa: E731
    m = Mat("iron", "metal", gain=.8, thin=1.6, edge=False)
    for x in (28.9, 52.9):
        rod((x, 0, -9), (x, 0, z(15)), .9, m, sides=8)
    rod((28, 0, z(15)), (54, 0, z(15)), .9, m, sides=8)
    B = Mat("blue", "paint", gain=1.0)
    for i, y in enumerate(range(44, 556, 40)):
        x = (28 if i % 2 == 0 else 52) + .9
        box(x - 2.4, -2, z(y + 3), 5, 4, 3.2, Mat("steel", "metal", gain=1.2), .6)
        rod((x, -2, z(y + 3)), (x, -2, z(y + 8)), .8, "iron", sides=7)
        for s in (-1, 1):
            tube([(x, -2, z(y + 7.4)), (x + s * 7.4, -2, z(y + 7.6)), (x + s * 7.8, -2, z(y + 10)), (x + s * 7.8, -5, z(y + 17))], .8, "iron", 7)
        for k in (-1, 0, 1):                    # three seats
            box(x + k * 4.9 - 2.2, -3.4, z(y + 14.4), 4.4, 1.6, 6.4, B, .9)
            box(x + k * 4.9 - 2.2, -8.4, z(y + 17.4), 4.4, 5.4, 2.2, Mat("blue", "paint", gain=.8), .7)
        rod((x - 6, -9, z(y + 20.4)), (x + 6, -9, z(y + 20.4)), .8, Mat("steel", "metal", gain=1.1), sides=7)
        for s in (-1, 1):
            rod((x + s * 5, -8.6, z(y + 17)), (x + s * 5, -9, z(y + 20.4)), .6, "iron", sides=6)


@prop("badger_pass/lift_tower", view=LIFT)
def lift_tower(w, h):
    cx, y = w / 2, 6
    S_ = Mat("steel", "metal", gain=1.05)
    box(cx - 8, 0, 0, 16, 13, 6, "stone", 1.2)
    rod((cx, y, 5), (cx, y, h - 9), 4.4, S_, r2=2.8, sides=20)
    rod((cx, y, 5), (cx, y, 7), 6, "iron", sides=18)
    for z, c in ((14, "orange"), (18, "white"), (22, "orange")):
        rod((cx, y, z), (cx, y, z + 4), 4.6, Mat(c, "paint", gain=1.05), r2=4.5, sides=20)
    for k in range(9):
        rod((cx - 2.6, y - 4.6, 29 + k * 4), (cx + 2.6, y - 4.6, 29 + k * 4), .6, Mat("iron", gain=.6), sides=6)
    box(0, y - 3, h - 10.4, w, 6, 4.6, S_, 1)
    for s in (-1, 1):
        x = cx + s * 12
        box(x - 5.4, y - 5, h - 14.4, 10.8, 3, 4, "iron", .9)
        for d in (-3, 3):
            with at(x + d, y - 5.2, h - 13.6, (90, 0, 0)):
                rod((0, 0, 0), (0, 0, 1.6), 2.3, Mat("steel", "metal", gain=1.2), sides=14)
                rod((0, 0, 1.6), (0, 0, 2), .8, "char", sides=8)
    box(cx - 4, y - 2, h - 6, 8, 4, 4.4, "gold", .8)


@prop("badger_pass/lift_terminal", view=LIFT)
def lift_terminal(w, h):
    """The bottom terminal: bullwheel on its frame, and the lift shack."""
    z = lambda row: h - (row - 13)  # noqa: E731
    x = lambda v: v - 1  # noqa: E731
    S_ = Mat("steel", "metal", gain=1.0)
    for k in range(4):                          # loading ramp
        box(x(45), k * 5, 0, 38, 4.7, 8.6 - .6 * (3 - k), Mat("wood", gain=1.05), .5)
    for q in (49, 81):
        box(x(q) - 2.6, 6, 6, 5.2, 5, z(32) - 6, S_, .8)
    for a, b in ((51, 78), (78, 51)):
        rod((x(a), 8, z(36)), (x(b), 9, z(61)), 1.1, "iron", sides=8)
    box(x(44), 4, z(38), 42, 9, 5.4, Mat("iron", "metal", gain=.95), .8)
    lathe(x(64.5), 9, [(14, z(32)), (16, z(31)), (16, z(29.6)), (14.6, z(28.6)), (16, z(27.6)), (16, z(26)), (4, z(25))], S_, 36, .8)
    for k in range(6):
        a = k / 6 * math.tau
        rod((x(64.5), 9, z(25.6)), (x(64.5) + 14 * math.cos(a), 9 + 11 * math.sin(a), z(25.6)), .9, "iron", sides=6)
    box(x(58), 4, z(26), 13, 9, 9, Mat("iron", "metal", gain=.9), 1.2)
    ball((x(64.5), 8, z(15.6)), (3, 3, 3), "gold", 14)
    # the shack: lapped boards under a green tin roof
    box(x(4), 1, z(93), 32, 22, 33, Mat("darkwood", gain=.4), 0)
    for k in range(7):
        with at(0, 0, 0):
            box(x(3), .4 - .1 * k, z(93.4 - k * 5), 34, 3, 4.8, Mat("wood", gain=.8 + .16 * rnd(k)), .6)
    box(x(7), -1.4, z(78), 14.4, 2, 12.4, "white", .5)
    box(x(8.6), -1.8, z(76.4), 11, 1, 9, Mat("glass", "paint", gain=.8), 0)
    plate([(x(10.4), z(75)), (x(12), z(75)), (x(16.4), z(68.6)), (x(14.8), z(68.6))], -2.2, .4, Mat("glass", "light", light=.9, edge=False), 0)
    box(x(24), -1.2, z(93.6), 11.4, 2, 26, Mat("darkwood", "grain", axis="z", gain=1.0), .4)
    box(x(26), -1.6, z(79.6), 7.4, 1, 8.4, Mat("glass", "paint", gain=.75), .1)
    ball((x(33), -1.8, z(82.6)), 1.1, "brass", 8)
    for k in range(9):
        side([(-3, z(60.4)), (-3, z(59)), (12, z(51)), (12, z(53))], x(.4) + k * 4.5, 4.2, Mat("green", "metal", gain=1.05), .4)
    rod((x(29.5), 10, z(56)), (x(29.5), 10, z(44)), 2.2, "iron", sides=12)
    lathe(x(29.5), 10, [(3.6, z(45)), (.6, z(41.6))], "iron", 14)


# ------------------------------------------------------------------- boats
BOAT = {"depth": 0.62, "crease": 2.4}


def shell(n, half, wide, sheer, deep, m, y, inner=False, x0=0.0, full=.62):
    """A canoe's skin: ribs of a U section from stem to stem."""
    import studio  # noqa: PLC0415
    k = 13
    v, f = [], []
    for i in range(n + 1):
        t = i / n * 2 - 1
        b = max(.02, (1 - abs(t) ** 2.3)) ** full * wide
        rise = sheer * abs(t) ** 2.6
        for j in range(k):
            a = math.pi * j / (k - 1)
            v.append((x0 + half * (1 + t), y + b * math.cos(a), deep + rise - (deep * (1 - .3 * abs(t) ** 4) - .3) * math.sin(a) ** .7))
    for i in range(n):
        f += [(i * k + j, i * k + j + 1, (i + 1) * k + j + 1, (i + 1) * k + j) for j in range(k - 1)]
    ob = studio._object(v, f, m, smooth=True)
    ob.modifiers.new("s", "SOLIDIFY").thickness = .8
    return v, k


@prop("boats/canoe", view=BOAT)
def canoe(w, h):
    """A cedar canoe, green canvas outside, ribs and planking in."""
    y, half, deep = 17, w / 2 - 1.6, 11
    wide = 14
    shell(40, half, wide, 4, deep, Mat("green", "paint", gain=.9), y, x0=1.6)
    shell(40, half - 3, wide - 1, 3.8, deep - .8, Mat("wood", "grain", gain=1.0), y, x0=4.6)

    def edge(t, s, inn=0.0):
        b = max(.02, (1 - abs(t) ** 2.3)) ** .62 * (wide - inn)
        return (1.6 + half * (1 + t), y + s * b, deep + 4 * abs(t) ** 2.6 + .4)
    for k in range(1, 15):                      # ribs
        t = -1 + k / 7.5
        b = max(.02, (1 - abs(t) ** 2.3)) ** .62 * (wide - 1.6)
        tube([(1.6 + half * (1 + t), y + b * math.cos(a), deep - (deep - 1.6) * math.sin(a) ** .7) for a in (math.pi * j / 10 for j in range(11))], .7, Mat("wood", "matte", gain=.62), 5)
    for s in (-1, 1):                           # gunwales
        tube([edge(i / 20 - 1, s) for i in range(41)], .95, Mat("cut", "paint", gain=1.05), 7)
    for t, kind in ((-.46, 0), (0, 1), (.42, 0)):
        a, b = edge(t, -1, 1), edge(t, 1, 1)
        if kind:
            rod(a, b, 1.4, "wood:y", sides=9)
        else:
            box(a[0] - 3.4, a[1], deep - 1.6, 6.8, b[1] - a[1], 1.6, "cut:y", .5)
    a, b = Vector((w * .3, y + 3, deep + 1.6)), Vector((w * .74, y - 4, deep + 1.8))
    rod(a, b, .95, "cut", sides=8)
    d = (b - a).normalized()
    with at(*b, (0, 0, math.degrees(math.atan2(d.y, d.x)))):
        loft_blade(0, 13, 3.4, "cut")


def loft_blade(x0, long, r, ramp):
    pts = [(x0, -.8), (x0 + long * .3, -r), (x0 + long * .85, -r), (x0 + long, -r * .5), (x0 + long, r * .5), (x0 + long * .85, r), (x0 + long * .3, r), (x0, .8)]
    slab(pts, -.5, 1, Mat(ramp, "paint", gain=1.05), .4)


@prop("boats/kayak", view=BOAT)
def kayak(w, h):
    y, L = 11, w - 2
    n = 25
    v, f, k = [], [], 18
    for i in range(n):
        t = i / (n - 1) * 2 - 1
        b = max(.03, 1 - abs(t) ** 2.1) ** .7 * 9.4
        up = 2.6 * abs(t) ** 2.4
        for j in range(k):
            a = j / k * math.tau
            v.append((1 + L / 2 * (1 + t), y + b * math.cos(a), 5 + up + (3.4 if math.sin(a) > 0 else 4.6) * math.sin(a) * max(.12, 1 - abs(t) ** 3)))
    for i in range(n - 1):
        f += [(i * k + j, i * k + (j + 1) % k, (i + 1) * k + (j + 1) % k, (i + 1) * k + j) for j in range(k)]
    import studio  # noqa: PLC0415
    ob = studio._solid(v, f, Mat("red", "paint", gain=1.1, scale=.4), 0)
    ob.data.polygons.foreach_set("use_smooth", [True] * len(ob.data.polygons))
    ball((w / 2, y, 7.6), (11, 5.2, 1.6), Mat("char", gain=.55), 22)
    tube([(w / 2 + 11.4 * math.cos(a), y + 5.6 * math.sin(a), 8.8) for a in (i / 26 * math.tau for i in range(26))], .95, "rubber", 7, close=True)
    box(w / 2 - 9, y - 3, 8, 3, 6, 3.4, "rubber", .8)
    for x in (w * .2, w * .79):                 # hatches
        rod((x, y, 6), (x, y, 9.3), 4, Mat("red", "matte", gain=.55), sides=20)
        rod((x, y, 9.3), (x, y, 9.8), 2.8, Mat("red", "matte", gain=1.0), sides=20)
    a, b = Vector((13, y - 6, 9.6)), Vector((w - 13, y + 6, 11))
    rod(a, b, .95, Mat("steel", "metal", gain=1.2), sides=8)
    d = (b - a).normalized()
    ang = math.degrees(math.atan2(d.y, d.x))
    for p, q in ((a, 180), (b, 0)):
        with at(*p, (0, 0, ang + q)):
            loft_blade(0, 10, 3.4, "gold")
