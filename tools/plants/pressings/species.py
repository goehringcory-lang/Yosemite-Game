"""Each pressable plant's sheet: a function drawing the pressed specimen on
a W x H canvas, and one drawing a magnified detail (the diagnostic thing a
naturalist would point at) on a D x D canvas.

Register with @sheet("id") and @detail("id"). Ids match Herbarium.PLANTS.
"""

import math

from draw import Canvas, along, arc, bezier, mix, polar, rgb, rng, shade, v
from parts import *  # noqa: F401,F403

W, H = 144, 208
D = 56

SHEETS = {}
DETAILS = {}


def sheet(pid):
    def reg(fn):
        SHEETS[pid] = fn
        return fn
    return reg


def detail(pid):
    def reg(fn):
        DETAILS[pid] = fn
        return fn
    return reg


# palette shared by many sheets
LEAF = "#4f8a3c"
DEEP = "#2f6a3a"
OLIVE = "#6f8a3a"
GRAYGREEN = "#7d9a7a"
BLUEGREEN = "#5f8f86"
STEM = "#6f8a4a"
TWIG = "#7a5638"
REDTWIG = "#9a4a34"
ROOT = "#a3876a"


# ================================================================ trees

@sheet("black_oak")
def _(c):
    tw = arc((70, 206), 4, 120, -6)
    stem(c, tw, 3.4, 1.8, "#6a5040", bark="#4f3a2e")
    for (t, a, L, wd, sd, un) in [(0.62, -52, 66, 70, 5, "#a3bc80"), (0.8, 54, 72, 74, 4, None), (0.99, -4, 76, 80, 3, None)]:
        q, h2 = along(tw, t)
        lobed_leaf(c, q, a, L, wd, "#5d8f3c", lobes=3, forward=38, teeth=2, bristle=2.8, petiole=7, seed=sd, bend=6,
                   core=0.13, lobe_w=0.17, under=un, tooth_len=0.26)
    for at, ang in [((74, 150), 150), ((78, 164), 205)]:
        c.line([at, polar(at, ang + 180, 4)], 1.0, "#6a5040")
        acorn(c, at, ang, 18, 12, cap=0.5)


def acorn(c, at, angle, L, w, cap=0.4, nut="#a8783c", capc="#8a6a48", seed=1):
    tip = polar(at, angle, L)
    mid = polar(at, angle, L * 0.55)
    c.ellipse(mid, w / 2, L * 0.48, axis_fill(at, angle, L, shade(nut, -0.2), shade(nut, 0.2)), ink=ink_of(nut), angle=angle)
    for k in range(3):
        c.line([polar(mid, angle + 90, w * (0.1 * k - 0.1)), polar(polar(mid, angle + 90, w * (0.1 * k - 0.1)), angle, L * 0.4)], 0.3, shade(nut, -0.3), alpha=0.5)
    c.dot(tip, 0.6, shade(nut, -0.5))
    capc_ = polar(at, angle, L * cap * 0.4)
    c.ellipse(capc_, w * 0.58, L * cap * 0.55, capc, ink=ink_of(capc), angle=angle)
    r = rng(int(at[0] * 7 + at[1]))
    for k in range(14):
        q = polar(capc_, angle + r.uniform(-90, 90), r.uniform(0, w * 0.45))
        c.line([q, polar(q, angle, 0.9)], 0.35, shade(capc, -0.35 if k % 2 else 0.25))


@detail("black_oak")
def _(c):
    lobed_leaf(c, (-6, 64), 30, 70, 70, "#5d8f3c", lobes=2, forward=38, core=0.13, lobe_w=0.17, teeth=2, bristle=5.0, seed=3, start=0.3)
    acorn(c, (44, 8), 175, 26, 18, cap=0.55)


@sheet("ponderosa_pine")
def _(c):
    tw = arc((76, 204), -6, 120, 8)
    pine_branch(c, tw, 26, 3, 58, "#4d7a3a", spread=50, droop=18, twig="#8a6038", w0=5.0, w1=3.0, bare=0.35, side=160, needle_w=0.4)
    # terminal bud
    tip, hd = along(tw, 1.0)
    c.ellipse(polar(tip, hd, 3), 2.2, 4, "#a8703c", ink="#4a2e1a", angle=hd)
    cone(c, (46, 176), 200, 40, 30, "#9a6a3a", rows=8, kind="pine", prickle=True)


@detail("ponderosa_pine")
def _(c):
    needle_tuft(c, (28, 52), 0, 3, 44, "#4d7a3a", spread=26, droop=6, w=0.75, sheath="#7a5634")
    c.stroke([(28, 52), (28, 46)], 2.4, 1.8, "#8a6a4a")


@sheet("broadleaf_lupine")
def _(c):
    roots(c, (72, 186), spread=14, depth=18, n=8)
    st = arc((72, 186), 2, 150, -6)
    stem(c, st, 2.6, 1.4, "#6a8a46", hairs=0.6)
    for (t, a, sd, s) in [(0.0, -55, 2, 1.0), (0.02, 50, 3, 0.95), (0.25, -60, 4, 0.8), (0.4, 58, 5, 0.7)]:
        p, hd = along(st, t)
        top = polar(p, a, 30 * s)
        c.stroke(arc(p, a, 30 * s, -a * 0.2), 1.1, 0.8, "#6a8a46")
        palmate(c, top, a * 0.5, 9, 22 * s, 6.5 * s, "#557f3e", spread=320, shape="lanceolate", seed=sd, vary=0.18,
                midrib="#8fb06a")
        c.dot(top, 1.2, "#d8eef0", alpha=0.85)  # the dew drop in the palm

    def fl(cv, p, hd, s, t):
        for j in (-1, 1):
            q = polar(p, hd + j * 62, 6.5 * (1 - t * 0.45))
            cv.line([p, q], 0.4, "#6a8a46")
            if t > 0.84:
                cv.ellipse(q, 1.8 * (1.2 - t), 2.6 * (1.2 - t) + 0.6, "#8a7ac0", ink="#2e2450", angle=hd + j * 40)
            else:
                pea(cv, q, hd + j * 55, 8.5 * (1 - t * 0.45), "#6a5cc8", banner="#8a7ae0", keel="#4c40a0", seed=j)
    spike(c, st, 9, fl, start=0.48, end=1.0)


@detail("broadleaf_lupine")
def _(c):
    pea(c, (24, 32), 20, 26, "#6a5cc8", banner="#8a7ae0", keel="#4c40a0")
    c.dot((20, 22), 1.5, "#fff6c8")


@sheet("crimson_columbine")
def _(c):
    roots(c, (66, 190), depth=14)
    st = arc((66, 190), 6, 160, -14)
    stem(c, st, 1.8, 1.0, "#7a8a5a")
    for (t, a, sd) in [(0.0, -50, 1), (0.02, 40, 2), (0.3, -40, 3)]:
        p, hd = along(st, t)
        ternate(c, p, a, 34 - t * 30, "#6a9a8a", sd)
    for (t, a, L) in [(0.62, 30, 34), (0.8, -38, 30), (1.0, 0, 0)]:
        p, hd = along(st, t)
        stalk = arc(p, hd + a, L, 30 if a > 0 else -30) if L else [p]
        if L:
            stem(c, stalk, 1.0, 0.8, "#7a8a5a")
        q, h2 = along(stalk, 1.0) if L else (p, hd)
        columbine(c, q, 180 + (10 if a > 0 else -10), 1.0)


def ternate(c, at, angle, L, color, seed):
    """Leaves in threes of threes (columbine, meadow-rue)."""
    c.stroke(arc(at, angle, L * 0.6, 4), 1.0, 0.7, "#7a8a5a")
    top = polar(at, angle, L * 0.6)
    for a2 in (-55, 0, 55):
        q = polar(top, angle + a2, L * 0.18)
        c.line([top, q], 0.45, "#7a8a5a")
        palm_leaf(c, q, angle + a2, L * 0.24, color, lobes=3, spread=90, depth=0.45, sharp=0.6, teeth=6,
                  tooth_depth=0.12, cordate=0.0, seed=seed + a2, round_lobes=True, dark=0.18)


def columbine(c, at, angle, s):
    """A nodding columbine: red spurred petals swept back, yellow blades,
    stamens hanging below in a brush."""
    for k, a in enumerate((-60, -25, 25, 60, 0)):
        tip = polar(at, angle + 180 + a * 0.9, 16 * s)
        sp = bezier(at, polar(at, angle + 180 + a * 0.6, 8 * s), tip, n=12)
        c.stroke(sp, 4.0 * s, 1.0 * s, "#c8282a", ink="#4a0c10", ink_w=0.45)
        c.dot(tip, 1.0 * s, "#e8d040")  # nectar knob at the spur tip
    for a in (-50, 0, 50):
        petal(c, at, angle + a, 12 * s, 6 * s, "#d83a2a", tip_color="#e04a2a", shape="lanceolate", point=True)
    for a in (-20, 20, 0):
        petal(c, polar(at, angle, 2 * s), angle + a, 7 * s, 4.5 * s, "#f2d24a", tip_color="#f8e88a", shape="oblong")
    for k in range(9):
        q = polar(at, angle + (k - 4) * 5, 14 * s)
        c.line([polar(at, angle, 4 * s), q], 0.3, "#d8c050")
        c.dot(q, 0.5, "#f0e070")


@detail("crimson_columbine")
def _(c):
    c.line(arc((30, 2), 175, 20, 4), 0.8, "#7a8a5a")
    columbine(c, (29, 22), 180, 1.55)


@sheet("common_yarrow")
def _(c):
    roots(c, (72, 194), depth=12)
    st = arc((72, 194), 3, 136, -5)
    stem(c, st, 2.0, 1.3, "#7a8a5a", hairs=0.8)
    for (t, a, L, sd) in [(0.0, -60, 50, 1), (0.02, 62, 46, 2), (0.2, -50, 34, 3), (0.38, 48, 28, 4), (0.55, -40, 20, 5)]:
        p, hd = along(st, t)
        feather(c, p, a, L, 7, "#6a8a50", sd)
    top, hd = along(st, 1.0)
    # flat-topped corymb of tiny heads, each five rays round a cream disk
    umbel2(c, (top[0], top[1] + 4), 34, 30, 16, lambda cv, p, a, i: yarrow_head(cv, p, 1.25), flat=0.6,
           stalk_color="#7a8a5a", seed=4)


def feather(c, at, angle, L, w, color, seed):
    """Finely divided leaf: a midrib with many tiny comb segments (yarrow)."""
    pts = arc(at, angle, L, rng(seed).uniform(-15, 15))
    c.stroke(pts, 1.2, 0.5, color)
    n = int(L / 1.6)
    for k in range(n):
        p, hd = along(pts, k / n)
        ww = w * math.sin(math.pi * min(1, (k + 2) / n)) ** 0.6
        for s in (-1, 1):
            q = polar(p, hd + s * 70, ww * 0.5)
            c.line([p, q], 0.55, shade(color, 0.12 if s < 0 else -0.12))
            for j in range(2):
                q2 = polar(q, hd + s * (30 + 30 * j), 1.3)
                c.line([q, q2], 0.4, shade(color, 0.12 if s < 0 else -0.12))


def yarrow_head(c, at, s):
    for k in range(5):
        petal(c, at, 72 * k + 20, 2.2 * s, 2.0 * s, "#f4f0e0", shape="round", ink=True, base_color="#e8e2cc")
    c.dot(at, 0.8 * s, "#d8c890")


@detail("common_yarrow")
def _(c):
    for p in [(16, 18), (34, 14), (26, 32), (42, 32), (12, 38)]:
        yarrow_head(c, p, 3.2)
    feather(c, (6, 54), 60, 40, 10, "#6a8a50", 2)


# ================================================================ shared helpers

def leaves_on(c, pts, specs, color, **kw):
    """Leaves along a twig: specs = [(t, angle, length, width, extra kwargs)]."""
    for sp in specs:
        t, a, L, wd = sp[:4]
        extra = dict(kw)
        if len(sp) > 4:
            extra.update(sp[4])
        p, hd = along(pts, t)
        leaf(c, p, a, L, wd, extra.pop("color", color), **extra)


def twig(c, start, angle, length, bend=0.0, w0=3.0, w1=1.4, color=TWIG, bark=None, seed=1):
    pts = arc(start, angle, length, bend)
    stem(c, pts, w0, w1, color, bark=bark, seed=seed)
    return pts


def branchlet(c, pts, t, angle, length, bend=0.0, w0=1.8, w1=1.0, color=TWIG):
    p, hd = along(pts, t)
    q = arc(p, angle, length, bend)
    stem(c, q, w0, w1, color)
    return q


def herb(c, x=72, y=194, angle=2, length=150, bend=-6, w0=2.4, w1=1.2, color=STEM, hairs=0.0, root_depth=14,
         root=True, seed=1):
    if root:
        roots(c, (x, y), depth=root_depth, seed=seed)
    pts = arc((x, y), angle, length, bend)
    stem(c, pts, w0, w1, color, hairs=hairs, seed=seed)
    return pts


def five(c, at, r, color, eye=None, center="#e8c040", n=5, angle=0.0, **kw):
    flower_face(c, at, r, n, color, eye=eye, center_color=center, angle=angle, **kw)


def cluster_berries(c, at, n, r, color, spread=6, bloom=None, seed=1, stalks="#7a5a3a"):
    rr = rng(seed)
    pts = []
    for k in range(n):
        q = v(at[0] + rr.uniform(-spread, spread), at[1] + rr.uniform(0, spread * 1.3))
        pts.append(q)
    pts.sort(key=lambda p: p[1])
    for q in pts:
        c.line([at, q], 0.35, stalks)
    for q in pts:
        berry(c, q, r * rr.uniform(0.85, 1.1), color, bloom=bloom)


def lily(c, at, angle, L, color, spots=None, reflex=0.0, n=6, width=None, tip=None, stamens=True, seed=1,
         spread=70, anther="#7a3a1a"):
    """A lily-type flower from the side: n tepals fanning from at toward
    angle; reflex sweeps their tips back (turk's cap)."""
    w = width if width is not None else L * 0.32
    rr = rng(seed)
    for k in range(n):
        a = angle + (k - (n - 1) / 2) * spread / max(1, n - 1)
        bend = reflex * 140 * (1 if a < angle else -1) if reflex else 0
        petal(c, at, a, L, w, color, tip_color=tip, shape="lanceolate", bend=-bend, point=True, veins=1, seed=seed + k)
        if spots is not None:
            mid = arc(at, a, L * 0.6, -bend * 0.6, n=8)
            for j in range(4):
                p, hd = along(mid, rr.uniform(0.15, 0.95))
                c.dot(polar(p, hd + 90, rr.uniform(-w * 0.25, w * 0.25)), 0.55, spots)
    if stamens:
        for k in range(6):
            a = angle + (k - 2.5) * 7
            e = polar(at, a, L * 0.95)
            c.line([at, e], 0.45, "#a8a060")
            c.ellipse(e, 0.6, 1.2, anther, angle=a + 90)


def orchid(c, at, angle, s, sepal, lip, lip_spot=None, petal_c=None, seed=1):
    """A small orchid: three sepals, two petals and a lip below."""
    pc = petal_c if petal_c is not None else sepal
    for a in (-80, 0, 80):
        petal(c, at, angle + 180 + a, 6 * s, 2.4 * s, sepal, shape="lanceolate", point=True)
    for a in (-35, 35):
        petal(c, at, angle + 180 + a, 4.6 * s, 2.0 * s, pc, shape="lanceolate", point=True)
    petal(c, at, angle, 5.5 * s, 3.4 * s, lip, shape="obovate")
    if lip_spot:
        c.dot(polar(at, angle, 2.5 * s), 0.8 * s, lip_spot)


def daisy_herb(c, head_at, r, rays, ray, disk, **kw):
    composite(c, head_at, r, rays, ray, disk, **kw)


import species_trees  # noqa: E402,F401
import species_shrubs  # noqa: E402,F401
import species_herbs  # noqa: E402,F401
import species_alpine  # noqa: E402,F401
