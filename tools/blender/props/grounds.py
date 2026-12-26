"""Garden pieces, water, stonework, festival props and the rest of the yard."""
from __future__ import annotations

import math

import numpy as np

from boards import stones
from goods import umbrella
from kit import BOX, prop
from studio import *  # noqa: F403


# ---------------------------------------------------------------- leaves and flowers
def hedge(x, y, z, w, d, h, dense=.34):
    """Clipped box: a dark heart under a skin of small leaves."""
    box(x + 1, y + 1, z, w - 2, d - 2, h - 1, Mat("leaf", "leaf", gain=.5), .8)
    n = int((w * h + w * d + d * h) * dense)
    for i in range(n):
        f = rnd(i, 1, x) * (w * h + w * d)
        a, b = rnd(i, 2, x), rnd(i, 3, x)
        p = (x + w * a, y + .9, z + h * b) if f < w * h else (x + w * a, y + d * b, z + h - .7)
        s = 1.1 + .7 * rnd(i, 4)
        with at(*p, turn=(rnd(i, 5) * 90 - 45, rnd(i, 6) * 90 - 45, rnd(i, 7) * 180)):
            slab([(-s, 0), (0, -s * .6), (s, 0), (0, s * .6)], 0, .5, Mat("leaf", "leaf", gain=1.15), 0)


def bush(c, r, seed=0, n=None, mat="leaf"):
    """A mass of real leaves standing every way over a dark heart."""
    r = (r,) * 3 if isinstance(r, (int, float)) else r
    ball(c, tuple(v * .84 for v in r), Mat(mat, "leaf", gain=.5), 14)
    n = n or int(9 * (r[0] * r[2]) ** .5 * 1.6 + 10)
    for i in range(n):
        a, h = rnd(seed, i, 1) * math.tau, rnd(seed, i, 2) * 1.7 - .7
        k = math.sqrt(max(0, 1 - h * h))
        q = (c[0] + k * math.cos(a) * r[0], c[1] + k * math.sin(a) * r[1], c[2] + h * r[2])
        s = 1.5 + .8 * rnd(seed, i, 3)
        with at(*q, turn=(rnd(seed, i, 5) * 80 - 20, rnd(seed, i, 6) * 80 - 40, rnd(seed, i, 7) * 360)):
            slab([(-s, 0), (0, -s * .62), (s * 1.1, 0), (0, s * .62)], 0, .5, Mat(mat, "leaf", gain=1.15), 0)


def bloom(x, y, z, r, ramp):
    """Five petals round a gold eye, faced toward you."""
    with at(x, y, z, (rnd(x, 1) * 30 + 20, 0, rnd(x, 2) * 70)):
        for k in range(5):
            a = k / 5 * math.tau
            ball((r * .62 * math.cos(a), r * .62 * math.sin(a), 0), (r * .55, r * .55, r * .35), Mat(ramp, "matte", gain=1.2), 7)
        ball((0, 0, r * .3), r * .34, Mat("gold" if ramp not in ("gold", "orange") else "darkwood", "matte", gain=1.2), 7)


@prop("ahwahnee/garden_hedge_h", fit=False)
def hedge_h(w, h):
    hedge(0, 0, 0, w, h * .9, h * .54)


@prop("ahwahnee/garden_topiary")
def topiary(w, h):
    cx, y = w / 2, 8
    lathe(cx, y, [(w * .28, 0), (w * .38, 11), (w * .45, 11.4), (w * .45, 15), (w * .38, 15.2)], Mat("orange", "paint", gain=.75))
    lathe(cx, y, [(w * .37, 14), (w * .1, 14.4)], "soil")
    post(cx, y, 13, 1.6, 10, "bark:z", False)
    top = h - 4
    for k, (f, r) in enumerate(((.42, .5), (.62, .39), (.79, .28), (.93, .17))):
        bush((cx, y, top * f), (w * r, w * r * .8, h * (.115 - k * .012)), k, int(130 * r + 26))


def kerb(cx, cy, rx, ry, n, size, seed=0):
    for i in range(n):
        a = i / n * math.tau
        s = size * (.88 + .3 * rnd(i, seed))
        rock((cx + rx * math.cos(a), cy + ry * math.sin(a), s * .5), (s * 1.1, s * 1.1, s * .85), "stone", i)


@prop("ahwahnee/garden_flowerbed_a", blooms=("purple", "white", "white"))
@prop("ahwahnee/garden_flowerbed_b", blooms=("gold", "orange", "red"))
@prop("ahwahnee/garden_flowerbed_c", blooms=("pink", "white", "purple"))
@prop("ahwahnee/seasons/garden_flowerbed_a_fall", blooms=("white", "purple", "white"), season="fall")
@prop("ahwahnee/seasons/garden_flowerbed_b_fall", blooms=("gold", "orange", "red"), season="fall")
@prop("ahwahnee/seasons/garden_flowerbed_c_fall", blooms=("purple", "white", "gold"), season="fall")
@prop("ahwahnee/seasons/garden_flowerbed_a_winter", "ahwahnee/seasons/garden_flowerbed_b_winter",
      "ahwahnee/seasons/garden_flowerbed_c_winter", blooms=(), season="winter")
def flowerbed(w, h, blooms, season=""):
    d = h * 1.5
    cx, cy = w / 2, d / 2
    lathe(cx, cy, [(w / 2 - 5, 0), (w / 2 - 6, 2), (.1, 3)], "soil", squash=d / w)
    kerb(cx, cy, w / 2 - 4.6, d / 2 - 4.6, 22, 4.2)
    if season == "winter":              # cut back, snow lying in the bed and on the stones
        for i in range(11):
            a, r = i * 2.4, (i / 11) ** .5 * .74
            ball((cx + r * (w / 2 - 9) * math.cos(a), cy + r * (d / 2 - 9) * math.sin(a), 2.6), (w * .13, d * .12, 2.8), Mat("snow", "paint", gain=1.25), 16)
        for i in range(14):
            a, r = rnd(i, 1) * math.tau, rnd(i, 2) ** .5 * .8
            x, y = cx + r * (w / 2 - 10) * math.cos(a), cy + r * (d / 2 - 10) * math.sin(a)
            for k in (-1, 0, 1):
                rod((x, y, 3), (x + k * 1.8, y, 7 + 3 * rnd(i, k)), .5, Mat("darkwood", "matte", thin=1.5), sides=5)
        for i in range(0, 22, 2):
            a = i / 22 * math.tau
            ball((cx + (w / 2 - 5) * math.cos(a), cy + (d / 2 - 5) * math.sin(a), 6), (3.8, 3.4, 1.8), Mat("snow", "paint", gain=1.25), 12)
        return
    for i in range(20):
        a, r = rnd(i, 1) * math.tau, rnd(i, 2) ** .5 * .82
        bush((cx + r * (w / 2 - 9) * math.cos(a), cy + r * (d / 2 - 9) * math.sin(a), 3), (4.4, 4, 3.6), i, 14, "orange" if season and i % 3 else "leaf")
    for i in range(14 if season else 32):
        a, r = i * 2.4, (i / (14 if season else 32)) ** .5 * .86
        bloom(cx + r * (w / 2 - 9) * math.cos(a), cy + r * (d / 2 - 9) * math.sin(a), 7.4 + 1.6 * rnd(i, 3), 2.5, blooms[i % 3])


@prop("clutter/flower_bed_0", blooms=("gold", "white", "red"))
@prop("clutter/flower_bed_1", blooms=("pink", "white", "purple"))
@prop("clutter/flower_bed_2", blooms=("orange", "red", "gold"))
def bed(w, h, blooms):
    d = 18
    cx, cy = w / 2, d / 2
    kerb(cx, cy, w / 2 - 4.6, d / 2 - 3.4, 20, 4)
    for i in range(9):
        bush((8 + (w - 16) * i / 8, cy + 2 * (i % 2), 5), (5, 5, 4.4), i, 18)
    for i in range(14):
        bloom(8 + (w - 16) * i / 13, cy - 3 + 5 * rnd(i, 1), 8.5 + 3.4 * rnd(i, 2), 2.6, blooms[i % 3])


@prop("curry/planter_0", ramp="purple")
@prop("curry/planter_1", ramp="red")
@prop("curry/planter_2", ramp="blue")
@prop("curry/planter_3", ramp="white")
def planter(w, h, ramp):
    """A half barrel full of flowers."""
    from goods import cask  # noqa: PLC0415
    b = h * .5
    cask(w / 2, w * .3, w / 2 - 3, b, hoops=(.2, .72))
    for i in range(7):
        a = i / 7 * math.tau
        bush((w / 2 + (w / 2 - 7) * math.cos(a), w * .3 + 6 * math.sin(a), b + 1.8), (5.4, 5, 4), i, 18)
    for i in range(9):
        a = i * 2.4
        r = (i / 9) ** .5
        bloom(w / 2 + (w / 2 - 6) * r * math.cos(a), w * .3 - 2 + 6 * r * math.sin(a), b + 6 + 4 * rnd(i, 3), 2.6, "white" if i % 3 == 0 else ramp)


# ---------------------------------------------------------------- the Ahwahnee's garden
@prop("ahwahnee/garden_table_umbrella")
def garden_table(w, h):
    cx, y = w / 2, 16
    iron = Mat("green", "metal", gain=.62)
    for s in (-1, 1):
        x = cx + s * (w / 2 - 14)
        for a, b in ((-8, 0), (7, 0), (-8, 12), (7, 12)):
            rod((x + a, y - 6 + b, 0), (x + a, y - 6 + b, 11), 1, iron, sides=8)
        box(x - 9, y - 8, 10.5, 18, 15, 2.6, "white", .9)
        tube([(x - 8, y + 7, 12), (x - 8, y + 9, 28), (x + 8, y + 9, 28), (x + 8, y + 7, 12)], 1, iron, 8)
        for k in range(-2, 3):
            rod((x + k * 3, y + 7.2, 12), (x + k * 3, y + 9, 28), .7, iron, sides=6)
    lathe(cx, y, [(12, 0), (11, 2), (2, 3.6), (1.6, 21)], iron)
    lathe(cx, y, [(w * .25, 20.6), (w * .26, 22), (w * .255, 23), (.1, 23.2)], "white", 36)
    rod((cx, y, 22), (cx, y, h - 8), 1.2, "steel")
    lathe(cx + 11, y - 5, [(2.6, 23), (3, 28), (2.2, 28), (2, 25)], "blue", 14)
    umbrella(cx, y, h * .58, h - 11, w / 2, Mat("green", "cloth", gain=.62), 14)


@prop("tuolumne/sunrise_stone_stair", fit=False)
def stair(w, h):
    """Dry-laid granite steps going up the bank."""
    n = 9
    rise, run_ = h / n * .64, h / n * .72
    for k in range(n):
        inset = max(0, k - 3) * .9 + .5
        z = (k + 1) * rise
        box(inset + 1, k * run_ + 1.6, 0, w - 2 * inset - 2, run_ + 6, z - 1, Mat("stone", gain=.2), .3)
        a, j = inset, 0
        while a < w - inset - 1:
            L = min(22 + rnd(k, j) * 16, w - inset - a)
            if w - inset - a - L < 14:
                L = w - inset - a
            box(a + .2, k * run_, z - 1.8, L - .4, run_ + 5, 1.8, Mat("stone", gain=1.0 + .22 * rnd(k, j, 3)), .8)
            a += L
            j += 1


@prop("ahwahnee/garden_arbor")
@prop("ahwahnee/seasons/garden_arbor_fall", season="fall")
@prop("ahwahnee/seasons/garden_arbor_winter", season="winter")
def arbor(w, h, season=""):
    d = 8
    for x in (9, w - 9):
        for y in (0, d):
            post(x - 3, y, 0, 1.4, h - 16, "darkwood:z", False)
            post(x + 3, y, 0, 1.4, h - 16, "darkwood:z", False)
        for k in range(7):
            rod((x - 4, 0, 6 + k * 11), (x + 4, 0, 6 + k * 11), .8, "darkwood:x")
    path = [(9 + (i % 2) * 1.5, 7 + i * (h - 26) / 9) for i in range(10)]
    path += [(13 + i * (w - 26) / 7, h - 9 + 2 * math.sin(i / 7 * math.pi)) for i in range(1, 7)]
    path += [(w - 9 - (i % 2) * 1.5, h - 19 - i * (h - 26) / 9) for i in range(10)]
    if season == "winter":              # bare canes wound round the frame, snow along the top
        for s in range(5):
            tube([(x + 4.6 * math.sin(i * 1.3 + s * 1.3), 1 + 4 * math.cos(i * 1.3 + s * 1.3), z + 2.6 * math.cos(i + s)) for i, (x, z) in enumerate(path)],
                 1.0 + .3 * (s % 2), "bark:z", 7)
        for i, (x, z) in enumerate(path):
            for s in (-1, 1):
                rod((x, 0, z), (x + s * (5 + 2 * rnd(i, s)), -2, z + 4 * rnd(i, s, 2)), .55, Mat("bark", thin=1.4), sides=5)
            if 9 <= i <= 16:
                ball((x, 0, z + 4.4), (7, 4, 2.6), Mat("snow", "paint", gain=1.25), 14)
            elif i % 3 == 0:
                ball((x, -2, z + 2), (4, 2.6, 1.7), Mat("snow", "paint", gain=1.25), 12)
        return
    for i, (x, z) in enumerate(path):
        bush((x, 1, z), (8, 6, 7.4), i, 40, "gold" if season and i % 4 else "leaf")
        if i % (6 if season else 2) == 0:
            bloom(x - 4 + 8 * rnd(i, 9), -5.4, z + 5 * rnd(i, 8) - 2, 2.9, ("white", "pink", "red")[i // 2 % 3])


@prop("ahwahnee/garden_bench")
def garden_bench(w, h):
    s = h * .4
    for x in (0, w - 14):
        box(x, 0, 0, 14, 12, s - 3, "stone", 1.2)
    for k in range(3):
        plank(0, -1 + k * 4.6, s - 3, w, 4, 2.6)
    for x in (2.6, w - 2.6):
        box(x - 2, 11, s - 3, 4, 3, h - s - 3, "wood:z", .5)
        box(x - 2.6, -1, s + 6, 5.2, 14, 2.4, "wood:y", .6)
        box(x - 1.6, -.6, s, 3.2, 3, 6.4, "wood:z", .4)
    plank(1, 11, h - 10.4, w - 2, 3, 4)
    n = int((w - 14) / 5.6)
    for k in range(n):
        box(6 + k * (w - 12) / n, 11.8, s, (w - 12) / n - 1.7, 1.6, h - s - 9.6, "wood:z", .3)


def pedestal(x, y, r, top, square=True):
    if square:
        box(x - r, y - r * .8, 0, r * 2, r * 1.6, 5, "stone", .9)
    lathe(x, y, [(r * .84, 5), (r * .8, 6.4), (r * .5, 9), (r * .42, top * .55), (r * .5, top - 4), (r * .8, top)], "stone")


def basin(x, y, r, z, tall, fill="water", rim=2.2):
    lathe(x, y, [(r * .4, z - tall), (r * .8, z - tall * .5), (r, z - 1), (r, z), (r - rim, z), (r - rim - .5, z - 1.4)], "stone", 40)
    lathe(x, y, [(r - rim, z - 1.3), (.1, z - 1.2)], fill, 40)


@prop("ahwahnee/garden_birdbath")
def birdbath(w, h):
    x, r, y = w / 2, w / 2, 17
    z = h - y * .5 - 14
    pedestal(x, y, 10, z - 4)
    basin(x, y, r, z, 7)
    # a Steller's jay on the rim
    with at(x + 9, y - 6, z + 5.4):
        ball((0, 0, 0), (4.6, 3, 3.6), Mat("blue", "matte", gain=.55), 14)
        ball((-3.4, 0, 4), (2.7, 2.4, 2.6), Mat("iron", "matte", gain=.7), 12)
        plate([(-4.4, 5.4), (-1.6, 5), (.6, 9.6)], -.6, 1.2, Mat("iron", "matte", gain=.7), 0)
        plate([(-7.6, 3.4), (-5.4, 4.6), (-5.4, 3)], -.5, 1, "char", 0)
        with at(3, 0, -1, (0, 34, 0)):
            box(0, -1.6, -1, 8.6, 3.2, 1.6, Mat("blue", "matte", gain=.7), .3)
        rod((-.6, 0, -3), (-.6, 0, -5.6), .4, Mat("iron", thin=2), sides=5)


@prop("ahwahnee/garden_sundial")
def sundial(w, h):
    x, r, y = w / 2, w / 2, 15
    z = h - 17
    pedestal(x, y, 10, z - 3)
    lathe(x, y, [(r * .8, z - 4), (r, z - 2), (r, z), (r * .86, z)], "stone", 36)
    lathe(x, y, [(r * .84, z), (r * .84, z + .9), (.1, z + 1)], Mat("brass", "metal", gain=1.0), 36)
    for i in range(12):
        a = i / 12 * math.tau
        rod((x + r * .6 * math.cos(a), y + r * .6 * math.sin(a), z + 1.2), (x + r * .74 * math.cos(a), y + r * .74 * math.sin(a), z + 1.2), .5, "darkwood", sides=5)
    side([(y - r * .5, z + 1), (y + r * .4, z + 1), (y + r * .4, z + 7)], x - .8, 1.6, Mat("brass", gain=.7), .2)


@prop("ahwahnee/garden_fountain")
def fountain(w, h):
    """Three basins of cut granite, the water falling from lip to lip."""
    x, R = w / 2, w / 2
    y = R * .62
    k = .62
    pool_ = Mat("water", "paint", gain=.95, scale=1.6)

    def ring(r, z0, z1, z2, rim, m="stone"):
        lathe(x, y, [(r * .9, z0), (r, z0 + 3), (r * .97, z1 - 4), (r * 1.0, z1 - 3), (r, z1), (r - rim, z1), (r - rim - .6, z2)], m, 48, k)
    ring(R, 0, 15, 11, 5)
    lathe(x, y, [(R - 5, 11), (R - 5, 12.4), (.1, 12.5)], pool_, 48, k)
    for i in range(16):
        a = i / 16 * math.tau
        rod((x + R * math.cos(a), y + R * k * math.sin(a), 2), (x + R * math.cos(a), y + R * k * math.sin(a), 12), .5, Mat("stone", gain=.5), sides=5)
    z1, z2 = h * .47, h * .7
    lathe(x, y, [(12, 11), (11, 16), (7, 18), (6, z1 - 8), (9, z1 - 4)], "stone", 24)
    lathe(x, y, [(8, z1 - 6), (24, z1 - 3), (30, z1), (30, z1 + 1.6), (27, z1 + 1.6), (26, z1)], "stone", 40, .8)
    lathe(x, y, [(27, z1 - 1), (27, z1 + .5), (.1, z1 + .6)], pool_, 40, .8)
    lathe(x, y, [(6, z1), (3.6, z1 + 3), (3.4, z2 - 5), (5, z2 - 3)], "stone", 20)
    lathe(x, y, [(4, z2 - 4), (13, z2 - 2), (16, z2), (16, z2 + 1.4), (14, z2 + 1.4), (13, z2)], "stone", 32, .8)
    lathe(x, y, [(14, z2 - 1), (14, z2 + .4), (.1, z2 + .5)], pool_, 32, .8)
    lathe(x, y, [(3, z2), (2, z2 + 3), (2.4, z2 + 7), (1, z2 + 8)], "stone", 14)
    wet = Mat("water", "matte", gain=1.7, thin=1.6, edge=False)
    for r, a0, z, drop, n, q in ((29, 0, z1, 12.6, 18, k + .18), (15.6, .2, z2, z1 + 1, 10, .8)):
        for i in range(n):
            a = a0 + i / n * math.tau
            if math.sin(a) > .5:
                continue
            tube([(x + (r + 3 * t) * math.cos(a), y + (r + 3 * t) * .8 * math.sin(a), z - (z - drop) * t * t) for t in (0, .3, .6, .85, 1)], [.7, .6, .6, .5, .9], wet, 6)
    for i in range(7):
        a = i / 7 * math.tau
        tube([(x + 5.4 * t * math.cos(a), y + 5 * t * math.sin(a), z2 + 8 + (h - z2 - 8 - y * .5) * (1 - (2 * t - .7) ** 2 * 1.4)) for t in (0, .15, .35, .6, .85)], .55, wet, 6)


@prop("ahwahnee/garden_urn_a", ramp="red")
@prop("ahwahnee/garden_urn_b", ramp="purple", trail=True)
@prop("ahwahnee/seasons/garden_urn_a_winter", "ahwahnee/seasons/garden_urn_b_winter", ramp="", winter=True, fit=False)
def urn(w, h, ramp, trail=False, winter=False):
    x, y, r = w / 2, 10, w / 2 - 2
    z = h * .62
    box(x - 10, 1, 0, 20, 17, 4.6, "stone", .8)
    lathe(x, y, [(8, 4.6), (4.4, 7), (4.6, 9), (9.4, 13), (r * .86, z * .62), (r * .8, z * .84), (r, z * .93), (r, z), (r - 2, z)], "stone", 32)
    for i in range(9):
        a = i / 9 * math.tau
        rod((x + r * .56 * math.cos(a), y + r * .56 * math.sin(a), 14), (x + r * .88 * math.cos(a), y + r * .88 * math.sin(a), z * .62), .9, "stone", sides=6)
    if winter:                         # cut back, a heap of snow in the bowl
        ball((x, y - 1, z), (r - 1.6, 8, 5), Mat("snow", "paint", gain=1.25), 24)
        for dx, dz in ((-9, 9), (-4, 12), (1, 10), (5, 13), (10, 8)):
            rod((x + dx * .7, y - 6, z + 1), (x + dx, y - 6, z + dz), .7, Mat("darkwood", "matte", thin=1.5), sides=5)
        return
    for i, (dx, dz) in enumerate(((-9, 3), (9, 3), (0, 8), (-5, 5), (5, 6), (0, 2))):
        bush((x + dx, y - 1, z + dz), (6.6, 6, 6), i, 34)
    for i in range(8):
        bloom(x - 11 + 22 * rnd(i, 1), y - 7.4, z + 2 + 11 * rnd(i, 2), 2.7, ramp)
    if trail:
        for dx, n in ((-11, 9), (7, 13), (12, 7)):
            for q in range(n):
                with at(x + dx + math.sin(q), y - 9.6, z - q * 1.8, (60, 20 * (-1) ** q, 0)):
                    slab([(-1.5, 0), (0, -1), (1.5, 0), (0, 1)], 0, .5, Mat("leaf", "leaf", gain=1.2), 0)


@prop("ahwahnee/gate_post_a", lit=True)
@prop("ahwahnee/gate_post_b", lit=False)
def gate_post(w, h, lit):
    d = 14
    b = h - 26
    box(0, -1, 0, w, d + 2, 6, "stone", 1)
    stones(1.4, 6, w - 2.8, b - 8, 0, d, 9.5)
    box(0, -1, b - 2.4, w, d + 2, 4, Mat("stone", gain=1.15), 1)
    x, y, z = w / 2, d / 2, b + 1.6
    m = Mat("iron", "metal", gain=.75)
    box(x - 6.6, y - 4.6, z, 13.2, 10, 2, m, .4)
    box(x - 5, y - 3.4, z + 2, 10, 8, 9.4, Mat("glow", light=.55) if lit else Mat("glass", gain=.5), 0)
    if lit:
        ball((x, y - 3.8, z + 6), (2.4, .6, 3), Mat("glow", light=1, edge=False))
    for a in (-5.4, 0, 5.4):
        box(x + a - .7, y - 4.2, z + 2, 1.4, 1.4, 9.4, m, .1)
    box(x - 7.6, y - 5.6, z + 11.2, 15.2, 12, 1.8, m, .5)
    lathe(x, y, [(8.4, z + 12.8), (1.4, z + 15.4), (.3, z + 16.6)], m, 4, a0=45, a1=405, smooth=False)


@prop("tioga/gate_pier")
def gate_pier(w, h):
    d = 12
    stones(.6, 0, w - 1.2, h - d / 2 - 4, 0, d, 11)
    box(0, -.8, h - d / 2 - 4.4, w, d + 1.6, 4, Mat("stone", gain=1.1), 1.1)
    for i in range(9):
        x = 1 + i * (w - 2) / 8
        for s in (-1, 0, 1):
            rod((x, -1.6, 0), (x + s * 1.6, -2, 3 + 2 * rnd(i, s)), .5, Mat("leaf", "matte", gain=1.1, thin=1.4), r2=.2, sides=5)


# ---------------------------------------------------------------- water and Camp Curry
@prop("tuolumne/glen_aulin_water_tap")
def water_tap(w, h):
    for i, x in enumerate((4, 11, 18)):
        rock((x, 5 + (i == 1) * -2, 2.4), (5, 4.4, 3), "stone", i)
    post(7, 5, 0, 4, h - 4)
    m = Mat("brass", "metal")
    rod((7, 1, h - 12), (17, 1, h - 12), 1.3, m)
    tube([(17, 1, h - 12), (18.4, 1, h - 13), (18.4, 1, h - 16)], 1.3, m, 8)
    rod((13, 1, h - 11), (13, 1, h - 7), .8, m)
    rod((10.4, 1, h - 6.6), (15.6, 1, h - 6.6), 1, "blue")
    rod((18.4, 1, h - 16), (18.4, 1, 4), .75, Mat("water", "matte", gain=1.6, edge=False), sides=6)


@prop("tuolumne/sunrise_spring_box")
def spring_box(w, h):
    d = 12
    b = h - d / 2 - 3
    stones(0, 0, w - 9, b, 0, d, 7.5)
    for k in range(3):
        plank(-.6, -1 + k * 4.7, b, w - 7.8, 4.4, 2.6, "oldwood")
    rod((w * .3, 1, b + 3), (w * .48, 1, b + 3), .8, "iron")
    m = Mat("iron", "metal")
    tube([(w - 11, 4, b * .6), (w - 5, 4, b * .6), (w - 4, 4, b * .5)], 1.5, m, 8)
    rod((w - 4, 4, b * .52), (w - 4, 4, 2), 1, Mat("water", "matte", gain=1.5, edge=False), sides=8)
    lathe(w - 5, 4, [(5, 0), (5, .8), (.1, .9)], "water", 20)
    for i in range(6):
        a = i / 6 * math.tau
        rock((w - 5 + 4.6 * math.cos(a), 4 + 4.6 * math.sin(a), 1), 1.8, "stone", i)


@prop("curry/fountain")
def drinking_fountain(w, h):
    x, y = w / 2 - 2, 7
    z = h - 13
    box(x - 9, 0, 0, 18, 14, 3, "stone", .8)
    box(x - 7, 1.4, 3, 14, 11, z - 6, Mat("stone", gain=1.0, scale=1.6), 1.2)
    lathe(x, y, [(7, z - 4), (11, z - 1.4), (11.4, z), (9.6, z), (9, z - 1)], "stone", 28, .8)
    lathe(x, y, [(9.6, z - .9), (.1, z - .9)], "water", 28, .8)
    rod((x - 1, y + 3, z - 1), (x - 1, y + 3, z + 3.6), 1.3, "steel")
    tube([(x - 1, y + 3, z + 3), (x + 1, y + 1, z + 7), (x + 3, y - 1, z + 4), (x + 4, y - 2, z)], .7, Mat("water", "matte", gain=1.7, thin=1.6, edge=False), 6)
    box(x + 7, 4, z - 9, 6.4, 4, 3.6, "steel", .7)


@prop("curry/firefall_board", fit=False)
def firefall_board(w, h):
    """The evening's Firefall, painted on a board."""
    from draw import noise  # noqa: PLC0415
    for x in (12, w - 12):
        post(x, 5, 0, 3.8, h * .4, "wood:z", False)
    b = h - 14
    box(2, 1, h - b, w - 4, 2, b - 1.4, Mat("blue", gain=.5), 0)
    for zz in (h - b - .4, h - 4.6):
        plank(0, 0, zz, w, 3, 3.4)
    for x in (0, w - 3.6):
        box(x, .1, h - b + 2, 3.6, 3, b - 6, "wood:z", .5)

    def art(cv):
        ix, iy, iw, ih = 3, 4, w - 6, b - 7
        cv.rect(ix, iy, iw, ih, "blue0")
        cv.rect(ix, iy + ih // 2, iw, ih // 3, "blue1")
        for i in range(16):
            cv.px(ix + int(noise(i, 1, cv.seed) * iw), iy + int(noise(i, 2, cv.seed) * ih * .4), "white5" if i % 3 else "white3")
        cv.poly([(ix, iy + 13), (ix + 9, iy + 9), (ix + 16, iy + 8), (ix + 30, iy + 11), (ix + 34, iy + ih - 1), (ix, iy + ih - 1)], "iron1")
        cv.poly([(ix, iy + 13), (ix + 9, iy + 9), (ix + 12, iy + 22), (ix + 6, iy + ih - 1), (ix, iy + ih - 1)], "iron0")
        cv.line(ix + 9, iy + 9, ix + 30, iy + 11, "iron2")
        cv.poly([(ix + iw - 1, iy + 15), (ix + iw - 13, iy + 20), (ix + iw - 8, iy + ih - 1), (ix + iw - 1, iy + ih - 1)], "char1")
        for yy in range(iy + 11, iy + ih - 3):
            t = (yy - iy - 11) / max(1, ih - 14)
            half = 1 + int(t * 4)
            fx = ix + 31 + int(t * 3)
            cv.hl(fx - half, yy, half * 2 + 1, "fire1")
            cv.hl(fx - half // 2, yy, half + 1, "fire3")
            cv.px(fx - (yy % 3 == 0), yy, "fire5")
        cv.ellipse(ix + 34, iy + ih - 3, 9, 3, "fire2")
        cv.ellipse(ix + 34, iy + ih - 3, 6, 1.6, "fire4")
        for i, xx in enumerate(range(ix + 1, ix + iw - 6, 6)):
            cv.poly([(xx, iy + ih - 1), (xx + 3, iy + ih - 7 - i % 3), (xx + 6, iy + ih - 1)], "green0")
    after(art)


def bench_low(x, y, w):
    for q in (x + 3, x + w - 7):
        box(q, y, 0, 4, 9, 7, "darkwood", .4)
    for k in range(2):
        plank(x, y - 1 + k * 5, 7, w, 4.6, 2.2)


@prop("curry/ice_rink", whole=True, view={"outline": False})
def ice_rink(w, h):
    d = h * 2
    slab([(-9, -9), (w + 9, -9), (w + 9, d + 20), (-9, d + 20)], -1, 1, Mat("white", "paint", gain=1.35, scale=.5), 0)
    a, b, c, e = 6, w - 6, 48, d - 14
    slab([(a, c), (b, c), (b, e), (a, e)], 0, .4, Mat("water", "paint", gain=1.25), 0)
    def marks(cv):                      # what blades leave
        for i in range(40):
            x, y = 16 + int(rnd(i, 1) * (w - 50)), int(h - e / 2 + 6 + rnd(i, 2) * ((e - c) / 2 - 22))
            L = 6 + int(9 * rnd(i, 4))
            t = "white5" if i % 3 else "water4"
            cv.hl(x, y, L, t)
            cv.hl(x + L, y + (1 if i % 2 else -1), 3 + i % 4, t)
    after(marks)
    for y in (c, e - 4):
        n = 9
        for k in range(n):
            plank(a + (b - a) * k / n, y, 0, (b - a) / n - .5, 4, 6)
    for x in (a, b - 5):
        for k in range(6):
            box(x, c + 4 + (e - c - 8) * k / 6, 0, 5, (e - c - 8) / 6 - .6, 6, "wood:y")
    bench_low(12, 12, 30)
    x, y = w - 22, 22
    lathe(x, y, [(7, 0), (7.4, 1), (7.4, 17), (6.4, 17), (6.2, 13)], Mat("iron", "rusty", gain=.9, spots=("rust", .3, 4)), 24)
    lathe(x, y, [(6.4, 14), (.1, 14)], Mat("ember", light=.5), 20)
    from camp import flames  # noqa: PLC0415
    with at(0, 0, 14):
        flames(x, y, 16, 5, 1)


@prop("curry/pool", whole=True, view={"outline": False})
def pool(w, h):
    d = h * 2
    for j in range(8):
        for i in range(9):
            x, y = i * 24 - 12 * (j % 2) - 6, j * d / 8
            box(x + .5, y + .7, -2, 23, d / 8 - 1.4, 2, Mat("stone", gain=1.12 + .16 * rnd(i, j)), .5)
    slab([(-9, -9), (w + 9, -9), (w + 9, d + 9), (-9, d + 9)], -3, 1.4, Mat("stone", gain=.6), 0)
    a, b, c, e = 12, w - 12, 50, d - 18
    for x, y, q, r in ((a, c, b - a, 6), (a, e - 6, b - a, 6), (a, c, 6, e - c), (b - 6, c, 6, e - c)):
        box(x, y, 0, q, r, 2, Mat("white", gain=1.15), .6)
    slab([(a + 5, c + 5), (b - 5, c + 5), (b - 5, e - 5), (a + 5, e - 5)], .2, .3, Mat("blue", "paint", gain=1.0, scale=.6), 0)
    box(a + 5, e - 11, .4, b - a - 10, 5, .3, Mat("blue", gain=.5), 0)
    def light(cv):                      # light on the water
        for i in range(44):
            x, y = a + 10 + int(rnd(i, 1) * (b - a - 34)), int(h - e / 2 + 9 + rnd(i, 2) * ((e - c) / 2 - 20))
            cv.hl(x, y, 4 + i % 4, "blue4")
            cv.hl(x + 2, y + 1, 4 + i % 3, "blue3")
            if i % 4 == 0:
                cv.hl(x + 1, y - 1, 3, "white5")
    after(light)
    for x in (b - 26, b - 17):
        tube([(x, e - 12, 1), (x, e - 8, 9), (x, e - 1, 11), (x, e + 3, 8), (x, e + 3, 0)], .8, Mat("steel", gain=1.3, thin=1.5), 8)
    for i, (x, r) in enumerate(((22, "red"), (54, "gold"))):
        box(x, 18, 0, 24, 17, 1.2, Mat(r, "cloth"), .4)
        box(x + 14, 18.4, .6, 9, 16, 1.4, Mat("white", "cloth"), .4)
    lathe(w - 20, 14, [(1.3, 0), (1.3, 14)], "wood:z", 12)
    lathe(w - 20, 14, [(8.6, 14), (9, 15), (.4, 17)], Mat("gold", "matte"), 28)


# ---------------------------------------------------------------- festival
@prop("high_sierra/festival/costume_trunk")
def trunk(w, h):
    d = 12
    b = h * .56
    box(0, 0, 0, w, d, b, Mat("red", "matte", gain=.9), .8)
    box(1.6, 1.6, b - .5, w - 3.2, d - 3.2, .8, "char", 0)
    with at(0, d, b, (-14, 0, 0)):
        box(0, 0, 0, w, 2.4, h - b - 6, Mat("red", "matte"), 1)
        for x in (0, w - 3):
            box(x, -.6, 0, 3, 3.4, h - b - 5.6, "brass", .3)
    for x in (0, w - 3):
        box(x, -.8, 0, 3, d + 1, b + .4, "brass", .3)
    box(w / 2 - 2.6, -1.4, b * .5, 5.2, 1.6, 5, "brass", .4)
    for i, (x, c) in enumerate(((w * .3, "purple"), (w * .5, "teal"), (w * .7, "pink"))):
        sheet(lambda u, v, x=x, i=i: (x - 4 + 8 * u + math.sin(v * 4 + i), 6 - 8 * v + math.sin(u * 7 + i), b + 1.5 + 3 * math.sin(v * 2.6) - 7 * max(0, v - .6) * (1 + .5 * i)), 10, 14, Mat(c, "cloth"), .6)


@prop("high_sierra/festival/scope_tripod")
def scope(w, h):
    x, y, z = w * .55, 8, h * .56
    for dx, dy in ((-10, -5), (10, -5), (1, 9)):
        rod((x, y, z), (x + dx, y + dy, 0), 1.3, "wood:z")
    ball((x, y, z + 1), 3, "iron", 12)
    a, b = Vector((2, y - 1, h * .62)), Vector((w - 6, y - 1, h - 9))
    m = Mat("olive", "metal", gain=.95)
    p = lambda t: a + (b - a) * t  # noqa: E731
    rod(p(0), p(.12), 2.4, "iron")
    rod(p(.1), p(.5), 3.4, m)
    rod(p(.48), p(.86), 4.6, m)
    rod(p(.84), p(1), 5.6, Mat("iron", "metal", gain=.8))
    rod(p(.58), p(.66), 5.0, "brass")
    box(0, 0, 0, 13, 9, 8, Mat("gold", "matte"), .6)


@prop("high_sierra/festival/space_rocket")
def rocket(w, h):
    x, y = w / 2, 10
    r = w * .27
    m = Mat("gold", "metal", gain=1.05)
    for a in (-90, 30, 150, 0, 180):
        with at(x, y, 0, (0, 0, a)):
            plate([(r * .7, h * .32), (r * 1.0, h * .3), (w / 2, h * .04), (w / 2, 0), (r * .7, h * .06)], -.9, 1.8, Mat("orange", "metal"), .4)
    lathe(x, y, [(r * .6, 0), (r * .7, h * .06)], "iron", 24)
    lathe(x, y, [(r * .8, h * .05), (r, h * .12), (r, h * .7)], m, 28)
    for z in (.12, .38, .69):
        lathe(x, y, [(r * 1.05, h * z), (r * 1.05, h * z + 1.6)], Mat("brass", gain=1.2), 28)
    lathe(x, y, [(r, h * .7), (r * .8, h * .79), (r * .42, h * .88), (.4, h * .96)], Mat("steel", "metal", gain=1.1), 28)
    lathe_window(x, y - r, h * .59, 5.2)
    for k in range(3):
        box(x - 5, y - r - .6, h * (.45 - k * .035), 10, 2, 1.6, "red", .2)


def lathe_window(x, y, z, r):
    ob = tube([(x + r * math.cos(a / 24 * math.tau), y - .4, z + r * math.sin(a / 24 * math.tau)) for a in range(24)], 1.2, "steel", 8, close=True)
    plate([(x + r * math.cos(a / 24 * math.tau), z + r * math.sin(a / 24 * math.tau)) for a in range(24)], y - .3, 1, Mat("glass", gain=1.6), 0)
    ball((x - r * .35, y - .8, z + r * .35), (1.6, .5, 1.3), Mat("glass", gain=3, edge=False), 8)
    return ob


@prop("high_sierra/festival/prom_banner", fit=False)
def prom_banner(w, h):
    from signs import text, width  # noqa: PLC0415
    for x in (4, w - 4):
        post(x, 4, 0, 3.4, h - 3)
    for z in (h - 9, h - 35):
        for a, b in ((7, 13), (w - 7, w - 13)):
            rod((a, 2, z), (b, 1, z), .4, Mat("canvas", thin=1.8), sides=5)
    sheet(lambda u, v: (12 + (w - 24) * u, 1.6 + .7 * math.sin(u * 15) * v, h - 6.5 - 31 * v - .8 * math.sin(u * math.pi)), 40, 10, Mat("white", "cloth", gain=1.15), .5)
    for i, x in enumerate(range(17, w - 16, 13)):
        rod((x, 1, h - 41), (x, 1, h - 37), .4, Mat("canvas", thin=1.8), sides=5)
        plate([(x, h - 40), (x + 3.4, h - 44), (x, h - 48), (x - 3.4, h - 44)], .6, 1, ("gold", "pink", "teal")[i % 3], .3)

    def words(cv):
        total = width("SUNRISE", True) + 8 + width("PROM", True)
        a = w // 2 - total // 2
        for t, ramp in (("SUNRISE", "pink"), ("PROM", "blue")):
            q = width(t, True)
            text(cv, t, a + q // 2, 19, rgba(ramp, 3), bold=True, shadow=rgba(ramp, 1))
            a += q + 8
    after(words)


# High Camp Christmas (Summer 19): nobody cuts a tree in a wilderness, so the
# crews hang green army blankets on a tent pole.
@prop("high_sierra/festival/christmas_tree")
def christmas_tree(w, h):
    x, y = w / 2, 16
    lathe(x, y, [(9, 0), (9.6, 1.5), (8.6, 8), (0.4, 8)], "wood", 20)
    post(x, y, 0, 1.7, h * .93, "oldwood:z")
    tiers = ((.09, .46, .46), (.33, .67, .35), (.56, .87, .24))
    for k, (lo, hi, r) in enumerate(tiers):
        r0 = w * r

        def skirt(u, v, lo=lo, hi=hi, r0=r0, k=k):
            a = u * math.tau
            fold = 1 + .09 * math.sin(a * 9 + k * 1.7) * (1 - v)
            q = r0 * (1 - v) ** .9 * fold + .8
            return x + q * math.cos(a), y + q * math.sin(a) * .8, h * (lo + (hi - lo) * v) + 1.6 * math.sin(a * 9 + k) * (1 - v)
        sheet(skirt, 90, 12, Mat("green", "cloth", gain=1.0), .8)
        n = (7, 5, 4)[k]
        for i in range(n):          # tin-lid and painted baubles along each hem
            a = -math.pi * (i + .5) / n
            q = r0 * .84
            ball((x + q * math.cos(a), y + q * math.sin(a) * .8 - 1.6, h * (lo + (hi - lo) * .2)), 2.5,
                 Mat(("red", "gold", "blue", "white", "pink")[(i * 2 + k) % 5], "metal", gain=1.25), 12)
        # popcorn on a string, looped across the front
        for i in range(13):
            t = i / 12
            a = -math.pi * (.06 + .88 * t)
            q = r0 * .74
            ball((x + q * math.cos(a), y + q * math.sin(a) * .8 - 1.4, h * (lo + (hi - lo) * (.56 - .09 * math.sin(t * math.pi)))), 1.05,
                 Mat("white", "matte", gain=1.3, edge=False), 8)
    star = []
    for i in range(10):
        a, r = math.pi / 2 + i * math.pi / 5, (7.4 if i % 2 == 0 else 3.2)
        star.append((x + r * math.cos(a), h * .915 + r * math.sin(a)))
    plate(star, y - 1.5, 1.6, Mat("steel", "metal", gain=1.3), .3)


@prop("high_sierra/festival/christmas_presents")
def christmas_presents(w, h):
    def parcel(px, py, pw, pd, ph, wrap, ribbon, turn=0):
        with at(px, py, 0, (0, 0, turn)):
            box(-pw / 2, -pd / 2, 0, pw, pd, ph, Mat(wrap, "cloth", gain=1.1), .5)
            box(-1.1, -pd / 2 - .35, -.1, 2.2, pd + .7, ph + .5, Mat(ribbon, "cloth", gain=1.2), .2)
            for s in (-1, 1):
                ball((s * 2.5, 0, ph + 1.6), (2.4, 1.4, 1.5), Mat(ribbon, "cloth", gain=1.25), 10)
    parcel(13, 12, 17, 11, 11, "red", "white", 6)
    parcel(32, 16, 16, 11, 16, "blue", "gold", -5)
    parcel(52, 14, 19, 12, 9, "canvas", "red", 4)
    parcel(67, 9, 12, 9, 12, "gold", "red", -8)
    parcel(24, 4, 12, 8, 7, "canvas", "green", 10)
    parcel(42, 4, 13, 8, 6, "pink", "white", -6)


@prop("high_sierra/festival/christmas_socks", fit=False)
def christmas_socks(w, h):
    for x in (3, w - 3):
        post(x, 3, 0, 1.9, h - 3)

    def line(t):
        return 3 + (w - 6) * t, h - 6 - 6 * math.sin(t * math.pi)
    tube([(line(i / 24)[0], 3, line(i / 24)[1]) for i in range(25)], .5, Mat("canvas", thin=1.8), 5)
    ramps = ("red", "stone", "green", "white", "blue", "red", "orange", "olive", "red")
    for i, ramp in enumerate(ramps):
        x, z = line((i + .7) / (len(ramps) + .4))
        m = Mat(ramp, "cloth", gain=1.15)
        d = 1 if i % 2 else -1
        leg = [(x - 2.9, z), (x + 2.9, z), (x + 2.9, z - 9), (x + 2.9 + (3.6 if d > 0 else 0), z - 11.5), (x + 2.9 + (3.6 if d > 0 else 0), z - 15),
               (x - 2.9 - (3.6 if d < 0 else 0), z - 15), (x - 2.9 - (3.6 if d < 0 else 0), z - 11.5), (x - 2.9, z - 9)]
        plate(leg, 1.4, 2.2, m, .7)
        plate([(x - 3.3, z + .8), (x + 3.3, z + .8), (x + 3.3, z - 2.6), (x - 3.3, z - 2.6)], .9, 3, Mat("white" if ramp != "white" else "red", "cloth", gain=1.2), .4)


# ---------------------------------------------------------------- stones and stumps
@prop("buildings/headstone_0", "buildings/headstone_1", "buildings/headstone_2")
def headstone(w, h):
    r = w / 2 - 1.4
    arch = [(1.4, 0), (w - 1.4, 0), (w - 1.4, h * .62)] + [(w / 2 + r * math.cos(a / 10 * math.pi), h * .62 + (h * .34) * math.sin(a / 10 * math.pi)) for a in range(1, 10)] + [(1.4, h * .62)]
    with at(0, 3, 0, (-4, (rnd(1) - .5) * 7, 0)):
        plate(arch, 0, 4, Mat("stone", spots=("leaf", .06, 3)), .9)
    grass(w, 5)
    after(lambda cv: [cv.under(int(w * .32) + k, int(h * f), -2) for f in (.42, .56, .7) for k in range(int(w * .36))])


def grass(w, n, y=1.4):
    for i in range(n):
        x = 1 + (w - 2) * i / max(1, n - 1)
        for s in (-1, 0, 1):
            rod((x, y, 0), (x + s * 1.6, y - .6, 3 + 2 * rnd(i, s + 2)), .55, Mat("leaf", "matte", gain=1.1, thin=1.4), r2=.2, sides=5)


@prop("buildings/headstone_clark", fit=False)
def clark(w, h):
    from signs import text  # noqa: PLC0415
    rock((w / 2, 7, h * .5), (w / 2 - .4, 7, h * .47), "stone", 3, .1)
    grass(w - 8, 8, -.6)
    after(lambda cv: text(cv, "CLARK", w // 2, h // 2 - 3, "stone0", bold=True, shadow="stone5"))


@prop("buildings/crow_cairn")
def cairn(w, h):
    z = 0
    for i, (r, t) in enumerate(((.5, .2), (.44, .17), (.36, .15), (.31, .14), (.22, .12), (.17, .11), (.12, .13))):
        q = h * t * 1.12
        rock((w / 2 + (rnd(i, 1) - .5) * 4, 8 + (rnd(i, 2) - .5) * 2, z + q * .5), (w * r, w * r * .8, q * .58), "stone", i, .16, flat=0)
        z += q * .84


@prop("ahwahnee/log_stump", "curry/stump")
def stump(w, h):
    x, r = w / 2, w * .42
    y = r
    top = h - r * 1.0
    n = 30
    prof = []
    for z, k in ((0, 1.16), (top * .12, 1.06), (top * .3, 1), (top, .97)):
        prof.append((z, k))
    v = [(x + r * k * (1 + .045 * math.sin(a * 7) + .03 * math.sin(a * 13) + (k - 1) * .8 * math.sin(a * 5)) * math.cos(a), y + r * k * (1 + .05 * math.sin(a * 7)) * math.sin(a), z)
         for z, k in prof for a in (i / n * math.tau for i in range(n))]
    f = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(3) for i in range(n)]
    import studio  # noqa: PLC0415
    studio._object(v, f, "bark:z", smooth=True)
    for k in range(9):              # growth rings, light and dark
        q = r * .9 * (1 - k / 9)
        lathe(x + k * .15, y, [(q, top - .4 + k * .06), (q, top + .2 + k * .06), (.1, top + .2 + k * .06)], "cut" if k % 2 == 0 else Mat("cut", gain=.72), 30)
    for i in range(5):
        ball((3 + i * 2.4, 1 + abs(2 - i) * .5, 1.6 + 2 * rnd(i)), (2.4, 1.6, 1.8), Mat("leaf", "leaf", gain=1.1), 8)
