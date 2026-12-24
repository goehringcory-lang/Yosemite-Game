"""The rental raft: tubes, floor, thwarts, a grab line and a dry bag."""
from __future__ import annotations

import math

import numpy as np

import view
import studio
from studio import Mat, at, ball, fresh, tube

studio.draw.RAMPS.update({
    "raft": ["5a2a24", "8a4026", "b85828", "e07a30", "f4a25a", "fdd89e"],
    "deck": ["2b2c38", "3a3c4b", "4c4f61", "61657a", "7b8094", "9ba0b2"],
    "line": ["8d7c70", "b3a28c", "d6c8ac", "ece2ca", "faf4e4", "fffdf4"],
})

## Half its straight side, the turn at its ends and its tubes, in game px. The
## people sit by these (RaftSprite.TUBE_OUT and TUBE_UP) and RaftBody bumps by
## them (HULL_R, HULL_AHEAD).
STRAIGHT, TURN, FAT, TALL = 25.0, 13.0, 7.0, 5.7
KICK = 2.8
THWARTS = (-9.5, 13.5)
BAG = (2.6, 3.4)
FRAME = (112, 96)
PIVOT = (56, 52)
HEADINGS = 32
GRID = (8, 4)


def ring(n, out=0.0, a=STRAIGHT, r=TURN):
    """n points round the middle of the tube, [out] px outside it."""
    whole = 4 * a + 2 * math.pi * r
    for i in range(n):
        s = whole * i / n
        if s < 2 * a:
            x, y, nx, ny = s - a, r, 0, 1
        elif s < 2 * a + math.pi * r:
            t = math.pi / 2 - (s - 2 * a) / r
            nx, ny = math.cos(t), math.sin(t)
            x, y = a + r * nx, r * ny
        elif s < 4 * a + math.pi * r:
            x, y, nx, ny = a - (s - 2 * a - math.pi * r), -r, 0, -1
        else:
            t = -math.pi / 2 - (s - 4 * a - math.pi * r) / r
            nx, ny = math.cos(t), math.sin(t)
            x, y = -a + r * nx, r * ny
        yield x + nx * out, y + ny * out, nx, ny


def lift(x):
    """How high the middle of the tube rides: up at the ends."""
    return TALL * 0.42 + KICK * (abs(x) / (STRAIGHT + TURN)) ** 4


def skin(n, out, up, fat, tall, mat, sides=20, a0=0.0, a1=math.tau, smooth=True):
    """A tube (or a strip of one, from angle [a0] to [a1]) round the raft."""
    full = a1 - a0 >= math.tau - 1e-6
    m = sides if full else sides + 1
    v, f = [], []
    pts = list(ring(n))
    for x, y, nx, ny in pts:
        z = lift(x)
        for k in range(m):
            t = a0 + (a1 - a0) * k / sides
            c, s = math.cos(t), math.sin(t)
            v.append((x + nx * (c * fat + out), y + ny * (c * fat + out), z + up + s * tall))
    for i in range(n):
        j = (i + 1) % n
        for k in range(sides):
            l = (k + 1) % m
            f.append((i * m + k, i * m + l, j * m + l, j * m + k))
    ob = studio._object(v, f, mat, smooth=smooth)
    import bmesh  # noqa: PLC0415
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(ob.data)
    bm.free()
    if smooth:
        ob.data.polygons.foreach_set("use_smooth", [True] * len(ob.data.polygons))
    return ob


def hull(rubber):
    skin(150, 0, 0, FAT, TALL, Mat(rubber, "paint", scale=0.5))


def seams(rubber):
    """Where one chamber of the tube is glued to the next."""
    for s in (0.06, 0.30, 0.44, 0.56, 0.80, 0.94):
        pts = list(ring(400))
        x, y, nx, ny = pts[int(s * 400) % 400]
        z = lift(x)
        tube([(x + nx * math.cos(t) * (FAT + 0.05), y + ny * math.cos(t) * (FAT + 0.05), z + math.sin(t) * (TALL + 0.05))
              for t in (math.tau * k / 24 for k in range(24))], 0.42, Mat(rubber, "paint", gain=0.55), 6, close=True)


def grab_line(loops=12):
    """The safety line slung round the outside, held up by a patch at each end
    of every loop. It hangs low enough that the far side's is out of sight."""
    pts, n, high = [], loops * 10, 26
    for i, (x, y, nx, ny) in enumerate(ring(n)):
        t = math.radians(high - 30 * abs(math.sin(math.pi * i * loops / n)))
        r = FAT + 0.7
        pts.append((x + nx * math.cos(t) * r, y + ny * math.cos(t) * r, lift(x) + math.sin(t) * (TALL + 0.7)))
    tube(pts, 0.6, Mat("line", "matte", gain=1.6), 6, close=True)
    t = math.radians(high)
    for x, y, nx, ny in ring(loops):
        ball((x + nx * math.cos(t) * FAT, y + ny * math.cos(t) * FAT, lift(x) + math.sin(t) * TALL), (1.5, 1.5, 1.3), Mat("rubber", "matte", gain=0.9), 10)


def bow_line():
    """A line coiled on the bow, which also tells you which end is which."""
    x = STRAIGHT + TURN
    z = lift(x) + TALL
    pts = []
    for j in range(46):
        t, r = math.tau * j / 16, 0.5 + 2.7 * j / 45
        pts.append((x + math.cos(t) * r * 0.8, math.sin(t) * r * 1.2, z + 0.5 - 0.09 * r * r * 0.5))
    pts += [(x + 4.4, 3.6, z - 1.6), (x + 6.4, 2.0, z - 4.0)]
    tube(pts, 0.7, Mat("canvas", "matte", gain=1.25), 6)


def floor():
    """An air floor: three beams running fore and aft."""
    for k in (-1, 0, 1):
        r = TURN / 1.9
        y = k * r * 1.05
        half = STRAIGHT + math.sqrt(max((TURN - 2) ** 2 - y * y, 1)) - r * 0.4
        with at(0, y, 0.1, scale=(1, 1, 0.34)):
            tube([(-half, 0, 0), (-half + 3, 0, 0), (half - 3, 0, 0), (half, 0, 0)], [r * 0.6, r * 0.98, r * 0.98, r * 0.6], Mat("deck", "matte", gain=1.2), 16)


def thwart(x, rubber):
    y = TURN - 1
    tube([(x, -y, TALL * 0.75), (x, y, TALL * 0.75)], [TALL * 0.62] * 2, Mat(rubber, "paint", gain=0.9, scale=0.5), 18)


def bag(x, y):
    """A dry bag, rolled shut and strapped down."""
    with at(x, y, 4.6, (0, 0, 14)):
        tube([(-5.6, 0, 0), (-4.8, 0, 0), (3.8, 0, 0), (4.8, 0, 0)], [2.6, 3.5, 3.5, 2.6], Mat("blue", "paint", gain=1.15), 18)
        tube([(5.4, -2.6, 0.4), (5.8, 0, 0.8), (5.4, 2.6, 0.4)], 0.9, Mat("blue", "paint", gain=0.8), 8)
        tube([(-0.6, math.cos(t) * 3.7, math.sin(t) * 3.7) for t in (math.pi * j / 10 for j in range(11))], 0.6, "rubber", 6)


def raft(heading=0.0, rubber="raft", loaded=True):
    """The raft on y = 0, z = 0 with its bow at [heading] degrees, turning
    clockwise as the picture shows it. Gives how many of S.mats are its tubes
    and what's tied to them."""
    with at(PIVOT[0], 0, 0, (0, 0, -heading)):
        hull(rubber)
        seams(rubber)
        grab_line()
        bow_line()
        tubes = len(studio.S.mats)
        floor()
        for x in THWARTS:
            thwart(x, rubber)
        if loaded:
            bag(*BAG)
    return tubes


def shift(dy):
    """Slides what's modelled [dy] px up the picture, which reads the same as
    away over the ground."""
    import bpy  # noqa: PLC0415
    from mathutils import Matrix  # noqa: PLC0415
    for ob in bpy.context.scene.objects:
        if ob.type == "MESH":
            ob.data.transform(Matrix.Translation((0, dy, 0)))


def at_heading(i, samples=20):
    """(the whole raft, its near tube alone) at step [i] of HEADINGS."""
    w, h = FRAME
    fresh(3)
    heading = 360.0 * i / HEADINGS
    tubes = raft(heading)
    shift((h - PIVOT[1]) / view.FLAT)
    cv = view.picture(w, h, samples=samples)
    x, y, _, m = view.ground()
    x = x - PIVOT[0]
    y = y - (h - PIVOT[1]) / view.FLAT
    a = math.radians(heading)
    # back to the raft's own frame, then which way out of it that bit of tube is
    rx = x * math.cos(a) - y * math.sin(a)
    ry = x * math.sin(a) + y * math.cos(a)
    ox, oy = rx - np.clip(rx, -STRAIGHT, STRAIGHT), ry
    n = np.hypot(ox, oy) + 1e-6
    toward = -(-ox * math.sin(a) + oy * math.cos(a)) / n
    near = (m > 0) & (m <= tubes) & (toward > 0.12)
    solid = cv.a[..., 3] > 0
    ink = solid & (m == 0)
    grown = near.copy()
    grown[1:] |= near[:-1]
    grown[:-1] |= near[1:]
    grown[:, 1:] |= near[:, :-1]
    grown[:, :-1] |= near[:, 1:]
    front = np.where((solid & (near | (ink & grown)))[..., None], cv.a, 0).astype(np.uint8)
    return view.shade(cv.a.copy()), front


def paddle(a, b, y_blade=0):
    """A paddle laid from its grip at [a] to its blade at [b]."""
    from mathutils import Vector  # noqa: PLC0415
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    tube([a, b - d * 9], 0.95, "cut", 8)
    side = Vector((-d.y, d.x, 0)).normalized()
    tube([a - side * 2.2, a + side * 2.2], 1.0, "cut", 8)
    with at(*(b - d * 10), (0, -math.degrees(math.asin(d.z)), math.degrees(math.atan2(d.y, d.x)))):
        studio.slab([(0, -0.9), (3, -3.1), (9.5, -3.3), (11.5, -2), (11.5, 2), (9.5, 3.3), (3, 3.1), (0, 0.9)], -0.5, 1.0, Mat("gold", "paint", gain=1.1), 0.4)


def parked():
    """The next one out: a raft on the sand with its paddles laid in it."""
    w, h = 100, 49
    fresh(5)
    with at(w / 2 - PIVOT[0], 27, 0):
        raft(4.0, loaded=False)
        with at(PIVOT[0], 0, 0, (0, 0, -4)):
            paddle((-26, -7, 7.2), (20, 6, 7.6))
            paddle((30, -6, 7.4), (-17, 5, 7.8))
    return on_the_sand(w, h)


def stack(count=3, rise=9):
    """[count] rafts laid one on another."""
    w, h = 100, 49 + rise * (count - 1)
    fresh(6)
    for i in range(count):
        with at(w / 2 - PIVOT[0] + (0, 2, -1, 1)[i % 4], 27, i * rise):
            raft(4.0 + (0, 180, 2, 181)[i % 4], loaded=False)
    return on_the_sand(w, h)


def on_the_sand(w, h):
    return view.shade(view.picture(w, h, sun=view.ASHORE, samples=24).a, ((1, 1), (2, 2)))
