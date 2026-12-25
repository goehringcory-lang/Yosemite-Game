"""The raft rental at Curry Village and the landing at Sentinel Beach: canopy
and counter, jackets on their line, paddles in a barrel, the slate, the sign.

Each fills the picture the game lays out by (RaftStand, RaftLanding), foot two
px above its bottom edge."""
from __future__ import annotations

import math

import view
import studio
from studio import Mat, after, at, ball, box, fresh, lathe, plate, post, rnd, rod, sheet, tube

studio.draw.RAMPS.update({
    "sail": ["15424a", "1e5a62", "2c767c", "43949a", "6ab4b2", "a4dad0"],
    "cream": ["a08f86", "c0ae98", "dccfb2", "efe5cc", "faf5e6", "fffdf6"],
    "slate": ["1b2428", "232e32", "2c393c", "384648", "48585a", "5c6e6e"],
    "jgold": ["6a3a16", "9a5f1c", "c98f28", "e8b93a", "f8d862", "fff0a4"],
    "jred": ["4a1a20", "7a2a28", "ab3f32", "d25a42", "ea8260", "f8b290"],
    "jblue": ["16283e", "22425e", "306384", "4486a6", "6cadc2", "a6d6da"],
})
FONT = {
    "R": ("11110", "10011", "10011", "11110", "11100", "10110", "10011"),
    "A": ("01110", "11011", "11011", "11111", "11011", "11011", "11011"),
    "F": ("11111", "11000", "11000", "11110", "11000", "11000", "11000"),
    "T": ("111111", "001100", "001100", "001100", "001100", "001100", "001100"),
    "S": ("01111", "11000", "11000", "01110", "00011", "00011", "11110"),
    "E": ("11111", "11000", "11000", "11110", "11000", "11000", "11111"),
    "K": ("11011", "11010", "11100", "11000", "11100", "11010", "11011"),
    "O": ("01110", "11011", "11011", "11011", "11011", "11011", "01110"),
    "U": ("11011", "11011", "11011", "11011", "11011", "11011", "01110"),
    "-": ("000", "000", "000", "111", "000", "000", "000"),
}
FOOT = 2


def wide(text):
    return sum(len(FONT[ch][0]) + 1 for ch in text) - 1


def words(x, y, text, c="cream4", under="sail0"):
    """Letters painted on the finished picture, a dark line under each."""
    def f(cv):
        for low, tone in ((1, under), (0, c)):
            i = x
            for ch in text:
                for j, row in enumerate(FONT[ch]):
                    for k, bit in enumerate(row):
                        if bit == "1":
                            cv.px(i + k, y + j + low, tone)
                i += len(FONT[ch][0]) + 1
    after(f)


def board(x, z, w, h, y=0.0):
    """A sign board painted teal in an oak frame."""
    box(x, y, z, w, 2, h, Mat("wood", gain=0.95), 0.6)
    box(x + 2, y - 0.8, z + 2, w - 4, 1.4, h - 4, Mat("sail", "paint", gain=0.36), 0.3)


def stand_back():
    """What's behind whoever keeps the counter: back posts, the dark under the
    canopy and the jackets on their line."""
    w, h = 116, 70
    fresh(11)
    with at(0, 0, FOOT):
        for x in (12, 100):
            rod((x + 2, 2, 0), (x + 2, 2, 64), 1.9, Mat("wood", axis="z", gain=0.8), sides=10)
        box(16, 3, 58.6, 84, 5, 8, Mat("char", "cloth", gain=0.7), 0.4)
        tube([(14, 0, 54.4), (58, 0, 53.6), (102, 0, 54.4)], 0.55, Mat("canvas", "matte", gain=1.2), 6)
        for i, ramp in enumerate(("jgold", "jred", "jblue", "jgold", "jred")):
            jacket(19 + i * 16, 54, ramp, i)
    return view.picture(w, h, sun=None, depth=0.5).a


def jacket(x, z, ramp, i):
    """A life jacket hung by its shoulders, 13 px wide: foam in ribs, dark
    webbing and buckles."""
    lean = (rnd(i, 3) - 0.5) * 3
    with at(x + 6.5, 0, z, (0, lean, 0)):
        for s in (-1, 1):
            box(-5.4 if s < 0 else 2.0, -1, -3.4, 3.4, 3, 4.2, Mat(ramp, "cloth", gain=0.8), 1.0)
            for k in range(3):
                box(-6.4 if s < 0 else 0.7, -2.4, -7.2 - k * 4.0, 5.7, 4.2, 3.9, Mat(ramp, "cloth", gain=1.12), 1.1)
            for zz in (-7.6, -11.8):
                box(-6.6 if s < 0 else 0.5, -2.8, zz, 6.1, 1, 1.0, "rubber", 0)
        for zz in (-7.6, -11.8):
            box(-0.9, -3.4, zz - 0.3, 1.8, 1, 1.7, Mat("steel", "metal", gain=1.3), 0)


def stand_front():
    """The canopy, the front posts, and the counter with the sign on it."""
    w, h = 128, 100
    fresh(12)
    with at(0, 0, FOOT):
        for x in (8, 114):
            box(x, 0, 0, 5, 5, 75, "wood:z", 0.8)
            box(x - 1, -1, 0, 7, 7, 4, "stone", 0.9)
        # the counter: boards behind the sign, and a thick worn top
        for k in range(4):
            box(16, 3, 0.4 + k * 6, 96, 3, 5.7, Mat("wood", gain=0.82 + 0.12 * rnd(k)), 0.5)
        for x in (15, 47, 78, 109):
            box(x, 1.6, 0, 4, 2, 24, Mat("darkwood", axis="z", gain=0.95), 0.5)
        box(12, -1.6, 24.4, 104, 9, 3.4, Mat("wood", gain=1.12), 0.8)
        ledger(23, 1.4, 27.8)
        tin(95.5, 3.4, 27.8)
        bell(105.5, 2.6, 27.8)
        n = wide("RAFTS") + 16
        board(64 - n // 2, 4.6, n, 17, 0.2)
        words(64 - n // 2 + 8, h - FOOT - 17, "RAFTS")
        canopy()
    return view.picture(w, h, sun=None, depth=0.5).a


def canopy(x0=2.0, x1=126.0, stripes=11, z0=74.4, z1=80.6, deep=29.0):
    """A cloth roof in stripes, bellied a little between its poles, with a
    scalloped edge."""
    for k in range(stripes):
        ramp = Mat("cream" if k % 2 == 0 else "sail", "cloth", gain=0.8 if k % 2 == 0 else 0.62)

        def roof(u, v, k=k):
            t = (k + u) / stripes
            inset = 12 * v
            x = x0 + inset + (x1 - x0 - inset * 2) * t
            belly = 1.6 * math.sin(math.pi * v) * (0.5 + 0.5 * math.cos(math.tau * 2 * t))
            return x, -1.5 + deep * v, z0 + (z1 - z0) * v ** 0.8 - belly * 0.6
        sheet(roof, 8, 10, ramp, 0.7)
        a, b = x0 + (x1 - x0) * k / stripes, x0 + (x1 - x0) * (k + 1) / stripes
        mid, r = (a + b) / 2, (b - a) / 2
        edge = [(a, z0 + 0.4)] + [(mid - r * math.cos(t), z0 - 3.0 - 4.4 * math.sin(t)) for t in (math.pi * j / 10 for j in range(11))] + [(b, z0 + 0.4)]
        plate(edge, -2.4 + 0.5 * (k % 2), 0.7, ramp, 0.2)
    tube([(x0 + 0.4, -1.8, z0 + 0.4), (x1 - 0.4, -1.8, z0 + 0.4)], 0.6, Mat("cream", "matte", gain=1.0), 6)


def ledger(x, y, z):
    """The book of who's out, open at today."""
    for s in (0, 1):
        def page(u, v, s=s):
            return x + s * 9.6 + 9.4 * u, y + 6 * v, z + 0.7 + 1.1 * math.sin(math.pi * (u if s else 1 - u) * 0.5) * (1 - abs(u - (1 - s)) * 0.4)
        sheet(page, 6, 2, Mat("cream", "paint", gain=1.05), 0.6)
        for k in range(3):
            box(x + 1.8 + s * 9.6, y + 1.2 + k * 1.7, z + 2.0, 5.8, 0.5, 0.2, Mat("iron", "matte", gain=1.0, edge=False), 0)


def tin(x, y, z):
    lathe(x, y, [(3.3, z), (3.5, z + 0.4), (3.4, z + 7), (2.9, z + 7), (2.9, z + 3)], Mat("steel", "metal"), 18)
    for i, (dx, ramp) in enumerate(((-1.7, "jgold"), (0.2, "jred"), (1.8, "jgold"))):
        rod((x + dx * 0.5, y, z + 3), (x + dx, y + 0.4 * i, z + 11 + i % 2), 0.75, Mat(ramp, "paint", gain=1.1), sides=6)


def bell(x, y, z):
    lathe(x, y, [(4.6, z), (4.6, z + 0.9), (3.9, z + 1.1)], "darkwood", 20)
    lathe(x, y, [(4.0, z + 1), (3.9, z + 2.6), (3.2, z + 4.0), (1.8, z + 4.9), (0.2, z + 5.1)], "brass", 22)
    ball((x, y, z + 5.8), 1.0, "brass", 8)


def paddles():
    """Paddles stood in a barrel, blades up."""
    w, h = 44, 66
    fresh(13)
    with at(0, 0, FOOT):
        y = 9
        lathe(22, y, [(10.6, 0), (12.2, 6), (12.7, 12), (12.2, 18), (10.8, 24), (9.7, 24), (9.7, 20)], Mat("wood", "grain", axis="z", gain=1.0), 26, squash=0.9)
        for z in (4.6, 18.6):
            lathe(22, y, [(12.4, z), (12.7, z + 0.2), (12.7, z + 2.4), (12.4, z + 2.6)], Mat("steel", "metal", gain=0.95), 26, squash=0.9)
        lathe(22, y, [(9.6, 21.0), (0.1, 21.2)], Mat("char", gain=0.6), 20)
        for j in range(16):                      # the gaps between staves
            t = math.tau * j / 16
            tube([(22 + math.cos(t) * r, y + math.sin(t) * r * 0.9, z) for r, z in ((10.8, 0.4), (12.35, 6), (12.8, 12), (12.35, 18), (11, 23.8))], 0.28, Mat("darkwood", "matte", gain=0.5), 4)
        for x, top, yy in ((8, 51, 12), (16, 56, 9), (25, 54, 6), (34, 49, 10)):
            foot = (22 + (x - 21) * 0.36, 9, 21)
            end = (x + 0.5, yy, top - yy * 0.5)
            dx = end[0] - foot[0]
            rod(foot, (foot[0] + dx * 0.82, 9 + (yy - 9) * 0.82, foot[2] + (end[2] - foot[2]) * 0.82), 0.95, "cut:z", sides=8)
            lean = math.degrees(math.atan2(dx, end[2] - foot[2]))
            with at(foot[0] + dx * 0.62, 9 + (yy - 9) * 0.62, foot[2] + (end[2] - foot[2]) * 0.62, (0, lean, 0)):
                plate([(-0.9, 0), (-3.3, 3.4), (-3.7, 10.6), (-2.6, 13.4), (2.6, 13.4), (3.7, 10.6), (3.3, 3.4), (0.9, 0)], -0.5, 1.1, Mat("jgold", "paint", gain=1.05), 0.4)
                rod((0, -0.9, 0), (0, -0.7, 9), 0.55, Mat("jgold", "paint", gain=0.7), sides=6)
    return view.picture(w, h, sun=None, depth=0.5).a


def slate():
    """The slate with this morning's river on it: the number is chalked on by
    the game (RaftStand.CHALK_AT)."""
    w, h = 34, 44
    fresh(14)
    with at(0, 0, FOOT):
        for x0, x1 in ((7, 4.4), (27, 29.6)):
            rod((x1, 0, 0), (x0, 1.5, 38), 1.25, Mat("wood", axis="z", gain=0.95), sides=8)
        rod((17, 9, 0), (17, 2, 34), 1.1, Mat("wood", axis="z", gain=0.6), sides=6)
        box(3, 0, 12, 28, 2, 24, Mat("wood", gain=1.0), 0.6)
        box(5, -0.4, 14, 24, 1, 19, Mat("slate", "matte", gain=1.05), 0)
        box(5, -2.2, 11.4, 24, 2.4, 1.2, Mat("wood", gain=1.15), 0.3)
        rod((9, -1.6, 13.2), (12.4, -1.4, 13.2), 0.6, Mat("cream", "matte", gain=1.5), sides=6)

    def river(cv):
        for i in range(20):
            cv.px(7 + i, 24 + (1 if i % 6 in (2, 3) else 0), "sail5")
    after(river)
    return view.picture(w, h, sun=None, depth=0.5).a


def landing():
    """The board at Sentinel Beach that tells the rafts they're there: big
    enough to read from the water, with an arrow to the sand."""
    w, h = 66, 62
    fresh(15)
    with at(0, 0, FOOT):
        for x in (12.5, 53.5):
            post(x, 3, 0, 2.7, 56.6)
            for k in range(4):
                a = k * 1.7 + x
                studio.rock((x + 3.6 * math.cos(a), 2.4 + 2.2 * math.sin(a), 0.8), (2.6, 2.2, 1.9), "stone", seed=k + int(x))
        board(2, 25, 62, 32)
    words(33 - wide("TAKE-OUT") // 2, 10, "TAKE-OUT")

    def arrow(cv):
        for low, tone in ((1, "sail0"), (0, "cream4")):
            cv.rect(30, 19 + low, 5, 5, tone)
            for i in range(5):
                cv.rect(28 + i, 24 + i + low, 9 - i * 2, 1, tone)
    after(arrow)
    return view.picture(w, h, sun=None, depth=0.5).a


def towel():
    """A striped towel laid out on the sand, your boots set down by it."""
    w, h = 60, 30
    fresh(16)
    deep = 20 / view.FLAT
    y0 = 4 / view.FLAT
    ramps = ("sail", "sail", "sail", "cream", "cream", "cream")
    n = 24

    def cloth(u, v):
        x = 2 + 42 * u
        fold = 1.5 * math.exp(-((x - 21) / 1.6) ** 2) + 0.8 * math.exp(-((x - 34 - 6 * v) / 2.4) ** 2)
        return x, y0 + deep * v + 0.8 * math.sin(u * 5.2 + v), 0.7 + fold + 0.3 * math.sin(v * 9 + u * 4)
    for k in range(n):
        sheet(lambda u, v, k=k: cloth((k + u) / n, v), 3, 14, Mat(ramps[k % len(ramps)], "cloth", gain=0.7 if ramps[k % len(ramps)] == "sail" else 0.92), 0.6)
    for k in range(12):                           # the fringe
        v = (k + 0.5) / 12
        for u, s in ((0, -1), (1, 1)):
            x, y, z = cloth(u, v)
            rod((x, y, 0.5), (x + s * 1.6, y + 0.3 * math.sin(k), 0.3), 0.4, Mat("cream", "matte", edge=False), sides=4)
    for x, y, turn in ((51.4, 19, 100), (53, 8.6, 78)):
        boot(x, y, turn)
    return view.shade(view.picture(w, h, sun=view.ASHORE).a, ((1, 1),))


def boot(x, y, turn):
    """A hiking boot from above, its toe the way [turn] degrees points."""
    with at(x, y, 0, (0, 0, turn)):
        tube([(-4.4, 0, 1), (-2, 0, 1), (2.6, 0, 1), (4.8, 0, 1)], [2.0, 2.4, 2.8, 1.8], Mat("rubber", "matte", gain=0.8), 14)
        tube([(-4.0, 0, 2.6), (-1, 0, 2.8), (2.4, 0, 2.2), (4.4, 0, 1.8)], [2.2, 2.5, 2.5, 1.5], Mat("wood", "cloth", gain=1.05), 14)
        lathe(-2.6, 0, [(2.7, 2), (2.8, 5.4), (2.0, 5.6), (1.7, 3.4)], Mat("wood", "cloth", gain=0.95), 14)
        lathe(-2.6, 0, [(1.7, 3.6), (0.1, 3.7)], Mat("char", gain=0.5), 12)
        for k in range(3):
            rod((0.4 + k * 1.1, -1.2, 4.7 - k * 0.4), (0.4 + k * 1.1, 1.2, 4.7 - k * 0.4), 0.35, Mat("cream", "matte"), sides=5)
