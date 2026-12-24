"""What rolls and flies besides the parked cars, seen from the side: the grove
shuttle, Camp 4's old bus, the stagecoach, the caboose, the helicopter."""
from __future__ import annotations

from cars import coil, pack, paint_, suitcase
from kit import prop
from studio import *  # noqa: F403

SIDE = {"depth": 0.3, "crease": 3.0}
GLASS = lambda gain=.7: Mat("glass", "paint", gain=gain, scale=.3)  # noqa: E731
SHINE = lambda: Mat("glass", "light", light=.9, edge=False)  # noqa: E731


def letters(s, ramp, tone, x, y, bold=False, shadow=None):
    from signs import text  # noqa: PLC0415
    after(lambda cv: text(cv, s, x, y, rgba(ramp, tone), bold=bold, shadow=shadow))


def hull(pts, y, d, mat, bevel=2.0, seg=3):
    """A side outline in (x, z), d deep, its edges well rounded."""
    ob = plate(pts, y, d, mat, 0)
    b = ob.modifiers.new("b", "BEVEL")
    b.width, b.segments, b.limit_method, b.angle_limit = bevel, seg, "ANGLE", math.radians(50)
    ob.data.polygons.foreach_set("use_smooth", [True] * len(ob.data.polygons))
    e = ob.modifiers.new("e", "EDGE_SPLIT")
    e.split_angle = math.radians(42)
    return ob


def rounded(x0, z0, x1, z1, r, n=5):
    r = min(r, (x1 - x0) / 2, (z1 - z0) / 2)
    out = []
    for cx, cz, a in ((x1 - r, z0 + r, -90), (x1 - r, z1 - r, 0), (x0 + r, z1 - r, 90), (x0 + r, z0 + r, 180)):
        for k in range(n + 1):
            t = math.radians(a + 90 * k / n)
            out.append((cx + r * math.cos(t), cz + r * math.sin(t)))
    return out


def window(x0, z0, x1, z1, y, frame="steel", r=2.4, w=1.2, shine=True, gain=.7):
    """A pane in its rubber and frame, a streak of sky across it."""
    plate(rounded(x0 - w, z0 - w, x1 + w, z1 + w, r + w), y - .5, 1, frame, .2)
    plate(rounded(x0, z0, x1, z1, r), y - .8, 1, GLASS(gain), 0)
    if shine:
        h = z1 - z0
        a = x0 + (x1 - x0) * .2
        for dx, k in ((0, 1.6), (3.6, .8)):
            plate([(a + dx, z0 + h * .3), (a + dx + k, z0 + h * .3), (a + dx + k + h * .32, z1 - 1.6), (a + dx + h * .32, z1 - 1.6)], y - 1.1, .3, SHINE(), 0)


def tyre(cx, r, y=0, wide=9, hub=.56, ramp="steel", spokes=5, m="rubber"):
    """A wheel facing you: tyre with a rounded shoulder, rim, hub and bolts."""
    prof = [(r * .6, 0), (r * .9, 0), (r, 1.6), (r, wide)]
    with at(cx, y, r, (90, 0, 0)):
        with at(0, 0, 0, (180, 0, 0)):
            lathe(0, 0, prof, m, 32)
            lathe(0, 0, [(r * hub, -.5), (r * hub, .2)], Mat(ramp, "metal", gain=1.1), 28)
            lathe(0, 0, [(r * (hub - .12), -.7), (r * (hub - .12), 0)], Mat(ramp, "metal", gain=.6), 28)
            lathe(0, 0, [(r * .27, -1.4), (r * .3, -.4)], Mat(ramp, "metal", gain=1.2), 20)
            for k in range(spokes):
                a = k / spokes * math.tau + .3
                ball((r * .34 * math.cos(a), r * .34 * math.sin(a), -.9), r * .085, "char", 8)
            ball((0, 0, -1.6), (r * .17, r * .17, 1.2), Mat(ramp, "metal", gain=1.25), 12)


def arch(cx, r, y, z):
    """The dark of a wheel well."""
    plate([(cx + r * math.cos(k / 16 * math.pi), z + r * math.sin(k / 16 * math.pi)) for k in range(17)] + [(cx - r, z - 2), (cx + r, z - 2)], y - .6, 2, Mat("char", gain=.45), 0)


def rider(x, z, y, shirt):
    ball((x, y, z + 9), (3.4, 1, 3.8), Mat("char", "matte", gain=1.6), 14)
    plate(rounded(x - 5, z - 1, x + 5, z + 5, 3), y - .4, 1, Mat(shirt, "matte", gain=.6), 0)


@prop("wawona/grove_shuttle", view=SIDE)
def shuttle(w, h):
    d = 38
    P, C = Mat("green", "paint", gain=.8, scale=.25), Mat("white", "paint", gain=1.05, scale=.25)
    top = h - 13
    hull(rounded(2, 12, w - 3, top, 9), 0, d, P, 3.4)
    box(2.6, -.5, 25, w - 6.2, 1, 17, C, .4)
    box(2.6, -.9, 42, w - 6.2, 1, 1.2, "gold", .1)
    box(2.4, -.6, 13, w - 6, 1, 7, Mat("green", "paint", gain=.42), .3)
    # the cooler on the roof
    hull(rounded(56, top - 1, 138, top + 9, 4), 9, 18, Mat("green", "paint", gain=1.0), 2)
    for k in range(10):
        box(66 + k * 6.4, 8.4, top + 2, 1.6, 1, 5, Mat("green", gain=.35), 0)
    z0, z1 = 46, top - 9
    for k in range(6):
        x = 11 + k * 22
        window(x, z0, x + 18.6, z1, -.2, "iron", 2, 1)
        if k in (1, 2, 4):
            rider(x + 9 + k % 3, z0 + 1, -1.05, ("red", "blue", "gold")[k % 3])
        box(x, -1.6, z1 - 8, 18.6, .6, .9, "iron", 0)
    window(183, 38, w - 5.4, z1 + 1, -.2, "char", 5, 1.2)
    for x in (152, 166.6):              # folding doors
        box(x, -.9, 15, 13.6, 1.2, z1 - 14, "steel", .5)
        for a, b in ((19, 36), (42, z1 - 3)):
            plate(rounded(x + 2, a, x + 11.6, b, 1.4), -1.4, .8, GLASS(.7), 0)
            plate([(x + 4, a + 4), (x + 5.4, a + 4), (x + 9.4, b - 3), (x + 8, b - 3)], -1.7, .4, SHINE(), 0)
    rod((166, -1.8, 32), (166, -1.8, 46), .8, Mat("steel", gain=1.3), sides=8)
    box(180, -1.1, top - 7.4, 24, 1.4, 5.8, "char", .3)
    for k in range(6):
        box(183 + k * 3.2, -1.6, top - 5.6 + (k % 2), 1.6, .6, 1.6, Mat("glow", light=.6, edge=False), 0)
    for cx in (48, 162):
        arch(cx, 19.4, -.8, 14)
        tyre(cx, 16, -2, 14)
        tyre(cx, 16, d - 12, 12)
    ball((w - 3.6, -.2, 30), (2.6, 2, 3.6), Mat("glow", light=.85), 14)
    box(1.2, -.8, 28, 3.4, 2, 9, Mat("tail", "matte", gain=1.4), .6)
    for x in (.4, w - 11):
        box(x, -1.6, 12, 11, 5, 7, "steel", 1.4)
    tube([(w - 7, -2, top - 9), (w - 1, -4, top - 8), (w - 1, -4, top - 12)], .9, "char", 7)
    box(w - 3.4, -5, top - 24, 3.4, 3, 12, "iron", .8)
    letters("GROVE SHUTTLE", "green", 0, 97, h - 38, True)


@prop("buildings/camp4_van", view=SIDE)
def camp4_van(w, h):
    """The climbers' old bus, patched for years."""
    d = 32
    top = h - 12
    O, C = Mat("orange", "paint", gain=.78, scale=.6, spots=("rust", .05, 5)), Mat("white", "paint", gain=1.05, scale=.4)
    hull(rounded(2, 11, w - 2, 36, 7), 0, d, O, 3)
    hull(rounded(3, 32, w - 3, top, 9), 1, d - 2, C, 4)
    box(2.4, -.6, 34, w - 4.8, 1.2, 1.8, "steel", .3)
    for x in (9, 29, 49, 69):
        window(x, 41, x + 15.6, top - 6, .8, "iron", 3, 1)
    window(89.6, 41, w - 8, top - 6, .8, "iron", 5, 1)
    sheet(lambda u, v: (70 + 15 * u, .2 + .3 * math.sin(u * 22), top - 6.4 - 16 * v * (1 - .3 * u)), 20, 6, Mat("canvas", "cloth"), .3)
    m = Mat("orange", "paint", gain=.34, edge=False)
    for x in (47, 86.6):
        rod((x, -.2, 13), (x, -.2, 34), .55, m, sides=5)
    box(78, -1.2, 28, 7, 1.2, 1.6, Mat("steel", gain=1.3), .3)
    for x, z, c in ((14, 26, "green"), (22, 21, "gold"), (33, 26, "blue"), (62, 24, "red")):
        with at(x, -.6, z, (0, (x * 7) % 24 - 12, 0)):
            box(0, 0, 0, 5.6, .7, 4.8, c, .3)
    for cx in (26, 90):
        arch(cx, 13.4, -.8, 10)
        tyre(cx, 11, -2, 10, spokes=4)
        tyre(cx, 11, d - 11, 10)
    ball((w - 3.4, -.4, 27), (2.4, 2, 3.8), Mat("glow", light=.85), 14)
    box(1.4, -1, 23, 3, 2, 8.6, Mat("tail", "matte", gain=1.4), .8)
    for x in (0, w - 13):
        box(x, -2, 11, 13, 5, 5, Mat("steel", gain=1.1), 1.6)
    for x in (28, 58, 84):              # rack and its load
        rod((x, 6, top - 2), (x, 6, top + 3.6), .8, "iron", sides=7)
    for y in (5, 24):
        rod((18, y, top + 3.4), (98, y, top + 3.4), .9, "wood", sides=8)
    pack(30, 6, top + 4, 21, 16, 6.6, "blue")
    pack(54, 6, top + 4, 15, 14, 5.6, "green")
    with at(80, 7, top + 9, (90, 0, 0)):
        coil(0, 0, 0, 5.4)


def spoked(cx, cy, z, r, n, wide=3):
    G = Mat("gold", "paint", gain=1.0)
    ring = [(cx + (r - 1.6) * math.cos(k / 40 * math.tau), cy, z + (r - 1.6) * math.sin(k / 40 * math.tau)) for k in range(40)]
    tube(ring, 1.5, G, 8, close=True)
    tube([(cx + (r - .4) * math.cos(k / 40 * math.tau), cy + .5, z + (r - .4) * math.sin(k / 40 * math.tau)) for k in range(40)], 1.1, "iron", 8, close=True)
    for k in range(n):
        a = k / n * math.tau
        rod((cx + 2 * math.cos(a), cy, z + 2 * math.sin(a)), (cx + (r - 2) * math.cos(a), cy, z + (r - 2) * math.sin(a)), .85, Mat("gold", "paint", gain=.95, thin=1.3), sides=7)
    with at(cx, cy + 3, z, (90, 0, 0)):
        lathe(0, 0, [(4.4, 0), (4.6, 3), (3, 6), (2.4, 7), (.1, 7.2)], Mat("gold", "paint", gain=.8), 18)


@prop("wawona/stagecoach", view=SIDE)
def stagecoach(w, h):
    """A Concord coach: the egg of a body on leather braces, the driver's box
    up front and the mail boot behind."""
    d = 24
    R = Mat("red", "paint", gain=1.0, scale=.4)
    D = Mat("red", "paint", gain=.6, scale=.4)
    L = Mat("darkwood", "matte", gain=.8)
    H = h
    z = lambda v: H - (v - 9)  # noqa: E731  the old drawing's rows
    x = lambda v: v - 2  # noqa: E731
    rod((x(38), 9, z(80)), (x(2), 9, z(84)), 1.8, "wood", r2=1.2)
    rod((x(34), 9, z(75)), (x(126), 9, z(75)), 1.7, "wood")
    for cx in (38, 122):
        rod((x(cx), 0, z(80 if cx < 60 else 76)), (x(cx), d, z(80 if cx < 60 else 76)), 2, "wood:y")
    # driver's box
    plate([(x(20), z(44)), (x(20), z(35)), (x(46), z(35)), (x(50), z(57)), (x(31), z(57)), (x(28), z(47))], 3, d - 6, D, 1.2)
    box(x(23), 2.4, z(36), 25, d - 5, 5.4, Mat("darkwood", "matte", gain=1.1), 1.8)
    tube([(x(22), 5, z(46)), (x(11), 5, z(52)), (x(12), 5, z(57))], 1.4, "wood", 8)
    tube([(x(28), 4, z(31)), (x(23), 4, z(22)), (x(18), 4, z(14))], .7, Mat("darkwood", thin=1.6), 6)
    # mail boot
    hull([(x(114), z(38)), (x(136), z(45)), (x(143), z(53)), (x(146), z(66)), (x(114), z(68))], 3, d - 6, Mat("darkwood", "matte", gain=.75), 3)
    for q, a in ((122, 42), (134, 47)):
        box(x(q), 2, z(66), 2, 1.6, 66 - a, Mat("wood", "matte", gain=1.1), .3)
    # the body
    body = [(44, 26), (118, 26), (123, 34), (123.6, 42), (120, 56), (113, 65), (103, 71), (61, 71), (52, 66), (46, 57), (42.4, 42), (43, 34)]
    hull([(x(a), z(b)) for a, b in body][::-1], 0, d, R, 3.4)
    G = Mat("gold", "matte", gain=1.0, thin=1.4)
    for x0, x1 in ((46, 67), (97, 121)):
        rod((x(x0), -.4, z(50)), (x(x1), -.4, z(50)), .6, G, sides=6)
    for x0, x1 in ((51, 65), (71, 93), (98, 112)):
        window(x(x0), z(46), x(x1), z(30), -.2, "darkwood", 3, 1)
    for x0 in (51, 107):                # leather curtains, rolled at the side
        with at(x(x0) + 2.6, -1.4, z(46)):
            rod((0, 0, 0), (0, 0, 15), 2.3, Mat("canvas", "cloth", gain=.95), sides=12)
    door = rounded(x(68), z(69), x(96), z(28), 3)
    tube([(a, -.5, b) for a, b in door], .7, G, 6, close=True)
    rod((x(86), -1, z(53)), (x(91), -1, z(53)), .9, "brass", sides=7)
    # roof, rail and baggage
    hull(rounded(x(40), z(26), x(122), z(20.6), 2.2), -1.4, d + 3, Mat("canvas", "cloth", gain=1.1), 1.4)
    for q in range(46, 118, 14):
        rod((x(q), .6, z(21)), (x(q), .6, z(14)), .6, "iron", sides=6)
    rod((x(46), .6, z(14)), (x(116), .6, z(14)), .8, "iron", sides=7)
    suitcase(x(50), 3, z(21), 24, 15, 11, "wood")
    pack(x(77), 3, z(21), 19, 15, 7.6, "green")
    pack(x(98), 3, z(21), 15, 14, 9.4, "canvas", strap=False)
    tube([(x(40), -1.6, z(58)), (x(52), -1.8, z(69)), (x(64), -1.8, z(74)), (x(100), -1.8, z(74)), (x(113), -1.8, z(69)), (x(126), -1.6, z(58))], 1.6, L, 8)
    for y in (d + 1, -4):
        spoked(x(38), y, z(80) - .6, 21, 12)
        spoked(x(122), y, z(76) - 1, 26, 14)
    letters("U.S. MAIL", "gold", 4, 70, 48, False, rgba("red", 0))


def caboose_(w, h, snow=False):
    d = 40
    R = Mat("red", "paint", gain=.92, scale=.5)
    z = lambda v: h - (v - 2)  # noqa: E731
    x = lambda v: v - 3  # noqa: E731
    iron = Mat("iron", "metal", gain=.75)
    box(x(3), 0, z(100), 202, d, 6.6, "wood", .7)
    for x0 in (3, 176):                 # end platforms, railings and steps
        for k in range(4):
            rod((x(x0 + 4 + k * 7), 1, z(94)), (x(x0 + 4 + k * 7), 1, z(54)), .85, iron, sides=7)
        rod((x(x0 + 1), 1, z(53)), (x(x0 + 29), 1, z(53)), 2, Mat("gold", "paint"), sides=10)
    for q in (8, 196):
        for v in (104, 111):
            box(x(q - 4), -1, z(v + 2), 11, 7, 2.6, iron, .4)
        for s in (-3.4, 5.6):
            box(x(q + s), -.6, z(113), 1.4, 2, 16, iron, .1)
    # the car: boards set one beside the next
    box(x(30), 2, z(99), 148, d - 4, 60, Mat("red", gain=.4), 0)
    n = 21
    for k in range(n):
        box(x(28.6) + k * 150 / n, 0, z(99), 150 / n - .8, 3, 60, Mat("red", "grain", axis="z", gain=.88 + .12 * rnd(k)), .6)
    box(x(28), -.6, z(96), 152, 2, 1.8, Mat("gold", "matte"), .2)
    for q in (44, 144):
        box(x(q - 3), -1.2, z(79), 26, 2.4, 29, "white", .7)
        box(x(q - 5), -2.6, z(80), 30, 4, 3.2, "white", .7)
        for a in (0, 1):
            for b in (0, 1):
                qx, qz = x(q + .4 + a * 10.4), z(75.4 - b * 12)
                box(qx, -1.8, qz, 8.8, 1, 10.4, GLASS(.7), 0)
                plate([(qx + 1.4, qz + 2), (qx + 2.8, qz + 2), (qx + 6.4, qz + 9), (qx + 5, qz + 9)], -2.2, .3, SHINE(), 0)
    # cupola
    box(x(72), 7, z(36), 64, d - 14, 27, R, .8)
    for q in (82, 108):
        box(x(q - 2), 5.6, z(33.5), 22, 2, 19, "white", .6)
        for a in (0, 1):
            box(x(q + a * 9.4), 5, z(31.5), 8.4, 1, 14.6, GLASS(.7), 0)
            plate([(x(q + a * 9.4) + 1.2, z(29)), (x(q + a * 9.4) + 2.6, z(29)), (x(q + a * 9.4) + 6.4, z(18.6)), (x(q + a * 9.4) + 5, z(18.6))], 4.6, .3, SHINE(), 0)
    for a, b, lo, hi, y0 in ((66, 142, 11.6, 4.4, 5), (20, 188, 41, 33, -2)):
        dd = d - 2 * y0
        # a low roof of tin: arched from side to side, standing seams across
        loft([(y0, (b - a) / 2 - 1, z(lo), z(lo) + 3), (y0 + 3, (b - a) / 2, z(lo), z(hi) - 2),
              (y0 + dd / 2, (b - a) / 2, z(lo), z(hi)), (y0 + dd, (b - a) / 2, z(lo), z(lo) + 3)],
             Mat("iron", "metal", gain=1.05), r=2, crown=0, cx=x((a + b) / 2))
        for q in range(a + 12, b - 4, 16):
            tube([(x(q), y0 - .3, z(lo) + 1), (x(q), y0 + 3, z(hi) - 1.4), (x(q), y0 + dd / 2, z(hi) + .5)], .7, Mat("steel", "metal", gain=1.1), 6)
        if snow:
            n = 24
            loft([(y0 - 1.6, (b - a) / 2 - 1, z(lo) + 1, z(lo) + 5), (y0 + 1, (b - a) / 2, z(lo) + 1.4, z(hi) + 1),
                  (y0 + dd / 2, (b - a) / 2 - .6, z(lo) + 2, z(hi) + 4), (y0 + dd, (b - a) / 2 - 2, z(lo), z(hi))], Mat("snow", "paint", gain=1.3), r=3.4, crown=.5, cx=x((a + b) / 2))
            for k in range(n):
                t = (k + .5) / n
                ball((x(a) + 3 + (b - a - 6) * t, y0 - 1, z(lo) + 2.4 - 2.4 * rnd(k, a)), (4.4, 2, 2.8 + 1.4 * rnd(k, 2)), Mat("snow", "paint", gain=1.2), 14)
    rod((x(153.5), 10, z(34)), (x(153.5), 10, z(18)), 3.2, iron)
    lathe(x(153.5), 10, [(5, z(19)), (5.4, z(18)), (1, z(14.4))], Mat("iron", "metal", gain=1.1) if not snow else Mat("snow", gain=1.2), 18)
    # frame and trucks
    box(x(34), 1, z(106), 140, d - 4, 6, "char", .5)
    for q in (55, 153):
        box(x(q - 20), -2.6, z(111), 40, 3, 5, iron, 1)
        for k in (-6, 0, 6):
            rod((x(q + k), -3, z(112)), (x(q + k), -3, z(104)), 1.6, "iron", sides=9)
    for q in (44, 66, 142, 164):
        with at(0, 0, 0):
            tyre(x(q), 9.6, -1, 6, ramp="steel", spokes=0, m=Mat("iron", "metal", gain=.8))
    letters("Y.V.R.R.", "gold", 4, x(104), 57, True, rgba("red", 0))


@prop("el_portal/caboose", view=SIDE)
def caboose(w, h):
    caboose_(w, h)


@prop("el_portal/seasons/caboose_snow", view=SIDE)
def caboose_snow(w, h):
    caboose_(w, h, True)


@prop("crane_flat/helicopter", view=SIDE)
def helicopter(w, h):
    """The rescue ship."""
    C, R = Mat("white", "paint", gain=1.08, scale=.25), Mat("red", "paint", gain=1.0, scale=.25)
    S_ = Mat("steel", "metal", gain=.9)
    z = lambda v: h - (v - 5)  # noqa: E731
    x = lambda v: v - 1  # noqa: E731
    cy = 17
    for y in (2, 32):                   # skids
        tube([(x(33), y, z(85)), (x(38), y, z(91)), (x(44), y, z(94)), (x(157), y, z(94))], 1.7, S_, 9)
        for q in (66, 130):
            tube([(x(q - 4), y, z(94)), (x(q), y + (3 if y < 9 else -3), z(84)), (x(q + 1), cy + (y - cy) * .4, z(76))], 1.4, S_, 8)

    def ship(stations, m, n=22, **k):   # sections are ellipses facing along x
        v, f = [], []
        for q, lo, hi, dd in stations:
            for i in range(n):
                a = i / n * math.tau
                c, s = math.cos(a), math.sin(a)
                sq = lambda u: math.copysign(abs(u) ** .72, u)  # noqa: E731
                v.append((x(q), cy + dd * sq(c), (z(lo) + z(hi)) / 2 + (z(hi) - z(lo)) / 2 * sq(s)))
        for i in range(len(stations) - 1):
            f += [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for j in range(n)]
        f += [tuple(range(n)), tuple(range((len(stations) - 1) * n, len(stations) * n))[::-1]]
        import studio  # noqa: PLC0415
        ob = studio._solid(v, f, m, 0)
        ob.data.polygons.foreach_set("use_smooth", [True] * len(ob.data.polygons))
        e = ob.modifiers.new("e", "EDGE_SPLIT")
        e.split_angle = math.radians(50)
        return ob
    ship([(138, 68, 34, 11), (150, 65, 44, 8), (165, 61, 46, 5), (214, 56, 46, 3)], C)
    ship([(13, 66, 60, 2), (17, 71, 54, 7), (25, 77, 46, 11), (38, 80, 39, 14), (55, 82, 33, 16), (75, 82, 30, 17), (125, 82, 30, 17), (138, 79, 33, 14), (150, 72, 44, 9), (156, 66, 52, 4)], C, 30)
    # the glass nose, a shell a hair proud of the hull
    ship([(17.6, 61, 53.6, 6.4), (25, 62, 45.4, 11.6), (38, 62, 38.4, 14.8), (55, 62, 32.4, 16.8), (67, 62, 30.6, 17.6)], GLASS(.75), 30)
    for q, a in ((49, 34), (67.6, 31)):
        tube([(x(q), cy - 17.4, z(62)), (x(q), cy - 17.8, z(48)), (x(q), cy - 13, z(a + 1)), (x(q), cy - 5, z(a - 1))], 1.0, "char", 7)
    tube([(x(17), cy - 7, z(62.6)), (x(25), cy - 12.4, z(62.6)), (x(38), cy - 15.8, z(62.6)), (x(55), cy - 17.8, z(62.6)), (x(68), cy - 18.6, z(62.6))], .9, "char", 7)
    for q in (30,):
        rod((x(q), cy - 17.6, z(57)), (x(q + 13), cy - 14.8, z(41)), .7 if q > 30 else 1.1, SHINE(), sides=6)
    # doors, their windows, the stripe
    for q0, q1, lo in ((74, 103, 64), (107, 133, 78)):
        tube([(a, cy - 17.4, b) for a, b in rounded(x(q0), z(lo), x(q1), z(35), 3)], .55, Mat("white", gain=.5, edge=False, thin=1.2), 5, close=True)
    window(x(78), z(57), x(99), z(40), cy - 17.2, "steel", 3, 1)
    window(x(111), z(57), x(129), z(40), cy - 17.2, "steel", 3, 1)
    rod((x(111), cy - 18, z(61)), (x(117), cy - 18, z(61)), .8, "iron", sides=6)
    box(x(24), cy - 17.6, z(70), 122, 2, 6, R, .4)
    tube([(x(143), cy - 13, z(67)), (x(152), cy - 7, z(64)), (x(214), cy - 3.4, z(55))], [2.4, 2, 1.4], R, 8)
    def cross(cv):
        cv.rect(91, 65, 3, 9, "red3")
        cv.rect(88, 68, 9, 3, "red3")
    after(cross)
    # engine housing, mast, rotor
    hull(rounded(x(98), z(33), x(138), z(20), 5), cy - 9, 18, C, 3)
    for k in range(4):
        box(x(121 + k * 3.4), cy - 9.6, z(29), 1.4, 1, 6, "char", 0)
    rod((x(96), cy, z(32)), (x(96), cy, z(8)), 2.6, S_, sides=12)
    lathe(x(96), cy, [(7, z(13)), (9, z(11)), (9, z(9)), (4, z(5.4))], S_, 20)
    for s in (-1, 1):
        a, b = (x(96), cy, z(8.6)), (x(96 + s * 95), cy, z(8.6))
        box(min(a[0], b[0]), cy - 2.4, z(9.6), 95, 5, 1.7, Mat("iron", "metal", gain=1.0), .3)
        box(b[0] - (12 if s > 0 else 0), cy - 2.6, z(9.8), 12, 5.4, 2.1, "gold", .3)
    # tail
    plate([(x(206), z(62)), (x(206), z(47)), (x(220), z(18)), (x(232), z(18)), (x(227), z(62))], cy - 1.6, 3.4, R, 1)
    box(x(195), cy - 8, z(62), 24, 16, 3, R, .8)
    for a in (20, 110):
        with at(x(229), cy - 3.6, z(46), (0, a, 0)):
            box(-1.6, -.5, -22, 3.2, 1.2, 44, "iron", .3)
    ball((x(229), cy - 4.4, z(46)), (3.4, 2, 3.4), "steel", 14)


@prop("el_portal/model_a", view={"depth": 0.34, "crease": 2.8})
def model_a(w, h):
    """A Model A rusting where it was left, grass coming up through it."""
    d = 26
    r1 = Mat("rust", "rusty", gain=1.15, spots=("teal", .12, 5))
    r2 = Mat("rust", "rusty", gain=.85)
    cab = [(.32, .24), (.32, .62), (.35, .9), (.78, .9), (.82, .6), (.82, .24)]
    hull([(w * a, h * b) for a, b in cab][::-1], 0, d, r1, 2)
    hull([(w * .29, h * .86), (w * .31, h * .96), (w * .8, h * .96), (w * .82, h * .88)][::-1], -1.6, d - 9, r2, 1.4)
    for a, b in ((.38, .54), (.59, .76)):
        plate(rounded(w * a, h * .6, w * b, h * .84, 1.5), -.6, 1, Mat("char", gain=.55), 0)
    plate([(w * .4, h * .8), (w * .47, h * .82), (w * .42, h * .68)], -.9, .4, GLASS(1.5), 0)
    rod((w * .565, -.3, h * .27), (w * .565, -.3, h * .86), .6, Mat("rust", gain=.4), sides=5)
    rod((w * .6, -.9, h * .53), (w * .67, -.9, h * .53), .9, "iron", sides=7)
    hull([(w * .12, h * .3), (w * .12, h * .62), (w * .17, h * .66), (w * .33, h * .68), (w * .33, h * .3)][::-1], 3, d - 6, r1, 1.6)
    for k in range(5):
        box(w * .2 + k * 2, 2.4, h * .38, .9, 1, h * .2, Mat("rust", gain=.35), 0)
    box(w * .09, 4, h * .28, 2.6, d - 8, h * .36, "iron", .6)
    ball((w * .1, 0, h * .6), (3.6, 3, 3.6), Mat("steel", "metal", gain=.8), 14)
    for cx, r in ((w * .21, 9.4), (w * .82, 9.4)):
        with at(cx, -1.4, 6.4, (0, 0, 0)):
            tyre(0, r, 0, 6, ramp="rust", spokes=0)
        tube([(cx + (r + 3.4) * math.cos(a), 1, 6.4 + r + (r + 3) * math.sin(a)) for a in (math.radians(8 + k * 164 / 14) for k in range(15))], 2.4, r2, 9)
    box(w * .32, -2.4, 13, w * .38, 6, 2, r2, .5)
    for i in range(64):
        x_ = 1.5 + (w - 3) * rnd(i, 1)
        y = -7 + 3 * rnd(i, 2)
        t = 5 + 9 * rnd(i, 3)
        tube([(x_, y, 0), (x_ + rnd(i, 4) - .5, y, t * .6), (x_ + 4 * rnd(i, 5) - 2, y - .5, t)], [.75, .6, .25], Mat("leaf" if i % 5 else "hay", "matte", gain=.9 + .5 * rnd(i, 6), thin=1.3), 5)
