"""The park's parked cars, nose in, seen from above and behind. Real bodies:
fenders, a greenhouse of glass under a painted roof, wheels, lamps, loads."""
from __future__ import annotations

from kit import prop
from studio import *  # noqa: F403

VIEW = {"depth": 0.74, "crease": 3.4}


def paint_(ramp, gain=1.0):
    return Mat(ramp, "paint", gain=gain, scale=.4)


def wheel_pair(cx, y, hw, r=8.4, wide=7, m="rubber"):
    for s in (-1, 1):
        a, b = cx + s * hw, cx + s * (hw - wide)
        rod((a, y, r), (b, y, r), r, m, sides=22)
        for k in range(14):             # tread
            t = k / 14 * math.tau
            rod((a, y + r * math.cos(t), r + r * math.sin(t)), (b, y + r * math.cos(t), r + r * math.sin(t)), .55, Mat("rubber", gain=1.5), sides=5)


def quad(p, u0, v0, u1, v1, lean, mat, lift):
    """A streak on a glass whose corners are p (low left, low right, top right, top left)."""
    a, b, c, d = (Vector(q) for q in p)
    n = (b - a).cross(d - a).normalized() * lift

    def at_(u, v):
        return (a + (b - a) * u) * (1 - v) + (d + (c - d) * u) * v + n
    import studio  # noqa: PLC0415
    studio._object([at_(u0, v0), at_(u1, v0), at_(u1 + lean, v1), at_(u0 + lean, v1)], [(0, 1, 2, 3)], mat)


def greenhouse(cx, ys, hb, ht, zb, zr, P, mid=(), roof=True, crown=1.2):
    """Glass between belt and roof: ys = foot of the back glass, back of the
    roof, front of the roof, foot of the windshield."""
    import studio  # noqa: PLC0415
    y0, y1, y2, y3 = ys
    g = Mat("glass", "paint", gain=.62, scale=.3)
    v = [(cx - hb, y0, zb), (cx + hb, y0, zb), (cx + hb, y3, zb), (cx - hb, y3, zb),
         (cx - ht, y1, zr), (cx + ht, y1, zr), (cx + ht, y2, zr), (cx - ht, y2, zr)]
    studio._solid(v, [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7), (3, 2, 1, 0)], g, 0)
    for i in range(4):
        rod(v[i], v[i + 4], 1.1, P, sides=8)
    for t in mid:                       # door pillars
        for s in (-1, 1):
            y = y1 + (y2 - y1) * t
            rod((cx + s * hb, y, zb), (cx + s * ht, y, zr), 1.0, P, sides=8)
    glint = Mat("glass", "light", light=.9, edge=False)
    back = [v[0], v[1], v[5], v[4]]
    quad(back, .16, .12, .23, .9, .1, glint, .3)
    quad(back, .3, .12, .33, .9, .1, glint, .3)
    front = [v[7], v[6], v[2], v[3]]
    quad(front, .2, .1, .3, .9, .1, glint, .3)
    if roof:
        loft([(y1 - 1.5, ht - 1.5, zr - 1.5, zr + .3), (y1 + 1, ht + .6, zr - 1.5, zr + 1), (y2 - 1, ht + .6, zr - 1.5, zr + 1),
              (y2 + 1.5, ht - 1.5, zr - 1.5, zr + .3)], P, r=2.6, crown=crown, cx=cx)


def lamps(cx, hw, L, z, r=2.8):
    for s in (-1, 1):
        ball((cx + s * (hw - 6), L - 4.4, z - 1), (r * 1.25, 1.8, r), "steel", 14)
        ball((cx + s * (hw - 6), L - 4.6, z - .2), (r, 1.7, r * .8), Mat("glow", light=.8), 14)


def tail(cx, hw, z0, zb, P, tall=False, plate=True):
    """Lamps, plate and bumper."""
    for s in (-1, 1):
        w, h = (4.4, 7) if tall else (8, 4.4)
        x = cx + s * (hw - 2 - w / 2)
        box(x - w / 2 - .6, -1.0, zb - h - 3.6, w + 1.2, 2, h + 1.2, "char", .4)
        box(x - w / 2, -1.5, zb - h - 3, w, 2, h, Mat("tail", "matte", gain=1.4), .8)
    if plate:
        box(cx - 6.4, -1.1, z0 + 4.4, 12.8, 2, 6.4, "white", .4)
        for k in range(4):
            box(cx - 4.2 + k * 2.4, -1.5, z0 + 5.8, 1, 1, 3.2, Mat("blue", "matte", gain=.8, thin=1.3, edge=False), 0)
    loft([(-3, hw - 2, z0, z0 + 3.6), (-2, hw + .4, z0, z0 + 3.8), (3, hw + .6, z0, z0 + 3.8)], Mat("steel", "metal", gain=1.0), r=1.2, crown=0, cx=cx)


def body(cx, hw, L, zb, zh, P, z0=5, nose=6, tail_=.95):
    st = [(0, hw * tail_, z0, zb - 1.6), (2.4, hw - .4, z0, zb), (L * .3, hw, z0, zb), (L * .62, hw, z0, zb),
          (L * .72, hw, z0, zh + .6), (L - nose, hw - .8, z0, zh), (L - 2, hw - nose * .5, z0, zh - 2), (L, hw - nose, z0 + 1, zh - 5)]
    loft(st, P, r=3.6, crown=.8, cx=cx)


def seams(cx, hw, a, b, z, ramp, ribs=0):
    """The shut lines of a hood or a deck."""
    m = Mat(ramp, "paint", gain=.42, edge=False, thin=1.2)
    for s in (-1, 1):
        rod((cx + s * (hw - 5), a, z), (cx + s * (hw - 7), b, z - .8), .6, m, sides=6)
    rod((cx - hw + 5, a, z), (cx + hw - 5, a, z), .6, m, sides=6)
    for k in range(ribs):
        x = cx + (k - (ribs - 1) / 2) * 4.4
        rod((x, a + 5, z + .4), (x, b - 4, z), .55, m, sides=6)


def mirrors(cx, hw, y, z, P):
    for s in (-1, 1):
        rod((cx + s * (hw - 2), y, z), (cx + s * (hw + 1.6), y, z + 1.6), .7, "char", sides=6)
        ball((cx + s * (hw + 1.8), y, z + 2), (2.3, 1.7, 1.8), P, 12)


def rails(cx, hw, a, b, z):
    for s in (-1, 1):
        rod((cx + s * hw, a, z), (cx + s * hw, b, z), .8, Mat("steel", "metal"), sides=8)


def bars(cx, hw, z, *ys):
    for y in ys:
        rod((cx - hw, y, z), (cx + hw, y, z), .9, Mat("iron", "metal"), sides=8)


# ---------------------------------------------------------------- loads
def roof_bike(cx, a, b, z):
    m = (a + b) / 2
    for y in (a + 6, b - 6):
        tube([(cx, y + 6.4 * math.cos(k / 20 * math.tau), z + 7.4 + 6.4 * math.sin(k / 20 * math.tau)) for k in range(20)], 1.0, Mat("rubber", gain=.8), 8, close=True)
        rod((cx - 1.8, y, z + 7.4), (cx + 1.8, y, z + 7.4), 1.2, "steel", sides=8)
    R = Mat("red", "paint", gain=1.2)
    s, h, k = (cx, a + 10, z + 15), (cx, b - 9, z + 15.4), (cx, m - 2, z + 7)
    for p, q in (((cx, a + 6, z + 7.4), s), (s, h), (k, s), (k, h), (h, (cx, b - 6, z + 7.4)), ((cx, a + 6, z + 7.4), k)):
        rod(p, q, 1.0, R, sides=8)
    ball((cx, a + 9.6, z + 17), (2, 3.4, 1), "char", 10)
    rod((cx - 6, b - 9, z + 17), (cx + 6, b - 9, z + 17), .9, "iron", sides=8)


def pack(x, y, z, w, d, h, ramp, strap=True):
    loft([(y, w / 2 - 1, z, z + h - 1), (y + 1.5, w / 2, z, z + h), (y + d - 1.5, w / 2, z, z + h), (y + d, w / 2 - 1, z, z + h - 1)], Mat(ramp, "cloth"), r=2.4, crown=.6, cx=x + w / 2)
    if strap:
        for t in (.28, .72):
            box(x + w * t - .7, y - .3, z, 1.4, d + .6, h + .9, Mat(ramp, "cloth", gain=.45), .2)


def suitcase(x, y, z, w, d, h, ramp):
    box(x, y, z, w, d, h, Mat(ramp, "matte", gain=1.05), 1)
    for t in (.24, .7):
        box(x + w * t, y - .4, z, 1.6, d + .8, h + .5, Mat("darkwood", "matte", gain=.7), .2)


def coil(x, y, z, r, ramp="gold"):
    for k in range(3):
        tube([(x + (r - k * .5) * math.cos(a), y + (r - k * .5) * .8 * math.sin(a), z + k * 1.1) for a in (i / 18 * math.tau for i in range(18))], 1.0, Mat(ramp, "cloth"), 7, close=True)


def cooler(x, y, z, w=14, d=10, h=8):
    box(x, y, z, w, d, h, Mat("blue", "matte"), .9)
    box(x - .4, y - .4, z + h, w + .8, d + .8, 2.2, "white", .8)


def kayak_(cx, a, b, z, hw, P):
    n = 13
    st = []
    for i in range(n):
        t = i / (n - 1)
        k = max(.06, math.sin(t * math.pi) ** .75)
        st.append((a + (b - a) * t, hw * k, z + 3 * (1 - k), z + 3 + 4.4 * k))
    loft(st, P, r=5, crown=.8, cx=cx)
    m = (a + b) / 2
    ball((cx, m, z + 7.4), (hw * .6, 7, 1.4), Mat("char", gain=.7), 16)
    tube([(cx + hw * .62 * math.cos(k / 18 * math.tau), m + 7.2 * math.sin(k / 18 * math.tau), z + 8.2) for k in range(18)], .8, "rubber", 6, close=True)


# ---------------------------------------------------------------- bodies
def sedan(w, h, P, ramp, stripe=None, top=None):
    cx, hw, L = w / 2, w / 2 - 3, 92
    wheel_pair(cx, 18, hw + 1.4)
    wheel_pair(cx, L - 18, hw + 1.4)
    body(cx, hw, L, 18, 16.5, P)
    seams(cx, hw, 2.6, 15, 18.9, ramp)
    seams(cx, hw, 66, L - 5, 17.4, ramp)
    greenhouse(cx, (18, 30, 50, 63), hw - 3, hw - 7.4, 18, 30, P, mid=(.5,))
    mirrors(cx, hw, 60, 19, P)
    lamps(cx, hw, L, 14)
    tail(cx, hw, 4, 18, P)
    if stripe:
        c = Mat("white", "paint", edge=False)
        for x in (cx - 5, cx + 2):
            for a, b, z0, z1 in ((2, 17, 18.9, 18.9), (30, 50, 32.3, 32.3), (64, L - 3, 18, 16.4)):
                import studio  # noqa: PLC0415
                studio._object([(x, a, z0), (x + 3.2, a, z0), (x + 3.2, b, z1), (x, b, z1)], [(0, 1, 2, 3)], c)


def hatch(w, h, P, ramp, load="bike"):
    cx, hw, L = w / 2, w / 2 - 3, 84
    wheel_pair(cx, 16, hw + 1.4)
    wheel_pair(cx, L - 17, hw + 1.4)
    body(cx, hw, L, 18, 16, P, nose=8)
    seams(cx, hw, 60, L - 6, 17, ramp)
    greenhouse(cx, (3, 15, 46, 58), hw - 3, hw - 7, 18, 30, P, mid=(.5,))
    mirrors(cx, hw, 55, 19, P)
    lamps(cx, hw, L, 14, 3.4)
    tail(cx, hw, 4, 18, P, tall=True)
    if load == "bike":
        bars(cx, hw - 8, 33, 20, 42)
        roof_bike(cx, 13, 50, 33)
    else:
        pack(cx - 13, 24, 32, 26, 17, 7, "blue")
        coil(cx, 18, 33, 5)


def wagon(w, h, P, ramp, top="box", woody=False):
    cx, hw, L = w / 2, w / 2 - 3, 100
    wheel_pair(cx, 19, hw + 1.4)
    wheel_pair(cx, L - 19, hw + 1.4)
    body(cx, hw, L, 19, 17, P)
    seams(cx, hw, 73, L - 5, 18, ramp, ribs=3 if woody else 0)
    greenhouse(cx, (1.5, 9, 57, 70), hw - 3, hw - 7, 19, 31, P, mid=(.33, .7))
    mirrors(cx, hw, 67, 20, P)
    lamps(cx, hw, L, 15, 3.2 if woody else 2.8)
    tail(cx, hw, 4, 19, P, tall=True)
    if woody:                           # varnished ash along the flanks
        for s in (-1, 1):
            for k in range(4):
                box(cx + s * (hw - .8) - 1.3, 4 + k * 14, 8, 2.6, 13, 11.6, "wood:y", .4)
            box(cx + s * (hw - 1) - 1.8, 3, 18.4, 3.6, 57, 1.6, "cut:y", .4)
        box(cx - hw + 7, -.9, 11, hw * 2 - 14, 1.6, 6.4, "wood", .4)
    rails(cx, hw - 9, 12, 55, 33.6)
    if top == "box":
        n = [(14, .7, 0), (17, .95, 0), (34, 1, 0), (49, .9, 0), (53, .6, 0)]
        loft([(y, (hw - 11) * k, 34, 38 + 5 * k) for y, k, _ in n], Mat("iron", "paint", gain=.8), r=4, crown=1, cx=cx)
        box(cx - hw + 11.6, 33, 37.2, hw * 2 - 23.2, .8, .8, "char", 0)
    elif top == "luggage":
        suitcase(cx - 15, 36, 33, 16, 15, 7, "red")
        pack(cx + 3, 30, 33, 11, 21, 7, "green")
        suitcase(cx - 14, 20, 33, 14, 12, 6, "wood")
    elif top == "kayak":
        bars(cx, hw - 8, 33.6, 18, 48)
        kayak_(cx, 2, 72, 34, 7.4, Mat("orange", "paint", gain=1.0, scale=.4))


def suv(w, h, P, ramp, top="rails"):
    cx, hw, L = w / 2, w / 2 - 3, 94
    wheel_pair(cx, 17, hw + 1.6, 9.6, 8)
    wheel_pair(cx, L - 18, hw + 1.6, 9.6, 8)
    body(cx, hw, L, 22, 20, P, z0=7, nose=4)
    seams(cx, hw, 70, L - 4, 21, ramp, ribs=3)
    greenhouse(cx, (1.5, 6, 57, 68), hw - 3, hw - 6, 22, 35, P, mid=(.33, .68))
    mirrors(cx, hw, 65, 23, P)
    lamps(cx, hw, L, 17)
    tail(cx, hw, 6, 22, P, plate=top != "spare")
    rails(cx, hw - 8, 10, 54, 38)
    if top == "rails":
        box(cx - 11, 34, 36.4, 22, 13, .9, "char", .3)
        box(cx - 9.6, 35.4, 36.8, 19.2, 10.2, .9, Mat("glass", gain=.8), .2)
        for x in (cx - 5, cx - 1.6):
            rod((x, 36.4, 38), (x + 4, 44.6, 38), .6, Mat("glass", "light", light=.9, edge=False), sides=5)
    elif top == "tent":
        pack(cx - 16, 14, 37, 32, 38, 8, "canvas", strap=False)
        for t in (22, 33, 44):
            box(cx - 16.4, t, 37, 32.8, 1.6, 8.8, "darkwood", .2)
    else:
        spare(cx, 15)


def spare(cx, z, r=8.4):
    rod((cx, -1, z), (cx, -5.4, z), r, "rubber", sides=26)
    rod((cx, -5, z), (cx, -6, z), r * .55, Mat("steel", "metal"), sides=20)
    rod((cx, -5.6, z), (cx, -6.6, z), r * .2, "iron", sides=10)


def pickup(w, h, P, ramp, bed="gear"):
    cx, hw, L = w / 2, w / 2 - 3, 98
    wheel_pair(cx, 18, hw + 1.4, 9)
    wheel_pair(cx, L - 18, hw + 1.4, 9)
    loft([(42, hw, 6, 21), (66, hw, 6, 21), (72, hw, 6, 20), (L - 4, hw - .6, 6, 19), (L - 1, hw - 3, 6, 17), (L, hw - 5, 7, 14)], P, r=3, crown=.8, cx=cx)
    # the bed: floor, two walls, headboard and tailgate
    box(cx - hw + 2, 1, 6, hw * 2 - 4, 41, 3.4, Mat("iron", "metal", gain=.55), .2)
    for k in range(7):
        rod((cx - hw + 7 + k * (hw * 2 - 14) / 6, 3, 9.6), (cx - hw + 7 + k * (hw * 2 - 14) / 6, 40, 9.6), .7, Mat("iron", "metal", gain=.8), sides=6)
    for s in (-1, 1):
        box(cx + s * (hw - 2) - 2, 1, 6, 4, 41, 15, P, 1.2)
    box(cx - hw + 1, 39, 6, hw * 2 - 2, 3.4, 15, P, 1)
    box(cx - hw + .6, 0, 6, hw * 2 - 1.2, 3.2, 14, P, 1)
    seams(cx, hw, 74, L - 5, 20.6, ramp, ribs=3)
    greenhouse(cx, (43, 46, 59, 70), hw - 3, hw - 6, 21, 33, P)
    mirrors(cx, hw, 66, 22, P)
    lamps(cx, hw, L, 16)
    tail(cx, hw, 5, 20, P, tall=True)
    if bed == "shell":
        loft([(1, hw - 1, 20, 29), (4, hw - .4, 20, 31), (38, hw - .4, 20, 31), (42, hw - 1, 20, 30)], "white", r=3.4, crown=1, cx=cx)
        box(cx - hw + 7, .4, 22, hw * 2 - 14, 1.4, 6, Mat("glass", "paint", gain=.62), .3)
        box(cx - 7, 16, 31.4, 14, 11, 2, Mat("canvas", "paint"), .7)
    elif bed == "gear":
        cooler(cx - hw + 7, 26, 9.6)
        pack(cx + 3, 28, 9.6, 14, 9, 8, "green")
        coil(cx - 9, 15, 10.6, 5.4)
        suitcase(cx + 4, 9, 9.6, 13, 12, 8, "red")
    elif bed == "wood":
        for k in range(4):
            log((cx - 16 + (k % 2) * 2, 9 + k * 8.4, 13.6), (cx + 15 + (k % 2) * 2, 9 + k * 8.4, 13.6), 4)
        for k in range(3):
            log((cx - 15, 13 + k * 8.4, 19), (cx + 16, 13 + k * 8.4, 19), 3.7)
    elif bed == "hay":
        for k in range(2):
            y = 5 + k * 17
            box(cx - 16, y, 9.6, 32, 16, 12, "hay", 1)
            for t in (-7, 7):
                box(cx + t - .5, y - .4, 9.6, 1, 16.8, 12.5, Mat("wood", "matte", gain=.7), 0)


def beetle(w, h, P, ramp):
    cx, hw, L = w / 2, w / 2 - 2, 86
    wheel_pair(cx, 17, hw - 1, 9)
    wheel_pair(cx, L - 17, hw - 1, 9)
    for s in (-1, 1):                   # four round fenders, a running board between
        ball((cx + s * (hw - 7), 17, 9), (7.6, 15, 9.6), P, 26)
        ball((cx + s * (hw - 7), L - 17, 9), (7.4, 14, 9), P, 26)
        box(cx + s * (hw - 7) - 4, 28, 5, 8, 30, 2.4, "rubber", .4)
    b = hw - 9
    prof = ((1, .30, 9), (4, .62, 14), (10, .86, 20), (18, .97, 25), (26, 1, 27), (52, 1, 27), (60, .95, 23), (68, .84, 20), (76, .62, 16), (81, .36, 11))
    loft([(y, b * k + 2, 5, z) for y, k, z in prof], P, r=11, crown=1.6, n=9, cx=cx)
    greenhouse(cx, (19, 31, 46, 57), b - 2, b - 6.4, 25, 36, P, mid=(.45,), crown=2.6)
    m = Mat(ramp, "paint", gain=.36, edge=False)
    for k in range(4):                  # the engine's louvres
        rod((cx - 6, 8 + k * 2.6, 18.6 + k * 1.9), (cx + 6, 8 + k * 2.6, 18.6 + k * 1.9), .5, m, sides=5)
    rod((cx, 60, 25.6), (cx, 79, 16), .8, "steel", sides=6)
    for s in (-1, 1):
        ball((cx + s * (hw - 7), L - 9.4, 14.6), (3.8, 2.6, 3.6), "steel", 14)
        ball((cx + s * (hw - 7), L - 9.8, 15.6), (3, 2.4, 3), Mat("glow", light=.8), 14)
        ball((cx + s * (hw - 7), 2.6, 14), (2.4, 1.7, 3.6), Mat("tail", "matte", gain=1.4), 12)
    box(cx - 6, 0, 8, 12, 1.6, 5.6, "gold", .4)
    loft([(-3, hw - 4, 4, 7), (-1.6, hw - 1, 4, 7.4), (1, hw, 4, 7.4)], Mat("steel", "metal", gain=1.25), r=1.4, crown=0, cx=cx)


def van(w, h, P, ramp, top="surf"):
    """A forward-control bus: flat nose, long roof, paint below and cream above."""
    cx, hw, L = w / 2, w / 2 - 3, 118
    wheel_pair(cx, 24, hw + 1.4, 9)
    wheel_pair(cx, L - 22, hw + 1.4, 9)
    loft([(0, hw - 2, 5, 23), (3, hw, 5, 25), (L - 8, hw, 5, 25), (L - 2, hw - 3, 5, 24), (L, hw - 8, 6, 21)], P, r=4, crown=.6, cx=cx)
    greenhouse(cx, (.8, 4, L - 13, L - 4), hw - 1.4, hw - 5, 24, 39, "white", mid=(.2, .4, .6, .8), roof=False)
    loft([(1, hw - 7, 38, 40), (5, hw - 4, 38, 42), (L - 18, hw - 4, 38, 42), (L - 12, hw - 7, 38, 40)], "white", r=4, crown=1.4, cx=cx)
    rod((cx, L - 3.6, 25), (cx, L - 12, 39), 1.1, "white", sides=8)
    mirrors(cx, hw, L - 8, 26, P)
    lamps(cx, hw, L, 18, 3.6)
    tail(cx, hw, 4, 23, P, tall=True)
    if top == "surf":
        bars(cx, hw - 6, 44, 24, 84)
        st = []
        for i in range(15):
            t = i / 14
            k = max(.05, math.sin(math.pi * t ** .85) ** .6)
            st.append((10 + 88 * t, 8 * k, 45, 47.4))
        loft(st, Mat("gold", "paint", gain=1.05), r=1.2, crown=.5, cx=cx)
        box(cx - .8, 12, 47.6, 1.6, 84, .6, "red", 0)
    elif top == "rack":
        rails(cx, hw - 9, 9, 100, 45)
        bars(cx, hw - 9, 44.4, *range(10, 101, 13))
        pack(cx - 16, 68, 45, 19, 20, 8, "red")
        pack(cx + 6, 60, 45, 11, 26, 7, "blue")
        pack(cx - 15, 42, 45, 18, 16, 7, "canvas")
        coil(cx + 10, 44, 46, 6)
    else:                               # a roof that pops up to sleep under
        loft([(46, hw - 9, 42, 46), (49, hw - 7.4, 42, 48), (92, hw - 7.4, 42, 48), (96, hw - 9, 42, 46)], P, r=3, crown=1, cx=cx)
        box(cx - 12, 14, 42.6, 24, 22, 2.4, Mat("canvas", "paint"), .8)
        for k in range(6):
            box(cx - 9, 16.6 + k * 3.1, 45, 18, 1.2, .5, Mat("canvas", "matte", gain=.5), 0)


def camper(w, h, P, ramp):
    """A motorhome: a cream box with a cab under its bunk."""
    cx, hw, L = w / 2, w / 2 - 3, 116
    wheel_pair(cx, 24, hw + 1, 9)
    wheel_pair(cx, L - 16, hw - 1, 9)
    loft([(80, hw - 3, 5, 24), (L - 12, hw - 3, 5, 24), (L - 3, hw - 5, 5, 21), (L, hw - 9, 6, 17)], P, r=4, crown=1, cx=cx)
    greenhouse(cx, (84, 86, 92, L - 10), hw - 5, hw - 8, 24, 36, P)
    mirrors(cx, hw - 3, L - 13, 25, P)
    lamps(cx, hw - 2, L, 16)
    C = Mat("white", "paint", gain=1.0, scale=.3)
    loft([(0, hw - 1, 6, 41), (2, hw, 6, 43), (88, hw, 6, 43), (92, hw - 2, 20, 41)], C, r=4, crown=.6, cx=cx)
    for s in (-1, 1):
        box(cx + s * (hw - .4) - .6, 4, 24, 1.2, 82, 4, Mat(ramp, "paint"), .2)
    box(cx - hw + 1.4, -.4, 20, hw * 2 - 2.8, 1, 3, Mat(ramp, "paint"), .2)
    box(cx - 11, -.9, 26, 22, 1.4, 9, "steel", .5)
    box(cx - 9.6, -1.4, 27.2, 19.2, 1.4, 6.6, Mat("glass", "paint", gain=.62), .3)
    for x in (cx - 7, cx - 4):
        rod((x, -1.8, 28), (x + 3, -1.8, 33), .6, Mat("glass", "light", light=.9, edge=False), sides=5)
    box(cx - 13, 48, 43, 20, 17, 2.4, Mat("canvas", "paint", gain=1.05), .8)
    box(cx - 11, 50, 45, 16, 13, .8, Mat("glass", "paint", gain=.8), .2)
    box(cx + 1, 22, 43, 15, 14, 4.4, Mat("canvas", "paint"), .9)
    for k in range(4):
        box(cx + 3, 24 + k * 2.8, 47.2, 11, 1.1, .5, Mat("canvas", "matte", gain=.45), 0)
    rails(cx - 0, hw - 4, 10, 82, 44.6)
    tail(cx, hw, 4, 19, P, tall=True)


def jeep(w, h, P, ramp):
    cx, hw, L = w / 2, w / 2 - 5, 82
    for y in (17, L - 16):
        wheel_pair(cx, y, hw + 4.4, 10.4, 9)
    for s in (-1, 1):                   # flat fenders over the front wheels
        box(cx + s * (hw + .4) - 4, L - 27, 19.4, 8, 24, 1.8, P, .5)
        box(cx + s * (hw + .4) - 3.6, 5, 19.4, 7.2, 24, 1.8, P, .5)
    box(cx - hw + 1, 1, 7, hw * 2 - 2, 50, 3, Mat("iron", "metal", gain=.6), .2)
    for s in (-1, 1):
        box(cx + s * (hw - 1.4) - 1.6, 1, 7, 3.2, 47, 16, P, .8)
    box(cx - hw, 0, 7, hw * 2, 3, 15, P, .8)
    loft([(50, hw - .4, 7, 24), (55, hw - 1, 7, 24), (L - 4, hw - 5, 7, 22), (L, hw - 6, 7, 21)], P, r=2, crown=.7, cx=cx)
    seams(cx, hw - 2, 56, L - 5, 24.6, ramp)
    for k in range(6):
        box(cx - 8.4 + k * 3, L - .6, 10, 1.3, 1.4, 11, "char", 0)
    lamps(cx, hw - 2, L + 1, 18, 3.4)
    g = [(cx - hw + 1, 50, 24), (cx + hw - 1, 50, 24), (cx + hw - 1, 47, 36), (cx - hw + 1, 47, 36)]
    import studio  # noqa: PLC0415
    studio._object(g, [(0, 1, 2, 3)], Mat("glass", "paint", gain=.7))
    for a, b in zip(g, g[1:] + g[:1]):
        rod(a, b, 1.1, P, sides=8)
    quad(g, .2, .1, .3, .9, .1, Mat("glass", "light", light=.9, edge=False), -.4)
    for x in (cx - 10, cx + 10):        # two seats
        box(x - 6, 32, 10, 12, 11, 5, Mat("canvas", "cloth", gain=.8), 1.4)
        box(x - 6, 29, 12, 12, 4, 14, Mat("canvas", "cloth", gain=.9), 1.6)
    tube([(cx - hw + 2, 24, 20), (cx - hw + 2, 24, 37), (cx - hw + 5, 24, 40), (cx + hw - 5, 24, 40), (cx + hw - 2, 24, 37), (cx + hw - 2, 24, 20)], 1.3, "iron", 8)
    tube([(cx - 10 + 4 * math.cos(a), 43 + 1.4 * math.sin(a), 24 + 4 * math.sin(a)) for a in (k / 16 * math.tau for k in range(16))], .7, "char", 6, close=True)
    pack(cx - 14, 7, 10, 28, 14, 11, "canvas")
    mirrors(cx, hw, 48, 25, P)
    tail(cx, hw, 6, 22, P, tall=True, plate=False)
    spare(cx, 17)


# folder -> twelve (body, paint, extras); the picture's old size fixes the rest
FLEET = {
    "cars": [
        (sedan, "3f6f99", {}), (wagon, "3e5e48", {}), (pickup, "8a3440", {}), (hatch, "b4473a", {}),
        (van, "c49a4c", {}), (sedan, "c23c32", {"stripe": True}), (suv, "8c9298", {}), (pickup, "white", {"bed": "wood"}),
        (beetle, "6fa8a0", {}), (camper, "a84438", {}), (sedan, "white", {}), (wagon, "2f6c74", {"woody": True, "top": "luggage"}),
    ],
    "curry": [
        (hatch, "e0a030", {"load": "pad"}), (suv, "46608c", {"top": "tent"}), (pickup, "4c7a50", {"bed": "hay"}),
        (beetle, "d05a38", {}), (van, "3f7c70", {"top": "rack"}), (sedan, "4a4652", {}),
        (wagon, "a0543c", {"top": "kayak"}), (suv, "5a6a3c", {"top": "spare"}), (jeep, "c8a850", {}),
        (van, "7a5a94", {"top": "pop"}), (sedan, "2f62a8", {"stripe": True}), (pickup, "b8602c", {"bed": "shell"}),
    ],
}


def car(w, h, folder, i):
    f, colour, extra = FLEET[folder][i]
    ramp = colour if colour in draw.RAMPS else paintwork(colour)
    f(w, h, paint_(ramp), ramp, **extra)


for _folder in FLEET:
    for _i in range(12):
        prop("%s/car_%d" % (_folder, _i), view=VIEW, folder=_folder, i=_i)(car)
