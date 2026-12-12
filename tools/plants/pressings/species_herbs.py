"""Wildflowers, ferns, grasses and the leafless ones (Valley to mid-elevation)."""

import math

from species import *  # noqa: F401,F403
from species import (branchlet, cluster_berries, columbine, feather, five, herb, leaves_on, lily, orchid, ternate,
                     twig, sheet, detail)
from species_shrubs import alt_leaves, fern_frond, monkeyflower, whorl_leaves
from draw import along, arc, bezier, polar, rgb, rng, shade, v
from parts import *  # noqa: F401,F403


def opp_leaves(c, pts, ts, L, w, color, ang=55, shape="lanceolate", shrink=0.25, **kw):
    for i, t in enumerate(ts):
        p, hd = along(pts, t)
        for s in (-1, 1):
            leaf(c, p, hd + s * ang, L * (1 - shrink * t), w * (1 - shrink * t), color, shape=shape, seed=i * 2 + s, **kw)


def grass_blades(c, at, n, L, w, color, spread=40, seed=1, bend=30):
    r = rng(seed)
    for k in range(n):
        a = -spread / 2 + spread * k / max(1, n - 1) + r.uniform(-6, 6)
        leaf(c, at, a, L * r.uniform(0.7, 1.05), w, color, shape="linear", bend=(1 if a > 0 else -1) * bend * r.uniform(0.3, 1),
             veins=0, midrib=shade(color, 0.2), seed=seed + k)


def raceme(c, pts, n, start, fn, end=1.0):
    for k in range(n):
        t = start + (end - start) * k / max(1, n - 1)
        p, hd = along(pts, t)
        fn(c, p, hd, (-1) ** k, t)


# ---------------------------------------------------------------- meadow and woods

@sheet("showy_milkweed")
def _(c):
    st = herb(c, 72, 196, 0, 150, -4, 3.2, 2.0, "#8a9a7a", hairs=1.0)
    opp_leaves(c, st, [0.12, 0.38, 0.62], 50, 24, "#7a9a80", ang=60, shape="ovate", veins=8, vein_color="#e0c8c8",
               midrib="#e8d0d0", under="#c8d0c0", shrink=0.2)
    top = st[-1]
    umbel2(c, top, 16, 22, 24, lambda cv, p, a, i: milkweed_star(cv, p, 3.8), flat=0.0, stalk_color="#a8a890", seed=3)


def milkweed_star(c, at, s):
    for k in range(5):
        petal(c, at, 36 + 72 * k, s * 1.4, s * 0.9, "#d87aa0", shape="lanceolate", point=True, ink=s > 3)
    for k in range(5):
        petal(c, at, 72 * k, s * 1.0, s * 0.55, "#f0c8d8", shape="elliptic", ink=s > 3)  # the hoods
    c.dot(at, s * 0.3, "#f8e8f0")


@detail("showy_milkweed")
def _(c):
    milkweed_star(c, (28, 28), 16)


@sheet("bracken_fern")
def _(c):
    st = arc((72, 206), 0, 60, 4)
    c.stroke(st, 2.8, 2.2, "#8a7a50")
    frond = arc(st[-1], -4, 136, 14)
    c.stroke(frond, 2.0, 0.6, "#8a8a50")
    for k in range(9):
        t = 0.05 + k * 0.105
        p, hd = along(frond, t)
        size = 1 - t * 0.85
        for s in (-1, 1):
            pin = arc(p, hd + s * 58, 58 * size, s * -8)
            c.line(pin, 0.6, "#7a8a50")
            n = max(2, int(10 * size))
            for j in range(n):
                q, h2 = along(pin, 0.1 + 0.85 * j / n)
                ln = 5.5 * size * (1 - 0.6 * j / n) + 1.8
                for s2 in (-1, 1):
                    leaf(c, q, h2 + s2 * 70, ln, ln * 0.42, "#4f8a3a" if s2 < 0 else "#457f34", shape="oblong",
                         lobes=2 if ln > 6 else 0, lobe_depth=0.3, veins=0, seed=k * 50 + j * 2 + s2)


@detail("bracken_fern")
def _(c):
    c.stroke(arc((30, 56), 0, 30, -10), 4, 3.4, "#8a9a50", ink="#3a4020")
    c.line(arc((30, 26), -10, 30, -300, n=60), 3.0, "#8a9a50")
    c.dot((24, 18), 5, "#a0aa60")


@sheet("scouring_rush")
def _(c):
    for k, x in enumerate((56, 70, 84)):
        st = arc((x, 200), (k - 1) * 6, 170 - k * 18, (k - 1) * -4)
        stem(c, st, 4.6, 3.8, "#4f7a48", nodes=[i / 9 for i in range(1, 10)])
        for i in range(1, 10):
            p, hd = along(st, i / 9)
            c.line([polar(p, hd + 90, 2.4), polar(p, hd - 90, 2.4)], 0.9, "#1a2a1a")
            c.line([polar(polar(p, hd + 180, 1.2), hd + 90, 2.4), polar(polar(p, hd + 180, 1.2), hd - 90, 2.4)], 0.5, "#e0dcc8")
        if k == 1:
            c.ellipse(polar(st[-1], st and 0, 3), 2.6, 5, "#7a6a3a", ink="#2a2010")
    roots(c, (70, 200), depth=8, color="#5a4030")


@detail("scouring_rush")
def _(c):
    c.stroke([(28, 56), (28, 0)], 18, 18, "#4f7a48", ink="#1a2a1a")
    for y in (20, 44):
        c.line([(18, y), (38, y)], 2.5, "#1a2a1a")
        c.line([(18, y - 2.5), (38, y - 2.5)], 1.4, "#e0dcc8")
    for x in range(20, 38, 3):
        c.line([(x, 0), (x, 56)], 0.4, "#2f5a30", alpha=0.8)


@sheet("western_buttercup")
def _(c):
    st = herb(c, 72, 196, 0, 130, -8, 1.8, 1.0, "#6a8a40", hairs=0.6)
    for k, a in enumerate((-55, 50)):
        p = polar((72, 190), a, 20)
        c.line([(72, 190), p], 0.8, "#6a8a40")
        palm_leaf(c, p, a, 18, "#4f8a3a", lobes=3, spread=120, depth=0.55, sharp=0.7, cordate=0.3, seed=k)
    for k, t in enumerate([0.6, 1.0]):
        p, hd = along(st, t)
        q = polar(p, hd + (k - 0.5) * 40, 10) if k == 0 else p
        if k == 0:
            c.line([p, q], 0.7, "#6a8a40")
        five(c, q, 11, "#f8d020", center="#c8c040", petal_shape="obovate", stamens=14, stamen_color="#f0e040")
        c.dot(polar(q, -45, 6), 1.4, "#ffffd8")  # the shine


@detail("western_buttercup")
def _(c):
    five(c, (28, 28), 25, "#f8d020", center="#a8b030", petal_shape="obovate", stamens=20, stamen_color="#f0e040")
    for k in range(5):
        c.ellipse(polar((28, 28), 72 * k - 10, 15), 3, 5, "#ffffe0", angle=72 * k, alpha=0.9)


@sheet("blue_eyed_grass")
def _(c):
    roots(c, (72, 196), depth=12)
    grass_blades(c, (72, 196), 6, 70, 4, "#5a8a50", spread=30)
    st = arc((72, 196), 4, 140, 0)
    c.stroke(st, 3.2, 2.2, "#6a9a58")
    top = st[-1]
    leaf(c, top, 20, 20, 3, "#5a8a50", shape="lanceolate", veins=0)
    for k, a in enumerate((-30, 30)):
        q = polar(top, a, 12)
        c.line([top, q], 0.5, "#6a9a58")
        five(c, q, 10, "#6a68d8", n=6, center="#f0d040", petal_shape="obovate", point=True, veins=3,
             vein_color="#3a2a8a", eye="#4a3aa0")


@detail("blue_eyed_grass")
def _(c):
    five(c, (28, 28), 25, "#6a68d8", n=6, center="#f0d040", petal_shape="obovate", point=True, veins=3,
         vein_color="#3a2a8a", eye="#4a3aa0", center_r=6)


@sheet("california_goldenrod")
def _(c):
    st = herb(c, 72, 196, 0, 150, 4, 2.4, 1.4, "#7a7a4a")
    alt_leaves(c, st, 0.1, 0.65, 8, 36, 8, "#4f8040", shape="lanceolate", veins=0, ang=45, teeth=6, tooth_depth=0.1)
    pl = st[int(len(st) * 0.65):]
    r = rng(3)
    for k in range(10):
        p, hd = along(st, 0.7 + k * 0.03)
        br = arc(p, hd + (-1) ** k * 40, 22 - k, (-1) ** k * 40)
        c.line(br, 0.5, "#7a7a4a")
        for j in range(8):
            q, h2 = along(br, j / 8)
            c.dot(polar(q, h2 + 90 * (-1) ** j, 1.0), 1.1, "#f0c020" if j % 2 else "#e0a810")


@detail("california_goldenrod")
def _(c):
    c.line(arc((0, 50), 60, 60, -20), 1.2, "#7a7a4a")
    for k in range(5):
        at = polar((0, 50), 60, 10 + k * 10)
        composite(c, polar(at, 0, -6), 6, 7, "#f0c020", "#d8a018", disk_r=2.2)


@sheet("spreading_dogbane")
def _(c):
    st = herb(c, 72, 196, 0, 120, -6, 2.4, 1.2, "#b05040")
    br = branchlet(c, st, 0.6, -40, 40, 10, 1.4, 1.0, "#b05040")
    opp_leaves(c, st, [0.2, 0.4, 0.6], 32, 18, "#4f8a40", shape="ovate", ang=75, veins=5, under="#b8c8a8")
    for b in (st, br):
        top = b[-1]
        for k in range(4):
            q = polar(top, -60 + k * 40, 7)
            c.line([top, q], 0.4, "#b05040")
            tube(c, q, 170 + k * 6, 7, 6, "#f4c0c8", shape="bell", lobes=5, lip=0.4, tip_color="#e88898")


@detail("spreading_dogbane")
def _(c):
    tube(c, (28, 6), 180, 34, 28, "#f8d0d8", shape="bell", lobes=5, lip=0.4, tip_color="#e8a0b0")
    for k in range(4):
        c.line([(18 + k * 6, 14), (18 + k * 6, 30)], 0.7, "#d85070")
    c.dot((10, 50), 3, "#ffffff")  # milky sap


@sheet("sticky_cinquefoil")
def _(c):
    st = herb(c, 72, 196, 0, 140, -6, 2.2, 1.2, "#7a8a50", hairs=1.2)
    for i, a in enumerate((-60, 55)):
        pinnate(c, (72, 192), a, 44, 3, 13, 9, "#5a8a40", shape="obovate", teeth=8, tooth_depth=0.25, veins=0, seed=i)
    top = st[-1]
    for k, a in enumerate((-40, 0, 40)):
        q = polar(top, a, 12)
        c.line([top, q], 0.5, "#7a8a50")
        five(c, q, 8, "#f4e8a0", center="#d8c060", petal_shape="round", stamens=12)


@detail("sticky_cinquefoil")
def _(c):
    five(c, (28, 28), 22, "#f4e8a0", center="#d8c060", petal_shape="round", stamens=20)
    r = rng(1)
    for k in range(12):
        p = (r.uniform(4, 52), 54)
        c.line([p, polar(p, r.uniform(-30, 30), 4)], 0.4, "#c8d0a0")
        c.dot(polar(p, 0, 4), 0.8, "#f0f0c0")


@sheet("evening_primrose")
def _(c):
    st = herb(c, 72, 196, 0, 150, -2, 3.2, 1.8, "#a85a40", hairs=0.8)
    alt_leaves(c, st, 0.05, 0.6, 9, 38, 9, "#4f8a40", shape="lanceolate", veins=0, ang=40, midrib="#e8e0c8")
    for k, t in enumerate([0.72, 0.84, 0.95]):
        p, hd = along(st, t)
        a = hd + (-1) ** k * 45
        tube(c, p, a, 18, 3, "#a8a060", shape="funnel", lobes=0, flare=1.0)
        q = polar(p, a, 18)
        five(c, q, 12, "#f8e040", n=4, center=None, petal_shape="round", notch=0.1, tilt=0.6, angle=a)
        c.line([q, polar(q, a, 4)], 0.6, "#e0c030")


@detail("evening_primrose")
def _(c):
    five(c, (28, 28), 26, "#f8e040", n=4, center=None, petal_shape="round", notch=0.12, veins=3, vein_color="#e8c030")
    for a in (0, 90, 180, 270):
        c.line([(28, 28), polar((28, 28), a + 45, 7)], 1.2, "#f0f0a0")


@sheet("sneezeweed")
def _(c):
    st = herb(c, 72, 196, 0, 140, -4, 2.4, 1.4, "#6a8a40")
    alt_leaves(c, st, 0.05, 0.7, 6, 40, 8, "#4f8040", shape="lanceolate", veins=0, ang=35)
    top = st[-1]
    composite(c, polar(top, 0, 8), 18, 16, "#f0c820", "#5a3a20", disk_r=8, reflex=0.9, tilt=0.55, disk_dome=1.2)


@detail("sneezeweed")
def _(c):
    composite(c, (28, 24), 28, 16, "#f0c820", "#5a3a20", disk_r=14, reflex=0.9, tilt=0.5, disk_dome=1.2, notch=0.15)


@sheet("broadleaf_cattail")
def _(c):
    st = arc((72, 204), 0, 190, -2)
    c.stroke(st, 2.6, 1.6, "#8a9a60")
    grass_blades(c, (72, 204), 4, 150, 7, "#6a8a50", spread=16, bend=10)
    p, hd = along(st, 0.72)
    c.stroke(arc(p, hd, 46, 0), 9, 9, "#6a4428", ink="#2a1808", ink_w=0.5)
    c.stroke(arc(polar(p, hd, 2), hd, 40, 0), 2, 2, "#8a6040", alpha=0.6)
    q, _ = along(st, 0.97)
    c.stroke(arc(polar(p, hd, 46), hd, 22, 0), 2.6, 1.6, "#c8b060")


@detail("broadleaf_cattail")
def _(c):
    c.stroke([(28, 56), (28, 0)], 30, 30, "#6a4428", ink="#2a1808")
    r = rng(5)
    for k in range(20):
        p = (r.uniform(16, 40), r.uniform(4, 52))
        c.line([p, polar(p, r.uniform(-60, 60), 8)], 0.5, "#f8f0e0")


@sheet("seep_monkeyflower")
def _(c):
    st = herb(c, 72, 196, 0, 130, -10, 2.6, 1.4, "#6a9a48")
    opp_leaves(c, st, [0.1, 0.3, 0.5], 30, 24, "#5a9a40", shape="round", ang=70, teeth=8, tooth_depth=0.12, veins=4)
    for k, t in enumerate([0.65, 0.8, 0.95]):
        p, hd = along(st, t)
        a = hd + (-1) ** k * 60
        monkeyflower(c, p, a, 22, "#f0d020", "#f8d830", throat="#f0b020", freckles="#c02810")


@detail("seep_monkeyflower")
def _(c):
    for k, a in enumerate((-30, 10, 50, 90, 130)):
        petal(c, (28, 30), a - 30, 24, 18, "#f8d830", shape="round", notch=0.1)
    c.ellipse((28, 34), 8, 10, "#f0b020")
    r = rng(2)
    for k in range(14):
        c.dot((28 + r.uniform(-7, 7), 34 + r.uniform(-6, 10)), 1.0, "#c02810")


@sheet("maidenhair_fern")
def _(c):
    for k, (x, a) in enumerate(((64, -14), (80, 14))):
        st = arc((x, 204), a * 2, 92, -a)
        c.stroke(st, 1.6, 1.2, "#2a1a20")
        maidenhair(c, st[-1], a * 3, 52, k)
    roots(c, (72, 204), depth=6, color="#5a3a30")


def maidenhair(c, at, angle, r, seed):
    """A five-finger frond: black ribs fanning from the stalk top, each with
    oblong pinnules cut along their upper edge."""
    for k in range(6):
        a = angle - 80 + 160 * k / 5
        pts = arc(at, a, r * (1 - abs(k - 2.5) * 0.12), (1 if a > angle else -1) * -20, n=20)
        c.line(pts, 0.7, "#2a1a20")
        for j in range(8):
            p, hd = along(pts, 0.12 + j * 0.11)
            ln = 5.2 * (1 - j * 0.06)
            for s in (-1, 1):
                leaf(c, p, hd + s * 70, ln, ln * 0.55, "#6aa84a", shape="oblong", lobes=3 if s < 0 else 0,
                     lobe_depth=0.35, veins=0, seed=seed * 99 + j * 2 + s, light=0.25, midrib="#6aa84a")


@detail("maidenhair_fern")
def _(c):
    c.line([(4, 52), (52, 20)], 1.4, "#2a1a20")
    for k in range(3):
        p = (14 + k * 14, 46 - k * 9)
        palm_leaf(c, p, -30, 12, "#6aa84a", lobes=5, spread=140, depth=0.18, cordate=0.0, seed=k, light=0.25)
        c.line(arc(polar(p, -30, 10), 60, 6, 40), 0.9, "#a07a40")  # spores under the rolled margin


@sheet("indian_rhubarb")
def _(c):
    roots(c, (72, 200), depth=8, color="#7a5a40")
    c.stroke([(56, 200), (90, 198)], 6, 5, "#8a6040", ink="#3a2010")
    st = arc((80, 198), 2, 160, -4)
    c.stroke(st, 2.6, 2.0, "#a07a6a", ink="#4a3030", ink_w=0.4)
    umbel2(c, st[-1], 24, 18, 20, lambda cv, p, a, i: five(cv, p, 3.6, "#f0a0b8", center="#d06080"), flat=0.2,
           stalk_color="#b08070", seed=5)
    lf = arc((62, 198), -10, 70, 0)
    c.stroke(lf, 2.2, 2.0, "#8aa050")
    palm_leaf(c, lf[-1], 0, 30, "#4f8a3a", lobes=9, spread=330, depth=0.25, teeth=40, tooth_depth=0.05, seed=2, squash=0.45)


@detail("indian_rhubarb")
def _(c):
    five(c, (28, 28), 22, "#f0a0b8", center="#d06080", petal_shape="round", stamens=10, stamen_color="#c04060")


def whorl(c, p, hd, n, L, w, color, front, rot=0.0, droop=-14, seed=1):
    """A whorl of leaves round the stem, seen from the side: leaves pointing
    at you or away are foreshortened, the far ones darker (draw back then
    front, with the stem between)."""
    for k in range(n):
        th = math.radians(rot + 360 * k / n)
        dx, depth = math.sin(th), math.cos(th)
        if (depth >= 0) != front:
            continue
        x, y = dx * L, L * (0.3 + 0.18 * depth)
        a = hd + math.degrees(math.atan2(x, y))
        ln = max(L * 0.35, math.hypot(x, y))
        col = color if front else shade(color, -0.22)
        leaf(c, p, a, ln, w, col, shape="lanceolate", bend=droop if x > 0 else -droop, veins=0, seed=seed + k)


@sheet("leopard_lily")
def _(c):
    bulb(c, (72, 196), 13, 8, "#e8d8b8", tunic="#c8b088")
    st = arc((72, 192), 0, 150, -4)
    whorls = [(0.14, 9, 24), (0.32, 8, 22), (0.5, 7, 19)]
    for t, n, L in whorls:
        p, hd = along(st, t)
        whorl(c, p, hd, n, L, 5, "#4f8a3a", False, rot=t * 90, seed=int(t * 40))
    stem(c, st, 2.8, 1.6, "#6a8a40", nodes=[t for t, _, _ in whorls])
    for t, n, L in whorls:
        p, hd = along(st, t)
        whorl(c, p, hd, n, L, 5, "#4f8a3a", True, rot=t * 90, seed=int(t * 40))
    # scattered single leaves up the flowering part
    for k, t in enumerate((0.62, 0.7)):
        p, hd = along(st, t)
        leaf(c, p, hd + (-1) ** k * 40, 14, 3.5, "#4f8a3a", shape="lanceolate", veins=0, seed=9 + k)
    # nodding turk's caps on long arching pedicels, and a bud
    for k, (t, a, L, fl) in enumerate([(0.7, -70, 30, 17), (0.84, 66, 28, 16), (1.0, -24, 18, 15)]):
        p, hd = along(st, t)
        ped = arc(p, hd + a, L, a * 1.8, n=16)
        c.line(ped, 0.9, "#6a8a40")
        lily(c, ped[-1], 180 + a * 0.15, fl, "#f07820", spots="#7a1a20", reflex=0.85, tip="#e8402a", spread=150,
             seed=k * 7)
    p, hd = along(st, 0.94)
    bud = arc(p, hd + 40, 12, -70, n=10)
    c.line(bud, 0.8, "#6a8a40")
    c.ellipse(polar(bud[-1], 180, 4), 2.4, 5, "#b8a040", ink="#3a3a10", ink_w=0.45, angle=0)


@detail("leopard_lily")
def _(c):
    c.line(arc((28, 2), 170, 22, 6), 0.9, "#6a8a40")
    lily(c, (28, 24), 180, 20, "#f07820", spots="#7a1a20", reflex=0.9, tip="#e8402a", spread=150)


@sheet("stream_orchid")
def _(c):
    st = herb(c, 72, 196, 0, 150, -4, 2.4, 1.4, "#6a8a40")
    alt_leaves(c, st, 0.05, 0.55, 6, 34, 12, "#4f8a3a", shape="lanceolate", veins=0, ang=35)
    raceme(c, st, 6, 0.65, lambda cv, p, hd, s, t: orchid(cv, polar(p, hd + s * 60, 6), hd + s * 70, 2.0, "#8a9a50",
                                                          "#c87050", lip_spot="#f0c040", petal_c="#c08a60"))


@detail("stream_orchid")
def _(c):
    orchid(c, (28, 22), 180, 5.5, "#8a9a50", "#c87050", lip_spot="#f0c040", petal_c="#c08a60")


@sheet("deergrass")
def _(c):
    roots(c, (72, 200), depth=12)
    grass_blades(c, (72, 200), 14, 110, 3.2, "#7a9a6a", spread=70, bend=40)
    for k in range(5):
        st = arc((72, 200), -14 + k * 7, 190, 0)
        c.line(st, 0.7, "#b0a070")
        r = rng(k)
        for j in range(30):
            p, hd = along(st, 0.4 + j * 0.02)
            c.line([p, polar(p, hd + (-1) ** j * 15, 2)], 0.5, "#c8b880")


@detail("deergrass")
def _(c):
    for x in range(8, 52, 6):
        c.line([(x, 56), (x + 4, 0)], 1.4, "#c8b070")
    c.line([(4, 20), (52, 20)], 2.4, "#a07a40")
    c.line([(4, 36), (52, 36)], 2.4, "#a07a40")


@sheet("wild_ginger")
def _(c):
    rh = arc((20, 170), 80, 110, 0)
    stem(c, rh, 3.4, 3.0, "#8a6a50")
    for k, t in enumerate([0.2, 0.55, 0.9]):
        p, hd = along(rh, t)
        roots(c, p, depth=8, n=4, seed=k)
        top = polar(p, -10 + k * 10, 40)
        c.stroke([p, top], 1.6, 1.2, "#8a6a50")
        palm_leaf(c, top, -10 + k * 10, 26, "#2f5a32", lobes=1, depth=0, cordate=0.85, seed=k, vein_color="#c8d8c8")
    p, hd = along(rh, 0.4)
    ginger_flower(c, polar(p, 30, 6), 1.0)


def ginger_flower(c, at, s):
    c.ellipse(at, 5 * s, 4.5 * s, "#6a2a28", ink="#2a0808")
    for a in (-60, 60, 180):
        c.stroke(arc(at, a, 14 * s, 40), 3 * s, 0.4, "#6a2a28", ink="#2a0808", ink_w=0.4)


@detail("wild_ginger")
def _(c):
    palm_leaf(c, (28, 52), 0, 36, "#2f5a32", lobes=1, depth=0, cordate=0.85, vein_color="#d8e8d8")


@sheet("california_fuchsia")
def _(c):
    st = herb(c, 72, 196, -4, 130, 10, 2.0, 1.0, "#8a8a70", hairs=1.0)
    alt_leaves(c, st, 0.05, 0.75, 10, 20, 6, "#8a9a88", shape="lanceolate", veins=0, ang=40)
    for k, t in enumerate([0.72, 0.84, 0.94, 1.0]):
        p, hd = along(st, t)
        a = hd + (-1) ** k * 50
        tube(c, p, a, 26, 6, "#e83018", shape="trumpet", lobes=4, lip=0.5, flare=1.0, tip_color="#f04a20")
        for j in range(3):
            c.line([polar(p, a, 26), polar(p, a + (j - 1) * 4, 33)], 0.35, "#f08060")


@detail("california_fuchsia")
def _(c):
    tube(c, (6, 50), 45, 48, 12, "#e83018", shape="trumpet", lobes=4, lip=0.5, flare=1.0, tip_color="#f04a20")


@sheet("mountain_lady_slipper")
def _(c):
    st = herb(c, 72, 196, 0, 130, -6, 2.6, 1.6, "#6a8a40", hairs=0.6)
    alt_leaves(c, st, 0.1, 0.6, 4, 44, 22, "#5a8a40", shape="elliptic", veins=0, ang=40, midrib="#b8d090")
    for k in range(5):
        c.line([along(st, 0.12 + k * 0.12)[0], along(st, 0.12 + k * 0.12)[0] + v(0, 0)], 0, "#000000")
    p, hd = along(st, 0.9)
    slipper(c, polar(p, 40, 8), 1.0)


def slipper(c, at, s):
    for a, L in ((-150, 26), (150, 26), (0, 22), (-60, 24), (60, 24)):
        c.stroke(arc(at, a, L * s, 90 if a > 0 else -90, n=16), 3 * s, 0.8 * s, "#7a4a2a", ink="#2a1008", ink_w=0.4)
    c.ellipse(polar(at, 180, 8 * s), 7 * s, 8 * s, "#fbf8f0", ink="#6a6050")
    for k in range(4):
        c.line([polar(at, 180, 2 * s), polar(at, 160 + k * 12, 12 * s)], 0.4, "#c060a0", alpha=0.7)


@detail("mountain_lady_slipper")
def _(c):
    slipper(c, (28, 14), 1.8)


@sheet("california_poppy")
def _(c):
    roots(c, (72, 196), depth=14, color="#d89040")
    for i, a in enumerate((-50, 40)):
        feather(c, (72, 194), a, 40, 14, "#7a9a9a", i)
    for k, a in enumerate((-8, 10)):
        st = arc((72, 194), a, 120 - k * 20, 0)
        stem(c, st, 1.6, 1.2, "#7a9a9a")
        top = st[-1]
        c.ellipse(polar(top, a, 1), 3.5, 1.5, "#d8c0a0")  # the torus rim
        five(c, polar(top, a, 10), 14, "#f08a10", n=4, center=None, petal_shape="round", tilt=0.65, angle=a,
             tip_color="#f8b020", base_color="#e85a08")
    c.stroke(arc((90, 160), 30, 40, 0), 2.2, 1.6, "#7a9a9a", ink="#304040", ink_w=0.4)  # long pod


@detail("california_poppy")
def _(c):
    five(c, (28, 28), 26, "#f08a10", n=4, center="#f0d060", petal_shape="round", tip_color="#f8b020",
         base_color="#e85a08", veins=4, vein_color="#e87010", stamens=18, stamen_color="#f8d020", center_r=4)


@sheet("elegant_clarkia")
def _(c):
    st = herb(c, 72, 196, 0, 150, -4, 1.8, 1.0, "#9a5a60")
    alt_leaves(c, st, 0.1, 0.5, 4, 22, 8, "#6a8a60", shape="lanceolate", veins=0, ang=40)
    for k, t in enumerate([0.6, 0.75, 0.9]):
        p, hd = along(st, t)
        a = hd + (-1) ** k * 45
        c.stroke(arc(p, a + 180, 12, 0), 1.6, 1.4, "#9a5a60")  # the inferior ovary below
        clarkia(c, polar(p, a, 1), 1.0, a)


def clarkia(c, at, s, angle=0):
    for k in range(4):
        a = angle + 45 + 90 * k
        c.line([at, polar(at, a, 5 * s)], 0.7 * s, "#c04880")  # the claw
        petal(c, polar(at, a, 5 * s), a, 9 * s, 8 * s, "#e858a0", shape="kidney", base_color="#d04890")
    c.dot(at, 1.2 * s, "#f8e0f0")


@detail("elegant_clarkia")
def _(c):
    clarkia(c, (28, 28), 1.9)


@sheet("blue_dicks")
def _(c):
    bulb(c, (72, 194), 8, 8, "#c8a878", tunic="#8a6a40")
    grass_blades(c, (72, 190), 3, 60, 4, "#6a8a50", spread=50)
    st = arc((72, 190), 2, 150, 0)
    stem(c, st, 1.6, 1.2, "#6a8a50")
    top = st[-1]
    umbel2(c, top, 10, 8, 10, lambda cv, p, a, i: five(cv, p, 4.5, "#8a6ac8", n=6, center="#c8b8f0"), flat=0.0,
           stalk_color="#6a8a50", seed=3)
    for k in range(3):
        leaf(c, top, 150 + k * 30, 6, 4, "#5a3a7a", shape="ovate")


@detail("blue_dicks")
def _(c):
    tube(c, (28, 54), 0, 24, 14, "#8a6ac8", shape="funnel", lobes=6, lip=0.5, tip_color="#a890e0")


@sheet("harvest_brodiaea")
def _(c):
    bulb(c, (72, 194), 8, 8, "#c8a878", tunic="#8a6a40")
    c.stroke(arc((72, 190), -40, 70, 20), 2.0, 1.0, "#a8a070")  # the leaf already withered
    st = arc((72, 190), 2, 140, 0)
    stem(c, st, 1.6, 1.2, "#6a8a50")
    top = st[-1]
    for k, a in enumerate((-50, -15, 20, 55)):
        q = polar(top, a, 16)
        c.line([top, q], 0.5, "#6a8a50")
        tube(c, q, a, 18, 7, "#5a3aa8", shape="funnel", lobes=6, lip=0.45, flare=1.5, tip_color="#7a58c8")


@detail("harvest_brodiaea")
def _(c):
    five(c, (28, 28), 25, "#5a3aa8", n=6, center="#f0f0f8", petal_shape="elliptic", tip_color="#7a58c8", veins=1,
         vein_color="#3a2080", center_r=6)


@sheet("chinese_houses")
def _(c):
    st = herb(c, 72, 196, 0, 140, -4, 1.8, 1.0, "#7a8a50")
    opp_leaves(c, st, [0.1, 0.28, 0.46], 24, 9, "#5a8a40", shape="lanceolate", ang=60, teeth=6, tooth_depth=0.12, veins=0)
    for k, t in enumerate([0.6, 0.75, 0.9]):
        p, hd = along(st, t)
        for j in range(6):
            a = hd - 100 + j * 40
            q = polar(p, a, 9)
            pea(c, q, a + (40 if j > 2 else -40), 7.5, "#8a48b8", banner="#f4f0f8", keel="#7038a0")


@detail("chinese_houses")
def _(c):
    pea(c, (14, 38), 60, 36, "#8a48b8", banner="#f4f0f8", keel="#7038a0")


@sheet("fiesta_flower")
def _(c):
    st = arc((30, 196), 40, 160, -40)
    stem(c, st, 1.8, 1.0, "#6a8a40", hairs=1.0)
    roots(c, (30, 196), depth=10)
    for i, t in enumerate([0.2, 0.45, 0.7]):
        p, hd = along(st, t)
        lobed_leaf(c, p, hd + (-1) ** i * 60, 30, 28, "#5a8a40", lobes=2, forward=30, core=0.3, lobe_w=0.35,
                   teeth=0, seed=i, round_tips=True, petiole=3)
    for k, t in enumerate([0.55, 0.85, 1.0]):
        p, hd = along(st, t)
        five(c, polar(p, hd - 50, 8), 9, "#b8a8e8", center="#f4f0f8", center_r=4, petal_shape="round", eye="#f8f4ff")


@detail("fiesta_flower")
def _(c):
    five(c, (28, 28), 24, "#b8a8e8", center="#f4f0f8", center_r=10, petal_shape="round", eye="#f8f4ff")


@sheet("soap_plant")
def _(c):
    bulb(c, (72, 192), 16, 18, "#6a4a30", tunic="#a08060")
    r = rng(3)
    for k in range(40):
        p = (72 + r.uniform(-8, 8), 192 + r.uniform(-9, 9))
        c.line([p, polar(p, r.uniform(-40, 40), 5)], 0.35, "#a08060")
    for k, a in enumerate((-60, -30, 40, 65)):
        leaf(c, (72, 184), a, 60, 10, "#5a8a50", shape="linear", wavy=0.2, bend=(1 if a > 0 else -1) * 30, veins=0, seed=k)
    st = arc((72, 184), 0, 120, 0)
    stem(c, st, 1.6, 1.0, "#6a8a50")
    for k in range(10):
        p, hd = along(st, 0.4 + k * 0.06)
        br = polar(p, hd + (-1) ** k * 60, 12)
        c.line([p, br], 0.5, "#6a8a50")
        lily(c, br, hd + (-1) ** k * 60, 7, "#fbfaf4", spread=150, stamens=False, reflex=0.3)


@detail("soap_plant")
def _(c):
    lily(c, (28, 30), 0, 24, "#fbfaf4", n=6, spread=300, stamens=True, anther="#f0d040", reflex=0.3)
    for k in range(6):
        c.line([(28, 30), polar((28, 30), 60 * k, 20)], 0.6, "#6a8a5a")


@sheet("coffee_fern")
def _(c):
    st = arc((72, 204), 4, 160, -8)
    c.stroke(st, 1.6, 1.0, "#7a4a40")
    for k in range(9):
        p, hd = along(st, 0.2 + k * 0.09)
        br = arc(p, hd + (-1) ** k * 60, 30 - k * 2, 0)
        c.line(br, 0.6, "#7a4a40")
        for j in range(4):
            q, h2 = along(br, 0.2 + j * 0.25)
            for s in (-1, 1):
                leaf(c, q, h2 + s * 50, 6, 4, "#7a9a9a", shape="oblong", veins=0, seed=k * 9 + j, light=0.25)
    roots(c, (72, 204), depth=8, color="#5a3a30")


@detail("coffee_fern")
def _(c):
    leaf(c, (10, 48), 40, 46, 22, "#7a9a9a", shape="oblong", veins=0, light=0.25)
    c.line(arc((10, 48), 40 - 30, 40, 10), 2.0, "#8a5a40", alpha=0.8)


@sheet("superb_mariposa_lily")
def _(c):
    bulb(c, (72, 194), 8, 8, "#d8c8a8")
    leaf(c, (72, 190), -20, 60, 5, "#6a8a50", shape="linear", veins=0, bend=-20)
    st = arc((72, 190), 2, 140, -4)
    stem(c, st, 1.6, 1.0, "#6a8a50")
    for k, (t, a) in enumerate([(0.75, -40), (1.0, 10)]):
        p, hd = along(st, t)
        q = polar(p, a, 12 if k == 0 else 0)
        if k == 0:
            c.line([p, q], 0.6, "#6a8a50")
        mariposa(c, q, 13, "#f4eef0", eye="#6a1a40", band="#f0d040", tilt=0.75)


def mariposa(c, at, r, color, eye, band, tilt=1.0, spot_only=False):
    for a in (60, 180, 300):
        c.line([at, polar(at, a, r * 0.6)], 0.5, "#6a8a50")  # sepals peek between
    for k, a in enumerate((0, 120, 240)):
        petal(c, at, a, r, r * 1.05, color, shape="obovate", base_color=shade(color, -0.05), veins=3,
              vein_color="#d8c0d0")
        e = polar(at, a, r * 0.48)
        e = v(e[0], at[1] + (e[1] - at[1]) * tilt)
        if band and not spot_only:
            c.ellipse(polar(e, a, -1.2), r * 0.2, r * 0.12, band, angle=a + 90)
        c.ellipse(e, r * 0.16, r * 0.13, eye, angle=a + 90)
        c.ellipse(polar(at, a, r * 0.18), r * 0.07, r * 0.1, "#e8c040" if not spot_only else "#f0d050", angle=a)


@detail("superb_mariposa_lily")
def _(c):
    mariposa(c, (28, 30), 27, "#f4eef0", eye="#6a1a40", band="#f0d040")


@sheet("congdons_lewisia")
def _(c):
    roots(c, (72, 196), depth=16, color="#8a5a40", n=5)
    for k in range(8):
        leaf(c, (72, 194), -80 + k * 22, 44, 12, "#4f8a50", shape="spatulate", veins=0, seed=k, light=0.25)
    st = arc((72, 192), 2, 130, 0)
    stem(c, st, 1.4, 0.8, "#8a6a50")
    for k in range(5):
        q = polar(st[-1], -60 + k * 30, 14)
        c.line([st[-1], q], 0.4, "#8a6a50")
        five(c, q, 7, "#f4e8ec", n=6, center="#e8d070", veins=2, vein_color="#d04880")


@detail("congdons_lewisia")
def _(c):
    five(c, (28, 28), 25, "#f4e8ec", n=6, center="#e8d070", veins=3, vein_color="#d04880")


@sheet("yosemite_onion")
def _(c):
    bulb(c, (72, 194), 8, 9, "#d8c8b0")
    for a in (-30, 25):
        leaf(c, (72, 188), a, 50, 3, "#6a8a50", shape="linear", veins=0, bend=(1 if a > 0 else -1) * 20)
    st = arc((72, 188), 0, 60, 0)
    stem(c, st, 1.6, 1.4, "#6a8a50")
    umbel2(c, st[-1], 18, 16, 14, lambda cv, p, a, i: five(cv, p, 4.2, "#f4e0e8", n=6, center="#f0c0d0", point=True,
                                                         veins=1, vein_color="#c05880"), flat=0.0, stalk_color="#8aa060")


@detail("yosemite_onion")
def _(c):
    five(c, (28, 28), 25, "#f4e0e8", n=6, center="#f0c0d0", point=True, veins=1, vein_color="#c05880",
         stamens=6, stamen_color="#a04070")


@sheet("common_camas")
def _(c):
    bulb(c, (72, 194), 10, 12, "#d8c8b0", tunic="#6a5040")
    for a in (-20, 20, -5):
        leaf(c, (72, 186), a, 80, 6, "#5a8a50", shape="linear", veins=0, bend=(1 if a > 0 else -1) * 18)
    st = arc((72, 186), 0, 150, 0)
    stem(c, st, 1.8, 1.2, "#6a8a50")
    raceme(c, st, 9, 0.55, lambda cv, p, hd, s, t: five(cv, polar(p, hd + s * 55, 7), 7.5 - t * 3, "#5a5ac8", n=6,
                                                         center="#e8d040", petal_shape="lanceolate", angle=s * 15,
                                                         stamens=6, stamen_color="#f0e060"))


@detail("common_camas")
def _(c):
    five(c, (28, 28), 25, "#5a5ac8", n=6, center="#e8d040", petal_shape="lanceolate", stamens=6,
         stamen_color="#f0e060", veins=3, vein_color="#3a3aa0")


@sheet("pacific_starflower")
def _(c):
    rh = arc((40, 196), 80, 60, 0)
    stem(c, rh, 1.6, 1.4, "#c8b8a0")
    st = arc((72, 196), 0, 110, -4)
    stem(c, st, 1.0, 0.8, "#8a9a60")
    whorl_leaves(c, st, 0.62, 6, 30, 12, "#4f8a40", spread=330, shape="ovate", veins=4)
    for k, a in enumerate((-20, 25)):
        fs = arc(st[-1], a, 30, 0)
        c.line(fs, 0.45, "#8a9a60")
        five(c, fs[-1], 8, "#f4a0c0", n=6, center="#f8d0e0", point=True, petal_shape="ovate")


@detail("pacific_starflower")
def _(c):
    five(c, (28, 28), 25, "#f4a0c0", n=7, center="#f8d0e0", point=True, petal_shape="ovate", stamens=7, stamen_color="#f0c040")


@sheet("washington_lily")
def _(c):
    bulb(c, (72, 194), 14, 10, "#e0d0b0")
    st = arc((72, 190), 0, 160, -2)
    stem(c, st, 2.6, 1.6, "#5a7a40")
    for t in (0.2, 0.4):
        p, hd = along(st, t)
        for k in range(6):
            leaf(c, p, hd + 60 * k + 30, 24, 8, "#4f8a3a", shape="lanceolate", veins=0, wavy=0.08, seed=k)
    for k, (t, a) in enumerate([(0.75, -60), (0.88, 55), (1.0, -5)]):
        p, hd = along(st, t)
        q = polar(p, a, 12)
        c.line([p, q], 0.8, "#5a7a40")
        lily(c, q, a + (0 if k == 2 else a * 0.3), 22, "#fbf8f4", spots="#a070b0", reflex=0.2, tip="#f0e0f0", spread=60)


@detail("washington_lily")
def _(c):
    lily(c, (6, 50), 40, 44, "#fbf8f4", spots="#b080c0", reflex=0.25, tip="#f0d8f0", spread=70)


@sheet("spotted_coralroot")
def _(c):
    r = rng(4)
    for k, x in enumerate((60, 76, 88)):
        st = arc((x, 196), (k - 1) * 6, 130 - k * 14, r.uniform(-6, 6))
        stem(c, st, 2.2, 1.4, "#9a4a40")
        raceme(c, st, 8, 0.45, lambda cv, p, hd, s, t: orchid(cv, polar(p, hd + s * 60, 4), hd + s * 80 + 90, 1.3,
                                                              "#a05040", "#fbf4f0", lip_spot="#a02050"))
    c.ellipse((74, 198), 14, 4, "#c8a890", ink="#6a4a30")  # the coral-like rhizome


@detail("spotted_coralroot")
def _(c):
    orchid(c, (28, 22), 180, 5.5, "#a05040", "#fbf4f0", lip_spot=None)
    r = rng(2)
    for k in range(9):
        c.dot((28 + r.uniform(-6, 6), 34 + r.uniform(-4, 10)), 1.3, "#a02050")


@sheet("sugar_stick")
def _(c):
    st = arc((72, 196), 0, 160, 0)
    stem(c, st, 4.6, 3.0, "#fbf8f0")
    for k in range(18):
        p, hd = along(st, k / 18)
        c.line([polar(p, hd + 90, 2.3), polar(polar(p, hd, 4), hd - 90, 2.3)], 1.0, "#d02838")
    raceme(c, st, 14, 0.4, lambda cv, p, hd, s, t: (cv.line([p, polar(p, hd + s * 60, 5)], 0.4, "#f0d8d0"),
                                                   five(cv, polar(p, hd + s * 60, 6), 3, "#fbf4f0", center="#7a2a20", stamens=10,
                                                        stamen_color="#6a1a18")))


@detail("sugar_stick")
def _(c):
    c.stroke([(28, 56), (28, 0)], 16, 14, "#fbf8f0", ink="#6a5050")
    for y in range(-10, 60, 12):
        c.line([(20, y + 8), (36, y)], 3, "#d02838")


@sheet("yosemite_ivesia")
def _(c):
    roots(c, (72, 196), depth=10)
    for k, a in enumerate((-60, -30, 30, 60)):
        mousetail(c, (72, 194), a, 40, k)
    st = arc((72, 194), 0, 90, -6)
    stem(c, st, 1.2, 0.8, "#8a9a60")
    for k in range(6):
        q = polar(st[-1], -60 + k * 24, 10 + (k % 2) * 4)
        c.line([st[-1], q], 0.4, "#8a9a60")
        five(c, q, 4.5, "#fbfaf4", center="#e8d880", petal_shape="spatulate")


def mousetail(c, at, a, L, seed):
    """Ivesia's leaf: tiny crowded leaflets round a thread, like a mouse's tail."""
    pts = arc(at, a, L, (1 if a > 0 else -1) * 30)
    c.line(pts, 0.6, "#6a8a50")
    for k in range(int(L / 1.6)):
        p, hd = along(pts, k / (L / 1.6))
        for s in (-1, 1):
            c.dot(polar(p, hd + s * 90, 1.4), 1.0, shade("#6a9a58", 0.1 * s))


@detail("yosemite_ivesia")
def _(c):
    mousetail(c, (6, 54), 45, 60, 1)
    five(c, (40, 16), 13, "#fbfaf4", center="#e8d880", petal_shape="spatulate", stamens=5)


@sheet("bolanders_clover")
def _(c):
    st = arc((30, 190), 60, 110, -10)
    stem(c, st, 1.4, 1.0, "#7a9a50")
    roots(c, st[0], depth=8)
    for k, t in enumerate([0.2, 0.5, 0.8]):
        p, hd = along(st, t)
        top = polar(p, hd - 80, 14)
        c.line([p, top], 0.5, "#7a9a50")
        for b in (-70, 0, 70):
            leaf(c, top, hd - 80 + b, 10, 7, "#5a8a40", shape="obovate", teeth=8, tooth_depth=0.15, veins=0, seed=k * 3)
    for k, t in enumerate([0.35, 0.95]):
        p, hd = along(st, t)
        q = polar(p, hd - 60, 20)
        c.line([p, q], 0.6, "#7a9a50")
        clover_head(c, q, 8, "#f0c8d0", "#e098b0")


def clover_head(c, at, r, color, deep, droop_lower=True):
    rr = rng(int(at[0] * 3))
    for k in range(int(r * r * 0.9)):
        a = rr.uniform(0, 360)
        q = polar(at, a, rr.uniform(0, r * 0.85))
        lower = q[1] > at[1] + r * 0.2 and droop_lower
        pea(c, q, 150 if lower else rr.uniform(-60, 60), r * 0.5, deep if lower else color, seed=k)


@detail("bolanders_clover")
def _(c):
    clover_head(c, (28, 28), 22, "#f0c8d0", "#e098b0")


@sheet("snow_plant")
def _(c):
    # A fleshy scarlet stalk shingled with long, curling, fringed bracts,
    # a five-lobed bell tucked in each one; pale scale-leaves where it came
    # up through the duff, and tight buds at the top. No green anywhere.
    r = rng(86)
    st = arc((72, 198), 0, 136, -3)
    n = 22

    def bract(cv, k, front):
        t = 0.04 + 0.9 * k / (n - 1)
        p, hd = along(st, t)
        th = k * 137.5 % 360
        dx = math.sin(math.radians(th))
        depth = math.cos(math.radians(th))
        if (depth >= 0) != front:
            return
        wid = (13 - 7 * t) * (1 if front else 0.85)
        side = 1 if dx >= 0 else -1
        a = hd + side * (28 + 40 * abs(dx)) + r.uniform(-6, 6)
        base = polar(p, hd + 90 * side, wid * 0.35 * abs(dx))
        L = (34 - 14 * t) * (0.6 + 0.4 * abs(dx))
        k_dark = -0.18 if not front else 0.0
        col = shade("#d4202a", k_dark - 0.1 * t)
        if t < 0.18:
            col = shade("#e8b8a0", k_dark)
        leaf(cv, base, a, L, 9 - 4 * t, col, shape="lanceolate", bend=side * -22, teeth=7, tooth_depth=0.06,
             veins=0, seed=k, light=0.22, dark=0.3)
        if 0.18 <= t < 0.9:
            bp = polar(base, a, L * 0.2)
            tube(cv, bp, a - side * 22, 14 - 5 * t, 11 - 4 * t, shade("#e0222a", k_dark), shape="urn", lobes=5,
                 lip=0.35, tip_color="#f04a3a", seed=k)

    for k in range(n):
        bract(c, k, False)
    stem(c, st, 16, 7, "#c81a24", ink=True)
    # the stalk's own glassy sheen and a few fine glandular hairs
    c.line([polar(p, hd - 90, 2.5) for p, hd in (along(st, i / 20) for i in range(19))], 1.0, "#f06a5a", alpha=0.6)
    for k in range(n):
        bract(c, k, True)
    top, hd = along(st, 1.0)
    for k in range(5):
        c.ellipse(polar(top, hd + (k - 2) * 30, 3), 2.2, 4.0, "#e02a2a", ink="#5a0a10", ink_w=0.45, angle=hd + (k - 2) * 30)


@detail("snow_plant")
def _(c):
    # one bell in its bract: the fringed bract curls past it, the five
    # lobes turn back a little, and the stout stigma sits in the throat
    leaf(c, (14, 54), 28, 48, 14, "#c81a24", shape="lanceolate", bend=-30, teeth=14, tooth_depth=0.05, veins=0,
         light=0.24, dark=0.3, seed=3)
    tube(c, (14, 50), 50, 34, 20, "#e0222a", shape="bell", lobes=5, lip=0.3, tip_color="#f25040", seed=2)
    c.stroke([(28, 40), (40, 30)], 2.4, 2.0, "#8a1018", ink="#3a0008", ink_w=0.4)
    c.ellipse((41, 29), 2.6, 2.6, "#a01820", ink="#3a0008", ink_w=0.4)


@sheet("sulphur_buckwheat")
def _(c):
    roots(c, (72, 198), depth=12, color="#7a5a40")
    r = rng(2)
    for k in range(12):
        leaf(c, polar((72, 196), -70 + k * 12, 4), -70 + k * 12, 18, 9, "#6a8a70", shape="spatulate", under="#e0e4e0",
             veins=0, seed=k)
    st = arc((72, 192), 0, 100, 0)
    stem(c, st, 1.4, 1.0, "#9a9a80")
    for a in (-120, 0, 120):
        leaf(c, st[-1], a + 180, 8, 3, "#6a8a70", shape="lanceolate", veins=0)
    umbel2(c, st[-1], 6, 18, 16, lambda cv, p, a, i: buckwheat_ball(cv, p, 7), flat=0.4, stalk_color="#9a9a80", seed=4)


def buckwheat_ball(c, at, r):
    rr = rng(int(at[0] * 5 + at[1]))
    for k in range(int(r * r * 0.8)):
        q = polar(at, rr.uniform(0, 360), rr.uniform(0, r))
        five(c, q, 1.6, "#f0d020" if k % 4 else "#d88a20", n=6, center=None, petal_shape="round")


@detail("sulphur_buckwheat")
def _(c):
    for k in range(6):
        five(c, polar((28, 28), 60 * k, 14), 7, "#f0d020", n=6, center="#e0b030", petal_shape="round", stamens=9)
    five(c, (28, 28), 7, "#e8a020", n=6, center="#e0b030", petal_shape="round")


@sheet("scarlet_gilia")
def _(c):
    st = herb(c, 72, 196, 0, 150, -4, 2.0, 1.2, "#7a8a50", hairs=0.6)
    for i, t in enumerate([0.05, 0.2, 0.35, 0.5]):
        p, hd = along(st, t)
        feather(c, p, hd + (-1) ** i * 55, 22 - t * 10, 8, "#5a8a40", i)
    raceme(c, st, 9, 0.62, lambda cv, p, hd, s, t: tube(cv, p, hd + s * 55, 20, 3.6, "#e8282a", shape="trumpet",
                                                         lobes=5, lip=0.7, flare=0.6, spots="#fbe0d0"))


@detail("scarlet_gilia")
def _(c):
    five(c, (28, 28), 25, "#e8282a", center="#f8c0b0", petal_shape="lanceolate", point=True, center_r=4)
    r = rng(1)
    for k in range(30):
        c.dot(polar((28, 28), r.uniform(0, 360), r.uniform(6, 20)), 0.8, "#fbe8d0")


@sheet("mountain_pride")
def _(c):
    rh = arc((40, 196), 70, 60, -10)
    stem(c, rh, 3.0, 2.0, "#8a6a48")
    for k in range(4):
        b = branchlet(c, rh, 0.2 + k * 0.25, -10 + k * 10, 60 - k * 6, 10, 1.6, 1.0, "#8a6a48")
        alt_leaves(c, b, 0.1, 0.6, 4, 12, 8, "#3f7040", shape="elliptic", teeth=6, tooth_depth=0.12, veins=0, ang=55)
        for j in range(3):
            p, hd = along(b, 0.7 + j * 0.15)
            tube(c, p, hd + (-1) ** j * 40, 18, 5, "#e8408a", shape="trumpet", lobes=5, lip=0.5, flare=0.8)


@detail("mountain_pride")
def _(c):
    tube(c, (4, 50), 50, 50, 13, "#e8408a", shape="trumpet", lobes=5, lip=0.5, flare=0.8, throat="#f8c0d8")
    for k in range(3):
        c.line([(30, 30), (44 + k * 2, 12 + k * 4)], 0.6, "#f8f0f0")
        c.dot((44 + k * 2, 12 + k * 4), 1.2, "#e8e0f0")


@sheet("pinedrops")
def _(c):
    st = arc((72, 200), 0, 190, 0)
    stem(c, st, 4.2, 2.2, "#9a4a30", hairs=2.0)
    raceme(c, st, 18, 0.35, lambda cv, p, hd, s, t: (cv.line([p, polar(p, hd + s * 70, 6)], 0.6, "#9a4a30"),
                                                   tube(cv, polar(p, hd + s * 70, 6), 175, 5, 5, "#f0e4c8", shape="urn",
                                                        lobes=0)))
    roots(c, (72, 200), depth=8, color="#6a3a20")


@detail("pinedrops")
def _(c):
    c.line([(28, 0), (28, 8)], 1.0, "#9a4a30")
    tube(c, (28, 8), 180, 36, 30, "#f0e4c8", shape="urn", lobes=5, lip=0.15)


@sheet("yosemite_bog_orchid")
def _(c):
    st = herb(c, 72, 196, 0, 130, -2, 2.0, 1.2, "#6a9a48")
    alt_leaves(c, st, 0.05, 0.4, 3, 40, 10, "#5a9a40", shape="lanceolate", veins=0, ang=25)
    raceme(c, st, 14, 0.5, lambda cv, p, hd, s, t: orchid(cv, polar(p, hd + s * 60, 4), hd + s * 90 + 90, 1.0,
                                                           "#b8c060", "#d8d870"))


@detail("yosemite_bog_orchid")
def _(c):
    orchid(c, (28, 20), 180, 5.0, "#b8c060", "#d8d870")
    c.stroke(arc((28, 24), 160, 24, 30), 3, 1, "#a8b050", ink="#4a5020", ink_w=0.4)  # the spur


@sheet("alpine_shooting_star")
def _(c):
    roots(c, (72, 196), depth=12)
    for k, a in enumerate((-50, -20, 25, 55)):
        leaf(c, (72, 194), a, 40, 12, "#5a8a40", shape="spatulate", veins=0, seed=k)
    st = arc((72, 194), 0, 120, 0)
    stem(c, st, 1.4, 1.0, "#9a6a60")
    for k, a in enumerate((-60, -20, 25, 60)):
        q = polar(st[-1], a, 14)
        c.line(bezier(st[-1], polar(st[-1], a, 10), q), 0.5, "#9a6a60")
        shooting_star(c, q, 170 + a * 0.3, 1.0)


def shooting_star(c, at, angle, s):
    """Petals swept back from a dark beak of stamens: point down (angle)."""
    tip = polar(at, angle, 7 * s)
    c.stroke([at, tip], 2.6 * s, 0.6 * s, "#3a1a30", ink="#100008", ink_w=0.3)
    c.dot(polar(at, angle, 1 * s), 1.6 * s, "#f0d040")
    c.dot(polar(at, angle, 0.2 * s), 1.2 * s, "#ffffff")
    for k, a in enumerate((-30, -10, 10, 30)):
        petal(c, polar(at, angle + 180, 0.5), angle + 180 + a, 11 * s, 3.4 * s, "#d02880", base_color="#f8f0f0",
              tip_color="#e050a0", shape="lanceolate", bend=a * 0.6)


@detail("alpine_shooting_star")
def _(c):
    shooting_star(c, (28, 30), 160, 2.2)


@sheet("lemmons_paintbrush")
def _(c):
    roots(c, (72, 196), depth=10)
    for k, x in enumerate((64, 76)):
        st = arc((72, 196), -10 + k * 18, 100, -6 + k * 10)
        stem(c, st, 1.6, 1.2, "#8a6a60")
        alt_leaves(c, st, 0.1, 0.55, 5, 16, 4, "#6a8a50", shape="linear", veins=0, ang=35)
        paintbrush(c, st, 0.58, "#c050a8", "#e080c8")


def paintbrush(c, st, start, bract, tip, n=12):
    raceme(c, st, n, start, lambda cv, p, hd, s, t: (
        lobed_leaf(cv, p, hd + s * 30, 12 - t * 4, 9, shade(bract, -0.15) if t < 0.75 else bract, lobes=1, forward=30,
                   core=0.45, lobe_w=0.3, teeth=0, seed=int(t * 99), round_tips=True),
        cv.dot(polar(p, hd + s * 30, 10 - t * 4), 1.2, tip)))


@detail("lemmons_paintbrush")
def _(c):
    lobed_leaf(c, (28, 56), 0, 50, 40, "#c050a8", lobes=1, forward=30, core=0.45, lobe_w=0.3, teeth=0, round_tips=True)
    tube(c, (30, 40), 0, 24, 5, "#7aa060", shape="funnel", lobes=0)  # the real flower: a green beak inside


@sheet("pussypaws")
def _(c):
    roots(c, (72, 170), depth=24, color="#9a6a50", n=4)
    for k in range(9):
        leaf(c, (72, 168), 360 * k / 9, 22, 10, "#4f8a40", shape="spatulate", veins=0, seed=k, light=0.3)
    for k, a in enumerate((-70, -30, 30, 70)):
        st = arc((72, 166), a, 40, (1 if a > 0 else -1) * 30)
        c.line(st, 0.9, "#c05050")
        paw(c, st[-1], 9, k)


def paw(c, at, r, seed):
    """A dense head of round papery sepals, like a cat's paw."""
    rr = rng(seed)
    pts = [polar(at, rr.uniform(0, 360), r * math.sqrt(rr.uniform(0, 1))) for _ in range(int(r * 2.2))]
    pts.sort(key=lambda p: p[1])
    for p in pts:
        c.ellipse(p, r * 0.32, r * 0.28, "#f4c0d0", ink="#a05070", ink_w=0.35)
        c.dot(p + v(-r * 0.08, -r * 0.08), r * 0.1, "#fbe8f0")


@detail("pussypaws")
def _(c):
    r = rng(1)
    for k in range(40):
        p = polar((28, 28), r.uniform(0, 360), r.uniform(0, 20))
        c.ellipse(p, 3.4, 2.4, "#f4c0d0", ink="#a05070", ink_w=0.3, angle=r.uniform(0, 180))


@sheet("mule_ears")
def _(c):
    roots(c, (72, 198), depth=12, color="#7a5a40")
    for k, a in enumerate((-40, -10, 30)):
        leaf(c, (72, 196), a, 70, 26, "#8aa088", shape="elliptic", veins=5, under="#c8d0c8", seed=k, light=0.25)
    st = arc((72, 196), 4, 130, -4)
    stem(c, st, 2.0, 1.4, "#8a9a80", hairs=1.0)
    composite(c, polar(st[-1], 0, 6), 22, 12, "#f8d020", "#e0a020", disk_r=8, tilt=0.8)


@detail("mule_ears")
def _(c):
    leaf(c, (8, 54), 38, 60, 36, "#8aa088", veins=4, under="#d0d8d0", light=0.25)
    r = rng(1)
    for k in range(80):
        p = (r.uniform(8, 50), r.uniform(6, 50))
        c.line([p, polar(p, r.uniform(0, 360), 1.6)], 0.3, "#f0f4f0", alpha=0.7)


@sheet("corn_lily")
def _(c):
    st = arc((72, 206), 0, 190, 0)
    stem(c, st, 4, 2.4, "#6a9a50")
    for k, t in enumerate([0.15, 0.32, 0.48, 0.62]):
        p, hd = along(st, t)
        leaf(c, p, hd + (-1) ** k * 35, 56 - t * 30, 30 - t * 14, "#6a9a50", shape="ovate", veins=7, vein_angle=12,
             seed=k, light=0.25)
    raceme(c, st, 22, 0.72, lambda cv, p, hd, s, t: five(cv, polar(p, hd + s * 70, 4), 3.2, "#f0f0d8", n=6,
                                                           center="#a8c060"))


@detail("corn_lily")
def _(c):
    leaf(c, (8, 54), 38, 62, 44, "#6a9a50", shape="ovate", veins=0, light=0.25)
    for k in range(7):
        f = (k - 3) / 3.5
        c.line(arc((8, 54), 38 + f * 30, 54 - abs(f) * 20, -f * 40), 0.8, "#4a7a38")
        c.line(arc((9, 54), 38 + f * 30, 54 - abs(f) * 20, -f * 40), 0.5, "#a8d080", alpha=0.6)


@sheet("shorthair_sedge")
def _(c):
    roots(c, (72, 198), depth=12, color="#7a5a40")
    grass_blades(c, (72, 198), 22, 80, 1.6, "#6a8a50", spread=60, bend=40)
    for k, a in enumerate((-8, 4, 14)):
        st = arc((72, 198), a, 120 + k * 8, 0)
        c.line(st, 0.8, "#7a8a50")
        c.ellipse(polar(st[-1], a, -4), 2.2, 6, "#8a6a40", ink="#3a2a10", angle=a)


@detail("shorthair_sedge")
def _(c):
    c.poly([(28, 6), (50, 46), (6, 46)], "#6a8a50", ink="#2a3a18")
    c.poly([(28, 18), (40, 40), (16, 40)], "#8aaa68")


@sheet("fireweed")
def _(c):
    st = herb(c, 72, 196, 0, 160, -2, 2.6, 1.4, "#a84a50")
    alt_leaves(c, st, 0.05, 0.6, 9, 38, 8, "#4f8040", shape="lanceolate", veins=6, ang=40, midrib="#e8e0d0")
    raceme(c, st, 9, 0.62, lambda cv, p, hd, s, t: (cv.stroke([p, polar(p, hd + s * 45, 8)], 1.0, 0.8, "#a84a50"),
                                                   five(cv, polar(p, hd + s * 45, 10), 7 - t * 2, "#d83a90", n=4,
                                                        center="#f0a0d0", petal_shape="round", stamens=8,
                                                        stamen_color="#f8c0e0")))
    p, hd = along(st, 0.55)
    c.stroke(arc(p, hd - 40, 26, -10), 1.6, 1.2, "#8a3a40")
    for k in range(10):
        c.line([polar(p, hd - 40, 26), polar(polar(p, hd - 40, 26), -70 + k * 10, 10)], 0.35, "#fbfaf0")


@detail("fireweed")
def _(c):
    five(c, (28, 28), 25, "#d83a90", n=4, center="#f0a0d0", petal_shape="round", stamens=8, stamen_color="#f8c0e0")
    for a in (-45, 45, 135, -135):
        c.line([(28, 28), polar((28, 28), a, 12)], 1.0, "#8a2040")


@sheet("elephants_head")
def _(c):
    roots(c, (72, 196), depth=12)
    for k, a in enumerate((-50, -20, 25, 55)):
        fern_frond(c, (72, 194), a, 40, 10, "#6a7a40", pinna_lobes=2, seed=k)
    st = arc((72, 194), 0, 140, 0)
    stem(c, st, 2.0, 1.2, "#8a4a50")
    raceme(c, st, 16, 0.45, lambda cv, p, hd, s, t: elephant(cv, polar(p, hd + s * 60, 4), s, 0.8))


def elephant(c, at, side, s):
    c.ellipse(at, 3.2 * s, 3.4 * s, "#e070a8", ink="#6a1a40")  # head (galea)
    for e in (-1, 1):
        c.ellipse(polar(at, side * 90 + e * 40, 3 * s), 2.4 * s, 3 * s, "#f090c0", ink="#6a1a40", ink_w=0.4)  # ears
    c.stroke(arc(polar(at, 0, 2 * s), side * 30, 9 * s, side * 120, n=14), 1.6 * s, 0.6 * s, "#e070a8", ink="#6a1a40", ink_w=0.3)


@detail("elephants_head")
def _(c):
    elephant(c, (24, 30), 1, 4.0)


@sheet("lewis_monkeyflower")
def _(c):
    st = herb(c, 72, 196, 0, 140, -4, 2.4, 1.4, "#6a8a48", hairs=0.6)
    opp_leaves(c, st, [0.1, 0.3, 0.5], 30, 16, "#5a8a40", shape="ovate", ang=70, teeth=8, tooth_depth=0.08, veins=4)
    for k, t in enumerate([0.7, 0.9]):
        p, hd = along(st, t)
        a = hd + (-1) ** k * 55
        monkeyflower(c, p, a, 28, "#e87aa8", "#f090b8", throat="#f0d040")


@detail("lewis_monkeyflower")
def _(c):
    for k, a in enumerate((-30, 10, 50, 90, 130)):
        petal(c, (28, 30), a - 30, 24, 18, "#f090b8", shape="round", notch=0.1)
    for k in range(2):
        c.stroke([(26 + k * 4, 30), (26 + k * 4, 46)], 2.4, 2.4, "#f0d040")
    r = rng(3)
    for k in range(20):
        p = (28 + r.uniform(-4, 4), 30 + r.uniform(0, 16))
        c.line([p, polar(p, r.uniform(-60, 60), 2)], 0.35, "#f8f0a0")


@sheet("leichtlins_mariposa")
def _(c):
    bulb(c, (72, 194), 8, 8, "#d8c8a8")
    leaf(c, (72, 190), 20, 50, 4, "#6a8a50", shape="linear", veins=0, bend=20)
    st = arc((72, 190), -2, 110, 4)
    stem(c, st, 1.4, 1.0, "#6a8a50")
    mariposa(c, polar(st[-1], 0, 4), 15, "#fbf8f6", eye="#1a1018", band="#f0d040", tilt=0.75)


@detail("leichtlins_mariposa")
def _(c):
    mariposa(c, (28, 30), 27, "#fbf8f6", eye="#1a1018", band="#f0d040")


@sheet("sierra_gentian")
def _(c):
    roots(c, (72, 196), depth=10)
    for k, x in enumerate((-12, 10)):
        st = arc((72, 196), x, 110 - k * 20, 0)
        stem(c, st, 1.4, 1.0, "#6a8a50")
        opp_leaves(c, st, [0.0, 0.2], 14, 6, "#5a8a40", shape="spatulate", ang=60, veins=0)
        tube(c, st[-1], x * 0.8, 24, 8, "#3a4ab8", shape="funnel", lobes=4, lip=0.6, flare=1.3, tip_color="#5a6ad8")


@detail("sierra_gentian")
def _(c):
    five(c, (28, 28), 25, "#3a4ab8", n=4, center="#f0f4ff", petal_shape="round", tip_color="#5a6ad8", center_r=5)
    r = rng(4)
    for k in range(4):
        for j in range(5):
            p = polar((28, 28), 90 * k + 45, 24 + r.uniform(-2, 2))
            c.line([polar(p, 90 * k + 45 + 90, j - 2), polar(p, 90 * k + 45, 4)], 0.35, "#3a4ab8")


@sheet("explorers_gentian")
def _(c):
    roots(c, (72, 196), depth=10)
    for k, x in enumerate((-10, 12)):
        st = arc((72, 196), x, 110 - k * 14, 0)
        stem(c, st, 1.6, 1.2, "#6a7a50")
        opp_leaves(c, st, [0.2, 0.45, 0.7], 16, 10, "#4f8040", shape="ovate", ang=60, veins=0)
        tube(c, st[-1], x * 0.5, 22, 12, "#4a48b8", shape="bell", lobes=5, lip=0.35, tip_color="#6a6ad8", spots="#e8e8f8")


@detail("explorers_gentian")
def _(c):
    tube(c, (28, 54), 0, 46, 28, "#4a48b8", shape="bell", lobes=5, lip=0.3, tip_color="#6a6ad8", spots="#e8e8f8")


@sheet("white_bog_orchid")
def _(c):
    st = herb(c, 72, 196, 0, 150, -2, 2.4, 1.4, "#6a9a48")
    alt_leaves(c, st, 0.05, 0.45, 4, 44, 10, "#5a9a40", shape="lanceolate", veins=0, ang=25)
    raceme(c, st, 18, 0.5, lambda cv, p, hd, s, t: orchid(cv, polar(p, hd + s * 60, 4), hd + s * 90 + 90, 1.3,
                                                           "#fbfaf4", "#ffffff", petal_c="#f4f4ea"))


@detail("white_bog_orchid")
def _(c):
    orchid(c, (28, 20), 180, 5.0, "#fbfaf4", "#ffffff", petal_c="#f4f4ea")
    c.stroke(arc((28, 24), 150, 22, 30), 2.6, 1, "#f0f0e0", ink="#808070", ink_w=0.4)


@sheet("sierra_primrose")
def _(c):
    rh = arc((40, 196), 70, 70, -10)
    stem(c, rh, 3, 2, "#8a6a48")
    for k in range(3):
        p, hd = along(rh, 0.2 + k * 0.35)
        for j in range(6):
            leaf(c, p, -60 + j * 24, 20, 8, "#4f8a40", shape="spatulate", teeth=4, tooth_depth=0.25, veins=0, seed=j)
        st = arc(p, 0, 34, 0)
        c.line(st, 0.8, "#8a6a48")
        for j, a in enumerate((-40, 0, 40)):
            five(c, polar(st[-1], a, 8), 7, "#d82a80", center="#f0d020", notch=0.15, petal_shape="obovate")


@detail("sierra_primrose")
def _(c):
    five(c, (28, 28), 25, "#d82a80", center="#f0d020", notch=0.18, petal_shape="obovate", center_r=6)


@sheet("miners_lettuce")
def _(c):
    roots(c, (72, 196), depth=10)
    for k, a in enumerate((-50, -15, 20, 55)):
        lf = arc((72, 194), a, 40, 0)
        c.line(lf, 0.8, "#7aa060")
        leaf(c, lf[-1], a, 12, 10, "#5a9a40", shape="round", veins=0)
    for k, x in enumerate((-4, 10)):
        st = arc((72, 194), x, 110 - k * 16, 0)
        stem(c, st, 1.4, 1.0, "#7aa060")
        p, hd = along(st, 0.75)
        c.ellipse(p, 18, 11, "#5a9a40", ink="#1a3a10")  # the disk the stem pierces
        c.ellipse(v(p[0] - 4, p[1] - 3), 8, 4, "#8ac070", alpha=0.6)
        for j in range(4):
            q = polar(p, -30 + j * 20, 10)
            c.line([p, q], 0.4, "#7aa060")
            five(c, q, 2.6, "#fbfaf4", center="#f0e0e0")


@detail("miners_lettuce")
def _(c):
    c.ellipse((28, 34), 26, 16, "#5a9a40", ink="#1a3a10")
    c.stroke([(28, 56), (28, 6)], 2, 1.4, "#7aa060")
    for j in range(4):
        five(c, polar((28, 24), -40 + j * 27, 10), 5, "#fbfaf4", center="#f0e0e0")


@sheet("mountain_strawberry")
def _(c):
    roots(c, (72, 196), depth=12)
    for k, a in enumerate((-40, 0, 40)):
        lf = arc((72, 194), a, 50, 0)
        c.line(lf, 0.8, "#7a8a60")
        for b in (-60, 0, 60):
            leaf(c, lf[-1], a + b, 20, 14, "#4f8a40", shape="obovate", teeth=8, tooth_depth=0.18, veins=5, seed=k * 3)
    run = arc((72, 194), 100, 60, 20)
    c.line(run, 0.8, "#b05040")
    st = arc((72, 194), -20, 80, 30)
    c.line(st, 0.8, "#7a8a60")
    five(c, st[-1], 7, "#fbfaf4", center="#e8d040", petal_shape="round", stamens=12)
    p, _ = along(st, 0.6)
    strawberry(c, polar(p, 180, 6), 5)


def strawberry(c, at, r):
    c.ellipse(at, r, r * 1.2, "#e02828", ink="#5a0808")
    rr = rng(3)
    for k in range(int(r * 3)):
        c.dot(polar(at, rr.uniform(0, 360), rr.uniform(0, r * 0.8)), 0.5, "#f8e090")
    for a in range(-60, 61, 30):
        leaf(c, polar(at, 0, -r * 1.1), a, r * 0.9, r * 0.4, "#5a8a40", shape="lanceolate", veins=0)


@detail("mountain_strawberry")
def _(c):
    strawberry(c, (28, 34), 16)


@sheet("sierra_onion")
def _(c):
    bulb(c, (72, 194), 7, 8, "#d8c8b0")
    for a in (-30, 30, -10):
        leaf(c, (72, 188), a, 60, 3, "#6a8a50", shape="linear", veins=0, bend=(1 if a > 0 else -1) * 15)
    st = arc((72, 188), 0, 120, 0)
    stem(c, st, 1.4, 1.2, "#6a8a50")
    umbel2(c, st[-1], 14, 18, 16, lambda cv, p, a, i: five(cv, p, 4.5, "#f0b8c8", n=6, center="#a03060", point=True,
                                                         veins=1, vein_color="#a03060"), flat=0.0, stalk_color="#8aa060")


@detail("sierra_onion")
def _(c):
    five(c, (28, 28), 25, "#f0b8c8", n=6, center="#a03060", point=True, veins=1, vein_color="#a03060", stamens=6,
         stamen_color="#802050")


@sheet("yampah")
def _(c):
    r = rng(2)
    for k in range(3):
        c.ellipse((64 + k * 8, 196 + (k % 2) * 3), 3, 5, "#c8a070", ink="#5a3a18")
    st = herb(c, 72, 192, 0, 150, -2, 2.0, 1.2, "#6a8a50", root=False)
    for i, t in enumerate([0.05, 0.3]):
        p, hd = along(st, t)
        pinnate(c, p, hd + (-1) ** i * 50, 50, 3, 18, 6, "#5a8a40", shape="lanceolate", veins=0, seed=i)
    top = st[-1]
    for k in range(9):
        a = -70 + k * 17
        q = polar(top, a, 22)
        c.line(bezier(top, polar(top, a, 12), q), 0.5, "#6a8a50")
        umbel2(c, q, 10, 4, 4, lambda cv, p, b, i: cv.dot(p, 1.0, "#fbfaf4"), flat=0.6, stalk_color="#8aa060", seed=k)


@detail("yampah")
def _(c):
    for k in range(5):
        five(c, polar((28, 28), 72 * k, 13), 7, "#fbfaf4", center="#e0e0c0", petal_shape="round", stamens=5)
    five(c, (28, 28), 7, "#fbfaf4", center="#e0e0c0", petal_shape="round")


@sheet("yerba_buena")
def _(c):
    st = herb(c, 72, 196, 0, 150, -4, 2.2, 1.4, "#8a6a60", hairs=0.4)
    for i, t in enumerate([0.12, 0.3, 0.48, 0.66, 0.84]):
        p, hd = along(st, t)
        for s in (-1, 1):
            leaf(c, p, hd + s * 60, 24 - t * 8, 12 - t * 3, "#4f8a40", shape="ovate", teeth=8, tooth_depth=0.12, veins=4,
                 petiole=2, seed=i * 2 + s)
        if t > 0.2:
            r = rng(i)
            for k in range(10):
                c.dot(polar(p, r.uniform(0, 360), r.uniform(2, 6)), 1.2, "#d8b8e8")


@detail("yerba_buena")
def _(c):
    c.poly([(16, 0), (40, 0), (40, 56), (16, 56)], "#8a6a60", ink="#3a2020")
    c.line([(28, 0), (28, 56)], 1.2, "#a88a80")
    for k in range(8):
        five(c, polar((28, 28), 45 * k, 18), 5, "#d8b8e8", n=4, center="#f8f0f8")


@sheet("coyote_mint")
def _(c):
    rh = arc((50, 200), 60, 30, 0)
    stem(c, rh, 3, 2.4, "#8a6a48")
    for k, a in enumerate((-15, 5, 22)):
        st = arc(along(rh, k * 0.4)[0], a, 140 - k * 16, 0)
        stem(c, st, 1.4, 1.0, "#9a7a70")
        opp_leaves(c, st, [0.15, 0.35, 0.55], 16, 7, "#7a9a80", shape="lanceolate", ang=50, veins=0)
        mint_pompom(c, st[-1], 10)


def mint_pompom(c, at, r):
    for k in range(5):
        leaf(c, at, 120 + k * 30, r * 0.7, r * 0.5, "#b0a0c0", shape="ovate", veins=0)
    rr = rng(int(at[0]))
    for k in range(int(r * 4)):
        a = rr.uniform(-80, 80)
        tube(c, polar(at, a, 1), a, r * rr.uniform(0.7, 1.0), r * 0.18, "#d8c8f0", shape="funnel", lobes=0)
        c.dot(polar(at, a, r), r * 0.12, "#e8dcf8")


@detail("coyote_mint")
def _(c):
    mint_pompom(c, (28, 40), 26)


@sheet("cow_clover")
def _(c):
    st = herb(c, 72, 196, 0, 120, -6, 1.8, 1.2, "#7a9a50")
    for k, t in enumerate([0.1, 0.4, 0.7]):
        p, hd = along(st, t)
        top = polar(p, hd + (-1) ** k * 50, 10)
        c.line([p, top], 0.5, "#7a9a50")
        for b in (-70, 0, 70):
            leaf(c, top, hd + (-1) ** k * 50 + b, 16, 7, "#4f8a40", shape="lanceolate", teeth=10, tooth_depth=0.15,
                 veins=0, seed=k * 3 + b)
    clover_head(c, polar(st[-1], 0, 8), 13, "#d85098", "#b83878", droop_lower=False)


@detail("cow_clover")
def _(c):
    pea(c, (12, 40), 60, 36, "#d85098", banner="#e878b0", keel="#b83878")
