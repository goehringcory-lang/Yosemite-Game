"""Shrubs and sub-shrubs."""

import math

from species import *  # noqa: F401,F403
from species import branchlet, cluster_berries, five, leaves_on, twig, sheet, detail, acorn
from draw import along, arc, bezier, polar, rgb, rng, shade, v
from parts import *  # noqa: F401,F403


def whorl_leaves(c, pts, t, n, L, w, color, spread=300, shape="elliptic", **kw):
    p, hd = along(pts, t)
    for k in range(n):
        a = hd + (k - (n - 1) / 2) * spread / max(1, n)
        leaf(c, p, a, L, w, color, shape=shape, seed=k + int(t * 100), **kw)


def alt_leaves(c, pts, t0, t1, n, L, w, color, ang=48, shape="elliptic", shrink=0.2, **kw):
    for i in range(n):
        t = t0 + (t1 - t0) * i / max(1, n - 1)
        p, hd = along(pts, t)
        leaf(c, p, hd + (-1) ** i * ang, L * (1 - shrink * t), w * (1 - shrink * t), color, shape=shape,
             seed=i + int(t0 * 50), **kw)


@sheet("western_azalea")
def _(c):
    tw = twig(c, (70, 206), 2, 110, -4, 3.0, 1.6, "#7a5a48")
    whorl_leaves(c, tw, 0.7, 5, 40, 15, "#5a9040", spread=260, shape="obovate", veins=5, petiole=2)
    top = tw[-1]
    # a loose truss: some flowers side-on (a slender pink-flushed funnel),
    # some facing you (five wavy lobes, the top one splashed yellow), all
    # with five long stamens and a longer style curving up out of the throat
    for k, (a, L, face) in enumerate([(-72, 32, False), (-34, 28, True), (6, 34, False), (40, 26, True), (78, 30, False)]):
        q = polar(top, a, L)
        c.line(bezier(top, polar(top, a + 10, L * 0.5), q), 0.55, "#7a8a50")
        if face:
            flower_face(c, q, 17, 5, "#fbf4ee", center_color="#f6e0e4", angle=a * 0.3, seed=k)
            c.ellipse(polar(q, a * 0.3, 9), 3.2, 4.0, "#f0b830", angle=a * 0.3)
            for j in range(5):
                c.line(arc(q, a * 0.3 + 150 + j * 14, 15 + j, 40, n=10), 0.4, "#e890a8")
                c.dot(arc(q, a * 0.3 + 150 + j * 14, 15 + j, 40, n=10)[-1], 0.7, "#a07040")
        else:
            base = polar(q, a, -8)
            tube(c, base, a, 34, 8, "#fbf4ee", shape="funnel", lobes=5, lip=0.55, flare=2.4, seed=k,
                 throat="#f8d0d8")
            c.ellipse(polar(base, a, 27), 2.6, 4.2, "#f0b830", angle=a)
            for j in range(5):
                st = arc(polar(base, a, 27), a + (j - 2) * 6, 14 + j * 1.5, 50 * (1 if a > 0 else -1), n=10)
                c.line(st, 0.4, "#e890a8")
                c.dot(st[-1], 0.7, "#a07040")


@detail("western_azalea")
def _(c):
    five(c, (28, 30), 26, "#fbf4ee", center=None, petal_shape="obovate", veins=2, vein_color="#f0d8dc", angle=10)
    c.ellipse((28, 12), 5, 8, "#f0b830")
    for j in range(5):
        c.line([(28, 30), (14 + j * 7, 52)], 0.5, "#e88aa0")
        c.dot((14 + j * 7, 52), 1.2, "#c84a60")


@sheet("thimbleberry")
def _(c):
    tw = twig(c, (72, 206), 0, 110, 4, 3.0, 1.8, "#7a6a40")
    for k, (t, a, r) in enumerate([(0.35, -45, 34), (0.7, 48, 30)]):
        p, hd = along(tw, t)
        q = polar(p, a, 18)
        c.line([p, q], 1.2, "#7a8a40")
        palm_leaf(c, q, a * 0.6, r, "#6a9a3a", lobes=5, spread=200, depth=0.35, sharp=0.9, teeth=50, tooth_depth=0.05,
                  cordate=0.5, seed=k)
    top = tw[-1]
    five(c, polar(top, -20, 10), 13, "#fbfaf2", center="#e8d880", stamens=20, petal_shape="round", veins=2,
         vein_color="#e8e4d4")
    c.line([top, polar(top, 30, 18)], 0.6, "#7a8a40")
    berry(c, polar(top, 30, 20), 6, "#d8282a")


@detail("thimbleberry")
def _(c):
    c.ellipse((28, 30), 18, 14, "#d8282a", ink="#5a0810")
    r = rng(3)
    for y in range(18, 44, 4):
        for x in range(12, 46, 4):
            if ((x - 28) / 18) ** 2 + ((y - 30) / 14) ** 2 < 0.85:
                berry(c, (x + (y % 8) / 2, y), 2.0, "#e83a30")
    c.ellipse((28, 42), 9, 3, "#f0e0d0", alpha=0.7)  # the hollow thimble underneath


@sheet("wood_rose")
def _(c):
    tw = twig(c, (72, 206), 0, 150, -6, 2.4, 1.2, "#7a5a40")
    r = rng(5)
    for k in range(20):
        p, hd = along(tw, r.uniform(0.05, 0.95))
        c.line([p, polar(p, hd + r.choice([-70, 70]), 2.2)], 0.4, "#a07a60")
    for i, t in enumerate([0.3, 0.55, 0.8]):
        p, hd = along(tw, t)
        pinnate(c, p, hd + (-1) ** i * 55, 34, 3, 12, 8, "#4f8a40", shape="elliptic", teeth=8, tooth_depth=0.15,
                veins=0, seed=i)
    top = tw[-1]
    five(c, polar(top, 0, 8), 11, "#f0a0b8", center="#e8c860", stamens=16, petal_shape="round", notch=0.12)
    hip = (40, 120)
    c.line([along(tw, 0.62)[0], hip], 0.6, "#7a5a40")
    c.ellipse(hip, 4, 5.5, "#e04a2a", ink="#5a1008")


@detail("wood_rose")
def _(c):
    c.ellipse((28, 30), 13, 17, "#e04a2a", ink="#5a1008")
    c.dot((23, 22), 3, "#f8a080", alpha=0.8)
    c.dot((28, 12), 2.5, "#7a2010")  # bald: the sepals have fallen
    c.line([(28, 47), (28, 56)], 1.5, "#7a5a40")


@sheet("deer_brush")
def _(c):
    tw = twig(c, (70, 206), 0, 110, 8, 2.6, 1.2, "#7a8a50")
    alt_leaves(c, tw, 0.2, 0.9, 6, 30, 16, "#5a8a40", shape="elliptic", veins=0, petiole=3, ang=50)
    for i, p0 in enumerate([tw[-1], along(tw, 0.55)[0]]):
        pan = arc(p0, -10 + i * 60, 50, 10)
        c.stroke(pan, 1.0, 0.6, "#8a9a60")
        r = rng(i)
        for k in range(60):
            p, hd = along(pan, r.uniform(0.1, 1))
            q = polar(p, r.uniform(0, 360), r.uniform(2, 9))
            c.dot(q, 1.3, "#f6f4f8" if k % 3 else "#c8d8f0")


@detail("deer_brush")
def _(c):
    for k, at in enumerate([(16, 18), (38, 16), (26, 36), (44, 40), (12, 44)]):
        five(c, at, 7, "#f4f2f8", center="#d8e0c0", petal_shape="spatulate")


@sheet("mugwort")
def _(c):
    st = herb(c, 72, 194, 0, 150, -4, 2.6, 1.4, "#8a7a6a")
    for i, t in enumerate([0.05, 0.2, 0.35, 0.5, 0.65]):
        p, hd = along(st, t)
        lobed_leaf(c, p, hd + (-1) ** i * 55, 46 - t * 20, 30 - t * 10, "#5a8048", lobes=2, forward=40, core=0.22,
                   lobe_w=0.22, teeth=0, seed=i, under="#d8dcd0" if i % 2 else None)
    for k in range(12):
        p, hd = along(st, 0.7 + k * 0.025)
        q = polar(p, hd + (-1) ** k * 40, 10)
        c.line([p, q], 0.5, "#8a7a6a")
        for j in range(3):
            c.ellipse(polar(q, hd, j * 2.5), 1.2, 1.6, "#c8c0a0", ink="#5a5040")


@detail("mugwort")
def _(c):
    leaf(c, (6, 52), 40, 60, 30, "#5a8048", under="#e0e4dc", veins=5)
    r = rng(1)
    for k in range(60):
        p = (r.uniform(28, 52), r.uniform(8, 46))
        c.line([p, polar(p, r.uniform(0, 360), 2)], 0.3, "#ffffff", alpha=0.6)


@sheet("poison_oak")
def _(c):
    tw = twig(c, (72, 206), 0, 150, 8, 2.4, 1.2, "#8a7050")
    for i, t in enumerate([0.3, 0.6, 0.95]):
        p, hd = along(tw, t)
        a = hd + (-1) ** i * 45 if t < 0.9 else hd
        top = polar(p, a, 16)
        c.line([p, top], 0.8, "#9a5a30")
        col = ["#3f7a30", "#c84020", "#4f8a30"][i]
        for j, b in enumerate((-70, 0, 70)):
            lobed_leaf(c, top, a + b, 26 if b == 0 else 20, 20, col, lobes=2, forward=30, core=0.4, lobe_w=0.5,
                       round_tips=True, teeth=0, seed=i * 3 + j, light=0.3, petiole=4 if b == 0 else 1)
    cluster_berries(c, along(tw, 0.45)[0] + v(-10, 4), 6, 2.6, "#e8e0b8", spread=5)


@detail("poison_oak")
def _(c):
    for j, b in enumerate((-70, 0, 70)):
        lobed_leaf(c, (28, 50), b, 30 if b == 0 else 22, 22, "#3f7a30", lobes=2, forward=30, core=0.4, lobe_w=0.5,
                   round_tips=True, teeth=0, seed=j, light=0.35)


@sheet("oregon_grape")
def _(c):
    tw = twig(c, (72, 206), 0, 70, 0, 3, 2.4, "#8a7040")
    pinnate(c, tw[-1], -14, 110, 3, 30, 17, "#3a6a3a", shape="ovate", teeth=6, tooth_depth=0.3, veins=4, seed=2)
    cluster_berries(c, (40, 150), 9, 3.8, "#3a4a8a", spread=9, bloom="#b8c8e8")


@detail("oregon_grape")
def _(c):
    leaf(c, (6, 52), 38, 60, 34, "#3a6a3a", shape="ovate", teeth=6, tooth_depth=0.35, bristle=0, veins=5, sheen=0.5)


@sheet("california_rose")
def _(c):
    tw = twig(c, (72, 206), 0, 150, 6, 2.6, 1.2, "#7a4a38")
    for k in range(10):
        p, hd = along(tw, 0.1 + k * 0.08)
        c.stroke([p, polar(p, hd + (-1) ** k * 60 - 30, 3)], 1.0, 0.2, "#b07050")
    for i, t in enumerate([0.3, 0.55, 0.78]):
        p, hd = along(tw, t)
        pinnate(c, p, hd + (-1) ** i * 55, 38, 3, 12, 8, "#4f8a40", teeth=8, tooth_depth=0.15, veins=0, seed=i)
    top = tw[-1]
    for k, a in enumerate((-30, 30)):
        five(c, polar(top, a, 12), 12, "#e888a8", center="#e8c860", stamens=16, petal_shape="round", notch=0.1)
    for k in range(3):
        c.ellipse((36 + k * 6, 140 + k * 4), 3.6, 4, "#d02818", ink="#5a0808")


@detail("california_rose")
def _(c):
    five(c, (28, 28), 25, "#e888a8", center="#e8c860", stamens=26, petal_shape="round", notch=0.15, veins=3,
         vein_color="#d06888")


@sheet("whiteleaf_manzanita")
def _(c):
    tw = twig(c, (66, 206), 8, 120, -20, 4.0, 2.0, "#8a2a20")
    b = branchlet(c, tw, 0.5, -30, 60, 10, 2.6, 1.4, "#8a2a20")
    for pts in (tw, b):
        for i, t in enumerate([0.5, 0.64, 0.76, 0.88, 0.97]):
            p, hd = along(pts, t)
            leaf(c, p, hd + (-1) ** i * 40, 28, 18, "#a8b8a8", shape="ovate", petiole=2, veins=0, seed=i, light=0.3)
    top, hd = along(tw, 1.0)
    for k in range(8):
        q = polar(top, hd - 50 + k * 14, 10 + (k % 2) * 4)
        c.line([top, q], 0.35, "#8a2a20")
        tube(c, q, 170 + k * 3, 7, 5.5, "#f0b0c0", shape="urn", lobes=0, tip_color="#e890a8")


@detail("whiteleaf_manzanita")
def _(c):
    c.stroke([(0, 40), (56, 26)], 6, 5, "#8a2a20", ink="#3a0a08")
    r = rng(5)
    for k in range(16):
        p = (r.uniform(4, 52), 0)
        p = (p[0], 40 - p[0] * 0.25 + r.uniform(-3, 3))
        c.line([p, polar(p, r.uniform(-60, 60), 2.5)], 0.35, "#d8c0b0")
        c.dot(polar(p, 0, 2.5), 0.6, "#f0e0a0")


@sheet("toyon")
def _(c):
    tw = twig(c, (72, 206), 0, 150, -6, 3.0, 1.4, "#6a5040")
    alt_leaves(c, tw, 0.25, 0.85, 6, 42, 16, "#2f6a3a", shape="elliptic", teeth=12, tooth_depth=0.12, veins=6,
               petiole=4, sheen=0.5)
    top = tw[-1]
    for k in range(3):
        cluster_berries(c, polar(top, -40 + k * 40, 10), 6, 3.2, "#d81818", spread=6, seed=k)


@detail("toyon")
def _(c):
    cluster_berries(c, (28, 4), 8, 7.5, "#d81818", spread=14)


@sheet("chamise")
def _(c):
    tw = twig(c, (70, 206), 4, 150, -12, 2.4, 1.0, "#7a5a48")
    r = rng(3)
    for k in range(34):
        p, hd = along(tw, 0.12 + k * 0.024)
        for j in range(4):
            c.stroke(arc(p, hd + r.uniform(-60, 60), r.uniform(5, 8), 0, n=4), 1.0, 0.5, "#4a7040")
    top = tw[-1]
    for k in range(90):
        q = polar(top, r.uniform(-60, 60), r.uniform(0, 22))
        c.dot(q, 1.0, "#f8f6ea" if k % 4 else "#d8d0a0")


@detail("chamise")
def _(c):
    stem(c, [(28, 56), (28, 0)], 3, 2, "#7a5a48")
    for y in (14, 34):
        for a in (-50, -20, 15, 45):
            c.stroke(arc((28, y), a, 18, 0), 2.6, 1.0, "#4a7040", ink="#1a3018", ink_w=0.4)


@sheet("yerba_santa")
def _(c):
    tw = twig(c, (72, 206), 0, 150, -4, 2.6, 1.3, "#6a5040")
    alt_leaves(c, tw, 0.15, 0.8, 5, 60, 16, "#3a6a30", shape="lanceolate", teeth=14, tooth_depth=0.1, veins=8,
               sheen=0.7, under="#d8d8c8", petiole=4)
    top = tw[-1]
    for k in range(6):
        q = polar(top, -50 + k * 20, 12)
        c.line([top, q], 0.5, "#6a5040")
        tube(c, q, -50 + k * 20, 9, 5, "#c8b0e0", shape="funnel", lobes=5, lip=0.4, flare=1.6)


@detail("yerba_santa")
def _(c):
    leaf(c, (6, 52), 40, 64, 30, "#3a6a30", sheen=0.8, under="#e0e0d4", teeth=10, tooth_depth=0.12, veins=6)


@sheet("bush_monkeyflower")
def _(c):
    tw = twig(c, (72, 206), 0, 150, -6, 2.6, 1.2, "#6a5040")
    alt_leaves(c, tw, 0.15, 0.8, 8, 34, 9, "#2f6030", shape="lanceolate", veins=0, sheen=0.6, ang=40)
    for k, t in enumerate([0.55, 0.75, 0.95]):
        p, hd = along(tw, t)
        a = hd + (-1) ** k * 50
        monkeyflower(c, polar(p, a, 4), a, 20, "#f0a050", "#f8c070", throat="#e8d080")


def monkeyflower(c, at, angle, L, color, lips, throat=None, freckles=None, s=1.0):
    """A two-lipped tube: two lobes up, three down, a throat between."""
    tube(c, at, angle, L * 0.7, L * 0.22, color, shape="funnel", lobes=0, flare=1.8)
    mouth = polar(at, angle, L * 0.7)
    for a in (-55, -20):
        petal(c, mouth, angle + a, L * 0.38, L * 0.3, lips, shape="round", notch=0.08)
    for a in (20, 55, 90):
        petal(c, mouth, angle + a, L * 0.42, L * 0.32, lips, shape="round", notch=0.08)
    if throat:
        c.ellipse(mouth, L * 0.1, L * 0.14, throat, angle=angle)
    if freckles:
        r = rng(int(at[0] + at[1]))
        for k in range(6):
            c.dot(polar(mouth, angle + r.uniform(30, 90), r.uniform(1, L * 0.3)), 0.55, freckles)


@detail("bush_monkeyflower")
def _(c):
    monkeyflower(c, (4, 40), 60, 52, "#f0a050", "#f8c070", throat="#e8d080")


@sheet("blue_elderberry")
def _(c):
    tw = twig(c, (72, 206), 0, 90, 0, 3.4, 2.2, "#8a8060")
    for i, a in enumerate((-60, 60)):
        pinnate(c, along(tw, 0.5)[0], a, 60, 3, 22, 9, "#5a8a40", shape="lanceolate", teeth=12, tooth_depth=0.08, seed=i,
                veins=4)
    top = tw[-1]
    umbel2(c, top, 40, 32, 34, lambda cv, p, a, i: berry(cv, p, 2.6, "#3a5a8a", bloom="#c8d8e8", shine=False),
           flat=0.75, stalk_color="#8a9a60", seed=2)


@detail("blue_elderberry")
def _(c):
    for k, at in enumerate([(16, 18), (34, 14), (26, 32), (44, 34), (14, 42), (36, 48)]):
        berry(c, at, 7, "#3a5a8a", bloom="#d0dcea")


@sheet("wild_grape")
def _(c):
    vine = arc((20, 206), 30, 170, -50)
    stem(c, vine, 2.6, 1.4, "#8a6a48")
    for k, t in enumerate([0.3, 0.6, 0.88]):
        p, hd = along(vine, t)
        q = polar(p, hd - 70, 14)
        c.line([p, q], 0.8, "#8a7a48")
        palm_leaf(c, q, hd - 70, 28, "#c83a28" if k == 1 else "#5a8a3a", lobes=3, spread=110, depth=0.18, teeth=26,
                  tooth_depth=0.06, cordate=0.7, seed=k)
        tend = arc(p, hd + 60, 16, 200, n=20)
        c.line(tend, 0.45, "#8a9a50")
    cluster_berries(c, along(vine, 0.5)[0] + v(6, 6), 10, 3.0, "#4a2a5a", spread=7, bloom="#b8a8c8")


@detail("wild_grape")
def _(c):
    # a hanging bunch of small blue-black grapes and the forked tendril
    c.line(arc((10, 4), 120, 30, -20), 1.0, "#7a6048")
    cluster_berries(c, (24, 14), 16, 3.6, "#3a3060", spread=9, bloom="#9a9ac8", seed=4)
    t = arc((30, 10), 110, 16, 20)
    c.line(t, 1.0, "#8a9a50")
    c.line(arc(t[-1], 60, 14, 340, n=40), 0.9, "#8a9a50")
    c.line(arc(t[-1], 160, 12, -300, n=40), 0.9, "#8a9a50")


@sheet("spicebush")
def _(c):
    tw = twig(c, (72, 206), 0, 150, -4, 3.0, 1.4, "#7a6048")
    for t in (0.35, 0.7):
        p, hd = along(tw, t)
        for s in (-1, 1):
            leaf(c, p, hd + s * 60, 44, 22, "#4f8a40", shape="ovate", veins=6, petiole=3, seed=int(t * 10) + s)
    top = tw[-1]
    spicebush_flower(c, polar(top, 0, 8), 1.0)


def spicebush_flower(c, at, s):
    r = rng(2)
    for ring in range(3):
        n = 10 - ring * 2
        for k in range(n):
            a = 360 * k / n + ring * 15
            petal(c, at, a, (14 - ring * 4) * s, 3.4 * s, "#8a2a30" if ring < 2 else "#b84a3a", tip_color="#6a1a20",
                  shape="lanceolate", bend=20)
    c.dot(at, 3 * s, "#e8c8a0")


@detail("spicebush")
def _(c):
    spicebush_flower(c, (28, 28), 1.9)


@sheet("mountain_misery")
def _(c):
    tw = twig(c, (72, 206), 0, 140, -10, 2.4, 1.2, "#6a4a38")
    for i, t in enumerate([0.2, 0.35, 0.5, 0.65, 0.8, 0.95]):
        p, hd = along(tw, t)
        fern_frond(c, p, hd + (-1) ** i * 55, 30, 12, "#5a8040", pinna_lobes=3, seed=i)
    for k in range(4):
        five(c, polar(tw[-1], -40 + k * 25, 10), 5, "#f8f6ea", center="#e8d060", stamens=10)


def fern_frond(c, at, angle, L, w, color, pinna_lobes=3, seed=1, rachis=None, droop=0.0, pinnule=False, start=0.08):
    """A bipinnate frond: pinnae off a rachis, each cut into little lobes."""
    rc = rachis if rachis is not None else shade(color, -0.25)
    pts = arc(at, angle, L, droop, n=24)
    c.stroke(pts, max(0.8, w * 0.1), 0.4, rc)
    n = max(4, int(L / 3.2))
    for k in range(n):
        t = start + (0.96 - start) * k / (n - 1)
        p, hd = along(pts, t)
        pw = w / 2 * (math.sin(math.pi * min(1.0, t * 1.1)) ** 0.6)
        for s in (-1, 1):
            a = hd + s * 62
            if pinnule and pw > 3:
                fern_frond(c, p, a, pw, pw * 0.45, color, pinna_lobes=0, seed=seed + k, rachis=rc, start=0.15)
            else:
                leaf(c, p, a, pw, max(1.2, pw * 0.42), shade(color, 0.08 if s < 0 else -0.08), shape="oblong",
                     lobes=pinna_lobes if pw > 4 else 0, lobe_depth=0.45, veins=0, ink=pw > 2.5, seed=seed + k * 2 + s)


@detail("mountain_misery")
def _(c):
    fern_frond(c, (6, 52), 40, 60, 28, "#5a8040", pinna_lobes=4, seed=3)
    r = rng(1)
    for k in range(18):
        c.dot((r.uniform(10, 50), r.uniform(6, 50)), 0.7, "#e8e8a0", alpha=0.85)  # sticky glands


@sheet("pinemat_manzanita")
def _(c):
    tw = arc((20, 170), 80, 110, -20)
    stem(c, tw, 3.4, 1.6, "#8a2a20")
    for b in range(3):
        bb = branchlet(c, tw, 0.3 + b * 0.25, -20 - b * 10, 40, 10, 2.0, 1.0, "#8a2a20")
        for i in range(6):
            p, hd = along(bb, 0.3 + i * 0.13)
            leaf(c, p, hd + (-1) ** i * 45, 14, 8, "#4f8a40", shape="elliptic", petiole=1, veins=0, seed=i + b * 9, sheen=0.4)
    for k in range(4):
        berry(c, (60 + k * 8, 150 + (k % 2) * 4), 3.2, "#b8582a")
    roots(c, tw[0], depth=10)


@detail("pinemat_manzanita")
def _(c):
    for k in range(4):
        q = (12 + k * 11, 22 + (k % 2) * 6)
        c.line([(28, 6), q], 0.6, "#8a2a20")
        tube(c, q, 175, 18, 13, "#f8e8e8", shape="urn", lobes=5, lip=0.15, tip_color="#f0c0c8")


@sheet("huckleberry_oak")
def _(c):
    tw = twig(c, (70, 206), 6, 150, -16, 2.8, 1.2, "#7a6a58")
    for b in range(2):
        bb = branchlet(c, tw, 0.35 + b * 0.3, (-1) ** b * 50, 50, 0, 1.8, 1.0, "#7a6a58")
        alt_leaves(c, bb, 0.2, 1.0, 6, 18, 9, "#4f7a48", shape="elliptic", veins=0, petiole=1, ang=40, under="#b8c4a8")
    alt_leaves(c, tw, 0.2, 1.0, 9, 20, 10, "#4f7a48", shape="elliptic", veins=0, petiole=1, ang=40)
    acorn(c, (92, 120), 150, 14, 11, cap=0.5)


@detail("huckleberry_oak")
def _(c):
    acorn(c, (28, 4), 180, 34, 26, cap=0.5)


@sheet("bush_chinquapin")
def _(c):
    tw = twig(c, (70, 206), 2, 150, -8, 2.8, 1.2, "#7a6048")
    alt_leaves(c, tw, 0.2, 0.9, 7, 36, 12, "#3f6e3a", shape="oblong", veins=6, petiole=3, under="#d8b040", ang=45)
    burr(c, (94, 120), 12)


def burr(c, at, r, color="#a8a040"):
    c.dot(at, r, color)
    rr = rng(int(at[0]))
    for k in range(int(r * 9)):
        a = rr.uniform(0, 360)
        p = polar(at, a, rr.uniform(0, r))
        c.line([p, polar(p, a + rr.uniform(-30, 30), r * 0.7)], 0.35, "#c8b850" if k % 2 else "#6a6020")


@detail("bush_chinquapin")
def _(c):
    burr(c, (28, 28), 18)


@sheet("mountain_whitethorn")
def _(c):
    tw = twig(c, (70, 206), 4, 150, -8, 2.8, 1.2, "#b8c0c0")
    for k in range(5):
        bb = branchlet(c, tw, 0.2 + k * 0.15, (-1) ** k * 60, 18, 0, 1.6, 0.3, "#b8c0c0")
        p, hd = along(bb, 0.5)
        leaf(c, p, hd + 40, 14, 9, "#7a9a88", shape="ovate", veins=0, seed=k)
    top = tw[-1]
    r = rng(2)
    for k in range(60):
        c.dot(polar(top, r.uniform(-70, 70), r.uniform(0, 14)), 1.2, "#fbfaf6")


@detail("mountain_whitethorn")
def _(c):
    c.stroke([(0, 50), (56, 30)], 4, 3, "#b8c0c0", ink="#4a5050")
    c.stroke([(30, 41), (44, 10)], 4, 0.6, "#b8c0c0", ink="#4a5050")


@sheet("tobacco_brush")
def _(c):
    tw = twig(c, (70, 206), 0, 150, -6, 2.8, 1.4, "#6a6048")
    alt_leaves(c, tw, 0.2, 0.85, 6, 36, 26, "#2f6a38", shape="ovate", teeth=14, tooth_depth=0.06, veins=3,
               vein_angle=20, petiole=6, sheen=0.9, ang=50)
    top = tw[-1]
    r = rng(5)
    for k in range(60):
        c.dot(polar(top, r.uniform(-50, 50), r.uniform(0, 18)), 1.1, "#fbfaf2")


@detail("tobacco_brush")
def _(c):
    leaf(c, (8, 52), 36, 58, 40, "#2f6a38", shape="ovate", teeth=12, tooth_depth=0.06, veins=3, sheen=1.0)


@sheet("ocean_spray")
def _(c):
    tw = twig(c, (72, 206), 0, 120, 6, 2.4, 1.2, "#8a6a50")
    alt_leaves(c, tw, 0.2, 0.75, 6, 18, 12, "#5a8048", shape="obovate", teeth=6, tooth_depth=0.2, veins=3, ang=50)
    top = tw[-1]
    pl = arc(top, 0, 50, 14)
    c.stroke(pl, 1.0, 0.6, "#8a6a50")
    r = rng(7)
    for k in range(140):
        p, hd = along(pl, r.uniform(0, 1))
        c.dot(polar(p, r.uniform(0, 360), r.uniform(0, 10 * (1 - along(pl, 0)[1] * 0))), 1.0, "#f0e8d0" if k % 3 else "#c8a880")


@detail("ocean_spray")
def _(c):
    for at in [(14, 16), (36, 14), (24, 34), (44, 38), (12, 46)]:
        five(c, at, 7, "#f4ecd8", center="#d8c890", stamens=10)


@sheet("sierra_currant")
def _(c):
    tw = twig(c, (72, 206), 0, 120, 6, 2.4, 1.2, "#8a6a58")
    for i, t in enumerate([0.3, 0.6, 0.9]):
        p, hd = along(tw, t)
        q = polar(p, hd + (-1) ** i * 50, 10)
        c.line([p, q], 0.7, "#8a8a50")
        palm_leaf(c, q, hd + (-1) ** i * 40, 20, "#5a8a40", lobes=3, spread=120, depth=0.3, teeth=24, tooth_depth=0.06,
                  cordate=0.6, seed=i)
    rac = arc(along(tw, 0.7)[0], 120, 40, 20)
    c.line(rac, 0.6, "#8a6a58")
    for k in range(7):
        p, hd = along(rac, 0.1 + k * 0.14)
        tube(c, p, hd + 40, 7, 4, "#e890a8", shape="bell", lobes=5, lip=0.3, tip_color="#f8d0dc")
    cluster_berries(c, (40, 70), 5, 3, "#2a2a3a", bloom="#c8c8d8")


@detail("sierra_currant")
def _(c):
    tube(c, (28, 4), 180, 40, 20, "#e890a8", shape="bell", lobes=5, lip=0.35, tip_color="#f8d0dc")


@sheet("sierra_gooseberry")
def _(c):
    tw = twig(c, (72, 206), 0, 150, 8, 2.6, 1.2, "#8a7058")
    for k in range(8):
        p, hd = along(tw, 0.1 + k * 0.11)
        for s in (-1, 1, 0):
            c.stroke([p, polar(p, hd + 180 + s * 40, 5)], 0.9, 0.2, "#c0a890")
    for i, t in enumerate([0.3, 0.6, 0.88]):
        p, hd = along(tw, t)
        q = polar(p, hd + (-1) ** i * 50, 8)
        palm_leaf(c, q, hd + (-1) ** i * 40, 16, "#5a8a40", lobes=3, spread=120, depth=0.35, teeth=18, tooth_depth=0.08,
                  cordate=0.4, seed=i)
    gooseberry(c, (40, 120), 7)


def gooseberry(c, at, r):
    berry(c, at, r, "#7a2a4a")
    rr = rng(int(at[0]))
    for k in range(int(r * 5)):
        a = rr.uniform(0, 360)
        p = polar(at, a, r * 0.95)
        c.line([p, polar(p, a, r * 0.5)], 0.35, "#e8c0c8")


@detail("sierra_gooseberry")
def _(c):
    gooseberry(c, (28, 30), 17)


@sheet("lemmons_willow")
def _(c):
    tw = twig(c, (70, 206), 4, 150, -10, 2.6, 1.2, "#6a3a30")
    alt_leaves(c, tw, 0.4, 1.0, 6, 44, 12, "#4f7a48", shape="lanceolate", veins=6, under="#c8d4c4", ang=36, petiole=4)
    for k, t in enumerate([0.12, 0.22, 0.32]):
        p, hd = along(tw, t)
        catkin(c, p, hd + (-1) ** k * 40, 20, 6, "#e8d870", droop=0)


@detail("lemmons_willow")
def _(c):
    catkin(c, (28, 54), 0, 48, 18, "#e8d870", droop=0)


@sheet("labrador_tea")
def _(c):
    tw = twig(c, (70, 206), 0, 120, 0, 2.6, 1.4, "#7a5a48")
    whorl_leaves(c, tw, 0.75, 6, 36, 10, "#3a6a3a", spread=280, shape="oblong", veins=0, under="#c8b890", sheen=0.4)
    top = tw[-1]
    umbel2(c, top, 18, 20, 16, lambda cv, p, a, i: five(cv, p, 4, "#fbfaf4", center="#e8e0a0", stamens=8),
           flat=0.5, stalk_color="#8a7a50")


@detail("labrador_tea")
def _(c):
    leaf(c, (8, 50), 40, 56, 16, "#3a6a3a", shape="oblong", under="#c8a870", veins=0)
    c.line(arc((10, 50), 40, 50, 0), 1.6, "#2a4a2a")


@sheet("alpine_laurel")
def _(c):
    st = herb(c, 72, 196, 0, 120, -4, 2.0, 1.0, "#8a5a50", root_depth=10)
    for t in (0.2, 0.45, 0.65):
        p, hd = along(st, t)
        for s in (-1, 1):
            leaf(c, p, hd + s * 55, 22, 7, "#3f6e40", shape="lanceolate", under="#c8d0c0", veins=0)
    top = st[-1]
    for k, a in enumerate((-50, 0, 50)):
        q = polar(top, a, 16)
        c.line([top, q], 0.6, "#a04050")
        laurel_cup(c, q, 9)


def laurel_cup(c, at, r):
    five(c, at, r, "#e888b0", center="#f8d8e8", center_r=r * 0.4, petal_shape="round", tilt=0.8)
    for k in range(10):
        a = 36 * k
        p = polar(at, a, r * 0.6)
        c.line([polar(at, a, r * 0.2), p], 0.35, "#a83060")
        c.dot(p, 0.6, "#802040")


@detail("alpine_laurel")
def _(c):
    laurel_cup(c, (28, 28), 24)


@sheet("dwarf_bilberry")
def _(c):
    tw = arc((40, 196), 30, 110, -30)
    stem(c, tw, 2.0, 1.0, "#7a9a50")
    roots(c, tw[0], depth=8)
    alt_leaves(c, tw, 0.1, 1.0, 10, 18, 10, "#5a8a40", shape="obovate", teeth=6, tooth_depth=0.08, veins=0, ang=50)
    for k, t in enumerate([0.4, 0.7]):
        p, hd = along(tw, t)
        q = polar(p, hd + 120, 8)
        c.line([p, q], 0.4, "#7a9a50")
        tube(c, q, 180, 6, 5, "#f0c0c8", shape="urn", lobes=0)
    berry(c, along(tw, 0.55)[0] + v(6, 8), 4, "#3a4a8a", bloom="#c0c8e8")


@detail("dwarf_bilberry")
def _(c):
    berry(c, (28, 30), 18, "#3a4a8a", bloom="#c0c8e8")
    c.dot((28, 13), 3, "#2a2a4a")


@sheet("white_heather")
def _(c):
    r = rng(2)
    for k in range(4):
        st = arc((60 + k * 6, 196), -20 + k * 14, 120 - k * 10, r.uniform(-10, 10))
        cord_twig(c, st, 3.0, "#4f7a48", scale=1.4, seed=k)
        for j in range(3):
            p, hd = along(st, 0.85 + j * 0.05)
            q = polar(p, hd + (-1) ** j * 60, 10)
            c.line([p, polar(p, hd + (-1) ** j * 40, 6), q], 0.5, "#b04040")
            tube(c, q, 180, 7, 6, "#fbf8f4", shape="bell", lobes=5, lip=0.25, tip_color="#ffffff")
    roots(c, (68, 196), depth=8)


@detail("white_heather")
def _(c):
    c.line([(28, 0), (28, 10)], 1.0, "#b04040")
    c.dot((28, 10), 3, "#a83a30")
    tube(c, (28, 10), 180, 32, 26, "#fbf8f4", shape="bell", lobes=5, lip=0.3, tip_color="#ffffff")


@sheet("red_heather")
def _(c):
    r = rng(3)
    for k in range(4):
        st = arc((60 + k * 6, 196), -20 + k * 14, 110 - k * 10, r.uniform(-10, 10))
        stem(c, st, 2.0, 1.0, "#8a6a48")
        L = len(st)
        for j in range(40):
            p, hd = along(st, j / 40 * 0.85)
            c.stroke([p, polar(p, hd + (-1) ** j * 50, 5)], 1.0, 0.6, "#3f6e3a")
        for j in range(4):
            q = polar(st[-1], -60 + j * 40, 10)
            c.line([st[-1], q], 0.5, "#c04060")
            five(c, q, 5, "#e85a90", center="#f8c0d8", petal_shape="round", tilt=0.8)
    roots(c, (68, 196), depth=8)


@detail("red_heather")
def _(c):
    five(c, (28, 28), 22, "#e85a90", center="#f8c0d8", petal_shape="round", stamens=10, stamen_color="#a02050")


@sheet("california_blackberry")
def _(c):
    vine = arc((20, 196), 50, 150, -60)
    stem(c, vine, 2.2, 1.2, "#6a7a40")
    for k in range(18):
        p, hd = along(vine, 0.05 + k * 0.05)
        c.stroke([p, polar(p, hd + (-1) ** k * 80 + 180, 3)], 0.8, 0.2, "#a05a50")
    for i, t in enumerate([0.3, 0.65]):
        p, hd = along(vine, t)
        top = polar(p, hd - 80, 14)
        c.line([p, top], 0.8, "#6a7a40")
        for b in (-70, 0, 70):
            leaf(c, top, hd - 80 + b, 22, 15, "#3f7a3a", shape="ovate", teeth=14, tooth_depth=0.1, veins=5, petiole=2,
                 seed=i * 3 + b)
    for k in range(2):
        berry(c, (80 + k * 10, 150), 5.5, "#2a1a2a")
    five(c, along(vine, 0.9)[0], 9, "#fbfaf4", center="#e8e0a0", stamens=16)


@detail("california_blackberry")
def _(c):
    c.ellipse((28, 30), 15, 18, "#2a1a2a", ink="#000000")
    for y in range(16, 48, 5):
        for x in range(16, 42, 5):
            if ((x - 28) / 15) ** 2 + ((y - 30) / 18) ** 2 < 0.8:
                berry(c, (x + (y % 10) / 2, y), 2.6, "#3a2038")


@sheet("whitebark_raspberry")
def _(c):
    cane = arc((40, 206), 30, 170, -50)
    stem(c, cane, 3.0, 1.6, "#e0dcd8")
    for k in range(14):
        p, hd = along(cane, 0.05 + k * 0.065)
        c.stroke([p, polar(p, hd + 140, 3.5)], 0.9, 0.2, "#c8b8b0")
    for i, t in enumerate([0.35, 0.7]):
        p, hd = along(cane, t)
        top = polar(p, hd - 70, 12)
        c.line([p, top], 0.8, "#c8c0b8")
        for b in (-70, 0, 70):
            leaf(c, top, hd - 70 + b, 22, 14, "#4f7a48", shape="ovate", teeth=14, tooth_depth=0.12, veins=4,
                 under="#e8ece8", seed=i * 3 + b)
    for k in range(3):
        berry(c, (96 + k * 9, 120 + (k % 2) * 6), 5, "#4a1a3a")


@detail("whitebark_raspberry")
def _(c):
    c.ellipse((28, 30), 15, 14, "#4a1a3a", ink="#100008")
    c.ellipse((28, 34), 6, 5, "#e8e0e0")  # it pulls off its core like a cap
    for k in range(20):
        a = k * 18
        berry(c, polar((28, 30), a, 10), 2.4, "#5a2a4a", shine=False)
