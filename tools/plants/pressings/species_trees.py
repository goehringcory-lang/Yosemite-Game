"""Trees: the pressed twig, leaf, cone or fruit of each."""

import math

from species import *  # noqa: F401,F403
from species import acorn, branchlet, leaves_on, twig, sheet, detail, W, H, D
from draw import along, arc, bezier, polar, rgb, rng, shade, v
from parts import *  # noqa: F401,F403


@sheet("incense_cedar")
def _(c):
    tw = twig(c, (74, 206), -4, 40, 0, 3.0, 2.6, "#8a4a30", bark="#5a2e1e")
    scale_spray(c, tw[-1], 0, 150, "#4f8a4a", depth=3, branch=0.42, width=3.0, seed=2, fork=40)
    # little cones like a duck's bill, open
    for at in [(100, 124), (40, 150)]:
        for a in (-25, 25):
            petal(c, at, a + (0 if at[0] > 70 else 10), 9, 4.5, "#b07a40", shape="elliptic", point=True)
        c.line([at, polar(at, 180, 4)], 0.8, "#6a4a30")


@detail("incense_cedar")
def _(c):
    scale_spray(c, (28, 56), 0, 56, "#4f8a4a", depth=1, branch=0.5, width=8.0, seed=3, fork=42)


@sheet("canyon_live_oak")
def _(c):
    tw = twig(c, (70, 206), 4, 150, -10, 3.2, 1.4, "#6a5848", bark="#4a3a30")
    specs = []
    for i, t in enumerate([0.3, 0.42, 0.54, 0.64, 0.74, 0.83, 0.92, 1.0]):
        a = (-1) ** i * (50 - t * 20)
        holly = i % 3 == 0
        specs.append((t, a, 30 - t * 6, 16, {"shape": "elliptic", "teeth": 5 if holly else 0, "tooth_depth": 0.35,
                                            "under": "#c8a85a" if i % 2 else None, "petiole": 2, "seed": i, "veins": 5, "sheen": 0.4}))
    leaves_on(c, tw, specs, "#3f6e3a")
    for at, ang in [((84, 150), 150), ((60, 128), 210)]:
        acorn(c, at, ang, 20, 13, cap=0.32, capc="#b89a5a")


@detail("canyon_live_oak")
def _(c):
    leaf(c, (6, 52), 40, 56, 26, "#3f6e3a", shape="elliptic", under="#d0aa50", veins=6)
    r = rng(5)
    for k in range(40):
        c.dot((r.uniform(30, 52), r.uniform(10, 40)), 0.5, "#e0c060", alpha=0.8)


@sheet("greenleaf_manzanita")
def _(c):
    tw = twig(c, (66, 206), 8, 120, -24, 4.0, 2.0, "#a0402a", seed=3)
    b = branchlet(c, tw, 0.5, -30, 60, 10, 2.6, 1.4, "#a0402a")
    for pts in (tw, b):
        for i, t in enumerate([0.55, 0.68, 0.78, 0.88, 0.97]):
            p, hd = along(pts, t)
            a = hd + (-1) ** i * 45
            leaf(c, p, a, 24, 20, "#6e9a52", shape="round", petiole=3, veins=4, seed=i, light=0.22)
    # pink urn flowers hanging in a cluster
    top, hd = along(tw, 1.0)
    for k in range(7):
        q = polar(top, hd - 40 + k * 14, 9 + (k % 2) * 4)
        c.line([top, q], 0.35, "#a0402a")
        tube(c, q, 170 + k * 3, 7, 5.5, "#f0c8c8", shape="urn", lobes=0, tip_color="#e8a0a8")


@detail("greenleaf_manzanita")
def _(c):
    for k in range(4):
        q = (12 + k * 11, 14 + (k % 2) * 6)
        c.line([(28, 4), q], 0.6, "#a0402a")
        tube(c, q, 175, 20, 15, "#f0d0d0", shape="urn", lobes=5, lip=0.15, tip_color="#e8a0a8")


@sheet("white_alder")
def _(c):
    tw = twig(c, (72, 206), 0, 150, 8, 2.8, 1.2, "#6a5e58", seed=4)
    leaves_on(c, tw, [(0.35, -55, 46, 32, {"seed": 1}), (0.55, 55, 48, 34, {"seed": 2, "under": "#a8c090"}),
                      (0.75, -50, 44, 32, {"seed": 3}), (0.95, 10, 40, 30, {"seed": 4})],
              "#4f8040", shape="ovate", teeth=14, tooth_depth=0.08, veins=8, vein_angle=40, petiole=6)
    # woody cones and catkins
    p, hd = along(tw, 0.45)
    for k in range(3):
        q = polar(p, -70 + k * 14, 10)
        c.line([p, q], 0.5, "#5a4a40")
        cone(c, polar(q, -70 + k * 14, 5), -70 + k * 14, 10, 7, "#6a4a30", rows=4, kind="pine", seed=k)
    p, hd = along(tw, 0.65)
    for k in range(3):
        catkin(c, p, 100 + k * 12, 26, 3.2, "#a08a50", droop=50)


@detail("white_alder")
def _(c):
    cone(c, (30, 28), 10, 34, 24, "#6a4a30", rows=6, kind="pine")
    c.line([(30, 46), (30, 56)], 1.2, "#5a4a40")


@sheet("black_cottonwood")
def _(c):
    tw = twig(c, (72, 206), 0, 150, -4, 3.2, 1.6, "#9a8a70", seed=5)
    leaves_on(c, tw, [(0.3, -60, 50, 34, {"seed": 1, "under": "#c8d0b8"}), (0.55, 56, 54, 36, {"seed": 2}),
                      (0.8, -48, 50, 34, {"seed": 3}), (1.0, 6, 46, 30, {"seed": 4, "under": "#c8d0b8"})],
              "#3f7a40", shape="ovate", teeth=22, tooth_depth=0.05, veins=7, petiole=12, sheen=0.35)
    # sticky resinous bud at the tip
    tip, hd = along(tw, 1.0)
    # cotton: seed fluff bursting from capsules on a catkin
    p, hd = along(tw, 0.42)
    pts = arc(p, 110, 40, 30)
    c.stroke(pts, 1.2, 0.8, "#8a7a50")
    for k in range(7):
        q, h2 = along(pts, 0.1 + k * 0.13)
        berry(c, q, 2.0, "#9aa860", shine=False)
        if k % 2:
            r = rng(k)
            for j in range(10):
                c.line([q, polar(q, r.uniform(0, 360), r.uniform(3, 7))], 0.3, "#fbf8ee", alpha=0.9)


@detail("black_cottonwood")
def _(c):
    c.ellipse((28, 30), 7, 18, "#b88a3a", ink="#5a3a10")
    c.ellipse((26, 26), 2.0, 8, "#e8c070", alpha=0.8)
    c.dot((31, 22), 1.4, "#fff0b0")
    c.line([(28, 48), (28, 56)], 3, "#9a8a70")


@sheet("shining_willow")
def _(c):
    tw = twig(c, (70, 206), 4, 150, -10, 2.6, 1.2, "#b07a30", seed=6)
    specs = []
    for i, t in enumerate([0.25, 0.38, 0.5, 0.62, 0.74, 0.86, 0.97]):
        specs.append((t, (-1) ** i * 34, 56 - t * 10, 13, {"seed": i, "under": "#c8d4c0" if i % 2 else None}))
    leaves_on(c, tw, specs, "#3f7a3a", shape="lanceolate", teeth=18, tooth_depth=0.08, veins=9, petiole=5, sheen=0.5)
    # glands at the top of the petiole: the shining willow's mark
    p, hd = along(tw, 0.5)
    catkin(c, polar(p, 30, 2), 25, 30, 4.0, "#d8c860", droop=10)


@detail("shining_willow")
def _(c):
    leaf(c, (10, 54), 30, 64, 20, "#3f7a3a", shape="lanceolate", teeth=12, tooth_depth=0.1, petiole=0, sheen=0.5)
    for k in range(2):
        c.dot((12 + k * 4, 50 - k * 2), 1.2, "#c8b040")


@sheet("white_fir")
def _(c):
    tw = arc((70, 206), 0, 160, -6)
    flat_needles(c, tw, 16, "#7aa0a0", every=1.4, angle=78, upturn=-15, w=0.6, twig="#8a7a60", w0=3, w1=1.4, stomata="#cfe4e4")
    b = arc(along(tw, 0.45)[0], -50, 60, 8)
    flat_needles(c, b, 14, "#7aa0a0", every=1.4, angle=74, upturn=-12, w=0.55, twig="#8a7a60", w0=2, w1=1, seed=3)
    cone(c, (100, 72), 0, 38, 16, "#7a8a50", rows=9, kind="fir", seed=2)


@detail("white_fir")
def _(c):
    for k, x in enumerate((14, 28, 42)):
        c.stroke(arc((x, 54), -6 + k * 6, 46, 6), 4.0, 3.0, "#7aa0a0", ink="#2a4040", ink_w=0.5)
        c.line(arc((x - 0.5, 52), -6 + k * 6, 40, 6), 0.4, "#dff0f0")


@sheet("douglas_fir")
def _(c):
    tw = arc((70, 206), 0, 160, 10)
    flat_needles(c, tw, 13, "#4f7f46", every=1.2, angle=62, upturn=0, w=0.55, twig="#7a5a3a", w0=3, w1=1.2)
    b = arc(along(tw, 0.4)[0], 50, 56, -8)
    flat_needles(c, b, 12, "#4f7f46", every=1.2, angle=62, w=0.5, twig="#7a5a3a", w0=2, w1=1, seed=2)
    cone(c, (42, 112), 172, 42, 22, "#a07a50", rows=8, kind="fir", bracts="#c8a868", seed=3, stalk=4)


@detail("douglas_fir")
def _(c):
    # one cone scale and its three-pointed bract: the mouse's hind legs and tail
    c.ellipse((28, 20), 16, 14, "#a07a50", ink="#4a3020")
    for a, L in ((-28, 22), (0, 30), (28, 22)):
        c.stroke(arc((28, 26), 180 + a, L, 0), 4.0 if a == 0 else 4.5, 1.0, "#c8a868", ink="#5a4020", ink_w=0.45)


@sheet("bigleaf_maple")
def _(c):
    st = arc((72, 206), 0, 40, 0)
    c.stroke(st, 2.0, 1.6, "#a07a4a")
    palm_leaf(c, st[-1], 0, 66, "#5a8a3a", lobes=5, spread=200, depth=0.6, sharp=0.55, teeth=0, cordate=0.4, seed=4)
    # paired winged seeds
    for x, a in ((36, 0), (106, 15)):
        samara(c, (x, 186), a, 1.0)


def samara(c, at, angle, s):
    for side in (-1, 1):
        nut = polar(at, angle + side * 30, 4 * s)
        c.ellipse(nut, 3.2 * s, 3.6 * s, "#b09050", ink="#5a4020")
        wing = polar(nut, angle + side * 50, 2 * s)
        petal(c, wing, angle + side * 48, 22 * s, 9 * s, "#d0b878", base_color="#b09050", shape="obovate", veins=4, bend=-side * 10)
    c.line([at, polar(at, angle + 180, 6 * s)], 0.6, "#8a6a40")


@detail("bigleaf_maple")
def _(c):
    samara(c, (28, 48), 0, 1.7)


@sheet("california_bay")
def _(c):
    tw = twig(c, (70, 206), 2, 150, -6, 2.6, 1.2, "#5a7040")
    specs = [(t, (-1) ** i * (40 - 10 * t), 54, 16, {"seed": i}) for i, t in enumerate([0.3, 0.44, 0.58, 0.72, 0.86, 0.98])]
    leaves_on(c, tw, specs, "#3f7040", shape="lanceolate", veins=8, petiole=4, sheen=0.5, under=None)
    p, hd = along(tw, 0.5)
    for k in range(5):
        five(c, polar(p, 60 + k * 18, 8), 3.2, "#e4e0a0", center="#c8c060", n=6)
    berry(c, along(tw, 0.62)[0] + v(-12, 4), 5, "#6a7a40")


@detail("california_bay")
def _(c):
    leaf(c, (6, 54), 38, 60, 22, "#3f7040", shape="lanceolate", veins=6, sheen=0.6)
    r = rng(3)
    for k in range(6):
        c.line(arc((40, 24), -30 + k * 10, 12 + k, 20), 0.4, "#b8c890", alpha=0.6)


@sheet("california_buckeye")
def _(c):
    tw = twig(c, (72, 206), 0, 70, 0, 3.0, 2.2, "#8a8a7a")
    palmate(c, tw[-1], 0, 5, 50, 15, "#4f8040", spread=200, petiole=24, shape="lanceolate", teeth=0, veins=7, vary=0.3)
    # a big seed in its leathery husk, splitting
    c.ellipse((44, 176), 12, 13, "#b8a878", ink="#5a5030")
    c.ellipse((44, 174), 8.5, 9, "#7a4a28", ink="#3a2010")
    c.ellipse((40, 170), 3, 2, "#c89a70", alpha=0.8)


@detail("california_buckeye")
def _(c):
    c.ellipse((28, 30), 20, 20, "#7a4a28", ink="#3a2010")
    c.ellipse((28, 36), 10, 8, "#d8b890", ink="#7a5030")
    c.dot((20, 20), 3, "#b88060", alpha=0.8)


@sheet("gray_pine")
def _(c):
    tw = arc((70, 206), -6, 120, 6)
    pine_branch(c, tw, 16, 3, 62, "#8aa090", spread=40, droop=40, twig="#7a7060", w0=4, w1=2.2, bare=0.4, side=150, needle_w=0.35)
    cone(c, (44, 150), 170, 52, 42, "#8a6a3a", rows=7, kind="pine", prickle=True, seed=2)


@detail("gray_pine")
def _(c):
    c.poly([(10, 50), (46, 50), (40, 22), (16, 22)], "#9a7a48", ink="#4a3020")
    for a in (-12, 12):
        c.stroke(bezier((28 + a, 24), (28 + a * 1.1, 6), (28 + a * 0.4, 2)), 4, 1, "#6a4a28", ink="#3a2010", ink_w=0.4)


@sheet("interior_live_oak")
def _(c):
    tw = twig(c, (72, 206), 0, 150, 8, 3.0, 1.3, "#5a5048")
    specs = [(t, (-1) ** i * 48, 32, 15, {"seed": i, "teeth": 4 if i % 3 == 1 else 0, "tooth_depth": 0.3})
             for i, t in enumerate([0.3, 0.42, 0.52, 0.62, 0.72, 0.82, 0.9, 0.98])]
    leaves_on(c, tw, specs, "#3a6e38", shape="elliptic", veins=5, petiole=3, sheen=0.55)
    for at, ang in [((84, 140), 150)]:
        acorn(c, at, ang, 24, 12, cap=0.5, nut="#9a6a38")


@detail("interior_live_oak")
def _(c):
    acorn(c, (28, 6), 180, 44, 20, cap=0.5, nut="#9a6a38")


@sheet("blue_oak")
def _(c):
    tw = twig(c, (72, 206), 0, 150, -8, 3.0, 1.3, "#8a8070")
    specs = [(t, (-1) ** i * 45, 38, 24, {"seed": i}) for i, t in enumerate([0.3, 0.45, 0.6, 0.74, 0.86, 0.98])]
    leaves_on(c, tw, specs, "#7a9a8a", shape="oblong", lobes=2, lobe_depth=0.22, lobe_sharp=1.4, veins=5, petiole=3, light=0.25)
    acorn(c, (84, 150), 160, 22, 12, cap=0.28, nut="#b08848")


@detail("blue_oak")
def _(c):
    leaf(c, (8, 54), 35, 58, 38, "#7a9a8a", shape="oblong", lobes=2, lobe_depth=0.25, lobe_sharp=1.4, veins=5, light=0.25)


@sheet("pacific_madrone")
def _(c):
    tw = twig(c, (68, 206), 6, 110, -10, 4.0, 2.0, "#c0502a", seed=8)
    c.stroke(tw[:12], 3.0, 2.0, "#8fb06a", alpha=0.6)  # green beneath the peeling bark
    specs = [(t, (-1) ** i * (50 - 20 * t), 54, 24, {"seed": i, "under": "#b8c8a8" if i % 2 else None})
             for i, t in enumerate([0.55, 0.68, 0.8, 0.9, 1.0])]
    leaves_on(c, tw, specs, "#3a6e38", shape="elliptic", veins=7, petiole=8, sheen=0.55)
    p, hd = along(tw, 1.0)
    for k in range(9):
        q = polar(p, -60 + k * 14, 14 + (k % 3) * 4)
        c.line([p, q], 0.4, "#c0502a")
        berry(c, q, 2.6, "#e86a20")


@detail("pacific_madrone")
def _(c):
    c.stroke([(28, 56), (28, 0)], 22, 20, "#8fb06a")
    for k in range(3):
        c.stroke(arc((18 + k * 4, 50 - k * 16), 20, 16, 60), 5, 2, "#c0502a", ink="#5a2010", ink_w=0.4)


@sheet("giant_sequoia")
def _(c):
    tw = arc((70, 206), -2, 150, 10)
    cord_twig(c, tw, 3.2, "#5a8a5a")
    r = rng(4)
    for k in range(9):
        p, hd = along(tw, 0.15 + k * 0.09)
        b = arc(p, hd + (-1) ** k * 55, 36 - k * 2, (-1) ** k * -20)
        cord_twig(c, b, 2.4, "#5a8a5a", seed=k)
    cone(c, (40, 160), 180, 30, 22, "#7a5a3a", rows=5, kind="sequoia", stalk=4)


@detail("giant_sequoia")
def _(c):
    # a seed like an oat flake, beside a cone scale
    c.ellipse((18, 28), 8, 11, "#b89060", ink="#5a4020")
    c.ellipse((18, 28), 3.5, 5, "#8a6030")
    c.poly([(34, 18), (52, 18), (52, 40), (34, 40)], "#7a5a3a", ink="#3a2010")
    c.line([(36, 29), (50, 29)], 0.8, "#4a3020")


@sheet("sugar_pine")
def _(c):
    tw = arc((70, 120), 0, 86, 4)
    pine_branch(c, tw, 18, 5, 34, "#4f7f6a", spread=60, droop=10, twig="#7a6048", w0=3, w1=1.6, bare=0.2, side=150, needle_w=0.32)
    # the long cone, hung from the branch tip
    cone(c, (100, 160), 176, 90, 26, "#a87a48", rows=14, kind="pine", seed=3, stalk=6)


@detail("sugar_pine")
def _(c):
    needle_tuft(c, (28, 54), 0, 5, 48, "#4f7f6a", spread=40, droop=4, w=0.6)


@sheet("jeffrey_pine")
def _(c):
    tw = arc((76, 204), -6, 116, 8)
    pine_branch(c, tw, 26, 3, 56, "#5a7f8a", spread=50, droop=16, twig="#8a6a4a", w0=5, w1=3, bare=0.35, side=160, needle_w=0.4)
    cone(c, (44, 172), 196, 46, 34, "#b08a5a", rows=8, kind="pine", seed=5)


@detail("jeffrey_pine")
def _(c):
    # "gentle Jeffrey": the cone scale's prickle turns in
    c.poly([(8, 46), (48, 46), (40, 14), (16, 14)], "#b08a5a", ink="#4a3020")
    c.ellipse((28, 24), 8, 5, "#8a6438", ink="#4a3020")
    c.stroke(bezier((28, 22), (28, 30), (24, 34)), 2, 0.6, "#3a2010")


@sheet("red_fir")
def _(c):
    tw = arc((70, 206), 0, 150, -4)
    flat_needles(c, tw, 13, "#5f8a8a", every=0.9, angle=40, upturn=40, w=0.55, twig="#9a5a40", w0=3, w1=1.4, stomata="#c8e0e0")
    cone(c, (40, 70), 0, 52, 24, "#8a5a6a", rows=11, kind="fir", seed=4)


@detail("red_fir")
def _(c):
    c.stroke(arc((26, 54), 10, 40, -50), 4.5, 3.0, "#5f8a8a", ink="#203838", ink_w=0.5)
    c.stroke(arc((36, 54), 15, 36, -50), 4.5, 3.0, "#6f9a9a", ink="#203838", ink_w=0.5)


@sheet("western_white_pine")
def _(c):
    tw = arc((70, 206), 0, 120, 6)
    pine_branch(c, tw, 24, 5, 30, "#6a9a96", spread=50, droop=8, twig="#7a6a58", w0=3, w1=1.4, bare=0.3, side=150, needle_w=0.3)
    cone(c, (40, 130), 176, 64, 18, "#a07a48", rows=11, kind="pine", seed=6, stalk=4)


@detail("western_white_pine")
def _(c):
    r = rng(2)
    for y in range(0, 56, 9):
        for x in range(0, 56, 9):
            c.poly([(x, y), (x + 8, y), (x + 8, y + 8), (x, y + 8)], shade("#6a5a50", r.uniform(-0.15, 0.15)), ink="#2a2018")


@sheet("lodgepole_pine")
def _(c):
    tw = arc((70, 206), -2, 150, 6)
    pine_branch(c, tw, 40, 2, 22, "#5a8a3a", spread=36, droop=2, twig="#8a6a48", w0=3, w1=1.4, bare=0.15, side=170, needle_w=0.45)
    for at, a in [((58, 150), -110), ((82, 120), 110)]:
        cone(c, at, a, 18, 14, "#8a6a40", rows=5, kind="pine", prickle=True)


@detail("lodgepole_pine")
def _(c):
    for at, a, s in (((18, 48), -6, 1), ((36, 50), 14, 2)):
        needle_tuft(c, at, a, 2, 36, "#5a8a3a", spread=34, w=0.9, curve=-8 * (s * 2 - 3), seed=s)
        c.stroke([at, polar(at, a, 4)], 2.2, 1.6, "#8a6a48", ink="#3a2a1a")


@sheet("sierra_juniper")
def _(c):
    tw = arc((70, 206), 6, 150, -12)
    stem(c, tw[:12], 6, 4, "#a05a38", bark="#6a3020")
    cord_twig(c, tw[10:], 3.0, "#6f8a6a")
    for k in range(10):
        p, hd = along(tw, 0.2 + k * 0.08)
        b = arc(p, hd + (-1) ** k * 50, 28, (-1) ** k * -15)
        cord_twig(c, b, 2.2, "#6f8a6a", seed=k)
        if k % 3 == 0:
            berry(c, b[-1] + v(3, 2), 3.4, "#4a5a7a", bloom="#c8d0e0")


@detail("sierra_juniper")
def _(c):
    cord_twig(c, arc((10, 56), 30, 50, 0), 9, "#6f8a6a", scale=4)
    berry(c, (44, 14), 9, "#4a5a7a", bloom="#c8d0e0")


@sheet("mountain_hemlock")
def _(c):
    tw = arc((70, 206), 0, 150, 30)
    r = rng(5)
    stem(c, tw, 2.4, 1.0, "#7a5a48")
    L = len(tw)
    for k in range(200):
        t = r.uniform(0.05, 0.98)
        p, hd = along(tw, t)
        a = hd + r.uniform(-120, 120)
        c.stroke(arc(p, a, r.uniform(7, 10), 20, n=6), 1.2, 0.8, shade("#4f7a6a", r.uniform(-0.15, 0.15)))
    cone(c, (100, 120), 160, 34, 16, "#7a5a50", rows=8, kind="fir", seed=3, stalk=3)


@detail("mountain_hemlock")
def _(c):
    stem(c, [(4, 54), (52, 6)], 3, 2, "#7a5a48")
    for k in range(18):
        p = v(4 + k * 2.7, 54 - k * 2.7)
        for a in (-50, 50, 140, -140):
            c.stroke(arc(p, 45 + a, 10, 15, n=6), 2.0, 1.4, "#4f7a6a", ink="#1a3028", ink_w=0.3)


@sheet("quaking_aspen")
def _(c):
    tw = twig(c, (72, 206), 0, 150, 6, 2.6, 1.2, "#b8b0a0")
    for i, (t, a) in enumerate([(0.3, -60), (0.45, 55), (0.62, -50), (0.78, 50), (0.95, -5)]):
        p, hd = along(tw, t)
        top = polar(p, a, 16)
        # flattened petiole: drawn as a ribbon
        c.stroke([p, top], 1.6, 0.8, "#c8c070")
        palm_leaf(c, top, a * 0.6, 22, "#d8b830" if i % 2 else "#e8c838", lobes=1, depth=0.0, teeth=28, tooth_depth=0.04,
                  cordate=0.2, seed=i, veins=True)


@detail("quaking_aspen")
def _(c):
    # the round, fine-toothed leaf on a stalk flattened side to side:
    # the flat stalk is the hinge that sets the leaf quaking
    c.stroke([(30, 56), (29, 34)], 3.2, 2.4, "#c8c070", ink="#5a5020")
    c.line([(30, 55), (29.4, 35)], 0.35, "#e8e0a0")
    leaf(c, (29, 36), 0, 28, 27, "#6a9a40", shape="ovate", teeth=12, tooth_depth=0.08, veins=4, seed=3)


@sheet("whitebark_pine")
def _(c):
    tw = arc((70, 206), -10, 130, 20)
    pine_branch(c, tw, 30, 5, 18, "#4f7a52", spread=40, droop=0, twig="#b0aca0", w0=4, w1=2, bare=0.2, side=110, needle_w=0.4)
    cone(c, (100, 74), 20, 26, 22, "#6a4a6a", rows=5, kind="pine", seed=7)


@detail("whitebark_pine")
def _(c):
    for k, at in enumerate([(14, 18), (34, 14), (22, 38), (42, 36)]):
        c.ellipse(at, 6, 8, "#8a6a48", ink="#3a2818", angle=k * 30)
        c.dot(v(*at) + v(-2, -3), 1.5, "#c8a880")


@sheet("western_redbud")
def _(c):
    tw = twig(c, (72, 206), 0, 150, -6, 2.8, 1.2, "#6a4a48")
    for k, t in enumerate([0.2, 0.35, 0.5, 0.65, 0.8, 0.92]):
        p, hd = along(tw, t)
        for j in range(5):
            pea(c, polar(p, hd + (-1) ** j * (40 + j * 18), 5), hd + 60 * (-1) ** j, 7, "#d8408a", banner="#e868a8", keel="#b02870")
    b = branchlet(c, tw, 0.5, 55, 40, -10, 1.6, 1.0, "#6a4a48")
    palm_leaf(c, b[-1], 40, 22, "#5a8a40", lobes=1, depth=0, cordate=0.75, seed=3)
    # flat pod
    c.stroke(arc((40, 150), 160, 44, 10), 9, 7, "#a05a70", ink="#4a2030")


@detail("western_redbud")
def _(c):
    pea(c, (18, 36), 70, 36, "#d8408a", banner="#e868a8", keel="#b02870", spot="#f8d0e0")


@sheet("pacific_dogwood")
def _(c):
    tw = twig(c, (72, 206), 0, 110, 0, 3.0, 2.0, "#7a6a5a")
    for k, a in enumerate((-50, 50)):
        p, hd = along(tw, 0.6)
        leaf(c, p, a, 40, 22, "#4f8a40", shape="elliptic", veins=5, vein_angle=20, bend=a * 0.3, petiole=4, seed=k)
    top = tw[-1]
    # six white bracts round a green button of tiny flowers
    flower_face(c, polar(top, 0, 14), 24, 6, "#f4f2e6", center_color="#a8b048", petal_shape="obovate", angle=15,
                tip_color="#f0d8d0", veins=3, vein_color="#d8dcc8", center_r=5.5, tilt=0.9)
    berry(c, (36, 150), 3, "#d83020")
    berry(c, (42, 154), 3, "#c82818")
    berry(c, (34, 158), 3, "#d83020")


@detail("pacific_dogwood")
def _(c):
    r = rng(2)
    c.dot((28, 28), 14, "#98a040")
    for k in range(30):
        p = (28 + r.uniform(-11, 11), 28 + r.uniform(-11, 11))
        c.dot(p, 1.6, "#c8d070")
        c.dot(p, 0.6, "#6a7020")


@sheet("sierra_plum")
def _(c):
    tw = twig(c, (72, 206), 4, 150, -8, 3.0, 1.2, "#5a3a3a")
    thorn = branchlet(c, tw, 0.4, 60, 14, 0, 1.4, 0.3, "#5a3a3a")
    leaves_on(c, tw, [(0.5, -55, 34, 24, {"seed": 1}), (0.7, 50, 32, 24, {"seed": 2})], "#4f8a40", shape="ovate",
              teeth=16, tooth_depth=0.07, petiole=6, veins=6)
    for k, t in enumerate([0.85, 0.95, 1.0]):
        p, hd = along(tw, t)
        five(c, polar(p, -40 + k * 40, 8), 8, "#f8f6f0", center="#d8c870", stamens=14, stamen_color="#e8c050")
    berry(c, (40, 140), 7, "#c83a30")


@detail("sierra_plum")
def _(c):
    five(c, (28, 28), 24, "#f8f6f0", center="#d8c870", stamens=20, stamen_color="#e8c050", veins=2, vein_color="#e8e4d8")


@sheet("chokecherry")
def _(c):
    tw = twig(c, (72, 206), 0, 120, 0, 3.0, 1.4, "#6a4a40")
    leaves_on(c, tw, [(0.4, -55, 42, 26, {"seed": 1}), (0.6, 55, 42, 26, {"seed": 2, "under": "#a8c098"})],
              "#3f7a3a", shape="obovate", teeth=20, tooth_depth=0.06, petiole=7, veins=7, sheen=0.4)
    top = tw[-1]
    rac = arc(top, -10, 60, 20)
    c.stroke(rac, 1.2, 0.8, "#6a7040")
    for k in range(18):
        p, hd = along(rac, k / 17)
        q = polar(p, hd + (-1) ** k * 60, 5)
        c.line([p, q], 0.4, "#6a7040")
        five(c, q, 3.2, "#f8f6ee", center="#e0d080", stamens=6)
    p = (40, 140)
    cluster_berries(c, p, 6, 3.2, "#3a1020", spread=6)


@detail("chokecherry")
def _(c):
    cluster_berries(c, (28, 6), 7, 7, "#3a1020", spread=14)


@sheet("hazelnut")
def _(c):
    tw = twig(c, (72, 206), 0, 150, -6, 2.6, 1.2, "#7a6a50", seed=3)
    stem(c, tw, 2.6, 1.2, "#7a6a50", hairs=1.0)
    leaves_on(c, tw, [(0.35, -55, 44, 36, {"seed": 1}), (0.6, 55, 44, 36, {"seed": 2, "under": "#b0c098"}),
                      (0.95, 0, 40, 32, {"seed": 3})], "#5a8a40", shape="ovate", teeth=16, tooth_depth=0.1,
              petiole=5, veins=7, base_lobes=0.1)
    for x in (40, 52):
        c.stroke(arc((x, 150), 170, 20, 0), 9, 4, "#8aa860", ink="#3a4a20")
        c.ellipse((x, 145), 5, 5, "#a87a40", ink="#4a3010")


@detail("hazelnut")
def _(c):
    c.stroke(arc((28, 56), 0, 46, 0), 22, 8, "#8aa860", ink="#3a4a20")
    r = rng(4)
    for k in range(30):
        p = (28 + r.uniform(-9, 9), r.uniform(14, 52))
        c.line([p, polar(p, r.uniform(-40, 40), 2.4)], 0.35, "#d8e0b0")
    c.ellipse((28, 50), 11, 10, "#a87a40", ink="#4a3010")
