"""What hangs and lies about in your cabin (cabin.py): maps, prints, permits
and sketches, the framed press sheets, the shelves and the keepsakes on them.

Frames, boards and curling paper are modelled; what is drawn on them is painted
here a pixel at a time and laid on as a decal, so it takes the frame's shade."""
from __future__ import annotations

import glob
import math
import os

import numpy as np

from seats import BRASS, IRON, PAPER, STEEL, WHITE
from solid import ROOT, kit, mat, rim

PINE = mat("a06a3c", "wood")
PALE = mat("c08a54", "wood")
DEEP = mat("6e452a", "wood")
BLACK = mat("33303a", "wood")
GILT = mat("d0a040", "metal")
MAT = mat("ece6d8")
VELLUM = mat("ece2c4")

# left, top, right, bottom of each picture from its foot (cabin.py's AT)
AT = {
    "valley_map": (-24, -84, 24, -46), "loop_map": (-22, -86, 22, -48), "loop_map_gold": (-22, -86, 22, -48), "patrol_map": (-18, -84, 18, -52),
    "blaze_rubbings": (-18, -84, 18, -56), "pass_print": (-15, -84, 15, -50), "trail_permit": (-12, -80, 14, -53), "trail_permit_gold": (-12, -80, 14, -53),
    "prints": (-28, -82, 28, -50), "hetch_sketch": (-14, -84, 14, -58), "lamon_note": (-8, -80, 9, -58), "rim_field_sheet": (-5, -32, 19, -10),
    "rail_lantern": (-9, -32, 9, 3), "mule_bell": (-6, -42, 14, 3),
    "print": (-13, -42, 13, 3), "hill_study": (-13, -42, 13, 3), "keepsake_shelf": (-26, -30, 26, 3), "curio_shelf": (-18, -46, 18, 3), "fish_board": (-18, -54, 18, -27),
}
LOOKS = ("card", "coil", "postcard", "nut", "page", "piton", "tape", "hand", "hanger", "cone", "pebble", "pencil", "tin")
AT.update({"press_%d" % i: (-7, -18, 7, 1) for i in range(6)})
AT.update({"keep_" + k: (-5, -15, 5, 2) for k in LOOKS})
# the curio crate's keepsakes: one for each find with an icon of its own
CURIOS = {"curio_" + os.path.basename(p)[:-4]: p for p in sorted(glob.glob(os.path.join(ROOT, "assets/sprites/finds/*.png")))}
# hung or stood on something: no floor under them
AIR = {k for k in AT if AT[k][3] < 0 or k.startswith(("press_", "keep_"))}


def c(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def lay(M, name, art, x, y):
    """Art on the last shape, its corner at x, y from the foot."""
    M.decal(art.a, x, y - AT[name][1])


def framed(M, name, x0, top, art, wood, w=2, mount=0, mount_m=MAT):
    """A frame round a picture whose corner is at x0, top."""
    x1, bot = x0 + art.w, top + art.h
    a, b, t, u = x0 - mount, x1 + mount, -top + mount, -bot - mount
    M.box(a, b, 0, 1, u, t, mount_m if mount else VELLUM, ch=0)
    if mount:
        M.box(x0, x1, -0.1, 0.9, -bot, -top, VELLUM, ch=0)
    lay(M, name, art, x0, top)
    M.box(a - w, b + w, -1.1, 1, t, t + w, wood, ch=0.7)
    M.box(a - w, b + w, -1.1, 1, u - w, u, wood, ch=0.7)
    for x in (a - w, b):
        M.box(x, x + w, -1.1, 1, u, t, wood, ch=0.7, grain="z")


def pinned(M, name, x0, top, art, m=VELLUM, curl=2.6, pins=((0.5, 1),)):
    """Loose paper tacked up: its lower corners lift off the wall."""
    w, h = art.w, art.h

    def at(u, v):
        lift = curl * v ** 2 * (0.35 + 0.65 * (2 * u - 1) ** 2)
        return x0 + w * u, -lift, -top - h * v
    M.sheet(at, 16, 14, m)
    lay(M, name, art, x0, top)
    for u, dy in pins:
        M.ball(x0 + w * u, -1, -top - dy - 0.4, 1.1, BRASS)


# ------------------------------------------------------------ what's on them

def hills(w, h, bumps):
    """A lie of the land: the sum of bumps (x, y, rx, ry, height)."""
    y, x = np.mgrid[0:h, 0:w].astype(np.float32) + 0.5
    z = np.zeros((h, w), np.float32)
    for bx, by, rx, ry, t in bumps:
        z += t * np.exp(-(((x - bx) / rx) ** 2 + ((y - by) / ry) ** 2))
    return z


def contours(z, tints, ink, gap):
    """A map sheet: tinted by height, a line where it crosses each gap."""
    h, w = z.shape
    cv = kit.Canvas(w, h)
    k = np.floor(z / gap).astype(int)
    lo, hi = k.min(), max(1, k.max() - k.min())
    for v in range(lo, k.max() + 1):
        t = tints[min(len(tints) - 1, int((v - lo) / hi * (len(tints) - 0.01)))]
        cv.a[k == v] = (*c(t), 255)
    p = np.pad(k, ((0, 1), (0, 1)), mode="edge")
    line = (k > p[1:, :-1]) | (k > p[:-1, 1:])
    cv.a[line] = (*c(ink), 255)
    return cv


def way(cv, pts, col):
    for a, b in zip(pts, pts[1:]):
        cv.line(*a, *b, c(col))


def valley_map():
    # Matthes's Valley: walls north and south, the floor between, the river
    z = hills(40, 30, ((8, 2, 10, 7, 9), (22, 1, 9, 6, 7), (35, 6, 8, 9, 8), (6, 29, 9, 8, 7), (20, 30, 8, 7, 9), (33, 28, 8, 7, 11)))
    cv = contours(z, ("dfe2b4", "ece0bc", "e2d0a2", "d2ba88"), "a88a5c", 2.6)
    way(cv, [(0, 17), (6, 16), (11, 17), (17, 14), (23, 15), (29, 12), (34, 14), (39, 13)], "4a7ab0")
    way(cv, [(29, 12), (31, 8), (36, 4)], "7aa4c8")
    cv.rect(1, 25, 9, 4, c("f2e8cc"))
    cv.hline(2, 26, 7, c("5a4a3a"))
    cv.hline(2, 27, 4, c("8a7a62"))
    cv.rect(23, 11, 2, 3, c("c83a2a"))
    return cv


def loop_map(gold):
    z = hills(36, 30, ((6, 5, 8, 6, 8), (20, 14, 7, 6, 10), (32, 22, 7, 8, 7), (8, 25, 8, 6, 5), (30, 3, 6, 5, 4)))
    cv = contours(z, ("f0e8cc", "e6dab6", "d8c89c"), "c0a878", 3.0)
    for x, y, w in ((24, 24, 5), (12, 11, 3), (29, 11, 3)):
        cv.ellipse(x, y, w / 2, 1.4, c("6a9ac0"))
    camps = [(28, 6), (14, 4), (5, 12), (9, 21), (18, 26), (30, 19)]
    way(cv, camps + camps[:1], "a0522d")
    star = "e8b428" if gold else "c83a2a"
    for i, (x, y) in enumerate(camps):
        col = c("3a3a6a" if i == 0 else star)
        cv.hline(x - 1, y, 3, col)
        cv.vline(x, y - 1, 3, col)
    cv.hline(3, 28, 13, c("3a3a5a"))
    return cv


def patrol_map():
    z = hills(30, 24, ((5, 5, 7, 5, 7), (18, 16, 8, 6, 6), (27, 4, 5, 5, 4)))
    cv = contours(z, ("efe6cc", "e4d8b6"), "c8b48c", 2.4)
    stops = [(25, 3), (23, 9), (16, 12), (11, 17), (7, 14)]
    way(cv, stops, "a8402c")
    for x, y in stops:
        cv.hline(x - 1, y - 1, 3, c("2a2a4a"))
        cv.vline(x, y - 1, 3, c("2a2a4a"))
    way(cv, [(6, 15), (3, 20)], "9a968c")
    return cv


def rubbings():
    cv = kit.Canvas(28, 20, c("f1ece0"))
    rng = np.random.default_rng(4)
    for x in (2, 16):
        for r in range(16):
            # charcoal laid on in strokes, over ridges of bark
            a, b = rng.integers(0, 2), rng.integers(0, 2)
            cv.hline(x + a, 2 + r, 10 - a - b, c("3c3836" if (r // 3) % 2 else "56504c"))
    pale = c("ece6d6")
    cv.rect(3, 4, 8, 2, pale)
    cv.rect(6, 6, 2, 7, pale)
    cv.rect(18, 7, 6, 4, pale)
    cv.rect(23, 5, 2, 3, pale)
    cv.px(17, 6, pale)
    for x in (18, 20, 23):
        cv.vline(x, 11, 3, pale)
    return cv


def pass_print():
    cv = kit.Canvas(18, 22, c("8e8e90"))
    cv.rect(0, 0, 18, 4, c("6c6c70"))
    cv.poly([(3, 6), (9, 4), (15, 6), (11, 8)], c("dcdcdc"))
    cv.poly([(0, 14), (0, 10), (4, 5), (8, 11), (8, 14)], c("4c4c50"))
    cv.poly([(4, 5), (8, 11), (6, 14), (4, 11)], c("2a2a2e"))
    cv.poly([(8, 14), (10, 11), (13, 8), (18, 14)], c("5e5e62"))
    cv.poly([(13, 8), (18, 13), (18, 15), (14, 13)], c("323236"))
    cv.rect(3, 7, 2, 2, c("f2f2f2"))
    cv.rect(12, 10, 2, 1, c("f2f2f2"))
    cv.rect(0, 14, 18, 8, c("26262a"))
    way(cv, [(9, 14), (6, 16), (10, 18), (5, 21)], "e4e4e4")
    cv.rect(12, 16, 3, 1, c("5e5e62"))
    cv.rect(1, 18, 2, 1, c("5e5e62"))
    return cv


def half_dome(w=16, h=20):
    """The Face: the cliff in shade, the round back in sun, snow below."""
    cv = kit.Canvas(w, h, c("2a2a2e"))
    cv.rect(0, 5, w, 4, c("3c3c40"))
    s, t = w / 16, h / 20
    cv.poly([(x * s, y * t) for x, y in ((1, 16), (3, 9), (6, 4), (9, 3), (12, 5), (14, 10), (15, 16))], c("c4c4c4"))
    cv.poly([(x * s, y * t) for x, y in ((6, 4), (9, 3), (9, 16), (4, 16), (5, 9))], c("6e6e72"))
    cv.poly([(x * s, y * t) for x, y in ((8, 4), (9, 3), (9, 15), (7, 15))], c("8e8e92"))
    cv.vline(round(6 * s), round(8 * t), max(2, round(5 * t)), c("4c4c50"))
    cv.rect(0, round(16 * t), w, h, c("f0f0f0"))
    for x in range(1, w, 4):
        cv.vline(x, round(14 * t), max(2, round(3 * t)), c("1a1a1e"))
    return cv


def oak():
    cv = kit.Canvas(16, 20, c("b4b4b4"))
    cv.rect(0, 0, 16, 5, c("8e8e92"))
    cv.rect(0, 12, 16, 3, c("d8d8d8"))
    cv.rect(0, 15, 16, 5, c("4c4c50"))
    cv.ellipse(8, 7.5, 6.4, 4.6, c("3c3c40"))
    cv.ellipse(6.5, 6, 3.6, 2.4, c("5e5e62"))
    cv.vline(8, 10, 6, c("1a1a1e"))
    cv.vline(7, 11, 5, c("1a1a1e"))
    way(cv, [(8, 11), (12, 8)], "1a1a1e")
    cv.hline(3, 16, 9, c("2a2a2e"))
    return cv


def permit(gold):
    cv = kit.Canvas(15, 19, c("f0e8d2"))
    cv.hline(3, 2, 9, c("4a3a2e"))
    for y, n in ((5, 11), (7, 10), (9, 11), (11, 6)):
        cv.hline(2, y, n, c("9a8e7a"))
    cv.ellipse(10, 14.5, 3.4, 3.4, c("e8b428" if gold else "b8402e"))
    cv.ellipse(10, 14.5, 1.6, 1.6, c("fae08a" if gold else "e8a08a"))
    cv.hline(2, 16, 4, c("3a3a6a"))
    return cv


def hetch():
    # Kolana Rock, the falls across from it, the meadow and the river
    cv = kit.Canvas(22, 18, c("f1ebdc"))
    cv.poly([(1, 11), (3, 5), (6, 2), (8, 5), (9, 11)], c("b4b0a8"))
    cv.poly([(6, 2), (8, 5), (9, 11), (6, 11)], c("8a8680"))
    cv.poly([(12, 11), (13, 4), (21, 3), (21, 11)], c("ccc8be"))
    cv.vline(17, 4, 7, c("fbf8f0"))
    cv.vline(18, 4, 7, c("8a8680"))
    cv.hline(1, 11, 20, c("6e6a66"))
    way(cv, [(18, 12), (12, 13), (15, 15), (7, 16)], "8a8680")
    cv.hline(3, 13, 4, c("b4b0a8"))
    return cv


def note():
    cv = kit.Canvas(12, 16, c("efe4c8"))
    for i, n in enumerate((8, 7, 8, 6, 8, 4)):
        cv.hline(2, 3 + i * 2, n, c("6a6680"))
    return cv


def field_sheet():
    z = hills(19, 15, ((5, 9, 5, 4, 8), (14, 12, 4, 4, 5)))
    cv = contours(z, ("f0e8d2", "e2d4b2"), "b09a74", 2.4)
    cv.rect(12, 2, 5, 2, c("6a9ac0"))
    cv.px(13, 1, c("6a9ac0"))
    way(cv, [(1, 13), (6, 9), (12, 5)], "8a5a3a")
    cv.rect(13, 6, 2, 2, c("c0382c"))
    return cv


def canyon():
    cv = kit.Canvas(16, 13, c("f2b866"))
    cv.rect(0, 0, 16, 3, c("e07b54"))
    cv.rect(0, 3, 16, 2, c("f0a060"))
    cv.poly([(0, 13), (0, 2), (4, 3), (7, 8), (7, 13)], c("6a4a40"))
    cv.poly([(0, 6), (3, 5), (4, 13), (0, 13)], c("4c3834"))
    cv.poly([(9, 13), (11, 4), (16, 2), (16, 13)], c("a06a4a"))
    cv.poly([(13, 13), (14, 4), (16, 2), (16, 13)], c("7a5040"))
    cv.vline(11, 5, 6, c("fbeec4"))
    cv.rect(0, 11, 16, 2, c("4a6a3a"))
    cv.hline(5, 12, 6, c("c8b45a"))
    return cv


# ------------------------------------------------------------ on the wall

def make_valley_map(M):
    framed(M, "valley_map", -20, -80, valley_map(), PINE)


def make_loop_map(M, gold=False):
    framed(M, "loop_map", -18, -82, loop_map(gold), PALE)


def make_patrol_map(M):
    pinned(M, "patrol_map", -15, -80, patrol_map(), pins=((0.06, 1), (0.94, 1)))


def make_blaze_rubbings(M):
    framed(M, "blaze_rubbings", -14, -80, rubbings(), PALE)


def make_pass_print(M):
    framed(M, "pass_print", -9, -78, pass_print(), BLACK, 2, 2)


def make_prints(M):
    for x, art in ((-22, half_dome()), (6, oak())):
        framed(M, "prints", x, -76, art, BLACK, 2, 2)


def make_trail_permit(M, gold=False):
    pinned(M, "trail_permit", -10, -77, permit(gold))
    # a scrap of the bark beside it
    M.box(7, 11, -1.4, 1, 61, 73, mat("8a5a3a", "wood"), ch=0.9, grain="z")
    M.box(8.2, 9, -1.8, -1, 63, 71, DEEP, ch=0.2, grain="z")


def make_hetch_sketch(M):
    pinned(M, "hetch_sketch", -11, -80, hetch(), pins=((0.08, 1), (0.92, 1)))


def make_lamon_note(M):
    pinned(M, "lamon_note", -6, -77, note(), mat("efe4c8"), 3)


def make_rim_field_sheet(M):
    pinned(M, "rim_field_sheet", -2, -28, field_sheet(), curl=1.8)


GREENS = ("4f8a34", "6aa84a", "8a7a3a", "5a8a4a", "3a7a4a", "8a9a3a")
BLOOMS = ("e8b83a", "c85a9a", "d86a4a", "8a6ac8", "e8e0f0", "c83a3a")


def press(i):
    """One pressed plant of six, in a narrow frame."""
    def make(M):
        cv = kit.Canvas(8, 11, c("f2ecda"))
        g, b = c(GREENS[i]), c(BLOOMS[i])
        cv.vline(4, 3, 7, g)
        if i % 3 == 0:
            for y in (5, 7):
                cv.hline(2, y, 2, g)
                cv.hline(5, y - 1, 2, g)
            cv.rect(3, 1, 3, 2, b)
        elif i % 3 == 1:
            way(cv, [(4, 8), (1, 5)], GREENS[i])
            way(cv, [(4, 7), (7, 4)], GREENS[i])
            cv.rect(1, 3, 2, 2, b)
            cv.rect(6, 2, 2, 2, b)
            cv.rect(4, 1, 1, 2, b)
        else:
            cv.ellipse(2.5, 7, 1.6, 1.2, g)
            cv.ellipse(6.5, 6, 1.6, 1.2, g)
            for y in (1, 3):
                cv.rect(3 + y // 2, y, 2, 1, b)
            cv.px(4, 2, b)
        cv.hline(1, 10, 3, c("8a8070"))
        framed(M, "press_%d" % i, -4, -14, cv, DEEP if i % 2 else PINE, 1.4)
    return make


def make_fish_board(M):
    # hung from a nail by its cord; the outline is chalked on in the game
    for s in (-1, 1):
        M.tube([(s * 10, 0, 45), (0, 0, 50)], 0.6, mat("c8b080"), seg=5)
    M.ball(0, -0.6, 50, 1, IRON)
    M.box(-15, 15, -1, 1.4, 30, 45, PALE, ch=1.1)
    for z in (30.6, 43.6):
        M.box(-14.4, 14.4, -1.4, 0, z - 0.4, z + 0.6, PINE, ch=0.3)
    for x in (-12.6, 12.6):
        M.ball(x, -1.2, 37.4, 0.8, IRON)


# ------------------------------------------------------------- on the floor

def _easel(M, name, art, wood, frame, w, mount):
    for s in (-1, 1):
        M.tube([(s * 1.4, 5, 33), (s * 8.6, 0, 0.9)], 1.1, wood, grain="z")
    M.tube([(0, 5, 33), (0, 10, 0.9)], 1, wood, grain="z")
    M.box(-9, 9, 0, 4, 9.6, 11.6, wood, ch=0.4)
    framed(M, name, -art.w // 2, -29, art, frame, w, mount)


def make_print(M):
    _easel(M, "print", half_dome(14, 14), PINE, BLACK, 1.6, 1.2)


def make_hill_study(M):
    _easel(M, "hill_study", canyon(), PINE, GILT, 2, 0)


def make_rail_lantern(M):
    red = mat("c83a2c", "gloss")
    M.lathe(0, 3, [(6.4, 0), (6.6, 1), (6.2, 3.4), (4, 4.4)], IRON, flat=0.5)
    M.lathe(0, 3, [(3.6, 4.4), (5, 7), (5, 12), (3.6, 15)], red, flat=0.5)
    M.lathe(0, 3, [(5.2, 9), (5.2, 9.8)], STEEL, flat=0.52)
    M.lathe(0, 3, [(4.6, 15), (5, 16.4), (3, 19), (2.4, 20)], IRON, flat=0.5)
    for s in (-1, 1):
        M.tube([(s * 5.6, 3, 2), (s * 5.8, 3, 9), (s * 4.8, 3, 17)], 0.6, STEEL, seg=5)
    M.tube([(math.cos(a) * 6, 3, 17 + math.sin(a) * 9) for a in np.linspace(0, math.pi, 14)], 0.6, STEEL, seg=5)


def make_mule_bell(M):
    M.box(-3, 5, 0, 7, 0, 2, DEEP, ch=0.7)
    M.box(-0.8, 2.2, 2, 5, 1, 34, PINE, ch=0.6, grain="z")
    M.box(-2, 11, 2, 5, 31, 34, PINE, ch=0.6)
    M.box(6.6, 8.6, 2.4, 3.6, 25, 32, mat("7a4a2a", "cloth"), ch=0.2)
    M.lathe(7.6, 3, [(4.4, 14.4), (4, 16), (3, 22), (2, 25), (0.6, 25.6)], BRASS, flat=0.6)
    M.lathe(7.6, 3, [(4.5, 15.6), (4.5, 16.6)], mat("8a6a2a", "metal"), flat=0.62)
    M.ball(7.6, 2.4, 13.6, 1.2, IRON)


def make_keepsake_shelf(M):
    # two planks on apple-box ends; the keepsakes stand on both
    for x in (-22, 18):
        M.box(x, x + 4, 0, 9, 0, 16, PINE, ch=0.7, grain="z")
    M.box(-19, 19, 0.4, 8.6, 1.6, 3.6, PALE, ch=0.5)
    M.box(-24, 24, -0.6, 9.6, 15.6, 18, PALE, ch=0.6)
    M.box(-18, 18, 8, 9, 3, 16, DEEP._replace(lift=-0.5), ch=0)


def make_curio_shelf(M):
    # an apple crate on end, with two boards let into it
    M.box(-14, 14, 8, 9, 1, 35, DEEP._replace(lift=-0.5), ch=0)
    for x in (-15.4, 13.4):
        M.box(x, x + 2, 0, 9, 0, 36, PINE, ch=0.5, grain="z")
    for z in (0, 11, 22):
        M.box(-13.4, 13.4, 0.6, 8, z, z + 1.8, PALE, ch=0.4)
    M.box(-16, 16, -0.4, 9.4, 34, 36, PALE, ch=0.6)
    for z in (4, 30):
        for x in (-14.4, 14.4):
            M.ball(x, -0.2, z, 0.7, IRON)


# ---------------------------------------------------- the keepsakes, one each

def make_keepsake(look):
    name = "keep_" + look

    def flat(M, w, h, paint, lean=1.2, m=PAPER):
        cv = kit.Canvas(w, h, c("f2ecda"))
        paint(cv)
        M.box(-w / 2, w / 2, 0, 0.9, 0, h, m, ch=0)
        lay(M, name, cv, -(w // 2), -h)

    def make(M):
        if look == "card":
            def p(cv):
                cv.rect(0, 0, 6, 2, c("3a86a8"))
                for y in (3, 5):
                    cv.hline(1, y, 4, c("8a8070"))
                cv.px(4, 6, c("c83a2a"))
            flat(M, 6, 8, p)
        elif look == "postcard":
            def p(cv):
                cv.rect(0, 0, 8, 3, c("6ab0d8"))
                cv.poly([(0, 6), (0, 3), (3, 2), (5, 4), (8, 1), (8, 6)], c("a8a298"))
                cv.poly([(5, 4), (8, 1), (8, 6), (5, 6)], c("7a746c"))
                cv.rect(0, 5, 8, 1, c("4f8a34"))
            flat(M, 8, 6, p)
        elif look == "page":
            def p(cv):
                cv.a[..., :3] = c("e8dcb8")
                for y, n in ((1, 4), (3, 3), (5, 4), (7, 2)):
                    cv.hline(1, y, n, c("5a4a3a"))
            flat(M, 6, 9, p)
        elif look == "hand":
            def p(cv):
                cv.a[..., :3] = c("8a6a4a")
                w = c("f6f2e8")
                cv.rect(2, 4, 4, 3, w)
                for x, y in ((2, 2), (3, 1), (4, 1), (5, 2)):
                    cv.vline(x, y, 3, w)
                cv.px(1, 5, w)
            flat(M, 8, 9, p)
        elif look == "coil":
            for i in range(3):
                M.tube([(math.cos(a) * 3.2, 2 + math.sin(a) * 1.6, 1 + i * 1.5) for a in np.linspace(0, 2 * math.pi, 18)], 0.9, mat("c8b080" if i % 2 else "dcc696", "cloth"), seg=6)
            M.tube([(2, 0.4, 4), (3.6, 0, 1)], 0.8, mat("a8402c"), seg=5)
        elif look == "nut":
            M.lathe(0, 2, [(2.8, 0), (2.8, 4), (2, 4.6)], mat("c8ccd0", "metal"), flat=0.6, seg=6, smooth=False)
            M.tube([(-0.6, 2, 4), (-1.4, 2, 8), (0, 2, 10), (1.4, 2, 8), (0.6, 2, 4)], 0.7, mat("e8b83a", "cloth"), seg=5)
        elif look == "piton":
            blue = mat("4a5f86", "metal")
            M.plate([(-0.8, 0), (-1.3, 7), (1.3, 7), (0.6, 0)], 1, 2.6, blue)
            M.box(-1.4, 3.2, 0.6, 3, 6.6, 10, blue, ch=0.7)
            M.disc(1.6, 8.2, 0.2, 0.8, 0.9, mat("1a1e2a"))
        elif look == "tape":
            M.lathe(0, 2, [(2, 0), (3.8, 0), (3.8, 3.2), (2, 3.2), (2, 0.2)], WHITE, flat=0.55)
            M.lathe(0, 2, [(1.9, 0.4), (1.9, 3)], DEEP, flat=0.5)
        elif look == "hanger":
            M.plate([(-2.6, 0.4), (-3, 4), (-1.6, 7.4), (1.4, 7.8), (3, 5), (2.2, 0.8)], 1, 2.2, mat("b0b4b4", "metal"))
            M.disc(-0.2, 5.2, 0.6, 1.2, 1.3, mat("1e1c22"))
            M.ball(0.2, 0.8, 2, 0.9, IRON)
        elif look == "cone":
            for i in range(5):
                M.lathe(0, 2, [(3.3 - i * 0.55, i * 1.7), (2.5 - i * 0.45, i * 1.7 + 2)], mat("9a6a42" if i % 2 else "7a4e30", "wood"), flat=0.6, seg=9, smooth=False, part=i > 0)
        elif look == "pebble":
            M.ball(0, 2, 2, 3.8, mat("aeb8c4", "gloss"), 2, 2.2)
        elif look == "pencil":
            M.rod(-3.6, 2.6, 1, 1.2, 1.1, mat("e8b83a"))
            M.lathe(1, 1.2, [(1.1, 2.6), (0.2, 4.4)], mat("e8cfa0", "wood"), axis="x")
        elif look == "tin":
            M.lathe(0, 2, [(3.6, 0), (3.6, 4), (3.9, 4.2), (3.9, 5.6), (3.4, 6)], mat("aab2b4", "metal"), flat=0.55)
    return make


def curio(path):
    """A find's own icon, small enough for the crate's shelves: each pixel is
    the colour most of its patch of the icon has, so nothing blurs."""
    from PIL import Image
    a = np.asarray(Image.open(path).convert("RGBA"))
    ys, xs = np.nonzero(a[..., 3] >= 128)
    a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    # the icon's dark rim goes; the small one gets a rim of its own
    h, w = a.shape[:2]
    k = max(h / 8, w / 7)
    H, W = max(2, round(h / k)), max(2, round(w / k))
    out = np.zeros((H + 2, W + 2, 4), np.uint8)
    for y in range(H):
        for x in range(W):
            cell = a[int(y * h / H):max(int(y * h / H) + 1, int((y + 1) * h / H)), int(x * w / W):max(int(x * w / W) + 1, int((x + 1) * w / W))].reshape(-1, 4)
            on = cell[cell[:, 3] >= 128]
            if len(on) * 2 < len(cell):
                continue
            light = on[on[:, :3].sum(1) > 200]
            on = light if len(light) * 3 >= len(on) else on
            # the middle of its colours that is really one of them
            mean = on[:, :3].mean(0)
            pick = on[np.abs(on[:, :3] - mean).sum(1).argmin(), :3]
            out[y + 1, x + 1] = (*pick, 255)
    return rim(out)


MAKE = {k[5:]: v for k, v in list(globals().items()) if k.startswith("make_") and k != "make_keepsake"}
MAKE["loop_map_gold"] = lambda M: make_loop_map(M, True)
MAKE["trail_permit_gold"] = lambda M: make_trail_permit(M, True)
MAKE.update({"press_%d" % i: press(i) for i in range(6)})
MAKE.update({"keep_" + k: make_keepsake(k) for k in LOOKS})
