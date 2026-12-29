"""Things to sit, lie and eat at, modelled for solid.py: each a function of the
sprite's width and height that returns a Model, standing where the old picture
stood (its foot a pixel over the bottom edge)."""
from __future__ import annotations

import math

import numpy as np

from solid import Model, kit, mat

WALNUT, OAK, HONEY, PINE = mat("734528", "wood"), mat("9a643a", "wood"), mat("b88148", "wood"), mat("d0a468", "wood")
DARK = mat("573422", "wood")
BRASS, IRON, STEEL = mat("O2", "metal"), mat("G1", "metal"), mat("G3", "metal")
WHITE, LINEN, PAPER = mat("N", "cloth"), mat("G5", "cloth"), mat("N")
GREEN, GOLD, RED, LEATHER = mat("P1", "cloth", 0.2), mat("O1", "cloth", 0.4), mat("R", "cloth"), mat("B2", "gloss")
VELVET, CHINTZ, TEAL = mat("a83a34", "cloth"), mat("e0cda0", "cloth"), mat("W1", "cloth", 0.4)
FLAME, WAX = mat("A3", "glow"), mat("N", "plain", 0.5)
CHINA, GLASS = mat("N", "gloss"), mat("W4", "gloss")
FOODS = [mat("A1", "gloss"), mat("P3", "plain"), mat("O2", "plain"), mat("R", "gloss"), mat("T1", "plain")]
rnd = kit.hash2


# ------------------------------------------------------------- small things

def plate(M, x, y, z, r=4, food=None):
    M.lathe(x, y, [(r * 0.6, z), (r, z + 1), (r * 0.72, z + 0.9)], CHINA, flat=0.42, seg=16)
    if food is not None:
        M.ball(x - 0.4, y, z + 1.2, r * 0.5, FOODS[food % 5], r * 0.28, 1.2, lump=0.15)


def cup(M, x, y, z, m=CHINA, r=1.7, h=3.4):
    M.cyl(x, y, z, z + h, r * 0.8, m, r1=r, flat=0.42, seg=12)


def glass(M, x, y, z):
    M.cyl(x, y, z, z + 5, 1.4, GLASS, flat=0.42, seg=10)


def candle(M, x, y, z, h=7, r=1, holder=BRASS):
    M.cyl(x, y, z, z + 1.5, 2.4, holder, flat=0.42, seg=12)
    M.cyl(x, y, z + 1.5, z + h, r, WAX, seg=10, flat=0.42)
    M.ball(x, y, z + h + 1.8, 1, FLAME, 0.7, 2)


def book(M, x, y, z, w, d, t, c, turn=0):
    M.box(x, x + w, y, y + d, z, z + t, mat(c, "cloth"), ch=0.3)
    if t >= 2:
        M.box(x + 0.8, x + w + 0.15, y - 0.12, y + d - 0.5, z + 0.6, z + t - 0.6, PAPER, ch=0.1)


def books(M, x, y, z, cols, w=11, d=5, seed=3):
    for i, c in enumerate(cols):
        t = 2 + (i + seed) % 2
        book(M, x + (rnd(i, 1, seed) - 0.5) * 3, y, z, w - (rnd(i, 2, seed) * 2.5), d, t, c)
        z += t
    return z


def bottle(M, x, y, z, c="P2", h=9, r=1.9):
    M.lathe(x, y, [(r, z), (r, z + h * 0.55), (r * 0.4, z + h * 0.75), (r * 0.4, z + h)], mat(c, "gloss"), flat=0.42, seg=12)
    M.cyl(x, y, z + h * 0.15, z + h * 0.45, r + 0.12, PAPER, seg=12, flat=0.42, ch=0.1)


def jar(M, x, y, z, c, h=7, r=2.6, lid=BRASS):
    M.lathe(x, y, [(r, z), (r, z + h * 0.72), (r * 0.8, z + h * 0.82)], mat(c, "gloss"), flat=0.42, seg=14)
    M.cyl(x, y, z + h * 0.82, z + h, r * 0.92, lid, flat=0.42, seg=14, ch=0.3)


def flowers(M, x, y, z, cols=("R", "N", "O2")):
    M.lathe(x, y, [(1.2, z), (2, z + 2.5), (1.1, z + 5)], mat("W2", "gloss"), flat=0.42, seg=12)
    for i in range(7):
        a, r = i * 2.4, 1.5 + 2 * rnd(i, 1, 5)
        px, pz = x + math.cos(a) * r * 1.3, z + 7.5 + math.sin(a) * r * 0.8
        M.ball(px, y + (i % 3) - 1, pz, 1.25, mat(cols[i % len(cols)]) if i % 3 else mat("P2"), 1.2, 1.2)


def lampshade(M, x, y, z, r0, r1, h, m):
    """A lit shade: brighter toward its foot, where the bulb is."""
    M.lathe(x, y, [(r0, z), (r0 * 0.99, z + 0.8), (r1, z + h - 0.6), (r1 * 0.85, z + h)], m, flat=0.36, seg=24)
    M.lathe(x, y, [(r0 + 0.2, z), (r0 + 0.2, z + 1.2)], m._replace(lift=m.lift - 1), flat=0.36, seg=24)
    for i in range(5):
        k = -0.7 + 0.35 * i
        c = math.sqrt(1 - k * k) * 0.36 + 0.02
        M.tube([(x + r0 * k, y - r0 * c, z + 1), (x + r1 * k, y - r1 * c, z + h - 1)], 0.3, m._replace(lift=m.lift - 0.5), seg=4)


def banker(M, x, y, z):
    M.cyl(x, y, z, z + 1.3, 3.6, BRASS, flat=0.42)
    M.cyl(x, y, z + 1.3, z + 8, 0.8, BRASS, seg=8)
    M.lathe(x, y, [(7, z + 7.5), (6.4, z + 9), (4, z + 11.5), (1.2, z + 12.3)], mat("P2", "gloss", 0.4), flat=0.42, seg=24)


def sheet_of(M, x, y, z, w, d, c=PAPER, art=None):
    M.box(x, x + w, y, y + d, z, z + 0.35, c, ch=0.05)
    if art is not None:
        M.decal(art, x, 0)


def splay(M, x, y, z0, z1, m, dx=0, dy=0, r=1.6, r1=None):
    """A turned leg from its top down to a foot pushed out by dx, dy."""
    M.tube([(x, y, z1), (x + dx, y + dy, z0)], r, m, r1=r1 or r * 0.8, seg=8, grain="z")


# ----------------------------------------------------------- upholstery

def upholstered(cloth, arms=13, pillow=(), frame=None, crest=False, buttons=True, stud=None, figure=None, legs=WALNUT):
    def make(w, h):
        M = Model()
        x0, x1 = 2, w - 2
        d = 15                       # the seat's depth, in rows
        top = h - 4                  # rows from the foot to the crest
        back_z = top - d - 1         # the back's height, standing at the seat's rear
        # legs and the rail under the seat
        for x in (x0 + 4, x1 - 5):
            M.cyl(x, 2, 0, 5, 1.6, frame or legs, r1=2, seg=10)
        M.box(x0 + 3, x1 - 3, 1, d, 4, 9, frame or cloth, ch=1)
        bx0, bx1 = x0 + arms * 0.55, x1 - arms * 0.55
        mid = (bx0 + bx1) / 2
        # the back: padded, a little rolled over at its top
        if crest:
            n = max(9, int((bx1 - bx0) / 4))
            hump = lambda u: 5 * (1 - (2 * u - 1) ** 2)
            M.sheet(lambda u, v: (bx0 + (bx1 - bx0) * u, d - 1 + 3 * v - 2.2 * math.sin(math.pi * min(1, v * 1.05)), 8 + (back_z - 12 + hump(u)) * v), n * 2, 10, cloth)
            M.tube([(bx0 + (bx1 - bx0) * k / 20, d + 1, back_z - 3.4 + hump(k / 20)) for k in range(21)], 1.7, frame)
            M.ball(mid, d - 1, back_z + 3, 4, frame, 2, 2.4)
            M.ball(mid, d - 2.2, back_z + 3, 1.8, frame, 1, 1.2)
        else:
            M.cushion(bx0, bx1, d - 3, d + 4, 6, back_z, cloth, sq=0.28, seg=48)
        # tufts: buttons pulled into the padding
        if buttons:
            for r in range(2):
                for i in range(int((bx1 - bx0 - 10) / 9) + 1):
                    bx = bx0 + 8 + i * 9 + (4.5 if r else 0)
                    if bx < bx1 - 6:
                        M.ball(bx, d - 2.9 - (0.4 if crest else 0), back_z - 5 - r * 5, 0.9, stud or cloth._replace(lift=-2.2), 0.5, 0.9, part=False)
        # seat cushions
        inner = (x0 + arms - 1.5, x1 - arms + 1.5)
        n = max(1, round((inner[1] - inner[0]) / 38))
        cw = (inner[1] - inner[0]) / n
        for i in range(n):
            M.cushion(inner[0] + i * cw + 0.2, inner[0] + (i + 1) * cw - 0.2, -0.5, d, 7.5, 14.5, cloth, sq=0.3)
        if figure == "rose":
            for i in range(int((x1 - x0) / 7)):
                rx, rz = bx0 + 6 + rnd(i, 1, 7) * (bx1 - bx0 - 12), back_z - 3 - rnd(i, 2, 7) * 9
                M.ball(rx, d - 3, rz, 1.5, mat("S"), 0.5, 1.4)
                M.ball(rx + 1.8, d - 3, rz - 0.8, 0.9, mat("P2"), 0.4, 0.9)
        if figure in ("dots", "plus") or stud:
            for i in range(int((inner[1] - inner[0]) / 6)):
                M.ball(inner[0] + 3 + i * 6, 0.6, 6.4, 0.8, stud or BRASS, 0.5, 0.8)
        # rolled arms: a drum end facing you, the roll running back
        for ax, s in ((x0 + arms / 2 - 0.5, -1), (x1 - arms / 2 + 0.5, 1)):
            r = arms / 2 - 0.4
            M.box(ax - r + 0.8, ax + r - 0.8, -0.6, d, 3.5, 15, cloth, ch=1.4)
            M.lathe(ax, 16.5, [(r * 0.7, -2), (r, -1), (r, d + 1), (r * 0.8, d + 2)], cloth, axis="y", flat=0.42, seg=24)
            M.lathe(ax, 16.5, [(r * 0.52, -2.5), (r * 0.52, -1.9)], frame or cloth._replace(lift=-0.6), axis="y", flat=0.42, seg=18)
            if frame:
                M.box(ax - 1, ax + 1, -1.4, 0, 3, 13, frame)
        for i, c in enumerate(pillow):
            px = inner[0] + 6.5 if i == 0 else inner[1] - 6.5
            M.ball(px, d - 5, 19, 7, mat(c, "cloth"), 2.6, 5.6, sq=0.55, seg=28)
        return M
    return make


# --------------------------------------------------------- plain seats

def chair(w, h, wood=HONEY, seat=mat("O1", "wood"), ladder=False):
    """Seen from in front: the back stands behind the seat."""
    M = Model()
    d, sz = 8, 12
    top = h - 3 - d
    for x, s in ((4, -1), (w - 4, 1)):
        splay(M, x, 1, 0, sz, wood, s * 1.2)
        M.tube([(x, d, 0), (x, d, sz), (x + s * 0.6, d + 1.5, top)], 1.3, wood, grain="z")
    M.rod(4, w - 4, 1.5, 5, 0.9, wood)
    M.box(2.2, w - 2.2, -0.5, d + 0.5, sz, sz + 2.4, seat, ch=0.9)
    if ladder:
        for z in (sz + 5, sz + 9.5, top - 2):
            M.box(4, w - 4, d + 0.4, d + 1.6, z - 1.2, z + 1.4, wood, ch=0.4)
    else:
        n = 5
        for i in range(n):
            x = 6 + (w - 12) * i / (n - 1)
            M.tube([(x, d, sz + 2), (x, d + 1.4, top - 1)], 0.62, wood, seg=6, grain="z")
        M.tube([(3 + (w - 6) * k / 8, d + 1.5, top - 1 + 1.6 * math.sin(math.pi * k / 8)) for k in range(9)], 1.7, wood)
    return M


def rocker(w, h):
    M = Model()
    wood = HONEY
    d, sz = 11, 14
    top = h - 4 - d
    for x in (6, w - 6):
        M.tube([(x, -2 + 18 * k / 8 , 0.9 + 3.2 * (k / 4 - 1) ** 2) for k in range(9)], 1.2, wood)
        for y in (1, d):
            M.tube([(x, y, 2), (x, y, sz)], 1.3, wood, grain="z")
        M.tube([(x, 1, sz), (x, 0.5, sz + 7)], 1.1, wood, grain="z")
        M.tube([(x, d, sz), (x, d + 2, top)], 1.5, wood, grain="z")
        M.box(x - 2, x + 2, -1.5, d + 1, sz + 7, sz + 8.6, wood)
    M.box(5, w - 5, 0, d, sz, sz + 2.2, mat("O1", "wood"))
    for i in range(5):
        x = 9 + (w - 18) * i / 4
        M.tube([(x, d + 0.4, sz + 2), (x, d + 1.8, top - 3)], 0.8, wood, seg=6, grain="z")
    M.box(4, w - 4, d + 1, d + 2.8, top - 5, top, wood, ch=1)
    # a red blanket over the seat, its fringe hanging
    M.cushion(8, w - 8, -1.2, d - 1, sz + 1.6, sz + 5, mat("R", "cloth"), sq=0.3)
    M.box(8.5, w - 8.5, -1.7, -0.8, sz - 5, sz + 3, mat("R", "cloth"), ch=0.3)
    M.box(8.5, w - 8.5, -1.9, -1.6, sz - 3, sz - 1.6, mat("O3", "cloth"), ch=0.1)
    return M


def stool(w, h):
    M = Model()
    top = h - 11
    for x, y, dx in ((7, 1.5, -3), (w - 7, 1.5, 3), (w / 2, 8, 0)):
        splay(M, x, y, 0, top, HONEY, dx, 0, 1.6)
    M.rod(6, w - 6, 2, 8, 0.9, HONEY)
    M.cyl(w / 2, 5, top - 2.5, top + 1.5, w / 2 - 2.5, HONEY, flat=0.46, ch=1, seg=28, grain="x")
    return M


def bench(w, h):
    M = Model()
    d = 10
    for x in (6, w - 8):
        M.box(x, x + 3.4, 0.5, 3.5, 0, 10, HONEY)
        M.box(x, x + 3.4, d - 2, d + 1, 0, h - 4 - d, HONEY)
    M.box(9, w - 9, 1.2, 2.6, 4, 6, HONEY)
    M.box(1.5, w - 1.5, -1, d / 2 - 1, 10, 12.4, HONEY)
    M.box(1.5, w - 1.5, d / 2 - 0.6, d - 0.6, 10, 12.4, HONEY)
    M.box(3, w - 3, d + 0.2, d + 1.8, h - 9.5 - d, h - 3.5 - d, HONEY)
    return M


def bench_ahw(w, h):
    M = Model()
    d = 9
    for x in (3, w - 6):
        M.box(x, x + 3.5, -0.5, d, 0, 9, DARK)
        M.box(x, x + 3.5, d - 1, d + 2, 0, h - 3 - d, DARK, ch=1)
    M.box(2, w - 2, d + 0.3, d + 2, 9, h - 5 - d, DARK, ch=1)
    M.box(4, w - 4, -0.5, d, 5.5, 8.5, DARK)
    n = 3
    cw = (w - 12) / n
    for i in range(n):
        M.cushion(6 + i * cw, 6 + (i + 1) * cw - 0.3, -1, d, 8, 13, GREEN, sq=0.28)
    for i in range(6):
        cx = 11 + (w - 22) * i / 5
        for p in ([(cx - 1.6, 0), (cx, -1.6), (cx + 1.6, 0), (cx, 1.6)],):
            M.plate([(x, h - 9.5 - d + z) for x, z in p], d - 0.2, d + 0.5, mat("O2"))
    return M


def pew(w, h):
    M = Model()
    top = h - 5
    M.box(5, w - 5, 2, 4, 6, top - 2, OAK, grain="x")
    M.box(3, w - 3, 0.6, 5, top - 3, top, OAK, ch=1)
    n = max(2, round((w - 12) / 34))
    pw = (w - 14) / n
    for i in range(n):
        a = 7 + i * pw
        for bx in ((a, a + 2.2), (a + pw - 2.2, a + pw)):
            M.box(*bx, 1.2, 2.4, 6, top - 3, OAK, ch=0.4)
        M.box(a + 2, a + pw - 2, 1.2, 2.4, top - 6, top - 3, OAK, ch=0.4)
        M.box(a + 2, a + pw - 2, 1.2, 2.4, 6, 9, OAK, ch=0.4)
    # the hymnal rack
    M.box(8, w - 8, -1.2, 2, 12, 13.2, OAK, ch=0.3)
    M.rod(8, w - 8, -1, 16, 0.6, OAK)
    for i, x in enumerate(range(16, int(w) - 20, 26)):
        M.box(x, x + 6.5, -0.4, 1.2, 13.2, 21, mat(("R", "P1", "B1")[i % 3], "cloth"), ch=0.4)
        M.box(x + 8, x + 13, -0.3, 1, 13.2, 19, mat("B2", "cloth"), ch=0.4)
    for x in (1.2, w - 6.2):
        M.plate([(x, 0), (x + 5, 0), (x + 5, top - 3), (x + 4, top + 1), (x + 2.5, top + 2.5), (x + 1, top + 1), (x, top - 3)], -1.5, 7, OAK)
    return M


# ------------------------------------------------------------------ beds

def bed(style):
    def make(w, h):
        M = Model()
        wood = {"quilt": PINE, "green": WALNUT, "white": WALNUT, "ahw": DARK}[style]
        L = h - 26            # the mattress's length, back into the room
        x0, x1 = 5, w - 5
        # headboard
        hz = 22
        for x in (3, w - 6):
            M.cyl(x + 1.5, L + 1.5, 0, hz, 2, wood, seg=12)
            M.ball(x + 1.5, L + 1.5, hz + 0.6, 2.1, wood)
        if style == "white":
            for i in range(11):
                M.cyl(8 + (w - 16) * i / 10, L + 1.5, 8, hz - 3, 0.9, wood, seg=8)
            M.box(4, w - 4, L + 0.5, L + 2.5, hz - 4, hz - 1, wood)
        elif style == "quilt":
            for k in range(3):
                M.rod(4, w - 4, L + 1.5, hz - 3 - k * 4.6, 2.2, wood)
        else:
            M.box(4, w - 4, L + 1, L + 2.5, 6, hz - 1, wood, ch=1)
            for a, b in ((8, w / 2 - 1.5), (w / 2 + 1.5, w - 8)):
                M.box(a, b, L + 0.4, L + 1.4, hz - 9, hz - 3, wood, ch=1)
            if style == "ahw":
                band(M, 6, w - 6, L + 0.2, hz - 4.5, 3)
        # mattress and bedding
        M.cushion(x0, x1, 2, L + 1, 5, 14, WHITE, sq=0.18)
        cover = {"green": mat("P1", "cloth", 0.2), "white": mat("G5", "cloth", 0.3), "quilt": mat("T3", "cloth"), "ahw": mat("R", "cloth")}[style]
        cl = L - 17
        drape = lambda y1, z, m, out=0.0: M.sheet(lambda u, v: _over(u, v, x0 - 1 - out, x1 + 1 + out, 0.5 - out, y1, z), 40, 24, m)
        drape(cl, 14.6, cover)
        M.cushion(x0 - 1, x1 + 1, cl - 3, cl + 2.5, 11, 16.4, WHITE, sq=0.25)
        for px in ((x0 + 1, w / 2 - 0.5), (w / 2 + 0.5, x1 - 1)):
            M.cushion(px[0], px[1], L - 12, L - 1, 13, 19.5, WHITE, sq=0.45)
        cov = M.oid
        if style == "quilt":
            cols = ["R", "W3", "O2", "P2", "N", "T1", "S", "N", "A1"]
            n = 7
            pw = (x1 - x0) / n
            for j in range(int(cl / pw)):
                for i in range(n):
                    c = cols[int(rnd(i, j, 4) * len(cols))]
                    M.box(x0 + i * pw + 0.4, x0 + (i + 1) * pw - 0.4, 2 + j * pw + 0.4, 2 + (j + 1) * pw - 0.4, 14.6, 15.4, mat(c, "cloth"), ch=0.5)
        elif style == "green":
            for j in range(4):
                for i in range(6):
                    M.ball(x0 + 5 + i * 9 + (j % 2) * 4, 5 + j * 9, 14.9, 1, mat("O2"), 1, 0.5)
        elif style == "white":
            for i in range(22):
                a = i * 2 * math.pi / 22
                M.ball(w / 2 + math.cos(a) * 14, cl / 2 + 2 + math.sin(a) * 11, 14.7, 1.3, WHITE, 1.2, 0.7)
                if i % 2:
                    M.ball(w / 2 + math.cos(a) * 7, cl / 2 + 2 + math.sin(a) * 5, 14.7, 1.3, WHITE, 1.2, 0.7)
        else:
            M.box(x0 - 0.8, x1 + 0.8, 11, 17, 14.5, 15.3, mat("K0", "cloth"), ch=0.3)
            for i in range(9):
                x = x0 + 3.5 + i * 6.5
                M.plate([(x - 2, 0), (x, -2), (x + 2, 0), (x, 2)], 0, 0.4, mat("O2"))
                M.v[-1] = np.stack([M.v[-1][:, 0], 14 + M.v[-1][:, 2], 15.6 - M.v[-1][:, 1]], 1)
        # the footboard, low
        for x in (2.5, w - 6.5):
            M.box(x, x + 4, -2, 2, 0, 12, wood, ch=1)
        M.box(5, w - 5, -1.4, 0.8, 3, 9.5, wood, ch=1)
        return M
    return make


def _over(u, v, x0, x1, y0, y1, z):
    """A cover over a mattress: flat on top, falling at the foot and sides."""
    s = u * 1.24 - 0.12
    x = x0 + (x1 - x0) * min(1, max(0, s))
    fall = max(0, -s, s - 1) * 60
    t = v * 1.2 - 0.2
    y = y0 + (y1 - y0) * max(0, t)
    fall += max(0, -t) * 38
    edge = 1.3 * (1 - min(1, 6 * min(s, 1 - s))) ** 2 if 0 <= s <= 1 else 1.3
    fold = 0.35 * math.sin(u * 31) * (1 if t < 0.02 else 0.25)
    return (x, y + (fold if t < 0 else 0), z - fall - edge + (fold if t >= 0 else 0))


def band(M, x0, x1, y, z, r):
    """The Ahwahnee's painted band: stepped diamonds in red, gold and cream."""
    M.box(x0, x1, y - 0.3, y + 0.6, z - r - 1, z + r + 1, mat("K0"), ch=0.2)
    n = int((x1 - x0) // (r * 2 + 3))
    for i in range(n):
        x = x0 + (x1 - x0) * (i + 0.5) / n
        for q, c in ((r, ("R", "O2", "P2")[i % 3]), (r * 0.45, "N")):
            M.plate([(x - q, z), (x, z - q), (x + q, z), (x, z + q)], y - 0.8 - (r - q) * 0.1, y, mat(c))


def cot(wool):
    def make(w, h):
        M = Model()
        L = h - 14
        for y in (2, L - 6):
            for s in (0, 1):
                M.bar((4 if s else w - 4, y, 0), (w - 5 if s else 5, y + 1, 8), 2, OAK)
        for x in (3.4, w - 3.4):
            M.lathe(x, 8.6, [(1, -1), (1.5, 0), (1.5, L), (1, L + 1)], OAK, axis="y", seg=10)
        M.sheet(lambda u, v: (3.5 + (w - 7) * u, L * v, 8.6 - 1.6 * math.sin(math.pi * u)), 12, 10, mat("T2", "cloth"))
        M.cushion(4, w - 4, 0, L - 13, 7.5, 12.6, mat(wool, "cloth", 0.2), sq=0.22)
        M.box(4.4, w - 4.4, L - 20, L - 17.6, 12, 13, mat("N", "cloth"), ch=0.2)
        M.cushion(5.5, w - 5.5, L - 12.5, L - 1, 8, 14.5, WHITE, sq=0.42)
        return M
    return make


def bunk(low, high):
    """Two bunks, one over the other, foot toward you, and a ladder to the
    top one."""
    def make(w, h):
        M = Model()
        L = h - 58
        for y in (0, L - 3):
            for x in (1.5, w - 5.5):
                M.box(x, x + 4, y, y + 4, 0, 52, OAK, ch=0.8)
        for z, wool in ((6, low), (34, high)):
            for x in (2.2, w - 4.2):
                M.box(x, x + 2, 2, L, z, z + 4, OAK, ch=0.4)
            M.box(3, w - 3, 0.6, 3, z, z + 4.6, OAK, ch=0.5)
            M.cushion(4.5, w - 4.5, 3, L - 1, z + 3, z + 9, mat("T2", "cloth"), sq=0.16)
            M.cushion(4, w - 4, 2.6, L - 14, z + 5, z + 10.6, mat(wool, "cloth", 0.2), sq=0.2)
            M.box(4.4, w - 4.4, L - 20, L - 17.6, z + 10.2, z + 11.2, mat("N", "cloth"), ch=0.2)
            M.cushion(8, w - 8, L - 13, L - 2, z + 7, z + 13, WHITE, sq=0.42)
        M.box(3, w - 3, L - 1, L + 0.6, 34, 50, OAK, ch=0.5)
        M.box(3, w - 3, 0.2, 1.8, 45, 48, OAK, ch=0.5)
        for x in (w - 17, w - 8.5):
            M.box(x, x + 2, -2.4, -0.6, 3, 47, PINE, ch=0.4)
        for z in (8, 17, 26, 35):
            M.box(w - 16, w - 7.5, -2.2, -0.8, z, z + 2, PINE, ch=0.4)
        return M
    return make


# ----------------------------------------------------------------- tables

def long_table(look):
    def make(w, h):
        M = Model()
        d, tz = 18, h - 24
        wood = {"pine": HONEY, "picnic": PINE, "plain": OAK, "paints": HONEY, "check": HONEY}.get(look, WALNUT)
        cloth = look in ("check", "ahw_linen", "ahw_feast")
        if look == "picnic":
            for x in (14, w - 14):
                for s in (-1, 1):
                    M.bar((x, d / 2, tz - 1), (x + s * 5, d / 2 - 8, 0), 3, wood)
            M.box(12, w - 12, d / 2 - 1, d / 2 + 1, 6, 8.5, wood)
        else:
            for x in (5, w - 9):
                for y in (0.5, d - 5):
                    M.box(x, x + 4, y, y + 4, 0, tz, wood, ch=0.9)
            M.box(8, w - 8, 1.5, 3, tz - 4, tz, wood)
            M.box(8, w - 8, d / 2 - 1, d / 2 + 1, 3.5, 5.6, wood)
        if not cloth:
            n = 4
            for i in range(n):
                M.box(1.5 + rnd(i, 1, 3), w - 1.5 - rnd(i, 2, 3), i * d / n - 1, (i + 1) * d / n - 1.15, tz, tz + 2.4, wood, ch=0.5)
        else:
            M.box(3, w - 3, -0.5, d - 1, tz - 1, tz + 1.4, OAK)
            m = LINEN
            drop = 9.5
            M.sheet(lambda u, v: _cloth(u, v, 1.6, w - 1.6, -1.4, d - 0.6, tz + 2.4, drop), int(w / 2), 26, m)
            if look == "check":
                M.decal(_gingham(w, h, tz + 1), 0, 0)
            if look == "ahw_feast":
                a = np.zeros((h, w, 4), np.uint8)
                a[h - 1 - tz - 13:h - 1 - tz - 9] = a[h - 1 - tz + 1:h - 1 - tz + 4] = (*kit.C["R"], 255)
                M.decal(a, 0, 0)
        t = tz + 2.4
        k = 0
        if look in ("pine", "check", "ahw_linen", "ahw_feast", "picnic"):
            for x in range(14, int(w) - 10, 25):
                plate(M, x, 3, t, food=k if look != "ahw_linen" else None)
                plate(M, x + 3, 13.5, t, food=k + 2 if look == "pine" else None)
                glass(M, x + 7.5, 5, t)
                k += 1
            for x in range(27, int(w) - 10, 50):
                if look.startswith("ahw"):
                    candle(M, x, 9, t, 8)
                else:
                    [bottle, jar][(x // 50) % 2](M, x, 9, t, ("P2", "R")[(x // 50) % 2])
            if look == "ahw_feast":
                for x, c in ((w * 0.36, 0), (w * 0.62, 4)):
                    M.lathe(x, 9, [(5, t), (10, t + 1.2), (9, t + 1)], STEEL, flat=0.42)
                    M.ball(x, 9, t + 3, 7, FOODS[c], 4, 3.4, lump=0.06)
            if look == "picnic":
                M.cyl(w / 2 + 14, 9, t, t + 5, 5, mat("O1", "wood"), r1=6, flat=0.42)
        elif look == "plain":
            plate(M, w * 0.42, 6, t, 6, food=2)
            M.lathe(w * 0.62, 9, [(2.6, t), (3.2, t + 3), (2, t + 7), (2.6, t + 9)], mat("W3", "gloss"), flat=0.42)
            cup(M, w * 0.25, 7, t)
        elif look == "paints":
            M.box(8, 28, 3, 15, t, t + 0.7, PAPER, ch=0.1)
            M.decal(_scene(18, 10), 9, h - 2 - int(t) - 14)
            M.box(34, 48, 4, 12, t, t + 2, OAK)
            for i in range(8):
                M.box(35.4 + (i % 4) * 3.1, 37.6 + (i % 4) * 3.1, 5 + (i // 4) * 3.4, 7.4 + (i // 4) * 3.4, t + 1.6, t + 2.4, mat(("R", "O2", "W2", "P2", "A1", "N", "L", "B1")[i]), ch=0.2)
            cup(M, w - 18, 8, t, mat("W2", "gloss"), 3, 6)
            for i in range(5):
                M.tube([(w - 18, 8, t + 4), (w - 22 + i * 2, 8 + i % 2, t + 13)], 0.55, mat(("T2", "R", "B2")[i % 3]), seg=5)
        return M
    return make


def _cloth(u, v, x0, x1, y0, y1, z, drop):
    s = u * 1.08 - 0.04
    x = x0 + (x1 - x0) * min(1, max(0, s))
    t = v * 1.45 - 0.45
    y = y0 + (y1 - y0) * max(0, t)
    hang = max(0, -t) / 0.45 * drop + max(0, -s, s - 1) / 0.04 * drop
    wave = math.sin((x - x0) * 0.42) * 0.55 * min(1, max(0, -t) * 3)
    return (x, y + wave, z - hang)


def _gingham(w, h, tz):
    a = np.zeros((h, w, 4), np.uint8)
    a[..., 3] = 255
    yy, xx = np.mgrid[0:h, 0:w]
    k = ((xx // 4) % 2).astype(int) + ((yy // 3) % 2)
    for v, c in ((0, kit.C["N"]), (1, kit.lerp("R", "N", 0.45)), (2, kit.C["R"])):
        a[k == v, :3] = c
    return a


def _scene(w, h):
    """A little landscape: sky, cliffs, trees and meadow."""
    cv = kit.Canvas(w, h, "W4")
    cv.poly([(0, h * 0.7), (0, h * 0.25), (w * 0.3, h * 0.2), (w * 0.42, h * 0.7)], "G3")
    cv.poly([(w * 0.55, h * 0.7), (w * 0.75, h * 0.3), (w, h * 0.35), (w, h * 0.7)], "G4")
    cv.rect(0, int(h * 0.62), w, h, "P2")
    cv.rect(0, int(h * 0.8), w, h, "M1")
    return cv.a


def round_table(look):
    def make(w, h):
        M = Model()
        cx, r, ry = w / 2, w / 2 - 2, 9.5
        tz = h - 5 - 2 * ry + 1
        cy = ry - 1
        for a in range(4):
            t = a * math.pi / 2 + 0.5
            M.tube([(cx, 3, 4), (cx + math.cos(t) * 11, 3 + math.sin(t) * 3, 0.8)], 1.5, WALNUT)
        M.cyl(cx, 3, 1.5, tz - 2, 2.6, WALNUT)
        base = {"red": LINEN, "green": GREEN}.get(look, LINEN)
        n = 72
        prof = []
        v, f = [], []
        rings = [(0.0, tz + 1.4), (0.9, tz + 1.4), (0.985, tz + 1), (1.0, tz), (1.0, tz - 5), (1.01, tz - 9.5)]
        for j, (q, z) in enumerate(rings):
            for i in range(n):
                a = 2 * math.pi * i / n
                wob = 1 + (0.035 * math.sin(a * 13) * max(0, j - 2) / 3)
                v.append((cx + math.cos(a) * r * q * wob, cy + math.sin(a) * ry * q * wob, z))
        for j in range(len(rings) - 1):
            f += [[j * n + (i + 1) % n, j * n + i, (j + 1) * n + i, (j + 1) * n + (i + 1) % n] for i in range(n)]
        M.add(v, f, base, smooth=True)
        if look == "red":
            M.decal(_gingham(w, h, tz), 0, 0)
        t = tz + 1.4
        if look == "ahw_tea":
            M.lathe(cx, cy, [(8, t), (10, t + 0.8)], STEEL, flat=0.45)
            M.lathe(cx - 2, cy, [(2.4, t + 1), (3.4, t + 3.5), (2, t + 6), (0.6, t + 7.4)], mat("G4", "metal"), flat=0.42)
            M.tube([(cx + 0.5, cy, t + 3), (cx + 3.5, cy, t + 6)], 0.7, STEEL)
            cup(M, cx + 6, cy - 2, t)
            cup(M, cx - 15, cy, t)
        elif look == "ahw_vase":
            flowers(M, cx, cy + 1, t)
            plate(M, cx - 14, cy - 1, t)
            cup(M, cx + 13, cy, t)
        elif look == "red":
            cup(M, cx - 9, cy, t, mat("N", "gloss"), 2.2)
            plate(M, cx + 5, cy, t, 5, food=2)
        elif look == "green":
            sheet_of(M, cx - 13, cy - 3, t, 9, 6)
            M.cyl(cx + 8, cy + 1, t, t + 5, 1, BRASS, r1=0.8)
            lampshade(M, cx + 8, cy + 1, t + 4.5, 5, 3, 6, mat("A2", "plain", 0.6))
        elif look == "linen":
            candle(M, cx, cy + 1, t, 7)
            plate(M, cx - 16, cy, t)
            plate(M, cx + 16, cy, t)
            glass(M, cx + 9, cy + 2, t)
        else:
            plate(M, cx, cy, t, 9, food=2)
            for i in range(5):
                M.ball(cx - 4 + i * 2, cy + (i % 2) * 2 - 1, t + 2.6, 0.9, mat("R"), 0.8, 0.5)
            glass(M, cx + 15, cy + 2, t)
        return M
    return make


def coffee_table(w, h, wood=OAK, ahw=False):
    M = Model()
    d, tz = 12, h - 18
    for x in (5, w - 9):
        for y in (0.5, d - 5):
            M.cyl(x + 2, y + 2, 0, tz, 2.1, wood, seg=12) if not ahw else M.box(x, x + 4, y, y + 4, 0, tz, wood)
    M.box(8, w - 8, 3, 5, 2, 3.6, wood)
    for i in range(3):
        M.box(1.5, w - 1.5, i * d / 3 - 1, (i + 1) * d / 3 - 1.1, tz, tz + 2.6, wood, ch=0.7)
    t = tz + 2.6
    books(M, 8, 3, t, ["W1", "R", "O2"][: 2 if ahw else 3], 12, 5)
    if ahw:
        plate(M, w - 14, 5, t, 5)
        cup(M, w - 14, 5, t + 0.6)
    else:
        sheet_of(M, 26, 2, t, 17, 7.5, mat("T3"))
        cv = kit.Canvas(17, 9)
        cv.line(1, 6, 7, 3, "W2"); cv.line(7, 3, 15, 5, "W2"); cv.line(4, 2, 13, 7, "R")
        M.decal(cv.a, 26, h - 2 - int(t) - 9)
        cup(M, w - 9, 6, t, mat("W2", "gloss"))
    return M


def table_lamp(w, h):
    M = Model()
    cx = w / 2
    for a in range(3):
        t = -math.pi / 2 + (a - 1) * 1.5
        M.tube([(cx + math.cos(t) * 5, 6 + math.sin(t) * 3, 15), (cx + math.cos(t) * 11, 6 + math.sin(t) * 5, 0.8)], 1.5, WALNUT)
    M.cyl(cx, 6, 5, 7, 8, WALNUT, flat=0.45)
    M.cyl(cx, 6, 14, 17, w / 2 - 3, WALNUT, flat=0.42, seg=32, grain="x")
    M.lathe(cx, 7, [(4, 17), (5, 20), (3, 24.5), (1.4, 27)], mat("R", "gloss"), flat=0.42)
    lampshade(M, cx, 7, 27.5, 10.5, 6.5, 14, mat("O3", "plain", 0.5))
    book(M, cx + 6, 3, 17, 6, 4, 2, "N")
    return M


def book_table(w, h):
    M = _shop_table(w, h)
    t = h - 29 + 2.6 - 1
    for i, cols in enumerate((["W2", "R", "P2", "O2"], ["O3", "P1"], ["W3", "A1", "N"], ["R", "W1", "O2", "S", "P2"], ["N", "P2"])):
        z = books(M, 5 + i * 16.5, 4 + i % 2 * 2, t, cols, 13, 6, seed=i)
        if i in (2, 4):
            M.box(6.5 + i * 16.5, 17 + i * 16.5, 7.5, 9, z, z + 10, mat(("W2", "P2")[i // 4], "cloth"), ch=0.3)
            M.decal(_scene(8, 7), 8 + i * 16.5, h - 1 - int(z) - 7 - 8)
    return M


def _shop_table(w, h):
    M = Model()
    d, tz = 14, h - 30
    for x in (3, w - 7):
        for y in (0, d - 5):
            M.box(x, x + 3.6, y, y + 3.6, 0, tz, WALNUT)
    M.box(6, w - 6, 0.8, 2.4, tz - 4, tz, WALNUT)
    M.box(6, w - 6, d / 2, d / 2 + 2, 4, 6, WALNUT)
    M.box(1.5, w - 1.5, -1, d, tz, tz + 2.6, OAK, ch=0.8)
    return M


def shirt_table(w, h):
    M = _shop_table(w, h)
    t = h - 30 + 2.6
    for i, (c, lb) in enumerate((("P1", "O2"), ("N", "P2"), ("W2", "N"), ("R", "N"))):
        n = 3 + (i * 7) % 3
        for k in range(n):
            M.cushion(4.5 + i * 20.5, 22 + i * 20.5, 1, 11, t + k * 3.2, t + k * 3.2 + 3.6, mat(c, "cloth"), sq=0.22)
        z = t + n * 3.2 + 0.3
        M.cushion(10 + i * 20.5, 16.5 + i * 20.5, 1.5, 4.5, z - 0.7, z + 0.6, mat(c, "cloth", 0.5), sq=0.5)
        M.box(10.5 + i * 20.5, 16 + i * 20.5, 0.6, 1, t + 4, t + 6.6, mat(lb), ch=0.1)
    return M


SEATS = {
    "armchair": upholstered(GREEN, 9.5), "armchair_gold": upholstered(GOLD, 9.5, figure="dots", stud=mat("O3")),
    "armchair_ahw_red": upholstered(RED, 9.5, stud=mat("O2"), legs=DARK), "armchair_ahw_gold": upholstered(GOLD, 9.5, stud=mat("R"), legs=DARK),
    "armchair_ahw_green": upholstered(GREEN, 9.5, stud=mat("O2"), legs=DARK),
    "sofa": upholstered(LEATHER, 13, pillow=("P1", "R")),
    "sofa_parlor": upholstered(VELVET, 12, frame=WALNUT, crest=True), "sofa_rose": upholstered(CHINTZ, 12, frame=OAK, crest=True, buttons=False, figure="rose"),
    "sofa_ahw_red": upholstered(RED, 13, pillow=("O2", "P2"), stud=mat("O2"), legs=DARK),
    "sofa_ahw_green": upholstered(GREEN, 13, pillow=("R", "O2"), stud=mat("O2"), legs=DARK),
    "sofa_ahw_gold": upholstered(GOLD, 13, pillow=("P2", "R"), stud=mat("R"), legs=DARK),
    "chair": chair, "chair_ahw": lambda w, h: chair(w, h, WALNUT, mat("A0", "cloth"), True), "rocker": rocker, "stool": stool,
    "bench": bench, "bench_ahw_dark": bench_ahw, "pew": pew,
    "bed_green": bed("green"), "bed_quilt": bed("quilt"), "bed_white": bed("white"), "bed_ahw": bed("ahw"),
    "cot": cot("P1"), "cot_brown": cot("B2"), "bunk": bunk("R", "P1"),
    **{"table_long_" + k: long_table(k) for k in ("pine", "check", "picnic", "plain", "paints", "ahw_linen", "ahw_feast")},
    **{"table_round_" + k: round_table(k) for k in ("red", "white", "linen", "green", "ahw_tea", "ahw_vase")},
    "coffee_table": coffee_table, "coffee_table_ahw": lambda w, h: coffee_table(w, h, WALNUT, True),
    "table_lamp": table_lamp, "book_table": book_table, "shirt_table": shirt_table,
}
