"""The alpine cushions and talus plants above the trees."""

import math

from species import *  # noqa: F401,F403
from species import columbine, five, herb, lily, sheet, detail
from species_shrubs import alt_leaves, laurel_cup
from species_herbs import grass_blades, opp_leaves, paintbrush, raceme
from draw import along, arc, bezier, polar, rgb, rng, shade, v
from parts import *  # noqa: F401,F403


def rock(c, at, rx, ry, seed=1):
    """A bit of granite grit at the base: these plants are pressed with it."""
    c.ellipse(at, rx, ry, "#a8a49c", ink="#4a4844")
    r = rng(seed)
    for k in range(int(rx * ry * 0.3)):
        c.dot((at[0] + r.uniform(-rx, rx) * 0.8, at[1] + r.uniform(-ry, ry) * 0.7), 0.5,
              ["#e8e4dc", "#3a3634", "#c8b8a8"][k % 3])


@sheet("sky_pilot")
def _(c):
    roots(c, (72, 196), depth=12, color="#7a5a40")
    for k, a in enumerate((-60, -35, -10, 15, 40, 62)):
        lf = arc((72, 194), a, 52, (1 if a > 0 else -1) * 15)
        c.line(lf, 0.6, "#6a8a50")
        for j in range(12):
            p, hd = along(lf, 0.15 + j * 0.07)
            for s in (-1, 1):
                for q in range(3):
                    c.dot(polar(p, hd + s * 90 + (q - 1) * 30, 1.6), 0.8, shade("#5a8a48", 0.1 * s))
    st = arc((72, 194), 0, 120, 0)
    stem(c, st, 1.8, 1.4, "#6a8a50", hairs=1.2)
    top = st[-1]
    r = rng(4)
    for k in range(16):
        a = r.uniform(-100, 100)
        q = polar(top, a, r.uniform(4, 13))
        tube(c, q, a, 9, 4, "#5a5ad0", shape="funnel", lobes=5, lip=0.5, flare=1.4, tip_color="#7a7ae8")
        c.dot(polar(q, a, 10), 0.8, "#f0e060")


@detail("sky_pilot")
def _(c):
    five(c, (28, 28), 25, "#5a5ad0", center="#f8f8ff", petal_shape="round", stamens=5, stamen_color="#f0e060", center_r=5)


@sheet("alpine_gold")
def _(c):
    roots(c, (72, 196), depth=14, color="#7a5a40")
    for k, a in enumerate((-60, -30, 0, 30, 60)):
        leaf(c, (72, 194), a, 46, 14, "#8aa078", shape="oblong", lobes=4, lobe_depth=0.18, veins=0, seed=k,
             under="#c8d0c0", light=0.3)
    st = arc((72, 194), 2, 110, 0)
    stem(c, st, 3.0, 2.4, "#8a9a80", hairs=2.0)
    composite(c, polar(st[-1], 0, 6), 22, 30, "#f8c820", "#e0a018", disk_r=9, tilt=0.8, ray_w=2.4)


@detail("alpine_gold")
def _(c):
    composite(c, (28, 28), 27, 34, "#f8c820", "#e0a018", disk_r=11, ray_w=2.6)


@sheet("covilles_columbine")
def _(c):
    from species import ternate
    roots(c, (66, 194), depth=12)
    st = arc((66, 194), 6, 150, -10)
    stem(c, st, 1.8, 1.0, "#7a8a5a")
    for (t, a, sd) in [(0.0, -50, 1), (0.02, 40, 2)]:
        p, hd = along(st, t)
        ternate(c, p, a, 34, "#6a9a8a", sd)
    for (t, a, L) in [(0.72, 34, 26), (1.0, 0, 0)]:
        p, hd = along(st, t)
        q = arc(p, hd + a, L, -20)[-1] if L else p
        if L:
            stem(c, arc(p, hd + a, L, -20), 1.0, 0.8, "#7a8a5a")
        upright_columbine(c, q, 0, 1.0)


def upright_columbine(c, at, angle, s):
    """Coville's: cream, facing up, with long straight spurs."""
    for a in (-60, -25, 0, 25, 60):
        tip = polar(at, angle + 180 + a * 0.5, 28 * s)
        c.stroke([at, tip], 4.0 * s, 0.8 * s, "#f4eed8", ink="#6a6040", ink_w=0.45)
    for a in (-70, -35, 0, 35, 70):
        petal(c, at, angle + a, 13 * s, 6 * s, "#fbf6e4", shape="lanceolate", point=True, base_color="#f0e8c8")
    for a in (-30, 0, 30):
        petal(c, at, angle + a, 7 * s, 4.5 * s, "#fbfaf0", shape="oblong")
    for k in range(9):
        c.dot(polar(at, angle + (k - 4) * 6, 9 * s), 0.6 * s, "#f0d050")


@detail("covilles_columbine")
def _(c):
    upright_columbine(c, (28, 22), 0, 1.6)


@sheet("rock_fringe")
def _(c):
    rock(c, (40, 150), 30, 22, 2)
    rh = arc((96, 196), -60, 60, 10)
    stem(c, rh, 2.4, 1.6, "#8a5a50")
    roots(c, (96, 196), depth=8)
    for k in range(6):
        p, hd = along(rh, 0.1 + k * 0.16)
        for s in (-1, 1):
            leaf(c, p, hd + s * 60, 9, 6, "#6a8a70", shape="ovate", veins=0, seed=k * 2 + s)
        if k % 2:
            five(c, polar(p, hd - 30, 10), 11, "#e0408a", n=4, center="#f8c0d8", petal_shape="kidney", notch=0.2,
                 stamens=8, stamen_color="#f0e0f0")


@detail("rock_fringe")
def _(c):
    five(c, (28, 28), 25, "#e0408a", n=4, center="#f8c0d8", petal_shape="kidney", notch=0.22, stamens=8,
         stamen_color="#f0e0f0")
    c.line([(28, 28), (28, 10)], 0.8, "#f8f0f8")
    for a in (-60, 0, 60, 120):
        c.line([(28, 10), polar((28, 10), a, 3)], 0.6, "#f8f0f8")  # the 4-lobed stigma


@sheet("alpine_paintbrush")
def _(c):
    rock(c, (72, 196), 26, 8, 3)
    for k, a in enumerate((-20, 0, 18)):
        st = arc((72, 192), a, 64 - k * 6, 0)
        stem(c, st, 1.6, 1.2, "#8a7a6a", hairs=1.0)
        alt_leaves(c, st, 0.05, 0.5, 4, 14, 4, "#8a8a78", shape="linear", veins=0, ang=35)
        paintbrush(c, st, 0.5, "#a89880", "#d8c870", n=10)


@detail("alpine_paintbrush")
def _(c):
    lobed_leaf(c, (28, 56), 0, 50, 40, "#a89880", lobes=1, forward=30, core=0.45, lobe_w=0.3, teeth=0, round_tips=True)
    c.ellipse((28, 12), 6, 5, "#d8c870")
    c.ellipse((24, 26), 4, 3, "#8a6a90")


@sheet("alpine_willow")
def _(c):
    rock(c, (72, 190), 34, 10, 4)
    rh = arc((40, 186), 80, 70, 0)
    stem(c, rh, 2.6, 2.0, "#7a4a38")
    for k in range(5):
        p, hd = along(rh, 0.1 + k * 0.2)
        for s in (-1, 1):
            leaf(c, p, -30 * s, 14, 7, "#4f8040", shape="elliptic", veins=3, seed=k * 2 + s, sheen=0.4)
        catkin(c, p, 4 * (k - 2), 18, 5, "#c05060" if k % 2 else "#d8c060", droop=0)
    roots(c, (40, 190), depth=8)


@detail("alpine_willow")
def _(c):
    catkin(c, (28, 54), 0, 48, 16, "#c05060", droop=0)


@sheet("cushion_phlox")
def _(c):
    rock(c, (72, 194), 30, 8, 5)
    r = rng(5)
    c.ellipse((72, 170), 44, 24, "#4a6a40", ink="#1a2a10")
    for k in range(240):
        p = (72 + r.uniform(-40, 40), 170 + r.uniform(-20, 20))
        if ((p[0] - 72) / 42) ** 2 + ((p[1] - 170) / 22) ** 2 < 1:
            c.line([p, polar(p, r.uniform(0, 360), 2)], 0.5, ["#5a8a48", "#3a5a30", "#8aa070"][k % 3])
    for k in range(26):
        p = (72 + r.uniform(-36, 36), 170 + r.uniform(-18, 14))
        if ((p[0] - 72) / 38) ** 2 + ((p[1] - 168) / 20) ** 2 < 1:
            five(c, p, 4.2, "#fbf8f8", center="#f0d0e0", petal_shape="obovate")


@detail("cushion_phlox")
def _(c):
    five(c, (28, 28), 25, "#fbf8f8", center="#f8e0e8", petal_shape="obovate", center_r=4)
    tube(c, (28, 56), 0, 22, 5, "#f0e8e8", shape="funnel", lobes=0)


@sheet("davidsons_penstemon")
def _(c):
    rock(c, (72, 192), 34, 10, 6)
    rh = arc((34, 188), 80, 80, -6)
    stem(c, rh, 2.4, 1.6, "#8a6a48")
    for k in range(8):
        p, hd = along(rh, 0.05 + k * 0.12)
        for s in (-1, 1):
            leaf(c, p, -40 * s, 9, 7, "#4f7a48", shape="round", veins=0, seed=k * 2 + s)
    for k in range(3):
        p, hd = along(rh, 0.2 + k * 0.3)
        st = arc(p, -10 + k * 10, 20, 0)
        c.line(st, 0.8, "#8a6a48")
        tube(c, st[-1], 60 - k * 40, 28, 9, "#9a7ad8", shape="funnel", lobes=5, lip=0.45, flare=1.0, throat="#e0d0f0")


@detail("davidsons_penstemon")
def _(c):
    tube(c, (4, 46), 60, 50, 18, "#9a7ad8", shape="funnel", lobes=5, lip=0.45, flare=1.0, throat="#e0d0f0")
    r = rng(1)
    for k in range(12):
        c.line([(36, 30), polar((36, 30), r.uniform(60, 120), r.uniform(3, 6))], 0.4, "#f8f0b0")  # the hairy anthers


@sheet("roseroot")
def _(c):
    rh = c.ellipse((72, 194), 12, 6, "#a87a5a", ink="#4a2a18")
    for k, a in enumerate((-12, 0, 12)):
        st = arc((72, 192), a, 110 - k * 10, 0)
        stem(c, st, 3.0, 2.4, "#7a9a80")
        for j in range(12):
            p, hd = along(st, 0.08 + j * 0.065)
            leaf(c, p, hd + (-1) ** j * 50, 14, 7, "#7aa088", shape="obovate", veins=0, seed=j + k * 20, light=0.3)
        r = rng(k)
        for j in range(14):
            q = polar(st[-1], r.uniform(-80, 80), r.uniform(0, 9))
            five(c, q, 2.6, "#8a1a28", n=4, center="#5a0a18")


@detail("roseroot")
def _(c):
    for k, at in enumerate([(18, 20), (38, 18), (28, 36), (14, 42), (42, 40)]):
        five(c, at, 8, "#8a1a28", n=4, center="#5a0a18", stamens=8, stamen_color="#e0a040")


@sheet("alpine_lewisia")
def _(c):
    rock(c, (72, 190), 34, 10, 7)
    c.stroke([(72, 190), (72, 206)], 5, 2, "#9a6a50")
    for k in range(9):
        leaf(c, (72, 184), -90 + k * 22, 34, 5, "#5a8a48", shape="linear", veins=0, bend=(1 if k > 4 else -1) * 10, seed=k)
    for k, a in enumerate((-40, 0, 40)):
        q = polar((72, 184), a, 18)
        c.line([(72, 184), q], 0.5, "#9a6a50")
        five(c, q, 8, "#f8d8e4", n=7, center="#f0e080", veins=1, vein_color="#d06090")


@detail("alpine_lewisia")
def _(c):
    five(c, (28, 28), 25, "#f8d8e4", n=7, center="#f0e080", veins=1, vein_color="#d06090")


@sheet("mountain_sorrel")
def _(c):
    roots(c, (72, 196), depth=12, color="#8a4a30")
    for k, a in enumerate((-50, -15, 20, 55)):
        lf = arc((72, 194), a, 36, 0)
        c.line(lf, 0.9, "#a85040")
        palm_leaf(c, lf[-1], a, 14, "#5a9a48", lobes=1, depth=0, cordate=0.85, seed=k, squash=0.85, light=0.25)
    st = arc((72, 194), 0, 130, 0)
    stem(c, st, 1.6, 1.0, "#a85040")
    for k in range(20):
        p, hd = along(st, 0.5 + k * 0.025)
        q = polar(p, hd + (-1) ** k * 40, 4)
        c.line([p, q], 0.35, "#a85040")
        palm_leaf(c, q, 0, 2.4, "#d04848", lobes=1, depth=0, veins=False, light=0.3)  # winged red fruits


@detail("mountain_sorrel")
def _(c):
    palm_leaf(c, (28, 50), 0, 26, "#5a9a48", lobes=1, depth=0, cordate=0.85, squash=0.85, light=0.25)


@sheet("tundra_aster")
def _(c):
    roots(c, (72, 196), depth=12)
    grass_blades(c, (72, 196), 6, 50, 4, "#6a8a50", spread=50)
    st = arc((72, 196), 4, 120, -6)
    stem(c, st, 1.6, 1.2, "#7a8a60", hairs=1.0)
    composite(c, polar(st[-1], 0, 4), 17, 22, "#b8a0e0", "#f0c030", disk_r=6, tilt=0.85, ray_w=1.6)


@detail("tundra_aster")
def _(c):
    composite(c, (28, 28), 27, 26, "#b8a0e0", "#f0c030", disk_r=10, ray_w=2.2)


@sheet("alpine_goldenrod")
def _(c):
    roots(c, (72, 196), depth=12)
    for k, a in enumerate((-50, -20, 20, 50)):
        leaf(c, (72, 194), a, 30, 8, "#4f8040", shape="spatulate", veins=0, seed=k)
    st = arc((72, 194), 0, 80, -4)
    stem(c, st, 1.6, 1.2, "#7a7a4a")
    alt_leaves(c, st, 0.2, 0.7, 4, 14, 4, "#4f8040", shape="lanceolate", veins=0, ang=35)
    umbel2(c, st[-1], 9, 12, 10, lambda cv, p, a, i: composite(cv, p, 4.5, 10, "#f0c020", "#e0a018", disk_r=1.6),
           flat=0.4, stalk_color="#7a7a4a")


@detail("alpine_goldenrod")
def _(c):
    composite(c, (28, 28), 24, 13, "#f0c020", "#e0a018", disk_r=9, ray_w=3)


@sheet("upswept_moonwort")
def _(c):
    # a fern no taller than your thumb, pressed with a little meadow mud: one
    # common stalk that splits into a leaf of upswept fan-shaped lobes and a
    # fertile stalk of spore beads like tiny grapes
    roots(c, (72, 198), depth=10, spread=10, color="#6a4a30")
    st = arc((72, 198), 0, 70, -2)
    stem(c, st, 2.4, 2.0, "#8a9a50")
    split = st[-1]
    blade = arc(split, -14, 70, 6)
    c.stroke(blade, 1.6, 0.8, "#6a8a40")
    for k in range(6):
        t = 0.12 + k * 0.15
        p, hd = along(blade, t)
        size = 1.0 - t * 0.55
        for s in (-1, 1):
            # each lobe a little fan, swept up toward the tip
            petal(c, p, hd + s * 38, 15 * size, 13 * size, "#8aa848", shape="obovate", veins=4,
                  vein_color="#5a7a30", seed=k * 3 + s)
    petal(c, blade[-1], -14, 9, 7, "#8aa848", shape="obovate", veins=3, vein_color="#5a7a30")
    fert = arc(split, 12, 96, -4)
    c.stroke(fert, 1.4, 0.9, "#8a9a50")
    r = rng(7)
    for k in range(14):
        p, hd = along(fert, 0.45 + k * 0.04)
        for s in (-1, 1):
            q = polar(p, hd + s * 70, 3 + r.uniform(0, 3))
            c.dot(q, 2.1, "#c8a848")
            c.dot((q[0] - 0.6, q[1] - 0.6), 0.8, "#e8d088")


@detail("upswept_moonwort")
def _(c):
    # the spore cases, magnified: beads on short stalks, splitting open
    for k, (x, y) in enumerate([(18, 18), (32, 14), (24, 30), (38, 28), (16, 40), (30, 44)]):
        c.line([(28, 54), (x, y)], 0.8, "#8a9a50")
        c.ellipse((x, y), 5, 5, "#c8a848", ink="#5a4a20")
        c.dot((x - 1.5, y - 1.5), 1.6, "#e8d088")
        if k % 2:
            c.line([(x - 3, y), (x + 3, y)], 0.7, "#5a4a20")
