"""Camp gear, tents and campfires."""
from __future__ import annotations

import math

from kit import prop
from studio import *  # noqa: F403


@prop("clutter/camp_chair", ramp="olive")
@prop("curry/chair_0", ramp="red")
@prop("curry/chair_1", ramp="green")
@prop("curry/chair_2", ramp="blue")
@prop("curry/chair_3", ramp="gold")
def chair(w, h, ramp):
    """A folding camp chair: slung cloth on a crossed steel frame."""
    cloth = Mat(ramp, "cloth")
    steel = Mat("steel", thin=1.6)
    d = 12
    l, r = 3.5, w - 3.5
    seat = h * 0.36
    for y in (1, d - 1):
        rod((l - 1, y, 0), (r, y, seat), 0.75, steel)
        rod((r + 1, y, 0), (l, y, seat), 0.75, steel)
    for x in (l, r):
        rod((x, d, seat - 1), (x, d + 1.5, h - d * 0.5 - 1.5), 0.8, steel)
        rod((x, 0.5, seat - 2), (x, 0.5, seat + 5.5), 0.7, steel)
        rod((x, -0.5, seat + 5.8), (x, d + 1, seat + 5.8), 1.3, "oldwood:y")
    sheet(lambda u, v: (l + (r - l) * u, d * v, seat - 1.8 * math.sin(math.pi * u) + 0.5), 10, 4, cloth, 1.0)
    sheet(lambda u, v: (l + (r - l) * u, d + 1.5 * v + 1.6 * math.sin(math.pi * u), seat + 1 + (h - d * .5 - 3 - seat) * v), 10, 6, cloth, 1.0)


@prop("clutter/camp_cooler", "curry/cooler", ramp="red")
@prop("clutter/ice_chest", ramp="blue")
def cooler(w, h, ramp):
    d = 9
    body = h - d / 2 - 5
    box(1, 1, 0, w - 2, d - 2, body, Mat(ramp), 1.2, taper=0)
    box(0, 0, body, w, d, 5, "white", 1.4)
    box(w / 2 - 2, -0.8, body - 3, 4, 1, 5.5, "steel", 0.3)
    rod((w * .3, d * .5, body + 5.6), (w * .7, d * .5, body + 5.6), 0.9, "iron")
    for x in (0.2, w - 2.2):
        box(x, 4, body - 5, 2, 6, 3, "white", 0.4)
    box(w / 2 - 5, 0.4, 2.5, 10, 1, max(2, body - 9), "white", 0.2)
    box(w / 2 - 3, 0.2, 3.4, 6, 1, 1, Mat(ramp), 0)


@prop("buildings/camp4_tent_dome_0", ramp="orange")
@prop("buildings/camp4_tent_dome_1", ramp="green")
@prop("buildings/camp4_tent_dome_2", ramp="blue")
@prop("buildings/camp4_tent_dome_3", ramp="gold")
def dome(w, h, ramp):
    """A two-pole dome: taut panels between the poles, a zipped door, guys."""
    cloth, dark = Mat(ramp, "cloth"), Mat(ramp, "cloth", gain=0.72)
    cx, half, d = w / 2, w / 2 - 3, 32
    top = h - d * 0.25 - 2

    def skin(u, v):             # u round the foot, v up; poles over the corners
        a = u * math.tau
        k = abs(math.cos(2 * a + math.pi / 2 * 0)) ** 1
        pinch = 1 - 0.09 * (1 - abs(math.sin(2 * (a - math.pi / 4) + math.pi / 2))) * math.sin(math.pi * v)
        r = math.cos(v * math.pi / 2) ** 0.92 * pinch
        sq = max(abs(math.cos(a)), abs(math.sin(a))) ** -0.45
        return (cx + half * r * math.cos(a) * min(sq, 1.0 / max(abs(math.cos(a)), .01)), d / 2 + d / 2 * r * math.sin(a) * sq, top * math.sin(v * math.pi / 2) ** 0.95 * (0.97 + 0.03 * k))
    sheet(skin, 64, 18, cloth, 0)
    for s in (0.125, 0.375, 0.625, 0.875):
        tube([Vector(skin(s, v / 14)) + Vector((0, -0.4, 0.4)) for v in range(15)], 0.8, Mat("iron", thin=1.3), 8)
    door = [skin(0.75 + s * (0.075), v) for s, v in ((-1, 0), (-1, .32), (-.72, .5), (0, .6), (.72, .5), (1, .32), (1, 0))]
    n = 9
    def flap(u, v):
        s = u * 2 - 1
        t = v * 0.62 * math.sqrt(max(0, 1 - s * s * 0.96)) ** 0.8
        p = Vector(skin(0.75 + s * 0.085, t))
        return p + Vector((0, -0.9, 0.2))
    sheet(flap, 14, 10, dark, 0.3)
    rim = [flap(u / n, 1) for u in range(n + 1)]
    tube([Vector(p) + Vector((0, -0.4, 0)) for p in rim], 0.6, Mat("white", thin=1.2), 6)
    tube([Vector(flap(0.5, v / 6)) + Vector((0, -0.5, 0)) for v in range(7)], 0.55, Mat("white"), 6)
    for x, y in ((1, 2), (w - 1, 2)):
        tube([(x, y, 0), skin(0.625 if x < cx else 0.875, 0.5)], 0.35, Mat("canvas", thin=1.6), 5)
        rod((x, y, 0), (x, y, 2.5), 0.7, "iron")


def coil(cx, cy, z, r, mat, turns=3, thick=1.1, squash=1.0, stack=2):
    """Rope laid down in rings."""
    for s in range(stack):
        for k in range(turns):
            rr = r - k * thick * 1.7 - s * 0.7
            if rr > 0.8:
                tube([(cx + rr * math.cos(a / 28 * math.tau) + s * .4, cy + rr * squash * math.sin(a / 28 * math.tau), z + s * thick * 1.5 + thick + .5 * math.sin(a * .9 + k))
                      for a in range(28)], thick, mat, 7, close=True)


def ring_fire(w, d, lit, stones=13, size=1.0, grate=False):
    """Granite round a bed of ash, with half-burnt logs."""
    cx, cy = w / 2, d / 2
    s0 = 4.0 * size
    rx, ry = w / 2 - s0 * 1.05, d / 2 - s0
    slab([(cx + rx * math.cos(a / 20 * math.tau), cy + ry * math.sin(a / 20 * math.tau)) for a in range(20)], 0, 0.6, "char", 0)
    for i in range(stones):
        a = i / stones * math.tau + 0.2
        s = s0 * (0.86 + 0.34 * rnd(i, 1))
        rock((cx + rx * math.cos(a), cy + ry * math.sin(a), s * .5), (s * 1.12, s * 1.12, s * .95), "stone", i)
    for i in range(5):
        a = i / 5 * math.pi + 0.35
        L = rx * 0.74
        c, s = math.cos(a), math.sin(a)
        log((cx + c * L, cy + s * L * ry / rx, 1.8), (cx - c * L * .3, cy - s * L * .3, 6.5 if lit else 2.4 + i * .5), 1.8, Mat("bark" if lit or i % 2 else "char", "bark"))
    for i in range(16):
        ball((cx + (rnd(i, 5) - .5) * rx * 1.1, cy + (rnd(i, 6) - .5) * ry, 1), 1.1, Mat("ember", light=0.2 + 0.5 * rnd(i, 7)) if lit or i % 3 == 0 else "char", 8)
    if grate:
        for k in range(9):
            x = cx - rx * .55 + k * rx * 1.1 / 8
            rod((x, cy + ry * .1, 7), (x, cy + ry * .95, 7), 0.5, Mat("iron", thin=1.6), sides=6)
        for y in (cy + ry * .1, cy + ry * .95):
            rod((cx - rx * .62, y, 7), (cx + rx * .62, y, 7), 0.6, Mat("iron", thin=1.6), sides=6)


def flames(cx, cy, H, wide, frame):
    """Four shells of flame, hotter inside; the tongues part toward the top and
    lean with the frame. The light they throw falls on the stones."""
    tongues = [(0, 1.0, 1.0)] + [(s * k, t, 0.62) for s, k, t in ((-1, .42, .74), (1, .46, .66), (-1, .8, .46), (1, .84, .5))]
    for n, (off, tall, fat) in enumerate(tongues):
        ph = frame / 4 * math.tau + n * 2.1
        tl = H * tall * (0.9 + 0.1 * math.sin(ph))
        x0 = cx + off * wide
        for k, (g, lum) in enumerate(((1.0, 0.27), (0.78, 0.44), (0.54, 0.64), (0.3, 0.95))):
            pts, rs = [], []
            for j in range(15):
                t = j / 14
                sway = math.sin(ph + t * 5) * wide * 0.2 * t
                pts.append((x0 + sway - off * wide * .25 * t, cy - k * wide * .22 - n * .2, 2 + tl * t * (0.3 + 0.7 * g)))
                rs.append(max(0.1, wide * .62 * fat * g * (1 - t) ** .75 * (0.72 + 0.5 * math.sin(min(1, t * 2.6) * math.pi * .5)) * (1 + .13 * math.sin(ph * 1.0 + t * 9))))
            tube(pts, rs, Mat("fire", light=lum, edge=False), 12)
    for i in range(3):
        t = (frame / 4 + rnd(i, 9)) % 1
        ball((cx + (rnd(i, 2) - .5) * wide * 2, cy, H * (.7 + .36 * t)), 0.62, Mat("fire", light=.7, thin=3, edge=False), 6)


@prop("buildings/camp4_fire_ring", frames=4, size=38)
@prop("lamon/campfire", frames=4, size=41)
def campfire(w, h, frame, size):
    d = 28
    ring_fire(w, d, True)
    flames(w / 2, d / 2 + 3, size, w * .22, frame)


@prop("tuolumne/glen_aulin_fire_ring", "may_lake/fire_ring")
@prop("buildings/camp4_fire_ring_cold", grate=True)
def cold_ring(w, h, grate=False):
    ring_fire(w, h * 1.7, False, grate=grate)


@prop("tuolumne/sunrise_fire_ring")
def ring_seats(w, h):
    """The camp's ring with stumps to sit on around it."""
    for i, (x, y) in enumerate(((8, 60), (w / 2, 76), (w - 8, 62), (8, 18), (w - 8, 20), (w / 2, 5))):
        log((x, y, 0), (x + rnd(i) - .5, y, 9), 7.4, sides=18)
    with at(w / 2 - 25, 12):
        ring_fire(50, 56, False)


@prop("tuolumne/ice_chest")
def ice_box(w, h):
    """The store's ice chest."""
    d = 14
    box(0, 1, 3, w, d - 1, h - d / 2 - 9, "white", 1.4)
    box(-.6, 0, h - d / 2 - 6, w + 1.2, d, 6, Mat("steel", "paint"), 1.6)
    rod((w * .38, -1, h - d / 2 - 4), (w * .62, -1, h - d / 2 - 4), 0.9, "iron")
    for x in (2, w - 7):
        box(x, 2, 0, 5, 4, 3.4, "iron", .4)
    from signs import text  # noqa: PLC0415
    after(lambda cv: text(cv, "ICE", w // 2 + 1, h // 2 - 1, "blue3", bold=True, shadow="blue1"))


@prop("clutter/camp_jug")
def jug(w, h):
    lathe(w / 2, 6, [(w * .48, 0), (w * .5, 1.5), (w * .5, h * .6), (w * .44, h * .72), (w * .3, h * .78)], Mat("blue"))
    lathe(w / 2, 6, [(w * .3, h * .76), (w * .32, h * .78), (w * .32, h * .88), (w * .1, h * .92)], "white")
    tube([(w * .12, 6, h * .74), (w * .2, 6, h * 1.0), (w * .8, 6, h * 1.0), (w * .88, 6, h * .74)], 0.7, "iron")
    box(w * .4, -1.4, 2.4, 3, 2.4, 2.2, "white", .3)
    after(lambda cv: cv.hl(3, int(h * .55), w - 6, "blue4"))


@prop("clutter/camp_stove")
def stove(w, h):
    """A two-burner camp stove, its lid up as a windscreen."""
    box(0, 0, 0, w, 11, 6, "green", .6)
    box(1.4, .8, 5.6, w - 2.8, 9.4, 0.7, "iron", 0)
    with at(0, 11, 5.5, (-10, 0, 0)):
        box(0, 0, 0, w, 1.2, h - 12, "green", .4)
    for s in (-1, 1):
        x = w / 2 + s * w * .24
        lathe(x, 5.4, [(3.6, 6), (3.6, 7), (2, 7.2)], "iron", 16)
        for a in range(4):
            c, q = math.cos(a * math.pi / 4) * 4.6, math.sin(a * math.pi / 4) * 4.2
            rod((x - c, 5.4 - q, 7.6), (x + c, 5.4 + q, 7.6), 0.4, Mat("steel", thin=1.5), sides=6)
        rod((x, -1, 3), (x, 0, 3), 1.2, "steel")
        box(w / 2 + s * w * .49 - .5, 3, 5, 1, 9, 5, "green", .2)


@prop("clutter/camp_lantern")
def lantern(w, h):
    post(w / 2, 5, 0, 2.6, h - 21)
    with at(w / 2, 5, h - 22):
        lamp_head(w / 2, 17)


def lamp_head(r, tall):
    """A mantle lantern round its own middle, foot at z = 0."""
    lathe(0, 0, [(r, 0), (r, 1.4), (r * .7, 2.6)], "green")
    lathe(0, 0, [(r * .62, 2.4), (r * .7, tall * .4), (r * .56, tall * .66)], Mat("glow", light=0.58))
    lathe(0, -r * .5, [(r * .22, 3.4), (r * .26, tall * .42), (r * .12, tall * .6)], Mat("glow", light=1.0, edge=False))
    for a in range(5):
        t = a / 5 * math.tau - 1.2
        rod((r * .8 * math.cos(t), r * .8 * math.sin(t), 2), (r * .7 * math.cos(t), r * .7 * math.sin(t), tall * .68), .35, Mat("iron", thin=1.7), sides=6)
    lathe(0, 0, [(r, tall * .66), (r * .96, tall * .7), (r * .5, tall * .84), (r * .3, tall * .92), (.4, tall * .95)], "green")


@prop("clutter/camp_boots")
def boots(w, h):
    for i, x in enumerate((w * .22, w * .76)):
        with at(x, 6 - i * 2, 0, (0, 0, 8 - 16 * i)):
            b = w * .19
            slab([(-b, 4), (b, 4), (b * 1.05, -3), (b * .7, -6), (-b * .7, -6), (-b * 1.05, -3)], 0, 1.6, "rubber", .4)
            ball((0, -2.4, 2.8), (b, 3.6, 2.6), Mat("darkwood", "matte", gain=1.25))
            lathe(0, 1.2, [(b * .98, 1.4), (b * .9, 5), (b * .95, h - 4), (b * 1.05, h - 3.4)], Mat("darkwood", "matte", gain=1.25), 16)
            lathe(0, 1.2, [(b * 1.05, h - 3.8), (b * 1.05, h - 3), (b * .7, h - 3)], "canvas", 16)
            for k in range(3):
                rod((-b * .5, -1.9 + k * .5, 4.4 + k * 1.7), (b * .5, -1.9 + k * .5, 4.6 + k * 1.7), .4, Mat("gold", "matte", thin=1.6), sides=5)


def haul(w, h, ramp="red"):
    lathe(w / 2, w / 2, [(w * .46, 0), (w * .5, 2), (w * .5, h * .78), (w * .44, h * .84)], Mat(ramp, "matte"), 20, .8)
    lathe(w / 2, w / 2, [(w * .52, h * .74), (w * .54, h * .8), (w * .4, h * .9), (w * .1, h * .93)], Mat(ramp, "matte", gain=1.2), 20, .8)
    for s in (-1, 1):
        x = w / 2 + s * w * .24
        tube([(x, w * .05, 1), (x, w * .04, h * .5), (x, w * .04, h * .76)], .8, Mat("iron", "matte", thin=1.3), 6)
        box(x - 1.1, -.6, h * .46, 2.2, 1.4, 2.2, "steel", .2)
    tube([(w * .3, w / 2, h * .9), (w * .38, w / 2, h * 1.0), (w * .62, w / 2, h), (w * .7, w / 2, h * .9)], .7, "iron", 6)


@prop("clutter/camp_haulbag")
def haulbag(w, h):
    haul(w, h - 3)


@prop("clutter/camp_rope")
def rope_coil(w, h):
    r = (w - 5) / 2
    m, n = Mat("red", "cloth", thin=1.1), Mat("orange", "cloth", thin=1.1)
    for s in range(3):
        for k in range(3):
            rr = r - k * 2.1 - s * .8 - .8
            tube([(r + rr * math.cos(a / 30 * math.tau) + s * .5, r * .95 + rr * .95 * math.sin(a / 30 * math.tau), 1 + s * 1.9 + .5 * math.sin(a + k))
                  for a in range(30)], 1.15, n if (k + s) % 4 == 1 else m, 7, close=True)
    tube([(r * 1.8, r * .8, 1), (w - 3, r * .4, 1), (w - 1, 0, 1)], 1.1, m, 7)
    tube([(r * .8, r * .1, 1), (r * .85, r * .15, 6), (r * .95, r * .5, 6.4)], 1.1, "canvas", 7)


@prop("clutter/camp_crashpad", ramp="blue")
@prop("buildings/camp4_crash_pad", ramp="red")
def crashpad(w, h, ramp):
    """A folded bouldering pad on its edge, buckles and straps to the front."""
    d = 10
    b = h - d / 2
    m = Mat(ramp, "cloth")
    box(0, 0, 0, w, d * .52, b * .98, m, 2.0)
    box(.4, d * .5, 0, w - .8, d * .5, b, Mat(ramp, "cloth", gain=.8), 2.0)
    for x in (w * .24, w * .76):
        box(x - 1.6, -.6, 0, 3.2, .8, b * .97, Mat("iron", "matte"), .2)
        box(x - 1.6, -.4, b * .97, 3.2, d, .8, Mat("iron", "matte"), .2)
        box(x - 2.6, -1.3, b * .5, 5.2, 1, 3.6, "steel", .4)
    box(w / 2 - 5, -.5, b * .62, 10, .7, 3.6, "white", .2)


@prop("clutter/suitcases")
def suitcases(w, h):
    s = w * .6
    b = h * .5
    box(0, 0, 0, s, 9, b, Mat("wood", "matte"), 1)
    for x in (s * .2, s * .74):
        box(x, -.5, 0, 1.8, 9.8, b + .5, "brass", .2)
    tube([(s * .4, -.4, b * .6), (s * .4, -1.6, b * .6), (s * .62, -1.6, b * .6), (s * .62, -.4, b * .6)], .6, "iron", 6)
    box(1.5, 2, b + .4, s - 3, 7, h - b - 4, Mat("green", "matte"), .9)
    rod((s * .35, 5, h - 3), (s * .65, 5, h - 3), .7, "iron")
    r = (w - s) / 2
    lathe(s + r, r, [(r * .94, 0), (r * .94, h * .3)], "canvas")
    lathe(s + r, r, [(r, h * .28), (r, h * .4), (r * .9, h * .43)], Mat("canvas", gain=1.15))
    lathe(s + r, r, [(r * .97, h * .12), (r * .97, h * .17)], Mat("red", "matte"))


@prop("vogelsang/pack_boxes")
def pack_boxes(w, h):
    """Mule panniers under a canvas-wrapped top load, roped down."""
    d, b = 14, h * .5
    q = w / 2
    for i in range(2):
        for k in range(3):
            plank(i * q + .2, 0, k * b / 3, q - .6, d, b / 3 - .3, "wood")
        for x in (i * q + 2, (i + 1) * q - 5):
            box(x, -.6, 0, 3, .8, b, "darkwood:z", .2)
        box(i * q + q / 2 - 3.5, -.9, b * .58, 7, 1, 3, "iron", .3)
    sheet(lambda u, v: (q + (q - 5) * math.cos(u * math.tau) * math.sin(v * math.pi) ** .6, d / 2 + d * .55 * math.sin(u * math.tau) * math.sin(v * math.pi) ** .6,
                        b + (h - b - 5) * (.5 - .5 * math.cos(v * math.pi)) + .7 * math.sin(u * 19 + v * 7)), 40, 14, "canvas", 0)
    for x in (q - 13, q, q + 13):
        k = math.sqrt(max(.1, 1 - ((x - q) / (q - 4)) ** 2))
        tube([(x, d / 2 - d * .6 * k * math.cos(t), b + (h - b - 4) * (.5 + .52 * math.sin(t) * k)) for t in (i / 8 * math.pi - .4 for i in range(9))], .65, Mat("wood", "matte", thin=1.5), 6)


def cloth(x, y, z, w, h, mat, seed=0, wave=1.0):
    """Washing hung by its top edge: folds deepen toward the hem."""
    p = rnd(seed, 3) * 6
    return sheet(lambda u, v: (x + w * u, y + wave * math.sin(u * 9 + p) * (.3 + v) + .5 * math.sin(v * 5 + p), z - h * v), 16, 10, mat, .7)


def shirt(x, y, z, w, h, mat, seed=0):
    cloth(x + w * .2, y, z, w * .6, h, mat, seed, .7)
    for s in (-1, 1):
        with at(x + w * (.5 + s * .28), y, z, (0, s * 24, 0)):
            cloth(-w * .13, 0, 0, w * .26, h * .52, mat, seed + s, .5)


def line_between(w, h, sag=3, r=2.6, top=5):
    for x in (r, w - r):
        post(x, 2, 0, r, h - 1.4)
    z = h - top
    f = lambda t: z - sag * math.sin(math.pi * t)  # noqa: E731
    tube([(2 * r + (w - 4 * r) * i / 12, 2, f(i / 12)) for i in range(13)], .5, Mat("canvas", thin=2), 5)
    return f


@prop("clutter/camp_clothesline", "curry/clothesline", "merced_lake/clothesline")
def clothesline(w, h):
    f = line_between(w, h)
    inner = w - 12
    n = max(2, inner // 15)
    s = inner / n
    c = ["red", "white", "blue", "gold", "green", "canvas"]
    k0 = int(rnd(1) * 6)
    for k in range(n):
        x = 6 + k * s + 1.2
        z = f((x + s / 2 - 5) / (w - 10)) + .4
        m = Mat(c[(k + k0) % 6], "cloth")
        tall = min(h - 13, 13 + (k * 7 + k0) % 9)
        if (k + k0) % 3 == 1:
            shirt(x - 1, 1.4, z, s, tall, m, k)
        else:
            cloth(x, 1.4, z, s - 3, tall, m, k)
            cloth(x, 1.0, z - tall + 5, s - 3, 1.6, Mat("gold" if m.ramp != "gold" else "red", "cloth"), k)
        for q in (x + 1.6, x + s - 5):
            box(q, .4, z - 1.4, 1.2, 1, 3, "canvas:z", 0)


@prop("buildings/camp4_sar_shirts")
def sar_shirts(w, h):
    """The rescue team's yellow shirts on their line."""
    f = line_between(w, h - 5, 2, 3, 6)
    ball((w - 3.4, 2, h - 4), 3.4, "red")
    s = (w - 14) / 3
    for k in range(3):
        shirt(7 + k * s + .6, 1.4, f((k + .5) / 3) + .5, s - 1.2, h - 24, Mat("gold", "cloth", gain=1.12), k)
    def badge(cv):
        for k in range(3):
            x = int(7 + (k + .5) * s)
            y = int(h - f((k + .5) / 3))
            cv.hl(x - 3, y + 7, 7, "red3")
            cv.hl(x - 3, y + 9, 7, "red3")
    after(badge)


def tarp(w, h, ramp, z=0):
    d = h / DEPTH - 1
    m = Mat(ramp, "cloth", gain=.55)
    sheet(lambda u, v: (w * u, d * v, .5 + .9 * abs(math.sin(u * 11 + v * 5)) + .6 * math.sin(v * 9 - u * 6)), 40, 24, m, .4)
    for x in (2, w - 2):
        for y in (3, d - 3):
            lathe(x, y, [(1.1, 1), (1.1, 2.2)], "steel", 8)
    return d


def rack_of(x, y, n, step=5):
    """Cams and nuts laid out in a row."""
    for i in range(n):
        q = x + i * step
        c = ["red", "gold", "blue", "green", "purple"][i % 5]
        for s in (-1, 1):
            ball((q + s * .95, y, 2.6), (1.2, 2.1, 1), "steel", 8)
        rod((q, y - 1, 2.4), (q, y - 9, 2.2), .55, Mat("steel", thin=1.4), sides=6)
        rod((q - 1.3, y - 6, 2.4), (q + 1.3, y - 6, 2.4), .7, Mat(c, "matte"), sides=6)
        tube([(q, y - 9, 2), (q - 1, y - 13, 2), (q, y - 16 - i % 2 * 2, 2), (q + 1, y - 13, 2)], .8, Mat(c, "matte", thin=1.3), 6, close=True)


@prop("buildings/camp4_tarp_rack")
def tarp_rack(w, h):
    d = tarp(w, h, "blue")
    S.matrix = at(0, 0, 3).m
    coil(14, d * .62, 1, 10, Mat("red", "cloth"), 4, 1.15)
    coil(31, d * .34, 1, 9.5, Mat("green", "cloth"), 4, 1.15)
    rack_of(47, d * .82, 6)
    for i in range(6):
        x = 47 + i * 5
        tube([(x + 1.7 * math.cos(a / 10 * math.tau), d * .22 + 4.6 * math.sin(a / 10 * math.tau), 2) for a in range(10)], .6, Mat("steel", thin=1.5), 6, close=True)


@prop("buildings/camp4_tarp_bigwall")
def tarp_bigwall(w, h):
    d = tarp(w, h, "iron")
    S.matrix = at(0, 0, 3).m
    box(5, d * .1, 1, 20, d * .76, 7, Mat("red", "matte"), 2.6)
    box(6, d * .72, 1, 18, d * .2, 8, Mat("red", "matte", gain=1.2), 2.4)
    for x in (10, 18):
        box(x, d * .08, 7.6, 1.8, d * .7, .9, Mat("iron", "matte"), .2)
    for k in range(2):
        x = 33 + k * 9
        for j in range(4):
            y = d * .16 + j * d * .18
            box(x, y, 1.6, 7, 1.4, 1.2, "steel", .2)
        for q in (x + .5, x + 6.5):
            rod((q, d * .1, 1.6), (x + 3.5, d * .88, 1.6), .6, Mat("purple", "matte", thin=1.4), sides=6)
    rack_of(56, d * .86, 4)
    box(54, d * .1, 1, 20, d * .3, 4, Mat("blue", "cloth"), 1.4)


@prop("buildings/camp4_sar_litter")
def litter(w, h):
    """The rescue litter on its sawhorses, a coil of rope beside it."""
    L = w - 16
    top = h - 13
    for x in (12, L - 14):
        for s in (-1, 1):
            for y in (2, 13):
                rod((x + s * 6, y, 0), (x + s * 1.2, y, top - 3), 1.4, "wood:z")
        plank(x - 2, 0, top - 4, 4, 16, 3, "wood")
    m = Mat("orange", gain=1.05)
    for z, o in ((top + 8, 0), (top, 2)):
        tube([(o + 4, 0, z), (L - o - 4, 0, z), (L - o, 4, z), (L - o, 12, z), (L - o - 4, 16, z), (o + 4, 16, z), (o, 12, z), (o, 4, z)], 1.1, m, 8, close=True)
    for i in range(12):
        x = 4 + i * (L - 8) / 11
        tube([(x, 0, top + 8), (x, 1.5, top + .5), (x, 14.5, top + .5), (x, 16, top + 8)], .5, Mat("steel", thin=1.3), 5)
    box(5, 3, top + 1, L - 10, 10, 3.6, Mat("iron", "cloth"), 1.4)
    for x in (L * .26, L * .5, L * .74):
        box(x, -1, top + .6, 3.4, 1, 8, Mat("red", "matte"), .2)
        box(x, -.5, top + 4.6, 3.4, 16, 1, Mat("red", "matte"), .2)
    with at(w - 9, 5, 0, (62, 0, 0)):
        coil(0, 8, 0, 8.4, Mat("steel", "cloth"), 3, 1.3)


@prop("buildings/camp4_slackline", fit=False)
def slackline(w, h):
    sag = h / 2 - 3
    mid = h / 2 + 1
    f = lambda t: mid - sag * math.sin(math.pi * t) + 1  # noqa: E731
    tube([(7 + (w - 14) * i / 40, 1, f(i / 40)) for i in range(41)], 1.0, Mat("gold", "cloth", gain=1.1), 8)
    for x in (0, w - 7):
        box(x, -.5, mid - 3, 7, 5, 6, Mat("blue", "cloth"), 1)
    box(11, -.4, mid - 2.4, 7, 3, 4.6, "steel", .8)


@prop("lamon/camp_tent", ramp="canvas")
@prop("buildings/camp4_tent_canvas", ramp="canvas")
def a_frame(w, h, ramp):
    """A ridge tent from the front: canvas drawn tight over the ridge pole,
    its door tied back on the dark inside."""
    d = 20
    cx, half = w / 2, w / 2 - 4
    top = h - 6
    m, inner = Mat(ramp, "cloth", gain=1.15), Mat(ramp, "cloth", gain=.7)
    plate([(cx - half, 0), (cx + half, 0), (cx, top - 1)], d - .5, .4, "char", 0)
    for s in (-1, 1):
        def wall(u, v, s=s):
            sagv = 1.6 * math.sin(u * math.pi) * math.sin(v * math.pi)
            return (cx + s * (half * v - sagv), d * u, top * (1 - v) - sagv + .35 * math.sin(u * 13) * v)
        sheet(wall, 16, 14, m, .5)
        # the front, split down the middle
        def front(u, v, s=s):
            e = half * v
            i = max(0, (v - .3)) * half * .62
            x = i + (e - i) * u
            return (cx + s * x, .4 + .7 * math.sin(u * 8) * v, top * (1 - v))
        sheet(front, 14, 16, Mat(ramp, "cloth", gain=1.3 if s < 0 else 1.05), .5)
        tube([Vector(front(0, .3 + .7 * i / 8)) + Vector((s * .8, -.8, 0)) for i in range(9)], 1.0, inner, 7)
        rod((cx + s * half * .06, -.2, top * .94), (cx + s * half, -.2, .5), .5, Mat(ramp, "cloth", gain=1.2), sides=6)
        rod((cx + s * (w / 2 - .6), 1, 0), (cx + s * (w / 2 - .6), 1, 3), .7, "wood:z", sides=6)
        rod((cx + s * (w / 2 - .6), 1, 2.4), (cx + s * half * .55, .2, top * .45), .35, Mat("canvas", "matte", thin=1.7), sides=5)
        for k in (.42, .72):
            tube([Vector(wall(0, .02 + .98 * i / 8)) + Vector((-s * (half * (1 - k)) * i / 8, -.7, 0)) for i in range(3, 9)], .3, inner, 5)
    slab([(cx - half, 1), (cx + half, 1), (cx + half, d), (cx - half, d)], 0, .3, "char", 0)
    box(cx - half * .3, 6, .3, half * .75, 10, 4, Mat("red", "cloth"), 1.8)
    ball((cx + half * .3, 8, 4.4), (3.6, 4, 2), "white")
    rod((cx, -.6, 0), (cx, -.6, h - .5), 1.0, "wood:z")
    rod((cx, -1, top + .4), (cx, d, top + .4), 1.2, "wood:y")


@prop("buildings/camp4_tent_tarp")
def tarp_tent(w, h):
    """A blue tarp slung over a line, a bag and a mat under it."""
    cx, half, top, d = w / 2, w / 2 - 4, h - 8, 18
    m = Mat("blue", "cloth", gain=1.15)
    for s in (-1, 1):
        sheet(lambda u, v, s=s: (cx + s * half * v, d * u - .5, top - (top - 5) * v - 2.2 * math.sin(v * math.pi) * (1 - .4 * math.sin(u * math.pi)) + .4 * math.sin(u * 11 + v * 9)), 14, 14, m, .6)
        rod((cx + s * (w / 2 - .6), 0, 0), (cx + s * (w / 2 - .6), 0, 3), .7, "wood:z", sides=6)
        rod((cx + s * (w / 2 - .6), 0, 2.6), (cx + s * half, 0, 5.4), .4, Mat("canvas", "matte", thin=1.7), sides=5)
    sheet(lambda u, v: (cx + (u - .5) * 2 * half * v, d, top - (top - 3) * v), 10, 6, Mat("blue", "cloth", gain=.55), .4)
    slab([(cx - half * .8, 0), (cx + half * .8, 0), (cx + half * .8, d), (cx - half * .8, d)], 0, .3, "char", 0)
    box(cx - 17, 1, .3, 34, 13, 2.4, Mat("green", "matte"), .8)
    box(cx - 14, 2, 2.6, 26, 10, 5, Mat("red", "cloth"), 2.2)
    ball((cx + 14, 6, 6), (4, 4.6, 2.6), "white")
    lathe(cx + half * .55, 2, [(3.6, 0), (4, 1), (4, 7), (3.2, 8)], Mat("gold", "matte"))
    rod((cx, -.6, 0), (cx, -.6, h - .5), 1.1, "wood:z")
