"""The inside of your cabin (guardian_cabin): its shell, once for each state it
can be in, and every piece keepers give for it. scripts/story/cabin_art.gd has
where each picture goes; cabin_room.gd and cabin_piece.gd show them.

A piece is laid out as the scripts have it: x from its middle, y down from its
foot (so everything above the floor is negative); AT holds each picture's left,
top, right and bottom in those numbers. cabin_art.gd's copy of AT has to match."""
from __future__ import annotations

import math

import numpy as np

import papers
import shell
from casework import masonry, row_of_books
from seats import BRASS, CHINA, IRON, LINEN, OAK, PAPER, STEEL, WHITE, bottle, candle, jar
from solid import Model, kit, mat

PINE = mat("a06a3c", "wood")
PALE = mat("c08a54", "wood")
DEEP = mat("6e452a", "wood")
CEDAR = mat("7a4a2a", "wood")
NIGHT = mat("26242e", "gloss")
RED = mat("a83a2e", "cloth")
TIN = mat("G3", "metal")
CREAM = mat("ece2c4")

# ---------------------------------------------------------------- the shell

FLOOR = [(111, 66, 40), (152, 104, 62), (173, 122, 72), (198, 149, 96)]
LOG = (160, 106, 64)
W, H, WALL = 768, 384, 96


def _log_wall(cv, x0, w, chinked):
    shell.logs(cv, x0, 0, w, WALL - 6, LOG, 5 + x0, lh=12, chink="T3" if chinked else "B0")
    shell.skirting(cv, x0, WALL, w, "B2", 6)
    n = len(cv.solids)

    def ends(p):
        # the cross walls' log ends show at both corners
        for i in range(8):
            for x in (x0 + 6, x0 + w - 6):
                a, b, c = p.point(x, i * 12 + 5.6, 0)
                for r, y, m in ((5.4, 2.0, mat("5a3418", "wood")), (4.4, 2.5, mat("d6a468", "wood")), (2.6, 2.8, mat("b8844a", "wood")), (1.4, 3.1, mat("d6a468", "wood"))):
                    p.m.disc(a, c, b - y, b + 2, r, m, seg=18)
    cv.solids.append(["wall", 0, 0, ends, 0, 0.0])


def _top(cv, x, y, w, h):
    """A log wall seen from above: its top logs running along it."""
    along = h > w

    def build(p):
        p.slab(x, x + w, y, y + h, 0.5, mat("B0"), ch=0)
        for k in range(2):
            m = mat(LOG, "wood", -0.67 - 0.33 * k)
            if along:
                a, b, c = p.point(x + 8 + 16 * k, y, 0)
                p.m.lathe(a, c, [(7.6, b - h), (7.9, b - h * 0.4), (7.6, b)], m, axis="y", grain="z", seg=22)
            else:
                p.log(x, x + w, y + 8 + 16 * k, 7.6, m, 0.02)
    cv.lay(x, y, w, h, build, 7.4)


def shell_picture(kitchen: bool, chinked: bool):
    cv = shell.Room(W, H)
    cv.rect(0, 0, W, H, (20, 14, 12))
    _log_wall(cv, 32, 448, chinked)
    shell.boards_floor(cv, 32, WALL, 448, 256, FLOOR, 5)
    if kitchen:
        _log_wall(cv, 512, 224, chinked)
        shell.boards_floor(cv, 512, WALL, 224, 256, FLOOR, 9)
        shell.boards_floor(cv, 480, 192, 32, 64, FLOOR, 11)
    shell.boards_floor(cv, 224, 352, 64, 32, FLOOR, 13)
    cv.zone = "top"
    _top(cv, 0, 0, 32, H - 32)
    if kitchen:
        _top(cv, 480, 0, 32, 192)
        _top(cv, 480, 256, 32, 96)
        _top(cv, 736, 0, 32, H - 32)
    else:
        _top(cv, 480, 0, 32, H - 32)
    _top(cv, 0, 352, 224, 32)
    _top(cv, 288, 352, (W if kitchen else 512) - 288, 32)
    cv.zone = None
    shell.light_room(cv, WALL, "guardian_cabin")
    if not kitchen:
        cv.a[:, 512:] = 0
    # shade gathers under the back wall and into the corners
    d = np.zeros((H, W), np.float32)
    for i in range(12):
        d[WALL + i] -= 0.9 * (1 - i / 12)
    cv.tone(d)
    return cv


# --------------------------------------------------------------- the pieces

AT = {
    "rope_bed": (-37, -44, 37, 4), "quilt": (-13, -42, 35, -3), "table": (-36, -42, 36, 3), "linen_cloth": (-35, -32, 35, -6), "bookshelf": (-27, -88, 27, 3),
    "hearth": (-39, -104, 39, 6), "kitchen": (-28, -108, 28, 3), "loft": (-13, -116, 13, 3), "writing_desk": (-24, -50, 24, 5), "register_stand": (-15, -42, 15, 3),
    "brownie_shelf": (-22, -101, 18, -83), "field_notebooks": (-23, -54, -7, -36), "zone_chart": (-16, -52, 16, 3), "specimen_drawer": (-20, -43, 20, 3), "easel": (-16, -50, 18, 3),
    "exhibit_card": (-11, -31, 11, 3), "curtains": (-26, -86, 26, -34), "herbarium_case": (-17, -36, 17, 3), "rim_jar": (-6, -52, 12, -24), "erratic": (-8, -11, 8, 3),
    "letter_rack": (-10, -36, 10, 3), "coat_tree": (-11, -60, 11, 3), "snowshoes": (-13, -45, 13, 3), "sourdough_crock": (-9, -21, 9, 3), "photo_plates": (-17, -34, 17, 3),
    # the room's own things, from their spots in cabin_room.gd
    "crate": (-16, -36, 16, 3), "bedroll": (-36, -32, 34, 3), "rug": (-62, -30, 62, 32), "loft_edge": (-46, -2, 46, 34), "dry_sink": (-36, -32, 36, 5), "crocks": (-40, -18, 40, 24),
    "window": (-28, -8, 28, 58), "window_boards": (-28, -8, 28, 58), "window_kitchen": (-24, -8, 24, 58), "window_kitchen_boards": (-24, -8, 24, 58),
}
# things that stand on others, or hang
AIR = {"quilt", "linen_cloth", "brownie_shelf", "field_notebooks", "curtains", "rim_jar", "loft_edge", "crocks", "window", "window_boards", "window_kitchen", "window_kitchen_boards"}


def rope_bed(M):
    # pine frame, its head to the west: a hay tick on ropes, a wool blanket
    for y in (0, 25):
        M.box(-34, 33, y, y + 3, 4, 10, PALE, ch=0.8)
        M.box(-35, -31, y - 0.5, y + 3.5, 0, 17, PINE, ch=0.9)
        M.box(30, 34, y - 0.5, y + 3.5, 0, 13, PINE, ch=0.9)
    M.box(-34.5, -32, 1, 27, 9, 16, PINE, ch=0.6)
    M.box(31, 33, 1, 27, 6, 11, PINE, ch=0.6)
    M.cushion(-32, 31, 1, 27, 7, 13, mat("e4d6a8", "cloth"), sq=0.2)
    M.cushion(-31, -16, 4, 24, 11, 16.5, WHITE, sq=0.45)
    red = mat("a83a2e", "cloth")
    M.sheet(lambda u, v: (-12 + 43 * u, 27.5 - 29 * min(1, v / 0.8), 13.4 + 0.4 * math.sin(u * 9) - (8 * max(0, v - 0.8) / 0.2 if v > 0.8 else 0)), 24, 20, red)
    for x in (-6, 8, 22):
        M.sheet(lambda u, v: (x + 2.4 * u, 27.6 - 29.2 * min(1, v / 0.8), 13.7 + 0.4 * math.sin((x + 12 + 2.4 * u) / 43 * 9) - (8 * max(0, v - 0.8) / 0.2 if v > 0.8 else 0)), 2, 20, mat("2a2a3a", "cloth"))


def quilt(M):
    cols = ["c8a050", "e8dcc0", "6a8a5a", "b85a48", "e8dcc0", "8a6a9a"]
    def at(u, v):
        return (-10 + 42 * u, 28 - 29.6 * min(1, v / 0.8) , 14.4 + 0.5 * math.sin(u * 9) - (9 * max(0, v - 0.8) / 0.2 if v > 0.8 else 0))
    for r in range(5):
        for c in range(7):
            lake = r in (1, 2, 3) and c in (2, 3, 4)
            m = mat("4a7ab0" if lake else cols[(r * 3 + c) % 6], "cloth", 0.5 if lake and r == 1 else 0)
            def patch(u, v, r=r, c=c):
                x, y, z = at((c + u) / 7, (r + v) / 5)
                return x, y, z + 0.9 * math.sin(math.pi * u) * math.sin(math.pi * v)
            M.sheet(patch, 4, 6, m)


def table(M):
    M.box(-28, 28, 21, 25, 9, 11, PINE)            # the bench behind
    for x in (-24, 21):
        M.box(x, x + 3, 21, 24, 0, 9, DEEP)
    for x in (-29, 26):
        for y in (3, 15):
            M.box(x, x + 3, y, y + 3, 0, 14, DEEP)
    for i in range(3):
        M.box(-32, 32, 1 + i * 5.6, 6.4 + i * 5.6, 11, 14, PALE, ch=0.5)
    M.box(10, 26, 11, 17, 14, 22, TIN, ch=1.4)     # the bread box
    M.box(16, 20, 10.4, 11, 18, 19.4, BRASS, ch=0.3)
    loaf(M)
    M.box(-28, 28, -1, 3, 4, 6, PINE)              # and the one in front
    for x in (-24, 21):
        M.box(x, x + 3, -0.6, 2.6, 0, 4, DEEP)


def loaf(M, z=14):
    m = mat("c8863a", "cloth")
    M.ball(-11, 6, z + 3, 7.4, m, 3.2, 3.6)
    for k in (-3.5, 0, 3.5):
        M.tube([(-12 + k, 3.8, z + 5.6), (-9.6 + k, 5.4, z + 6.4)], 0.6, mat("e8c078"), seg=5)


def linen_cloth(M):
    m = LINEN
    M.box(-32, 32, 0.4, 18, 14, 14.8, m, ch=0.3)
    M.sheet(lambda u, v: (-32.4 + 64.8 * u, 0.2 - 0.7 * math.sin(u * 44), 14.7 - 6 * v), 90, 4, m)
    for x in (-16, 0, 16):
        M.box(x, x + 0.8, 0.8, 17.6, 14.6, 15.0, mat("d6d0c2", "cloth"), ch=0.05)
    loaf(M, 15)


def bookshelf(M):
    M.box(-24, 24, 7, 8, 0, 78, DEEP._replace(lift=-1))
    for x in (-24, 21.4):
        M.box(x, x + 2.6, 0, 8, 0, 79, DEEP, grain="z")
    for k, z in enumerate((3, 28, 53)):
        M.box(-22, 22, 0, 8, z - 3, z, PINE)
        row_of_books(M, -21, 21, 1.6, z, 18, 31 + k * 7)
    M.box(-25, 25, -0.8, 8.4, 77, 80, DEEP, ch=0.8)


def hearth(M):
    # granite and river stone up the back wall, a mantel, the hearthstone
    masonry(M, -32, 32, 2, 0, 40, "cut", seed=5, depth=6, hole=(-18, 18, 30))
    masonry(M, -30, 30, 3, 40, 92, "field", seed=9, depth=6)
    M.box(-18.5, 18.5, 7.5, 8.5, 0, 31, mat("1e1612"))
    M.box(-21, 21, 1, 5, 30, 35, mat("G4", "stone"), ch=1)
    M.box(-36, 36, -2, 6, 44, 48, PINE, ch=1)
    for x in (-30, 27):
        M.box(x, x + 4, -0.4, 4, 38, 44, PINE)
    M.cyl(-25, 2, 48, 55, 3, CHINA, flat=0.5)
    M.lathe(23.5, 2, [(3.6, 48), (3, 49), (3, 55), (3.8, 56), (1.4, 58.5)], mat("e8c878", "glow"), flat=0.5)
    M.lathe(23.5, 2, [(3.9, 48), (3.9, 49.2)], IRON, flat=0.5)
    M.lathe(23.5, 2, [(3.9, 55.4), (3.4, 56.6), (1, 59)], IRON, flat=0.5)
    M.box(-35, 35, -5, 4, -0.6, 2.6, mat("G5", "stone"), ch=1.2)


def kitchen(M):
    for x in (-22, 19):
        for y in (0, 10):
            M.box(x, x + 3, y, y + 3, 0, 5, IRON)
    M.box(-24, 24, 0, 14, 4, 24, IRON, ch=1.2)
    M.box(-25, 25, -1, 15, 24, 26, NIGHT, ch=0.7)
    for x in (-13, 2):
        M.cyl(x, 6, 26, 26.6, 5, STEEL, flat=0.5, ch=0.2)
    M.box(-20, -2, -1, 0.6, 7, 21, mat("4a4654", "metal"), ch=0.8)
    M.box(-15, -7, -2, -1, 15, 16.6, BRASS, ch=0.4)
    M.box(4, 18, -0.8, 0.6, 8, 21, NIGHT, ch=0.6)
    M.cyl(13, 11, 26, 92, 3.2, IRON, flat=0.7)
    for z in (44, 70):
        M.cyl(13, 11, z, z + 2, 3.8, STEEL, flat=0.7)
    M.lathe(-9, 6, [(5, 26.6), (6.2, 28), (6, 32), (3.4, 35), (1.2, 36), (1.6, 38)], mat("c27a3c", "metal"), flat=0.5)
    M.tube([(-4, 6, 30), (0, 5, 34)], 1.2, mat("c27a3c", "metal"), r1=0.7)
    M.tube([(-14, 6, 34), (-12, 6, 40), (-6, 6, 40), (-4, 6, 34)], 0.8, DEEP)


def loft(M):
    for x in (-8, 8):
        M.tube([(x, 0, 0.6), (x, 6, 106)], 1.9, PINE, seg=8, grain="z")
    for i in range(9):
        z = 7 + i * 11.4
        M.rod(-8, 8, 0.4 + z * 0.056, z, 1.4, PALE)
    for i in range(3):
        M.ball(9.6, 1 + i * 2, 28 + i * 33, 1, STEEL)


def writing_desk(M):
    for x in (-19, 15.6):
        for y in (3, 13):
            M.box(x, x + 3.4, y, y + 3.4, 0, 12, DEEP)
    M.box(-20, 20, 3, 17, 11, 24, CEDAR, ch=0.8)
    for x in (-18, 1):
        M.box(x, x + 17, 2.4, 3.6, 13, 20, CEDAR._replace(lift=0.33), ch=0.7)
        M.ball(x + 8.5, 2, 16.5, 1.1, BRASS)
    # the slant top, a notebook, the inkwell and pen
    M.plate([(-20, 24), (20, 24), (19, 27), (-19, 27)], 5, 16, PINE)
    M.box(-12, 3, 6, 12, 26.4, 27.8, PAPER, ch=0.2)
    for i in range(3):
        M.box(-10, 0 - i * 2, 7 + i * 1.6, 7.6 + i * 1.6, 27.8, 28, mat("8a8a8a"), ch=0.02)
    M.cyl(10, 10, 27, 30.4, 2.4, NIGHT, flat=0.6)
    M.tube([(10, 10, 30), (15, 11, 38)], 0.8, WHITE, r1=1.4)
    M.box(-8, 8, -4, 2, 5, 7, PINE)
    for x in (-7, 5):
        M.box(x, x + 2, -3, -1, 0, 5, DEEP)


def register_stand(M):
    M.box(-8, 8, 0, 8, 0, 2.4, DEEP, ch=0.8)
    M.box(-2.4, 2.4, 2, 6, 2, 24, PINE)
    M.box(-12, 12, 0, 11, 23, 25, PINE, tilt=0)
    for x0, x1 in ((-10.5, -0.6), (0.6, 10.5)):
        M.cushion(x0, x1, 1, 10, 24.4, 28, PAPER, sq=0.3)
        for i in range(3):
            M.box(x0 + 2, x1 - 2, 2.6 + i * 2.2, 3.4 + i * 2.2, 27.7, 28.1, mat("8a8070"), ch=0.02)
    M.box(-0.7, 0.7, 0.8, 10.2, 25, 28.2, mat("6a2a24", "cloth"), ch=0.3)


def brownie_shelf(M):
    M.box(-18, -9, 0, 5, 0.5 + 86, 8 + 86, NIGHT, ch=0.8)
    M.disc(-13.5, 90, -1, 0.6, 2.4, STEEL)
    M.disc(-13.5, 90, -1.4, -0.6, 1.4, mat("W1", "gloss"))
    M.box(0, 14, 0, 3, 86, 97, mat("5a4430", "cloth"), ch=0.6)
    M.box(3, 11, -0.5, 0.4, 89.4, 94, CREAM, ch=0.1)


def field_notebooks(M):
    for i, c in enumerate(("2a3a6a", "7a3a2a", "3a6a3a")):
        M.box(-20 + i * 0.8, -10.6 + i * 0.8, 9, 15, 27 + i * 2.8, 29.6 + i * 2.8, mat(c, "cloth"), ch=0.4)
        M.box(-19.4 + i * 0.8, -10.4 + i * 0.8, 8.8, 14, 27.6 + i * 2.8, 29 + i * 2.8, PAPER, ch=0.1)


def _stand(M, half, top, m=DEEP):
    for s in (-1, 1):
        M.tube([(s * 2, 6, top), (s * half, 0, 0.8)], 1.1, m, grain="z")
    M.tube([(0, 6, top), (0, 10, 0.8)], 1, m, grain="z")


def zone_chart(M):
    _stand(M, 11, 42)
    M.box(-13, 13, 2.4, 4, 11, 45, PINE, ch=0.6)
    cols = ["c8b070", "7a9a44", "3a6a4a", "4a7a3a", "9a948c", "ece8e0"]
    for i, c in enumerate(cols):
        z0, z1 = 13 + i * 5, 18 + i * 5
        M.box(-11, 11, 1.6, 2.6, z0, z1, mat(c), ch=0.05)
    # the crest, cut out against them
    M.plate([(-11, 13), (-4, 27), (-1, 33), (2, 40), (6, 30), (11, 18), (11, 13)], 1.0, 1.7, mat("6a7a5a", "stone"))
    for x, z in ((-5, 20), (2, 32), (6, 22)):
        M.ball(x, 0.8, z, 0.9, mat("R"))


def specimen_drawer(M):
    M.box(-17, 17, 0, 10, 2, 30, DEEP, ch=0.8)
    M.box(-18, 18, -0.8, 10.6, 29.6, 32, CEDAR, ch=0.7)
    for r in range(4):
        for c in range(2):
            x, z = -15.6 + c * 16, 4 + r * 6.4
            M.box(x, x + 15, -1, 0.4, z, z + 5.6, CEDAR, ch=0.7)
            M.box(x + 5, x + 10, -1.8, -0.8, z + 1.8, z + 3.6, BRASS, ch=0.3)
    for x in (-16, 13):
        M.box(x, x + 3, 0, 3, 0, 2.4, DEEP)


def easel(M):
    _stand(M, 9, 44, PINE)
    M.box(-11, 11, 2, 3.4, 24, 41, mat("e8dcc0", "cloth"), ch=0.4)
    M.plate([(-10, 25), (-10, 33), (-6, 36), (-2, 35), (1, 31), (4, 34), (10, 30), (10, 25)], 1.4, 2.2, mat("c8a070"))
    M.plate([(-10, 32), (-6, 36), (-2, 35), (0, 32), (-5, 33)], 1.0, 1.5, mat("f0c890"))
    M.box(-12, 12, 0.6, 4, 21, 23.6, DEEP, ch=0.4)
    M.box(4, 15, -1, 4, 0, 5, CEDAR, ch=0.6)
    for i, c in enumerate(("R", "O2", "W2")):
        M.ball(6.6 + i * 3, 1.5, 5.4, 1.2, mat(c), 1, 0.6)


def exhibit_card(M):
    _stand(M, 6, 24)
    M.box(-8.6, 8.6, 2, 3.4, 7, 27, mat("33303a", "wood"), ch=0.6)
    M.box(-7, 7, 1.4, 2.2, 8.6, 25.4, CREAM, ch=0.1)
    for i in range(4):
        M.box(-5, 5 - (i % 2) * 3, 1.1, 1.6, 21.6 - i * 3.4, 22.6 - i * 3.4, mat("4a4a4a"), ch=0.02)


def curtains(M):
    M.rod(-24, 24, 1, 82, 1, DEEP)
    for s, x0 in ((-1, -21), (1, 13)):
        for i in range(2):
            for k in range(11):
                m = mat("c83a3a" if (i + k) % 2 else "f4eee4", "cloth")
                M.sheet(lambda u, v: (x0 + (i + u) * 4.2, 0.6 - 1.5 * math.sin((i + u) * 3.4), 81 - (k + v) * 4), 5, 1, m)


def herbarium_case(M):
    M.box(-14, 14, 0, 9, 1, 19, mat("6e806e", "metal"), ch=0.9)
    for x in (-13.4, 0.4):
        M.box(x, x + 13, -0.9, 0.4, 2.6, 17.6, mat("7c8e7a", "metal"), ch=0.8)
    M.box(-3, 3, -1.8, -0.6, 9, 11, STEEL, ch=0.4)
    M.box(-11, 7, 2, 8, 19, 19.8, PAPER, ch=0.1)
    M.tube([(-7, 3, 20), (-2, 6, 20)], 0.6, mat("4a8a3a"), seg=5)
    M.ball(-1, 6.6, 20.4, 1.7, mat("S"), 1.3, 0.8)


def rim_jar(M):
    M.lathe(2.5, 8, [(3, 16), (3.8, 17), (3.8, 23), (3, 24.4), (3.3, 25.4)], mat("b8d6d8", "gloss"), flat=0.5)
    for dx, z, c in ((-4, 36, "O3"), (0.6, 38, "S"), (5, 35, "N")):
        M.tube([(2.5, 8, 24), (2.5 + dx * 0.4, 8, 30), (2.5 + dx, 8, z)], 0.55, mat("P3"), seg=5)
        M.ball(2.5 + dx, 7.6, z + 0.6, 1.7, mat(c, "cloth"), 1.2, 1.3)


def erratic(M):
    M.ball(0, 3, 3, 5.6, mat("G4", "stone"), 3, 3.6, lump=0.12, sq=0.8, seg=11)


def letter_rack(M):
    M.box(-5, 5, 0, 6, 0, 1.8, DEEP)
    M.box(-1.2, 1.2, 2, 4.4, 1, 19, DEEP)
    M.box(-7.4, 7.4, 3.4, 4.6, 18, 30, PINE, ch=0.5)
    for i, c in enumerate((PAPER, mat("e8d8b0"), mat("cfe0e6"))):
        M.box(-6 + i * 3.6, 0.6 + i * 3.6, 2.2, 3.4, 21 + i, 29 + i % 2 * 2, c, ch=0.1, turn=i * 6 - 6)
    M.box(-7.4, 7.4, 0.6, 2, 18, 23, PINE, ch=0.4)


def coat_tree(M):
    for a in (-2.6, -1.57, -0.5):
        M.tube([(0, 3, 5), (math.cos(a) * 7, 3 + math.sin(a) * 2, 0.9)], 1.1, DEEP)
    M.tube([(0, 3, 2), (0, 3, 54)], 1.3, PINE, grain="z")
    for s in (-1, 1):
        M.tube([(0, 3, 48), (s * 6, 2, 51)], 0.9, DEEP)
    m = mat("c8a03a", "gloss")
    M.sheet(lambda u, v: ((u - 0.5) * (6 + 10 * v ** 0.7), 1 - 2.6 * math.sin(math.pi * u) + 0.6 * math.sin(u * 16) * v, 49 - 27 * v), 16, 10, m)
    M.tube([(-3, -0.8, 47), (-7, 0, 32)], 1.5, m)
    M.tube([(3, -0.8, 47), (7, 0, 32)], 1.5, m)


def snowshoes(M):
    for cx, top in ((-6, 41), (6, 37)):
        mid, half = (top + 6) / 2 + 2, (top - 8) / 2
        M.tube([(cx + math.sin(a) * 4.6 * (1 - 0.3 * max(0, -math.cos(a))), 2, mid + math.cos(a) * half) for a in np.linspace(0, 2 * math.pi, 32)], 0.9, mat("c8a46a", "wood"))
        M.tube([(cx, 2, mid - half), (cx, 2, 1)], 1.1, mat("c8a46a", "wood"))
        for i in range(-5, 6):
            z = mid + i * half / 6
            wd = 4.2 * math.sqrt(max(0, 1 - ((z - mid) / half) ** 2))
            M.tube([(cx - wd, 2.2, z - 1), (cx + wd, 2.2, z + 1)], 0.4, mat("e6d8b0"), seg=4)
            M.tube([(cx - wd, 2.3, z + 1), (cx + wd, 2.3, z - 1)], 0.4, mat("e6d8b0"), seg=4)
        M.box(cx - 4, cx + 4, 1.4, 2.6, mid + 2, mid + 4, mat("8a6a40", "wood"), ch=0.4)


def sourdough_crock(M):
    M.lathe(0, 3, [(5, 0), (6, 2), (6, 11), (4.6, 13)], mat("8a5a32", "gloss"), flat=0.5)
    M.lathe(0, 3, [(6.15, 8), (6.15, 9.4)], mat("c8a060"), flat=0.5)
    M.lathe(0, 3, [(6.4, 11), (5.4, 13), (5, 15), (2, 16.4)], LINEN, flat=0.5, lump=0.03)
    M.lathe(0, 3, [(5.4, 12.6), (5.4, 13.4)], mat("6a5a4a"), flat=0.52)


def photo_plates(M):
    M.box(-6, 6, 0, 5, 0, 2, DEEP)
    M.box(-1.2, 1.2, 2, 4, 1, 15, DEEP)
    M.box(-14, 14, 1.6, 3.4, 14, 31, PINE, ch=0.7)
    for x, lo, line in ((-11.6, "c8b48a", "4a3a28"), (1, "5f8a3a", "4f8fa8")):
        M.box(x, x + 10.6, 0.9, 1.8, 16, 26, mat(lo), ch=0.05)
        M.box(x, x + 10.6, 0.9, 1.8, 26, 29, mat("a8c8d8"), ch=0.05)
        M.tube([(x + 3, 0.8, 16.6), (x + 5, 0.8, 21), (x + 7, 0.8, 25)], 0.8, mat(line), seg=4)
    for x, z in ((2.6, 21), (6, 18), (9.6, 22)):
        M.ball(x, 0.6, z, 0.8, mat("S"))


def crate(M):
    from things import bin_box
    bin_box(M, -12, 12, 0, 9, 0, 11, PALE, 2)
    M.box(-12, 12, 0, 9, 10.4, 12, PALE, ch=0.4)
    M.box(-6, 6, -0.4, 0.4, 3.6, 7.4, DEEP, ch=0.05)
    M.lathe(0, 4, [(6, 12), (6.6, 13.2), (5.6, 13.4)], TIN, flat=0.45)
    M.lathe(0, 4, [(3, 13), (2.8, 24), (2.2, 25)], mat("f3e6bc", "cloth", 0.4), flat=0.55, lump=0.03)
    M.tube([(2.2, 2.6, 23), (2.5, 2.5, 18)], 0.7, mat("fffaf0"))
    M.tube([(0, 4, 25), (0.3, 4, 27)], 0.4, mat("K0"), seg=5)


def bedroll(M):
    M.box(-31, 29, 0, 23, 0, 1.4, mat("8a7a52", "cloth"), ch=0.4)
    M.cushion(-29, -15, 3, 21, 1, 7.6, mat("5a6a4a", "cloth"), sq=0.5)
    blue = mat("4a5a7a", "cloth")
    M.sheet(lambda u, v: (-13 + 41 * u, 22 - 22 * v, 1.4 + 4.4 * math.sin(math.pi * v) ** 0.6 + 0.6 * math.sin(u * 11 + v * 3)), 26, 14, blue)
    for x in (0, 14):
        M.sheet(lambda u, v: (x + 2.4 * u, 22 - 22.2 * v, 1.8 + 4.4 * math.sin(math.pi * v) ** 0.6 + 0.6 * math.sin((x + 13 + 2.4 * u) / 41 * 11 + v * 3)), 2, 14, mat("c8b070", "cloth"))


def rug(M):
    cols = ["b8402e", "e0a83a", "2f6a5e", "e8d4a8", "b8402e", "7a3a2a", "e0a83a", "2f6a5e", "e8d4a8", "b8402e"]
    r = 0.0
    k = 0
    while 26 - r * 0.5 > 1 and 57 - r > 2:
        rx, ry = 57 - r, 26 - r * 26 / 57
        m = mat(cols[k % 10], "cloth")
        # a ring all of a piece: a rope laid end to end shows its join
        M.lathe(0, 0, [(rx - 2.8, 0.4), (rx - 1.8, 2.2), (rx, 3), (rx + 1.8, 2.2), (rx + 2.8, 0.4)], m, flat=ry / rx, seg=72)
        n = int((rx + ry) * 1.1)
        for i in range(n):
            a = 2 * math.pi * (i + 0.5 * (k % 2)) / n
            M.ball(math.cos(a) * rx, math.sin(a) * ry, 2, 1.7, m._replace(lift=0.5 if i % 2 else -0.6), 0.9, 1.1, seg=7)
        r += 5.7
        k += 1
    M.lathe(0, 0, [(57, 0), (57, 0.5)], mat("7a3a2a", "cloth"), flat=26 / 57, seg=60)


def loft_edge(M):
    # over the back wall: joists, the loft's lip, a bedroll behind its rail
    M.box(-44, 44, 3, 6, -30, 0, mat("3a2416", "wood"), ch=0)
    M.box(-44, 44, -2, 4, -30, -23, PALE, ch=0.9)
    M.rod(-32, 4, 1, -14, 6.4, mat("3f6fa8", "cloth"))
    for x in (-24, -6):
        M.lathe(-14, 1, [(6.7, x), (6.7, x + 2)], mat("e8d8a8", "cloth"), axis="x")
    for x in range(-41, 44, 12):
        M.box(x, x + 2, -1.4, 0.6, -23, -11, PINE)
    M.box(-44, 44, -2, 1, -12, -9, PALE, ch=0.7)


def dry_sink(M):
    M.box(-32, 32, 0, 10, 0, 18, PINE, ch=0.6)
    for x in (-30, 1):
        M.box(x, x + 29, -0.8, 0.6, 2, 13, PINE._replace(lift=0.33), ch=0.9)
        M.ball(x + (26 if x < 0 else 3), -1.4, 8, 1, BRASS)
    for a, b, c, d in ((-33, 33, -1, 1.4), (-33, 33, 9, 11)):
        M.box(a, b, c, d, 17, 20, PINE, ch=0.5)
    for x in (-33, 31):
        M.box(x, x + 2, 1, 9, 17, 20, PINE, ch=0.4)
    M.box(-31, 31, 1.4, 9, 17, 18.4, mat("6a7c84", "metal"), ch=0.1)
    M.lathe(16, 5, [(6, 18), (7.4, 21.4), (6.6, 21.6)], CHINA, flat=0.45)


def crocks(M):
    M.box(-36, 36, -5, 2, -4, -1, PINE)
    for x in (-30, 27):
        M.box(x, x + 3, -3, 1.6, -9, -4, PINE)
    for i in range(5):
        c = ("d8ccb0", "8a5a3a", "c8b890")[i % 3]
        x = -27 + i * 14
        M.lathe(x, -2, [(4.6, -1), (5.6, 1), (5.4, 7), (3.8, 9.4), (4.4, 10.6)], mat(c, "gloss"), flat=0.42)
        M.lathe(x, -2, [(5.7, 4), (5.7, 5)], mat("W1" if i % 3 != 1 else "c8a060"), flat=0.42)
    # strings of drying apples and chilies under it
    for i in range(7):
        M.tube([(-34 + i * 4.4, -2, -4), (-34 + i * 4.4, -2, -9 - (i % 2) * 3)], 0.4, mat("c8b080"), seg=4)
        M.ball(-34 + i * 4.4, -2, -10.5 - (i % 2) * 3, 1.9, mat("R" if i % 2 else "O3", "gloss"), 1.2, 2.2 if i % 2 else 1.5)


def _window(half, boards):
    def make(M):
        # the opening is 46 rows tall; z counts down from its top
        for a, b, c, d in ((-half - 4, half + 4, 0, 4), (-half - 4, half + 4, -50, -46)):
            M.box(a, b, -1.6, 2, c, d, PALE, ch=0.8)
        for s in (-1, 1):
            x = s * (half + 2)
            M.box(x - 2, x + 2, -1.6, 2, -47, 1, PALE, ch=0.8, grain="z")
        M.box(-half - 6, half + 6, -4, 2, -52.6, -49, PALE, ch=0.8)
        if boards:
            n = 5
            for i in range(n):
                a, b = -half + 2 * half * i / n, -half + 2 * half * (i + 1) / n
                M.box(a + 0.3, b - 0.3, 0, 1.4, -46, 0, DEEP._replace(lift=(i % 2) * 0.33), ch=0.6, grain="z")
            for z in (-13, -36):
                M.box(-half, half, -1, 0.4, z, z + 4, PINE, ch=0.6)
        else:
            M.box(-1.1, 1.1, -0.4, 1.4, -46, 0, PINE, ch=0.4)
            for z in (-16, -31):
                M.box(-half, half, -0.2, 1.4, z, z + 1.9, PINE, ch=0.4)
    return make


MAKE = {k: v for k, v in globals().items() if k in AT and callable(v)}
MAKE.update(window=_window(20, False), window_boards=_window(20, True), window_kitchen=_window(16, False), window_kitchen_boards=_window(16, True))

# what hangs on the walls and lies on the shelves
AT.update(papers.AT)
AIR |= papers.AIR
MAKE.update(papers.MAKE)


def picture(name):
    import solid
    if name in papers.CURIOS:
        return papers.curio(papers.CURIOS[name])
    x0, y0, x1, y1 = AT[name]
    M, out = Model(), Model()
    MAKE[name](M)
    out.join(M, -x0, 0, 0)
    out.air = name in AIR or name == "rug"
    return solid.picture(out, x1 - x0, y1 - y0, up=float(y1))


SHELLS = {"shell_%s_%s" % ("kitchen" if k else "room", "chinked" if c else "gaps"): (k, c) for k in (False, True) for c in (False, True)}
NAMES = list(SHELLS) + list(AT) + list(papers.CURIOS)
