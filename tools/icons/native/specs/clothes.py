from specs.kit import *

ICONS = {}


def icon(f):
    ICONS[f.__name__] = f
    return f


# climbing slippers in their colours
def _slipper(mat, sole="ink", mark="white"):
    return [G([(3, 21), (6, 17), (13, 16), (19, 9), (27, 10), (29, 18), (28, 24), (20, 24), (15, 22), (8, 25), (4, 24)], mat, "ball"),
            G([(3, 23), (8, 25), (15, 22), (20, 24), (28, 23), (28, 26), (20, 27), (15, 25), (8, 28), (4, 26)], sole),
            E(23, 11.5, 4, 1.6, "ink", "dark"), L([(15, 17), (20, 14)], 2.4, "iron"), S((mark, 3), (10, 20), (14, 19)), S((mat, 3), (21, 16), (27, 16)), L([(26, 9), (28, 5)], 1.6, sole)]


ICONS["green_slippers"] = lambda: _slipper("lime", "choc")
ICONS["blue_edgers"] = lambda: _slipper("blue", "ink") + [S("merced5", (16, 14), (19, 18)), S("merced5", (19, 13), (16, 17))]
ICONS["purple_downturns"] = lambda: _slipper("purple", "ink", "pink")
ICONS["golden_slippers"] = lambda: _slipper("yellow", "brown") + [D("snow", (6, 7), (7, 6), (7, 7), (7, 8), (8, 7), (26, 3), free=True)]
ICONS["rental_shoes"] = lambda: shoe("rust", "ink", "straw", "brown")


@icon
def wool_beanie():
    return beanie("stone", "iron")


@icon
def survey_beanie():
    return beanie("orange", "rust")


@icon
def pom_toboggan():
    return beanie("red", "crimson", pom="white", stripes="white")


@icon
def santa_hat():
    return [G([(6, 22), (8, 13), (13, 6), (20, 4), (26, 8), (28, 15), (26, 18), (23, 13), (25, 22)], "red", "ball"), E(26, 19, 3.4, 3.4, "white"),
            R(3, 20, 27, 27, "white", "roll", c=3), S("bark1", (12, 10), (10, 17)), D("snow", (7, 22), (12, 23), (17, 22))]


@icon
def nordic_toboggan():
    out = beanie("navy", "blue", pom="white", stripes="sky")
    return out + [D("snow", (9, 17), (13, 16), (17, 17), (21, 16), (11, 13), (19, 13))]


@icon
def trapper_hat():
    return [R(3, 13, 10, 28, "khaki", "cyl", c=2), R(22, 13, 29, 28, "khaki", "cyl", c=2), G([(5, 17), (7, 9), (12, 5), (20, 5), (25, 9), (27, 17)], "brown", "ball"),
            R(6, 13, 26, 19, "cream", "roll", c=2), D("tan1", (9, 15), (13, 16), (17, 14), (22, 17), (5, 22), (27, 24), (6, 26), (25, 19)), L([(6, 28), (8, 30)], 1, "wood")]


@icon
def tassel_cap():
    out = beanie("yellow", "red", stripes="red")
    return out + [L([(16, 8), (22, 3), (27, 5), (28, 11)], 1.6, "red"), R(26, 10, 30, 15, "red", "cyl", c=1)]


@icon
def golden_tassel_cap():
    out = beanie("gold", "yellow", stripes="yellow")
    return out + [L([(16, 8), (22, 3), (27, 6), (27, 11)], 1.6, "yellow"), R(25, 10, 29, 16, "yellow", "cyl", c=1), D("snow", (5, 6), (6, 5), (6, 6), (6, 7), (7, 6), (29, 21), free=True)]


@icon
def summer_bandana():
    return _bandana("blue")


def _bandana(mat):
    out = [G([(3, 8), (29, 8), (16, 29)], mat, "ball"), R(3, 6, 29, 10.5, mat, "roll"), L([(4, 8), (2, 4)], 2.2, mat), L([(28, 8), (30, 4)], 2.2, mat), S((mat, 1), (4, 11), (28, 11))]
    for x, y in ((10, 14), (16, 13), (22, 14), (13, 18), (19, 18), (16, 23), (7, 11), (25, 11)):
        out.append(D("snow", (x, y), (x - 1, y + 1), (x + 1, y + 1), (x, y + 2)))
    return out


@icon
def mono_trail_bandana():
    return _bandana("red")


@icon
def straw_sun_hat():
    return hat_brim("straw", "red", 13.5, 7) + [S("tan2", (5, 23), (10, 25)), S("tan2", (21, 25), (27, 23)), S("tan2", (12, 11), (14, 15)), S("tan2", (18, 9), (19, 14))]


@icon
def curry_cap():
    return cap("orange", "brown") + [E(14, 16, 3.6, 3, "cream"), S("pine1", (13, 17), (14, 15), (15, 17))]


@icon
def raft_crew_cap():
    return cap("blue", "navy") + [E(14, 16, 4.4, 3.6, "cream"), E(14, 16.4, 2.8, 1.5, "orange", line=False), S("tan1", (13, 16.4), (15, 16.4))]


@icon
def jmt_sun_cap():
    return cap("cream", "khaki") + [E(14, 16, 3.4, 3, "leaf"), D("snow", (13, 15), (14, 14))]


@icon
def bike_share_cap():
    return cap("blue", "navy") + [L([(19, 9.5), (20.5, 15), (20.5, 20.5)], 2.6, "cream", line=False)]


@icon
def climbing_helmet():
    return [G([(3, 21), (5, 12), (10, 6), (16, 4.5), (22, 6), (27, 12), (29, 21), (26, 23), (6, 23)], "white", "ball"),
            L([(10, 11), (13, 8)], 2, "ink", line=False), L([(17, 10), (20, 7.5)], 2, "ink", line=False), L([(22, 13), (25, 11)], 2, "ink", line=False),
            R(3, 20, 29, 23, "orange", "cyl"), L([(7, 23), (13, 29), (19, 29), (25, 23)], 1.6, "iron"), R(14, 27, 18, 30, "red", c=1)]


@icon
def lightning_headband():
    out = [E(16, 17, 13.5, 9, "gold", "roll"), C(16, 15.5, 10, 5.5)]
    return out + [G([(18, 18), (13, 24), (16, 24), (14, 29), (21, 22), (17, 22), (20, 18)], "yellow", "flat"), D("snow", (6, 14), (7, 13))]


@icon
def felt_hat():
    return hat_brim("iron", "ink", 14, 6) + [S("granite2", (16, 7), (15, 14))]


@icon
def bucket_hat():
    out = [E(16, 22, 13.5, 6, "khaki", "flat"), G([(7, 21), (9, 9), (13, 7), (19, 7), (23, 9), (25, 21), (20, 24), (12, 24)], "tan", "ball"), R(8, 16, 24, 19, "brown", "cyl", line=False)]
    return out + [D("poppy", (20, 16), (21, 17)), D("oak3", (10, 17), (11, 16)), D("meadow1", (15, 17)), S("tan3", (6, 24), (11, 26), (21, 26), (26, 24))]


@icon
def glacier_glasses():
    return _glasses("ink", "orange", shields=True)


@icon
def lost_sunglasses():
    return _glasses("iron", "blue")


def _glasses(frame, lens, shields=False):
    out = [L([(3, 16), (1.5, 11), (5, 9)], 1.6, frame), L([(29, 16), (30.5, 11), (27, 9)], 1.6, frame), L([(13, 15), (16, 13), (19, 15)], 1.8, frame)]
    for x in (8.5, 23.5):
        out += [E(x, 18, 7.2, 6.2, frame, "flat"), E(x, 18, 5.2, 4.4, lens), S((lens, 3), (x - 3, 18), (x, 15)), D("snow", (x - 3, 16), (x - 2, 15))]
        if shields:
            out += [R(x + (-8 if x < 16 else 5), 14, x + (-5 if x < 16 else 8), 21, "brown")]
    return out


@icon
def wool_scarf():
    out = [E(16, 9, 11, 6.5, "purple", "roll"), C(16, 7.5, 6, 2.6), G([(8, 11), (15, 13), (13, 27), (6, 26)], "purple", "flat"), G([(16, 13), (23, 11), (26, 23), (19, 25)], "purple", "flat")]
    for y in (17, 22):
        out += [S("pink", (8, y), (13, y + 1)), S("pink", (18, y + 1), (24, y - 1))]
    for x in (7, 9, 11):
        out.append(S("lupine", (x, 27), (x, 29)))
    for x in (20, 22, 24):
        out.append(S("lupine", (x, 26), (x + 1, 28)))
    return out


def _shirt(mat, collar=None, long=True):
    cuff = 24 if long else 17
    return [G([(10, 4), (22, 4), (29, 9), (30, cuff), (24, cuff + 1), (23, 14), (24, 29), (8, 29), (9, 14), (8, cuff + 1), (2, cuff), (3, 9)], mat, "ball"),
            G([(11, 4), (16, 10), (21, 4), (18, 3), (14, 3)], collar or mat, "dark"), S((mat, 1), (9, 26), (23, 26))]


@icon
def flannel_shirt():
    out = _shirt("red")
    for x in (11, 20):
        out.append(S("bark1", (x, 8), (x, 28)))
    for y in (13, 19, 24):
        out.append(S("bark1", (9, y), (23, y)))
    return out + [S("oak2", (9, 16), (23, 16)), S("snow", (16, 11), (16, 28)), D("ink", (17, 13), (17, 18), (17, 23))]


@icon
def rain_shell():
    return _shirt("blue") + [E(16, 6, 6, 3.6, "navy"), L([(16, 9), (16, 28)], 1, "sky"), R(10, 20, 14, 21.4, "navy"), R(18, 20, 22, 21.4, "navy"), D("merced5", (7, 12), (6, 14), (18, 14), (16, 9))]


@icon
def sar_shirt():
    return _shirt("yellow", "gold", long=False) + [R(18, 12, 23, 16, "red", c=1), D("snow", (20, 13), (19, 14), (20, 14), (21, 14), (20, 15)), S("oak0", (10, 21), (22, 21)), S("oak1", (16, 11), (16, 28))]


@icon
def bracebridge_gown():
    out = [G([(12, 3), (15, 7), (17, 7), (20, 3), (21, 12), (19, 14), (28, 28), (22, 29), (16, 27), (10, 29), (4, 28), (13, 14), (11, 12)], "leaf", "ball"),
           R(11.5, 13, 20.5, 15.6, "gold", "cyl")]
    return out + [S("pine3", (13, 17), (8, 27)), S("pine0", (16, 17), (16, 26)), S("pine0", (19, 17), (23, 27)), D("oak3", (15, 9), (16, 10), (17, 9), (7, 26), (12, 27), (20, 27), (25, 26))]


@icon
def trail_crew_patch():
    return [E(16, 16, 13, 13, "leaf"), E(16, 16, 10.5, 10.5, "straw", "flat"), L([(10, 23), (21, 11)], 2.4, "wood"), G([(18, 8), (25, 15), (23, 16.5), (16.5, 10)], "iron"),
            L([(10, 11), (22, 23)], 2, "wood"), G([(6, 9), (12, 8), (11, 12), (8, 14)], "metal"), S("pine2", (8, 20), (13, 24))]


@icon
def space_camp_patch():
    return [E(16, 16, 13, 13, "gold"), E(16, 16, 10.5, 10.5, "navy", "flat"), G([(6, 23), (12, 16), (16, 20), (21, 14), (26, 22), (21, 26), (11, 26)], "stone", "flat"),
            E(11, 11, 3, 3, "cream"), L([(17, 12), (22, 7)], 3, "white"), D("poppy", (23, 6), (24, 5)), D("amber2", (16, 13), (15, 14)), D("snow", (8, 16), (15, 7), (25, 12), (20, 17), (19, 6))]


@icon
def ski_school_pin():
    """Crossed skis on snow, in enamel."""
    return [E(16, 16, 13.5, 13.5, "gold"), E(16, 16, 11, 11, "red", "flat"), G([(6.5, 20), (12, 17), (20, 18), (25.5, 20), (22, 25), (16, 27), (10, 25)], "white", "flat"),
            L([(10, 23), (20, 10), (21, 8)], 2, "yellow"), L([(22, 23), (12, 10), (11, 8)], 2, "yellow"), D("snow", (9, 9), (10, 8))]


@icon
def nics_aviators():
    lens = [(3, 12), (13, 12), (14, 16), (11, 22), (6, 22), (3, 18)]
    out = [L([(3, 11), (29, 11)], 1.8, "gold"), L([(13, 15), (16, 13.5), (19, 15)], 1.8, "gold")]
    for side in (lens, [(32 - x, y) for x, y in lens]):
        out += [G(side, "gold", "flat"), G([(8 + (x - 8) * 0.76 if side is lens else 24 + (x - 24) * 0.76, 17 + (y - 17) * 0.76) for x, y in side], "leaf", "dark")]
    return out + [S("snow", (6, 17), (9, 14)), S("snow", (22, 17), (25, 14))]


@icon
def ski_sweater():
    out = _shirt("red", "cream") + [R(11, 2.5, 21, 7, "cream", c=1), R(2.5, 21, 8.4, 25, "cream"), R(23.6, 21, 29.5, 25, "cream"), R(8.5, 26, 23.5, 29, "cream")]
    for x in (11, 15, 19):
        out.append(D("snow", (x, 14), (x + 1, 13), (x + 2, 14), (x + 1, 15)))
    return out + [S("snow", (10, 18), (22, 18))]


@icon
def museum_pin():
    """The Yosemite Museum in enamel: dark timber over granite, under a cliff."""
    return [E(16, 16, 13.5, 13.5, "gold"), E(16, 16, 11, 11, "sky", "flat"), G([(18, 22), (18, 11), (21, 8), (25, 11), (26.5, 16), (25.5, 22)], "stone", "flat"),
            G([(6, 21), (26, 21), (24, 24), (20, 26.5), (12, 26.5), (8, 24)], "leaf", "flat"), R(9, 17, 22, 22, "cream", "flat"),
            G([(6.5, 17.5), (11.5, 11), (19.5, 11), (24.5, 17.5)], "wood", "flat"), R(14, 18, 17, 22, "choc"), D("oak3", (11, 19), (20, 19)), D("snow", (9, 9), (10, 8))]


@icon
def junior_ranger_badge():
    return [G([(16, 2.5), (27, 6), (28, 17), (23, 25), (16, 29.5), (9, 25), (4, 17), (5, 6)], "gold", "ball"), G([(16, 6), (23, 8.5), (24, 17), (16, 26), (8, 17), (9, 8.5)], "yellow", "flat"),
            G([(16, 9), (21, 16), (18.5, 16), (22, 21), (10, 21), (13.5, 16), (11, 16)], "leaf", "ball"), R(15, 20, 17, 24, "wood"), D("snow", (8, 8), (9, 7))]


@icon
def snowshoe_patch():
    return [E(16, 16, 13.5, 13.5, "leaf"), E(16, 16, 11, 11, "white", "flat"), E(16, 14, 6, 8.5, "crust", angle=30), E(16, 14, 3.8, 6.2, "cream", "flat", angle=30),
            S("bark2", (13, 12), (19, 16)), S("bark2", (14, 16), (19, 10)), S("bark2", (12, 17), (16, 19)), L([(13, 20), (10, 25)], 1.8, "brown"), D("merced3", (8, 11), (23, 20), (21, 7), (9, 19))]


@icon
def tinfoil_crown():
    return [G([(3, 9), (8, 16), (10, 6), (14, 16), (16, 3), (19, 16), (23, 7), (25, 16), (29, 9), (27, 27), (5, 27)], "steel", "cyl"), R(5, 22, 27, 27, "metal", "cyl"),
            E(16, 19, 2.6, 2.6, "pink"), E(9, 20, 1.8, 1.8, "sky"), E(23, 20, 1.8, 1.8, "lime"), S("snow", (8, 24), (12, 23), (15, 25)), S("granite2", (19, 24), (24, 25)), D("snow", (10, 9), (16, 6), (23, 10))]


@icon
def paper_corsage():
    out = [*leaf(7, 17, 6, 3.4, 190), *leaf(26, 15, 6, 3.4, -20), *leaf(22, 25, 5, 3, 55)]
    for cx, cy, m, heart in ((12, 11, "purple", "oak3"), (22, 10, "white", "oak2"), (16, 20, "yellow", "bark2")):
        for dx, dy in ((0, -4), (3.8, -1.4), (2.4, 3.2), (-2.4, 3.2), (-3.8, -1.4)):
            out.append(E(cx + dx, cy + dy, 3, 3, m))
        out += [E(cx, cy, 2.2, 2.2, "gold"), D(heart, (cx, cy))]
    return out + [L([(12, 24), (8, 29)], 1.8, "red"), L([(16, 26), (16, 30)], 1.8, "red")]


@icon
def hut_scarf():
    out = [E(16, 9, 11, 6.5, "pine", "roll"), C(16, 7.5, 6, 2.6), G([(8, 11), (15, 13), (13, 27), (6, 26)], "pine", "flat"), G([(16, 13), (23, 11), (26, 23), (19, 25)], "pine", "flat")]
    for y in (18, 20, 22, 24):
        out += [S("snow", (8, y), (13, y + 1)), S("snow", (18, y - 1), (24, y - 3))]
    return out
