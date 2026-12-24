"""Rails, fences, gates, dinner bells, lamps and flags."""
from __future__ import annotations

import math

from kit import BOX, prop
from studio import *  # noqa: F403


def rail(x0, x1, y, z, r=2.0, mat="wood"):
    """A peeled pole, never quite straight."""
    n = max(4, int((x1 - x0) / 12))
    k = rnd(x0, z, y) * 6
    return tube([(x0 + (x1 - x0) * i / n, y + .3 * math.sin(i * 2.1 + k), z + .28 * math.sin(i * 1.7 + k)) for i in range(n + 1)],
                [r * (.97 + .06 * rnd(i, z, 3)) for i in range(n + 1)], mat + ":x", 14)


# ---------------------------------------------------------------- hitch rails
def lash(x, y, z, r):
    for k in (-1.1, 0, 1.1):
        tube([(x + k + .5 * math.sin(a), y + (r + 1.0) * math.cos(a), z + (r + .8) * math.sin(a)) for a in (i / 10 * math.tau for i in range(10))],
             .55, Mat("canvas", "cloth", thin=1.2), 6, close=True)


@prop("wawona/hitching_rail", posts=2)
@prop("merced_lake/hitch_rail", posts=3, loops=(.32, .7))
@prop("tuolumne/glen_aulin_hitch_rail", posts=3, loops=(.28, .68))
@prop("tuolumne/sunrise_hitch_rail", posts=2, loops=(.3, .72))
@prop("vogelsang/hitch_rail", posts=4, loops=(.27, .66))
@prop("may_lake/hitch_rail", posts=3, saddle=.24)
def hitch(w, h, posts, loops=(), saddle=None):
    z = h - 4.4
    for i in range(posts):
        x = 4 + (w - 8) * i / (posts - 1)
        post(x, 2, 0, 2.6, h - 1.2)
        lash(x, 1, z, 2)
    rail(0, w, -.4, z, 2.1)
    for f in loops:
        x = w * f
        L = min(h - 9, 15)
        tube([(x + 3 * math.sin(a), -2.6 + .8 * math.cos(a), z + 2.2 - L * (.5 - .5 * math.cos(a))) for a in (i / 20 * math.tau for i in range(20))],
             .75, Mat("canvas", "cloth", thin=1.4), 7, close=True)
    if saddle:
        x = w * saddle
        sheet(lambda u, v: (x - 9 + 18 * u, -.4 + 4.6 * math.sin((v - .5) * 5.2), z + 2.6 - 13 * abs(v - .5) ** 1.3), 10, 14, Mat("red", "cloth"), .8)
        sheet(lambda u, v: (x - 7 + 14 * u, -.6 + 5.6 * math.sin((v - .5) * 4.6), z + 4.4 + 3 * (2 * u - 1) ** 4 - 14 * abs(v - .5) ** 1.4), 12, 14, Mat("darkwood", "matte", gain=1.25), 1)
        for s in (-1, 1):
            tube([(x + s * 2, -5, z - 4), (x + s * 2.4, -5.4, z - 10), (x + s * 3, -5.4, z - 13), (x - s * .4, -5.4, z - 14.6)], .8, Mat("steel", thin=1.3), 6)


# ---------------------------------------------------------------- fences
def run(x0, x1, foot, tall, posts, rails, ramp="wood", r=3.4, thick=2.2, y=0):
    for z in rails:
        rail(x0, x1, y + 1.6, foot + z, thick, ramp)
    for x in posts:
        post(x, y + 4, foot, r, tall, ramp + ":z")
        for z in rails:
            lathe(x, y - .1, [(.7, foot + z - .6), (.7, foot + z + .6)], "iron", 6)


@prop("curry/fence_h", whole=True, ramp="wood")
@prop("wawona/fence_h", whole=True, ramp="oldwood")
def fence_h(w, h, ramp):
    """These tile: the rails run on past both sides of the picture."""
    foot, tall = h - (BOX["y"] + BOX["h"]) + 1, BOX["h"] - 4.6
    two = ramp == "oldwood"
    xs = [4, w / 2 + 4] if two else [BOX["x"] + 3.6]
    run(-12, w + 12, foot, tall, xs, (tall * .36, tall * .78), ramp)


@prop("curry/fence_v", whole=True, ramp="wood")
@prop("wawona/fence_v", whole=True, ramp="oldwood")
def fence_v(w, h, ramp):
    """A run seen end on: the rail going away, one post to a picture."""
    x = BOX["x"] + BOX["w"] / 2
    n = 16
    tube([(x + .3 * math.sin(i / n * math.tau), -60 + i * (h * 2 + 120) / n, 0) for i in range(n + 1)], 3, ramp + ":y", 14)
    top = h - BOX["y"] - 1
    post(x, (top - 17) * 2, 0, 5.4, 13, ramp + ":z")


@prop("merced_lake/pole_fence")
def pole_fence(w, h):
    run(2, w - 2, 0, h - 2, (4, w / 2, w - 4), (h * .3, h * .7))


@prop("merced_lake/cattle_gate")
def cattle_gate(w, h):
    t = w / 3
    run(0, w, 0, h - 2, (4, t, 2 * t, w - 4), (h * .3, h * .7))
    rail(t + 3, 2 * t - 3, -.6, h * .5, 1.8, "oldwood")
    rod((t + 4, -1.8, h * .24), (2 * t - 5, -1.8, h * .74), 1.8, "oldwood:x")
    box(2 * t - 8, -3, h * .5, 5, 2, 4, "iron", .4)


@prop("crane_flat/gate")
def barrier(w, h):
    for x in (3.6, w - 3.6):
        post(x, 4, 0, 3.4, h - 2, "darkwood:z")
    m = Mat("gold", "paint", gain=1.15)
    for z in (h * .2, h * .7):
        rod((5, 2, z), (w - 5, 2, z), 2.7, m)
    for k in range(3):
        x = w * (.27 + .23 * k)
        rod((x, 2, h * .2), (x, 2, h * .7), 1.5, m)


@prop("badger_pass/road_gate")
def road_gate(w, h):
    post(4, 4, 0, 3.8, h - 2, "oldwood:z")
    z = h - 9
    n = 9
    a, b = 6, w - 9
    for k in range(n):
        p, q = a + (b - a) * k / n, a + (b - a) * (k + 1) / n
        with at(0, 0, z):
            plate([(p - 1.6, -3), (q - 1.6, -3), (q + 1.6, 3), (p + 1.6, 3)], 0, 2, "gold" if k % 2 == 0 else Mat("iron", "paint", gain=.6), 0)
    box(w - 11, -1, z - 6, 11, 5, 12, "red", .8)
    lathe(w - 5.4, -1.6, [(2, z - 1.4), (2, z + 1.4)], Mat("red", gain=1.6), 10)


@prop("curry/rope_fence")
def rope_fence(w, h):
    for x in (3.4, w - 3.4):
        post(x, 3, 0, 3.2, h - 2, Mat("white"), "white")
    tube([(6 + (w - 12) * i / 12, 1.5, h - 7 - 5 * math.sin(math.pi * i / 12)) for i in range(13)], 1.2, Mat("red", "cloth", thin=1.3), 8)


@prop("tuolumne/sunrise_corral")
def corral(w, h):
    """The camp's mule corral: back rail and the two ends nearest you."""
    Y = (h - 38) * 2
    for i in range(6):
        post(4 + (w - 8) * i / 5, Y + 3, 0, 3.4, 33)
    for z in (12, 26):
        rail(1, w - 1, Y + 1, z, 2.1)
        for x in (4, w - 4):
            rod((x, 0, z), (x, Y, z), 1.9, "wood:y")
    for x in (4, w - 4):
        for y in (0, Y / 2):
            post(x, y + 3, 0, 3.4, 33)
    trough(w / 2 - 24, Y * .3, 48)


def trough(x, y, w):
    m = Mat("steel", "metal", gain=.85)
    for a, b, c, d in ((0, 0, w, 1.4), (0, 12, w, 1.4), (0, 0, 1.4, 13), (w - 1.4, 0, 1.4, 13)):
        box(x + a, y + b, 0, c, d, 7, m, .3)
    box(x + 1, y + 1, 1, w - 2, 11.4, 4.6, "water", 0)


@prop("buildings/stables_corral_front")
def corral_front(w, h):
    xs = [3.6 + (w - 7.2) * i / 5 for i in range(6)]
    run(0, w, 0, h - 1.8, xs, (h * .3, h * .72), "wood", 3.2, 2)
    rod((xs[2] + 4, -1, h * .16), (xs[3] - 4, -1, h * .84), 1.8, "wood:x")


@prop("buildings/stables_corral_back")
def corral_back(w, h):
    from goods import bale  # noqa: PLC0415
    Y = (h - 26) * 2
    run(0, w, 0, 21, [3.6 + (w - 7.2) * i / 5 for i in range(6)], (7, 16), "wood", 3.2, 2, y=Y)
    for x in (3.6, w - 3.6):
        for z in (7, 16):
            rod((x, 0, z), (x, Y, z), 1.8, "wood:y")
        for k in range(3):
            post(x, 3 + Y * k / 3, 0, 3.2, 21)
    for k in range(2):
        bale(15 + k * 17, Y * .52, 0, 16, 11, 11)
    trough(w - 52, Y * .56, 40)


@prop("badger_pass/ski_rack")
def ski_rack(w, h):
    z = h * .42
    for x in (4, w - 4):
        post(x, 6, 0, 2.6, h * .62, "darkwood:z")
    rail(0, w, 3.4, h * .2, 1.9, "darkwood")
    rail(0, w, 5.4, z + 4, 1.9, "darkwood")
    c = ["red", "green", "gold", "blue", "purple", "orange", "teal"]
    n = int((w - 14) / 5.6)
    for i in range(n):
        x = 9 + i * 5.6
        t = h - 5 - 3 * (i // 2 % 2)
        m = Mat(c[i // 2 % 7], "paint", gain=1.1)
        with at(x, 0, 0, (-6, 0, 0)):
            plate([(-1.4, 1), (1.4, 1), (1.4, t - 3), (.5, t), (-.5, t), (-1.4, t - 3)], 0, 1, m, .2)
            box(-1.2, -1, t * .42, 2.4, 1.2, 4, "iron", .2)


# ---------------------------------------------------------------- dinner bells
def triangle(x, y, z, s=8.0):
    r = Mat("steel", "metal", gain=1.15, thin=1.2)
    p, q, t = (x, y, z), (x - s, y, z - s * 1.8), (x + s, y, z - s * 1.8)
    for a, b in ((p, q), (q, t), (t, p)):
        rod(a, b, 1.0, r, sides=8)
        ball(a, 1.0, r, 8)
    rod((x, y, z), (x, y + 1, z + 5), .45, Mat("canvas", thin=1.8), sides=5)
    rod((x + 1, y, z - s * 1.4), (x + .2, y, z - s * .5), .55, Mat("iron", thin=1.6), sides=6)


@prop("may_lake/dinner_triangle", "tuolumne/glen_aulin_bell", "tuolumne/sunrise_triangle")
def triangle_post(w, h):
    post(4, 4, 0, 3.6, h - 2.2)
    log((1, 3.6, h - 6), (w, 3.6, h - 6), 2.2, "wood")
    rod((6, 3, h - 16), (15, 3, h - 7), 1.3, "wood:x")
    triangle(w - 8.8, 1, h - 12.5, 7.6)


@prop("merced_lake/camp_bell")
def camp_bell(w, h):
    for x in (3.6, w - 3.6):
        post(x, 4, 0, 3.2, h - 5)
    log((-.4, 3.6, h - 4.4), (w + .4, 3.6, h - 4.4), 2.5, "wood")
    triangle(w / 2, 1.4, h - 13, 8)


# ---------------------------------------------------------------- lamps
def lamp_head(x, y, z, r, tall):
    """A glazed iron lantern: four panes in a frame under a hipped cap."""
    m = Mat("iron", "metal", gain=.8)
    lathe(x, y, [(r, z), (r * 1.1, z + 1.4), (r * .8, z + 2.6)], m, 4, a0=45, a1=405, smooth=False)
    lathe(x, y, [(r * .82, z + 2), (r * 1.02, z + tall * .72)], Mat("glow", light=.5), 4, a0=45, a1=405, smooth=False)
    ball((x, y - r * .86, z + tall * .36), (r * .34, .6, tall * .2), Mat("glow", light=1, edge=False))
    for k in range(4):
        a = math.radians(45 + 90 * k)
        rod((x + r * .9 * math.cos(a), y + r * .9 * math.sin(a), z + 2), (x + r * 1.12 * math.cos(a), y + r * 1.12 * math.sin(a), z + tall * .74), .7, Mat("iron", thin=1.4, gain=.7), sides=6)
    rod((x, y - r * .72, z + 2), (x, y - r * .8, z + tall * .74), .5, Mat("iron", thin=1.8, gain=.7), sides=6)
    lathe(x, y, [(r * 1.34, z + tall * .72), (r * 1.3, z + tall * .77), (r * .4, z + tall * .92), (r * .3, z + tall), (.3, z + tall + 1)], m, 4, a0=45, a1=405, smooth=False)


@prop("ahwahnee/lamp_wrought")
def lamp_wrought(w, h):
    cx, y = w / 2, 6
    box(cx - 6.4, 0, 0, 12.8, 12, 5, "stone", .8)
    m = Mat("iron", "metal", gain=.8)
    lathe(cx, y, [(3.4, 5), (3.6, 8), (2, 10), (1.9, h - 32)], m, 10)
    for z in (h * .24, h * .5):
        lathe(cx, y, [(3.2, z - 1.4), (3.2, z + 1.4)], "brass", 10)
    for s in (-1, 1):
        tube([(cx + s * (2 + 4.6 * math.sin(a * .5)), y - 1, h * .4 + a * 3.0) for a in (i / 8 * math.pi for i in range(9))], .8, m, 6)
    lamp_head(cx, y, h - 33, 6.4, 26)


@prop("tuolumne/lamp_post")
def lamp_log(w, h):
    """A peeled log with a kerosene lamp hung from its arm."""
    post(4, 4, 0, 3.6, h - 2.2)
    log((1, 3.6, h - 6), (w, 3.6, h - 6), 1.9, "wood")
    x = w - 6
    rod((x, 3, h - 13), (x, 3, h - 7), .5, Mat("iron", thin=1.7), sides=5)
    lamp_head(x, 3, h - 29, 4, 15)


# ---------------------------------------------------------------- flags
def flag(x, z, y, L, t, phase, tied=True):
    """The stars and stripes, thirteen stripes read as seven at this size."""
    def f(u, v):
        k = min(1, u * 2.4) if tied else 1
        return (x + L * u * .97, y - 1.5 * k * math.sin(u * 7.4 - phase), z - t * v - 1.3 * k * math.sin(u * 7.4 - phase + .7))
    n = 7
    for s in range(n):
        a, b = s / n, (s + 1) / n
        sheet(lambda u, v: f(u, a + (b - a) * v), 26, 2, Mat("red" if s % 2 == 0 else "white", "cloth", gain=1.1), .3)
    c = 4 / 7
    sheet(lambda u, v: Vector(f(u * .42, v * c)) + Vector((0, -.5, 0)), 14, 6, Mat("blue", "cloth", gain=.62), .3)
    for i in range(4):
        for j in range(3):
            p = Vector(f((.06 + .1 * i + .04 * (j % 2)) * .96, (j + .55) / 3 * c))
            ball(p + Vector((0, -1, 0)), .55, Mat("white", gain=1.4, thin=2.2), 6)


def mast(x, h):
    box(x - 5.4, 0, 0, 10.8, 8, 4, "stone", .8)
    tube([(x, 4, 3), (x, 4, h - 5)], [2.0, 1.4], Mat("steel", "metal"), 12)
    ball((x, 4, h - 4.4), 2.3, Mat("brass", gain=1.2), 14)


@prop("el_portal/flagpole")
def flagpole(w, h):
    mast(6, h)
    flag(7.6, h - 8.5, 4, w - 8.6, 25, .6)


@prop("curry/flagpole", frames=3)
def flagpoles(w, h, frame):
    mast(6, h)
    flag(7.6, h - 9.5, 4, 33, 23, frame * math.tau / 3)


@prop("wawona/golf_flag")
def golf_flag(w, h):
    lathe(3, 3, [(3.4, 0), (3, .8)], "char", 14)
    rod((3, 3, 0), (3, 3, h - 2), 1.1, Mat("white", thin=1.3))
    def f(u, v):
        return (4 + (w - 4.6) * u, 3 - 1.6 * math.sin(u * 6), h - 2.6 - 13 * v * (1 - .3 * u) - 2 * u)
    sheet(f, 14, 6, Mat("red", "cloth", gain=1.15), .4)
    ball((4 + w * .34, 0, h - 9), (2, .6, 2), "white", 10)


@prop("crane_flat/windsock")
def windsock(w, h):
    rod((2.6, 6, 0), (2.6, 6, h - .5), 1.8, "iron")
    L = w - 5
    n = 5
    for k in range(n):
        def f(u, v, k=k):
            t = (k + u) / n
            a = v * math.tau
            r = 9.6 - 5 * t + .5 * math.sin(t * 14 + a * 2)
            return (4.6 + L * t, 6 + r * .8 * math.cos(a), h - 13 - 6 * t ** 1.6 + r * math.sin(a))
        sheet(f, 6, 20, Mat("orange" if k % 2 == 0 else "white", "cloth", gain=1.1), .3)
    tube([(4.6, 6 + 7.7 * math.cos(a), h - 13 + 9.6 * math.sin(a)) for a in (i / 20 * math.tau for i in range(20))], .7, "steel", 6, close=True)


@prop("buildings/shuttle_stop")
def shuttle_stop(w, h):
    cx = w / 2
    lathe(cx, 5, [(6.5, 0), (6.8, 2), (5.6, 4)], "stone")
    rod((cx, 5, 2), (cx, 5, h - 12), 1.9, Mat("iron", "metal"))
    box(0, 2.4, h - 24, w, 2, 23, "green", 2)
    box(1.8, 1.9, h - 22.4, w - 3.6, 1, 19.8, Mat("green", gain=.75), 1.4)
    def bus(cv):
        c = int(cx)
        cv.rect(c - 8, 5, 17, 9, "white4")
        cv.hl(c - 8, 5, 17, "white5")
        for i in range(3):
            cv.rect(c - 7 + i * 5, 7, 4, 3, "blue2")
            cv.hl(c - 7 + i * 5, 7, 4, "blue4")
        cv.hl(c - 8, 12, 17, "green3")
        for x in (c - 6, c + 3):
            cv.rect(x, 13, 4, 3, "ink")
            cv.px(x + 1, 14, "steel4")
        cv.hl(c - 6, 18, 13, "white3")
    after(bus)
