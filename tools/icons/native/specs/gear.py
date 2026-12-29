from specs.kit import *

ICONS = {}


def icon(f):
    ICONS[f.__name__] = f
    return f


def _biner(x, y, w=7, h=10, mat="metal"):
    return [L([(x - w / 2 + 1, y), (x + w / 2 - 1, y), (x + w / 2, y + 2), (x + w / 2 - .5, y + h - 2), (x + 1, y + h), (x - w / 2 + .5, y + h - 2), (x - w / 2, y + 2), (x - w / 2 + 1, y)], 1.6, mat),
            S("snow", (x - w / 2, y + 2), (x - w / 2, y + 4))]


def _cam(sling, width, lit=None):
    """A spring cam: two lobes at the head, the axle, stem, trigger and sling.
    [width] is half the head's width, so the sizes read as a run."""
    w = width
    top = 10
    out = []
    for side in (-1, 1):
        cx = 16 + side * (w * .55)
        out.append(G([(16 + side * .8, top - 4.5), (cx + side * w * .2, top - 4), (16 + side * w, top - 1), (16 + side * w, top + 2), (16 + side * w * .5, top + 4), (16 + side * .8, top + 1.5)], "steel", "ball"))
        for k in range(3):
            out.append(D("granite0", (16 + side * (w - .4), top - 1.5 + k * 1.7)))
        out.append(L([(16 + side * w * .55, top + 2), (16 + side * 2.4, 16)], 1, "iron", line=False))
    out += [E(16, top, 1.6, 1.6, "iron", "flat"), L([(16, top + 1), (16, 21)], 2.4, "metal", "cyl"),
            R(11.5, 15, 20.5, 17.5, sling, "flat", c=.5),
            L([(16, 20), (12.5, 22), (12, 27), (14.5, 29), (17.5, 29), (20, 27), (19.5, 22), (16, 20)], 2.4, sling),
            E(16, 20.5, 2, 1.6, "iron", "flat"), D((sling, 3), (12, 23), (12, 24)), D("snow", (16, 14))]
    return out


_CAMS = {"cam": ("orange", 7.5), "cam_03": ("sky", 4.8), "cam_04": ("cream", 5.6), "cam_05": ("pink", 6.4), "cam_075": ("lime", 7),
         "cam_2": ("yellow", 9), "cam_3": ("blue", 10.5), "cam_4": ("iron", 12)}
for _k, (_c, _w) in _CAMS.items():
    ICONS[_k] = (lambda c=_c, w=_w: _cam(c, w))


def _nuts(mats, size):
    out = _biner(16, 2.5, 9, 9)
    for dx, dx2, m, drop in ((-3, -9, mats[0], 0), (0, 0, mats[1], 3), (3, 9, mats[2], 0)):
        x, y = 16 + dx2, 18 + drop
        out.append(L([(16 + dx, 11.5), (x - size * .25, y + 1)], 1, "iron", line=False))
        out.append(L([(16 + dx, 11.5), (x + size * .25, y + 1)], 1, "iron", line=False))
        out.append(G([(x - size * .45, y), (x + size * .45, y), (x + size * .7, y + size * 1.25), (x - size * .7, y + size * 1.25)], m, "cyl"))
    return out


@icon
def nut_small():
    return _nuts(("purple", "sky", "pink"), 4.6)


@icon
def nut_mid():
    return _nuts(("orange", "red", "lime"), 5.6)


@icon
def nut_big():
    return _nuts(("lime", "sky", "purple"), 6.8)


def _rope(mat, stripe):
    out = [E(15.5, 17, 12.5, 11.5, mat), E(15.5, 17, 9, 8, mat, "flat"), C(15.5, 17, 5, 4.4)]
    for r, ry in ((11, 10), (7, 6.2)):
        for i in range(14):
            import math
            a = i / 14 * math.tau + r
            x, y = 15.5 + math.cos(a) * r, 17 + math.sin(a) * ry
            out.append(S(stripe, (x, y), (x + 1.2 * math.cos(a + .7), y + 1.2 * math.sin(a + .7))))
    out += [L([(13, 4), (14, 12), (12, 23), (13, 29)], 1.6, mat), L([(18, 5), (19, 13), (21, 24), (25, 28), (29, 26)], 1.8, mat), D("snow", (8, 10), (9, 9))]
    return out


@icon
def rope():
    return _rope("khaki", "poppy")


@icon
def rope_70():
    return _rope("blue", "merced5")


@icon
def harness():
    return _harness("iron", "steel", "flame")


def _harness(mat, trim, tag):
    return [E(10.5, 22, 7, 6.5, mat, "flat"), E(21.5, 22, 7, 6.5, mat, "flat"), C(10.5, 22, 3.8, 3.4), C(21.5, 22, 3.8, 3.4),
            E(16, 8.5, 13, 6, mat, "roll"), C(16, 7.6, 9, 2.6),
            G([(3, 9), (16, 14), (29, 9), (28, 13), (16, 17), (4, 13)], mat), R(13.5, 11, 18.5, 15.5, trim), D("ink", (15, 13), (16, 13)),
            L([(16, 15), (16, 20)], 2, trim), S((mat, 3), (5, 8), (10, 12)), R(22, 12, 26, 14, tag)]


ICONS["harness_sport"] = lambda: _harness("pink", "white", "purple")
ICONS["harness_bigwall"] = lambda: _harness("blue", "steel", "gold")
ICONS["harness_alpine"] = lambda: _harness("orange", "yellow", "white")


@icon
def swami_belt():
    out = [E(16, 17, 12.5, 10.5, "red", "ball"), C(16, 17, 8, 6), R(12, 24, 20, 29, "rust", c=1),
           L([(14, 27), (9, 29)], 2, "red"), L([(18, 27), (24, 29)], 2, "red")]
    return out + [S("amber2", (6, 13), (9, 9), (14, 7)), S("amber2", (26, 21), (23, 25)), D("snow", (8, 11))]


@icon
def approach_shoes():
    return shoe("tan", "choc", "straw", "brown")


@icon
def climbing_shoes():
    out = [G([(3, 14), (6, 10), (14, 8), (20, 4), (27, 5), (28, 12), (26, 15), (8, 17), (4, 17)], "orange", "ball"), G([(3, 16), (26, 14), (26, 17), (6, 19)], "ink")]
    out += [G([(3, 24), (6, 20), (14, 18), (20, 14), (27, 15), (29, 22), (27, 26), (8, 28), (4, 27)], "orange", "ball"), G([(3, 26), (27, 24), (27, 27), (7, 29)], "ink"),
            E(23.5, 6.5, 3.4, 1.4, "ink", "dark"), E(23.5, 16.5, 3.4, 1.4, "ink", "dark"),
            S("snow", (14, 20), (17, 22)), S("snow", (17, 18), (20, 20)), S("snow", (14, 10), (17, 12)), S("amber3", (8, 23), (12, 22))]
    return out


@icon
def chalk_bag():
    return [G([(7, 9), (25, 9), (24, 25), (21, 29), (11, 29), (8, 25)], "leaf", "cyl"), E(16, 9, 9.5, 3.4, "cream", "flat"), E(16, 8.5, 7, 2.4, "white", "base"),
            E(16, 7, 4, 2.4, "white"), D("snow", (9, 4), (12, 2), (22, 3), (24, 6), free=True), R(8, 12, 24, 15, "choc", "cyl", line=False),
            L([(25, 14), (29, 18), (28, 23)], 1.6, "wood"), S("meadow1", (11, 19), (21, 19)), S("snow", (14, 22), (18, 22))]


@icon
def quickdraw():
    return [*_biner(16, 3, 10, 9), L([(16, 11), (16, 20)], 5, "blue", "cyl"), S("merced5", (16, 12), (16, 19)), D("merced0", (14, 13), (18, 13), (14, 18), (18, 18)),
            *_biner(16, 19, 10, 10, "steel")]


@icon
def belay_device():
    return [R(8, 6, 24, 18, "metal", "cyl", c=3), R(10.5, 8.5, 15, 15, "ink", "dark", c=2), R(17, 8.5, 21.5, 15, "ink", "dark", c=2),
            L([(8, 15), (4, 19), (6, 24), (12, 20)], 1.4, "iron"), L([(12, 4), (16, 3), (20, 4), (21, 8)], 1.4, "red"),
            *_biner(19, 17, 9, 12, "steel"), S("snow", (10, 7), (13, 7))]


@icon
def aiders():
    out = []
    for x in (9.5, 22.5):
        out += [E(x, 5, 3, 2.6, "metal", "flat"), D("ink", (x, 5)), L([(x, 6), (x - 4.5, 28)], 1.8, "orange"), L([(x, 6), (x + 4.5, 28)], 1.8, "orange")]
        for y in (13, 19, 25):
            w = 1.2 + (y - 6) * .18
            out.append(L([(x - w - .6, y), (x + w + .6, y)], 2, "yellow"))
    return out


@icon
def ascenders():
    out = []
    for x, m in ((9, "yellow"), (22, "blue")):
        out += [G([(x - 5, 5), (x + 2, 3), (x + 5, 7), (x + 5, 18), (x + 1, 20), (x - 2, 16), (x - 5, 14)], "steel", "cyl"),
                R(x - 2, 7, x + 2, 14, "ink", "dark", c=1), G([(x - 3, 18), (x + 3, 17), (x + 4, 27), (x + 1, 29), (x - 3, 28)], m, "cyl"),
                R(x - 1.4, 20.5, x + 1.4, 25.5, "ink", "dark", c=1), D("ink", (x + 3, 9), (x + 3, 11), (x + 3, 13))]
    return out


@icon
def haul_bag():
    return [E(16, 6, 6, 3, "ink", "flat"), R(7, 7, 25, 29, "yellow", "cyl", c=4), R(7, 8, 25, 12, "orange", "cyl", c=1), L([(11, 10), (11, 27)], 2, "iron"), L([(21, 10), (21, 27)], 2, "iron"),
            R(12.5, 16, 19.5, 21, "red", line=False), S("snow", (14, 18), (18, 18)), D("bark2", (8, 24), (9, 25), (23, 15), (15, 27))]


@icon
def portaledge():
    return [L([(16, 3), (3, 21)], 1, "orange", line=False), L([(16, 3), (29, 21)], 1, "orange", line=False), L([(16, 3), (12, 19)], 1, "orange", line=False), L([(16, 3), (22, 19)], 1, "orange", line=False),
            E(16, 4, 2.6, 2.2, "metal", "flat"), G([(8, 18), (29, 20), (24, 25), (3, 23)], "red", "flat"), L([(3, 23), (24, 25), (29, 20), (8, 18), (3, 23)], 1.6, "steel"),
            G([(10, 19), (20, 20), (18, 23), (8, 22)], "blue", "ball"), G([(3, 23), (24, 25), (23, 28), (4, 26)], "crimson", "flat")]


@icon
def ice_axe():
    return [L([(9, 7), (25, 28)], 3, "gold", "flat"), L([(20, 22), (25, 28)], 3.4, "ink"), D("granite3", (25, 29), (26, 29)),
            G([(2, 14), (5, 8), (10, 4.5), (15, 5), (25, 3), (24, 7), (14, 9), (9, 9), (5, 12)], "metal", "ball"), E(10.5, 7.5, 1.4, 1.4, "iron", "dark"), S("snow", (6, 8), (10, 5))]


@icon
def crampons():
    out = []
    for x, dy in ((3, 0), (18, 2)):
        for y in range(6, 27, 5):
            out += [G([(x, y + dy), (x + 3, y - 1 + dy), (x + 3, y + 2 + dy)], "steel"), G([(x + 11, y + dy), (x + 8, y - 1 + dy), (x + 8, y + 2 + dy)], "steel")]
        out += [R(x + 2, 4 + dy, x + 4.4, 27 + dy, "metal", "cyl"), R(x + 7, 4 + dy, x + 9.4, 27 + dy, "metal", "cyl"), R(x + 3, 9 + dy, x + 8, 11 + dy, "metal"), R(x + 3, 19 + dy, x + 8, 21 + dy, "metal"),
                R(x + 1.6, 6 + dy, x + 9.8, 8 + dy, "orange"), R(x + 1.6, 23 + dy, x + 9.8, 25 + dy, "orange")]
    return out


@icon
def fly_rod():
    return [L([(5, 29), (13, 21)], 3.6, "straw", "flat"), L([(13, 21), (28, 3)], 1.6, "rust"), D("oak3", (18, 15), (23, 9), (27, 4)),
            E(16.5, 24, 5, 5, "metal", "ball"), E(16.5, 24, 2, 2, "iron", "dark"), D("snow", (14, 22)), L([(20, 25), (23, 28)], 1.4, "ink"),
            S("granite2", (28, 3), (29, 12), (25, 20), (21, 23)), D("poppy", (29, 13)), D("bark1", (7, 27), (9, 25), (11, 23))]


@icon
def elk_hair_caddis():
    return fly("khaki", hackle="crust") + [G([(8, 13), (28, 4), (30, 9), (22, 13)], "straw", "flat"), S("tan1", (10, 12), (27, 6)), S("tan1", (13, 13), (29, 9))]


@icon
def parachute_adams():
    return fly("stone", hackle="brown", tail="brown") + [R(12, 4, 17, 12, "white", "cyl", c=2), L([(7, 10), (22, 10)], 1.2, "crust")]


@icon
def woolly_bugger():
    out = fly("pine")
    out += [E(x, 15, 2.6, 4.4, "pine") for x in (9, 13, 17, 21)]
    for x in range(7, 24, 3):
        out += [S("pine3", (x, 11), (x - 2, 8)), S("pine3", (x, 19), (x - 1, 22))]
    out += [L([(22, 13), (29, 6), (30, 11), (23, 15)], 3, "ink"), E(6, 15, 3, 3, "gold"), D("snow", (5, 14))]
    return out


@icon
def royal_wulff():
    return fly("red", wing="white", tail="brown", hackle="rust") + [E(10, 15, 3, 3.4, "leaf"), E(19, 15, 3, 3.4, "leaf")]


@icon
def bear_canister():
    return [R(6, 8, 26, 29, "ink", "cyl", c=3), E(16, 8, 10.5, 4, "iron", "flat"), E(16, 7.5, 7, 2.4, "iron"), D("granite3", (9, 8), (23, 8), (16, 5)),
            E(16, 20, 4, 3.4, "cream"), E(12, 15.5, 1.6, 1.8, "cream", "base"), E(16, 14.5, 1.6, 1.8, "cream", "base"), E(20, 15.5, 1.6, 1.8, "cream", "base"), S("granite2", (8, 12), (8, 25))]


@icon
def backpacking_pack():
    return [L([(8, 4), (8, 29)], 1.6, "metal"), L([(24, 4), (24, 29)], 1.6, "metal"), R(7, 2.5, 25, 9, "rust", "roll", c=3), D("tan3", (11, 4), (11, 6), (21, 4), (21, 6)),
            R(8, 9, 24, 25, "leaf", "cyl", c=2), R(9, 10, 23, 15, "leaf", "flat", c=2), R(11, 17, 21, 23, "pine", "flat", c=1), L([(16, 14), (16, 18)], 1.6, "tan"),
            R(6, 25, 26, 29, "blue", "roll", c=2), L([(11, 24), (11, 29)], 1.4, "choc"), L([(21, 24), (21, 29)], 1.4, "choc")]


@icon
def puffy_jacket():
    return _puffy("orange")


def _puffy(mat):
    out = [G([(10, 6), (22, 6), (29, 11), (30, 23), (25, 24), (24, 16), (24, 29), (8, 29), (8, 16), (7, 24), (2, 23), (3, 11)], mat, "ball")]
    for y in (13, 18, 23):
        out += [S((mat, 1), (9, y), (23, y)), S((mat, 3), (9, y + 1), (15, y + 1))]
    out += [R(11, 3, 21, 8, mat, "flat", c=2), L([(16, 6), (16, 29)], 1, "ink"), D("snow", (16, 9)), R(18, 10, 23, 12.6, "navy"), D("amber2", (19, 11), (20, 11)), D("merced4", (21, 11))]
    return out


@icon
def torn_puffy():
    return _puffy("rust") + [G([(9, 17), (13, 15), (15, 20), (11, 22)], "white", "ball"), D("snow", (7, 27), (6, 29), (14, 26), free=True)]


@icon
def telemark_skis():
    out = []
    for dx, dy in ((0, 0), (7, 3)):
        out += [L([(3 + dx, 22 + dy), (6 + dx, 24 + dy - 1), (20 + dx, 9 + dy), (21 + dx, 6 + dy)], 3, "sky"), S("merced0", (9 + dx, 20 + dy), (17 + dx, 12 + dy)),
                R(11 + dx - 1, 15 + dy - 1, 14 + dx, 18 + dy, "ink", c=1), D("snow", (20 + dx, 7 + dy))]
    return out


@icon
def nordic_skis():
    # long and thin, tips up
    out = []
    for dx, dy in ((0, 0), (6, 3)):
        out += [L([(4 + dx, 22 + dy), (19 + dx, 8 + dy), (21 + dx, 4 + dy)], 2.4, "red"), S("snow", (8 + dx, 18 + dy), (11 + dx, 15 + dy)),
                R(11 + dx, 13 + dy, 14 + dx, 16 + dy, "ink", c=1)]
    return out


@icon
def box_brownie():
    return [L([(10, 7), (12, 3), (20, 3), (22, 7)], 1.8, "brown"), R(5, 7, 27, 28, "ink", "flat", c=2), R(5, 7, 27, 10, "iron", "flat"),
            E(16, 19, 6.5, 6.5, "metal"), E(16, 19, 4, 4, "navy"), D("merced5", (14, 17), (15, 17)), R(8, 12, 11, 15, "sky"), R(21, 12, 24, 15, "sky"), D("oak3", (7, 25), (24, 25)), S("granite1", (10, 27), (21, 27))]


@icon
def ansel_lenses():
    out = []
    for x, y, r in ((11, 19, 8.5), (23, 12, 6)):
        out += [E(x, y, r, r, "iron"), E(x, y, r - 2, r - 2, "gold", "flat"), E(x, y, r - 3, r - 3, "navy"), D("merced5", (x - 2, y - 2), (x - 1, y - 2), (x - 2, y - 1)), D("lupine", (x + 1, y + 1))]
    return out


@icon
def red_filter():
    return [E(16, 16, 12, 12, "iron"), E(16, 16, 9.5, 9.5, "red"), D("pink", (11, 11), (12, 10), (13, 10), (11, 12)), D("snow", (11, 11)), R(13, 2.5, 19, 6, "metal"),
            L([(4, 17), (2, 24), (8, 29)], 1.4, "wood")]


@icon
def green_laser():
    return [L([(5, 28), (21, 12)], 5, "ink", "flat"), L([(9, 24), (12, 21)], 5.4, "metal"), D("poppy", (15, 17), (16, 17)), E(22, 11, 3, 3, "metal"),
            S("meadow3", (23, 9), (29, 3)), S("meadow0", (24, 10), (29, 5), free=True), S("meadow2", (22, 8), (27, 3), free=True), D("snow", (23, 9))]


@icon
def headlamp():
    return [E(16, 17, 13, 9, "blue", "flat"), E(16, 16, 9.5, 5.5, "ink", "dark"), R(8, 14, 24, 27, "iron", "flat", c=3),
            E(16, 20.5, 5.5, 5.5, "metal"), E(16, 20.5, 3.6, 3.6, "yellow"), D("snow", (14, 19), (15, 19), (14, 20)), D("poppy", (22, 16)), S("granite5", (16, 12), (16, 13))]


@icon
def binoculars():
    out = []
    for x in (9.5, 22.5):
        out += [R(x - 3.4, 4, x + 3.4, 9, "iron", "cyl", c=1), R(x - 4.5, 8, x + 4.5, 16, "metal", "cyl", c=1), R(x - 6, 15, x + 6, 28, "ink", "cyl", c=2), E(x, 27, 4.6, 2, "sky", "flat"),
                R(x - 6, 20, x + 6, 22, "gold", "cyl", line=False)]
    return out + [R(13, 11, 19, 17, "iron", "cyl"), E(16, 13, 2, 2, "metal")]


@icon
def sky_quality_meter():
    return [R(7, 4, 25, 29, "iron", "cyl", c=3), E(16, 11, 5.5, 5.5, "metal"), E(16, 11, 3.6, 3.6, "navy"), D("snow", (15, 10)), D("lupine", (17, 12)),
            R(10, 18, 22, 23, "lime", "base"), S("pine0", (12, 20), (14, 20)), S("pine0", (16, 19), (16, 22)), S("pine0", (18, 20), (20, 20)), E(16, 26, 2, 1.6, "red"),
            D("snow", (27, 6), (28, 13), (4, 9), free=True)]


@icon
def spotting_scope():
    return [L([(15, 16), (8, 29)], 1.8, "wood"), L([(16, 16), (17, 29)], 1.8, "wood"), L([(17, 16), (25, 28)], 1.8, "wood"),
            L([(6, 17), (24, 9)], 7, "leaf", "flat"), L([(22, 10), (28, 7)], 8.6, "pine"), E(28.5, 7, 1.6, 4, "sky", "flat", angle=-24),
            L([(3, 18.5), (7, 16.6)], 4, "ink"), E(16, 15, 2.2, 2.2, "gold"), S("meadow2", (9, 13), (20, 8))]


