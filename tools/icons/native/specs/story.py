from specs.kit import *
from specs.clothes import ICONS as _C

ICONS = {}


def icon(f):
    ICONS[f.__name__] = f
    return f


@icon
def bracebridge_wassail():
    out = cup("wood", "crust", "red")
    return out + [E(12, 12, 3, 2, "orange"), L([(17, 12), (23, 4)], 2, "rust"), *leaf(10, 6, 4, 2.2, -20), D("poppy", (7, 8), (8, 7))]


@icon
def model_a_axle():
    return [L([(4, 24), (10, 22), (13, 17), (20, 14), (23, 11), (29, 8)], 3.6, "iron", "flat"), E(5.5, 24, 4, 4.6, "iron"), E(5.5, 24, 1.4, 1.6, "metal"),
            E(26.5, 9, 4, 4.6, "iron"), E(26.5, 9, 1.4, 1.6, "metal"), D("rust" and "amber0", (13, 17), (14, 16), (19, 15), (9, 22)), S("granite3", (15, 15), (19, 13))]


@icon
def anderson_eyebolt():
    return [E(11, 11, 8.5, 8.5, "iron"), C(11, 11, 4, 4), L([(16, 16), (27, 27)], 4, "iron", "flat"), L([(17, 17), (19, 19)], 6, "metal"),
            S("granite3", (22, 20), (20, 22)), S("granite3", (24, 22), (22, 24)), S("granite3", (26, 24), (24, 26)), D("amber0", (6, 13), (7, 15), (15, 6), (23, 24)), D("snow", (6, 7), (7, 6))]


@icon
def chongo_book():
    return book("red", [E(16.5, 14, 2.2, 2.2, "yellow"), S("oak3", (10, 14), (13, 9), (18, 8), (22, 12)), S("oak3", (22, 16), (19, 20), (14, 20), (11, 17)), D("snow", (21, 11), (11, 17))])


@icon
def travel_slackline():
    return [E(12, 17, 10, 10, "yellow"), E(12, 17, 7, 7, "gold", "flat"), E(12, 17, 4, 4, "yellow", "flat"), C(12, 17, 1.6, 1.6), L([(14, 7.5), (24, 8), (27, 13)], 3, "yellow"),
            R(22, 13, 29, 22, "metal", "cyl", c=1), R(24, 15, 27, 20, "ink", "dark"), R(23, 22, 28, 28, "red", "cyl", c=1), D("snow", (6, 12), (7, 11))]


@icon
def greg_fly_box():
    return [R(3, 12, 29, 27, "steel", "cyl", c=2), R(3, 9, 29, 15, "metal", "roll", c=2), R(13, 13, 19, 18, "gold", c=1), D("snow", (6, 11), (7, 11), (8, 11)),
            E(9, 8, 2, 2, "brown"), S("straw" and "tan3", (7, 5), (10, 7)), E(22, 7.5, 2.2, 1.8, "red"), D("snow", (21, 5), (23, 5)), S("granite2", (6, 23), (26, 23))]


@icon
def wilderness_permit():
    return page([*leaf(16, 9, 7, 3.6, 0), G([(14, 13), (16, 10), (18, 13)], "stone"), L([(16, 13), (16, 16)], 1, "wood")], lines=(19, 22)) + [E(20, 25, 3.4, 3, "red", "flat"), D("snow", (19, 25), (20, 26), (21, 24)), S("granite2", (10, 25), (14, 25))]


@icon
def resupply_box():
    return [G([(3, 11), (9, 6), (28, 6), (23, 11)], "khaki", "flat"), G([(23, 11), (28, 6), (28, 22), (23, 28)], "brown", "flat"), R(3, 11, 23, 28, "tan"),
            G([(11, 11), (16, 6), (20, 6), (15, 11)], "cream", "dark"), R(11, 11, 15, 16, "cream", "dark"), R(6, 19, 19, 25, "paper", line=False), S("merced1", (8, 21), (17, 21)), S("granite2", (8, 23), (14, 23)), D("poppy", (17, 23), (18, 23))]


@icon
def hiker_postcard():
    return card() + [R(5, 9, 18, 24, "sky", "base"), G([(5, 24), (5, 20), (10, 13), (13, 18), (15, 15), (18, 19), (18, 24)], "stone", "flat"), R(5, 21, 18, 24, "leaf", "base", line=False), D("snow", (10, 14), (15, 16)),
                     R(23, 9, 27, 13, "red"), S("granite2", (20, 17), (27, 17)), S("granite2", (20, 20), (27, 20)), S("granite2", (20, 23), (25, 23))]


@icon
def snow_thermometer():
    return [R(10, 2.5, 22, 25, "cream", "flat", c=4), E(16, 24, 5.5, 5.5, "red"), R(14.5, 6, 17.5, 22, "red", "cyl"), R(14.5, 5, 17.5, 10, "white", "cyl", c=1), D("snow", (13, 22), (14, 21)),
            S("granite1", (19, 7), (21, 7)), S("granite1", (19, 11), (20, 11)), S("granite1", (19, 15), (21, 15)), S("granite1", (19, 19), (20, 19)),
            D("merced3", (6, 7), (5, 8), (6, 8), (7, 8), (6, 9), (26, 15), (25, 16), (26, 16), (27, 16), (26, 17), free=True)]


@icon
def hsc_mail_sack():
    return sack("cream", "brown", [G([(10, 17), (22, 17), (22, 25), (10, 25)], "paper"), S("poppy", (10, 17), (16, 22), (22, 17)), D("merced1", (19, 23), (20, 23), (12, 23))])


@icon
def ansel_plate_box():
    return [R(3, 9, 29, 27, "brown", "flat", c=2), R(3, 9, 29, 13, "wood", "roll", c=1), R(14, 11, 18, 16, "gold", c=1), R(6, 17, 26, 23, "wood", line=False),
            L([(8, 9), (9, 5), (23, 5), (24, 9)], 1.8, "choc"), D("oak3", (5, 11), (26, 11), (5, 25), (26, 25)), R(10, 18, 22, 22, "cream", line=False), S("bark1", (12, 20), (19, 20))]


@icon
def hsc_patrol_log():
    return book("leaf", [E(16.5, 13, 5, 5, "gold"), G([(16.5, 9.5), (20, 14), (13, 14)], "pine"), S("oak3", (11, 22), (22, 22)), S("oak3", (13, 24), (20, 24))])


@icon
def hsc_vogelsang_sign():
    return [R(7, 17, 10, 29, "wood", "cyl"), R(22, 17, 25, 29, "wood", "cyl"), G([(2.5, 6), (25, 6), (30, 12), (25, 19), (2.5, 19)], "crust", "flat"),
            S("tan3", (6, 10), (9, 14), (12, 10)), S("tan3", (15, 10), (15, 14)), S("tan3", (15, 10), (19, 10), (19, 14), (15, 14)), S("tan3", (23, 10), (23, 14), (26, 12)), S("bark2", (4, 17), (24, 17)), D("granite4", (4, 8), (4, 16))]


def _round_page(emblem, mat="paper"):
    return lambda: page(emblem(), mat)


ICONS["rounds_page_glen_aulin"] = lambda: page([E(16, 12, 4.5, 4.5, "sky"), L([(16, 6), (16, 17)], 1, "blue"), L([(11, 12), (21, 12)], 1, "blue"), D("snow", (15, 11))])
ICONS["rounds_page_may_lake"] = lambda: page([G([(9, 14), (15, 7), (18, 11), (20, 9), (24, 14)], "stone"), R(9, 14, 24, 17, "blue", "base")])
ICONS["rounds_page_sunrise"] = lambda: page([E(16, 13, 5.5, 5, "orange"), R(9, 14, 24, 17, "leaf", "flat"), D("amber2", (16, 5), (10, 8), (22, 8), (9, 12), (23, 12))])
ICONS["rounds_page_merced_lake"] = lambda: page([G([(16, 5), (21, 14), (11, 14)], "pine", "ball"), R(15, 14, 17, 17, "wood")])
ICONS["rounds_page_vogelsang"] = lambda: page([G([(11, 16), (11, 11), (16, 6), (21, 11), (21, 16)], "purple", "ball"), R(14.5, 12, 17.5, 16, "ink", "dark")])


@icon
def flattened_box():
    return [G([(3, 14), (20, 4), (29, 13), (12, 26)], "tan", "flat"), G([(12, 26), (29, 13), (29, 16), (12, 29), (3, 17), (3, 14)], "brown"), S("tan0", (8, 11), (18, 21)), S("tan0", (15, 7), (24, 17)), S("tan3", (7, 17), (22, 7)),
            R(13, 13, 19, 17, "paper"), D("poppy", (15, 15), (16, 15)), D("tan0", (10, 20), (23, 12))]


@icon
def megatron_ear():
    return [G([(8, 29), (4, 17), (6, 9), (13, 4), (22, 3), (27, 10), (24, 18), (21, 26), (15, 30)], "crust", "ball"), G([(10, 22), (9, 14), (13, 9), (20, 8), (22, 12), (18, 18), (16, 24)], "brown", "flat"),
            E(14, 18, 3, 4, "choc", "dark"), S("tan2", (8, 12), (13, 6)), S("tan0", (6, 18), (9, 26)), S("tan3", (15, 5), (20, 4)), D("ink", (23, 16), (20, 24)), S("tan1", (12, 26), (15, 27))]


@icon
def golden_spatula():
    return [L([(5, 28), (17, 15)], 3.4, "gold"), L([(5, 28), (9, 24)], 4.4, "wood"), G([(14, 12), (22, 3), (29, 10), (20, 18)], "yellow", "flat"),
            L([(19, 12), (23, 7)], 1, "ink", line=False), L([(22, 14), (26, 9)], 1, "ink", line=False), D("snow", (21, 6), (22, 5), (9, 4), (8, 5), (9, 5), (10, 5), (9, 6), (27, 22), free=True)]


ICONS["prom_dress"] = _C["bracebridge_gown"]


@icon
def beach_volleyball():
    return [E(16, 16, 13, 13, "white"), S("merced2", (5, 10), (11, 12), (17, 17), (21, 24), (22, 27)), S("merced2", (7, 8), (13, 10), (19, 15), (23, 22), (25, 25)),
            S("oak2", (27, 9), (20, 9), (14, 6), (13, 3)), S("oak2", (28, 12), (21, 12), (14, 10)), S("granite3", (4, 19), (10, 19), (13, 23), (13, 28))]


@icon
def franks_tin_cup():
    out = cup("steel", "ink", None, steam=False)
    return out + [S("poppy", (9, 17), (13, 17)), D("granite0", (19, 22), (20, 23), (11, 26)), D("amber0", (18, 24), (19, 24)), S("snow", (9, 14), (9, 25))]


@icon
def repeat_photograph():
    def photo(x, y, mat, ice):
        return [R(x, y, x + 17, y + 15, "paper"), R(x + 2, y + 2, x + 15, y + 12, mat, "base"), G([(x + 2, y + 12), (x + 7, y + 5), (x + 10, y + 8), (x + 12, y + 6), (x + 15, y + 10), (x + 15, y + 12)], "brown" if mat == "khaki" else "stone"),
                G([(x + 5, y + 9), (x + 7, y + 5), (x + 7 + ice, y + 10)], "white")]
    return photo(3, 3, "khaki", 5) + photo(12, 14, "sky", 2)


@icon
def faded_letter():
    return [R(3, 8, 29, 25, "straw", c=1), G([(3, 8), (16, 19), (29, 8)], "cream", "flat"), E(16, 17.5, 3.4, 3.2, "crimson"), D("pink", (15, 16)), S("tan1", (4, 24), (11, 17)), S("tan1", (28, 24), (21, 17)), D("tan1", (7, 20), (24, 22), (25, 21))]


@icon
def evies_recipe_card():
    return card("paper") + [S("poppy", (5, 11), (27, 11)), E(10, 18, 4.5, 4, "gold"), D("oak3", (9, 16), (10, 16)), S("granite2", (17, 15), (26, 15)), S("granite2", (17, 18), (25, 18)), S("granite2", (17, 21), (26, 21)), S("merced3", (5, 24), (27, 24))]


@icon
def sparrows_trail_tag():
    return [L([(16, 9), (11, 3), (18, 2), (21, 5)], 1.4, "wood"), G([(10, 7), (22, 7), (26, 12), (26, 29), (6, 29), (6, 12)], "straw", "flat"), C(16, 11, 1.8, 1.8),
            L([(10, 21), (20, 21)], 2.4, "leaf"), G([(18, 17), (23, 21), (18, 25)], "leaf"), S("tan1", (9, 27), (23, 27))]


@icon
def rusty_piton():
    return [G([(10, 12), (15, 9), (29, 27), (27, 29)], "rust", "flat"), E(10, 10, 7.5, 6, "rust", angle=45), C(9, 9, 3, 2.6), D("amber2", (8, 6), (9, 5), (14, 12)), D("bark1", (17, 17), (21, 21), (13, 15), (6, 13)), S("granite3", (15, 12), (22, 21))]


@icon
def railroad_spike():
    return [G([(9, 8), (16, 5), (28, 24), (27, 29), (23, 27)], "iron", "flat"), G([(3, 10), (6, 5), (17, 3), (19, 6), (15, 10), (6, 13)], "metal", "flat"), S("granite3", (14, 9), (25, 25)), D("amber0", (8, 11), (9, 10), (15, 14), (19, 19), (22, 24), (12, 6)), D("snow", (7, 6), (8, 6))]


@icon
def ski_wax_tin():
    return [E(16, 20, 13, 8, "metal", "flat"), R(3, 15, 29, 20, "metal", "cyl", line=False), E(16, 15, 13, 8, "red"), E(16, 15, 8.5, 5, "cream", "flat"),
            S("merced1", (10, 17), (14, 12), (17, 16), (20, 13), (22, 16)), D("snow", (7, 11), (8, 10), (9, 10)), S("granite5", (6, 23), (12, 26))]


@icon
def glass_insulator():
    return [R(9, 6, 23, 23, "sky", "cyl", c=5), R(6, 17, 26, 24, "sky", "cyl", c=2), R(10, 23, 22, 29, "wood", "cyl"), R(9, 11, 23, 13.5, "blue", "cyl", line=False), S("snow", (12, 9), (11, 16)), S("snow", (9, 19), (9, 21)), S("merced1", (10, 25), (21, 25)), S("merced1", (10, 27), (21, 27))]


@icon
def lost_headlamp():
    return [E(16, 14, 13, 8, "red", "flat"), C(16, 12.5, 9.5, 4.6), R(9, 15, 23, 28, "stone", "flat", c=3), E(16, 21.5, 5, 5, "metal"), E(16, 21.5, 3.2, 3.2, "cream"),
            S("ink", (13, 19), (17, 22), (16, 25)), D("snow", (14, 20)), D("bark2", (10, 26), (21, 17), (11, 17))]


@icon
def mule_shoe():
    out = [E(16, 16, 12, 13, "iron"), C(16, 18, 6.4, 8), C(16, 27, 5, 6)]
    for x, y in ((7, 20), (7, 14), (10, 8), (16, 5.5), (22, 8), (25, 14), (25, 20)):
        out += [R(x - 1, y - 1, x + 1, y + 1, "ink", "dark", line=False)]
    return out + [D("amber0", (6, 17), (13, 4), (24, 23)), S("granite3", (7, 9), (12, 4))]


@icon
def enamel_cup():
    out = cup("blue", "ink", None, steam=False)
    return out + [S("snow", (8, 11), (13, 9), (19, 9), (22, 11)), D("snow", (10, 17), (13, 22), (19, 19), (17, 26), (20, 25), (11, 24)), D("ink", (18, 16), (19, 17))]


@icon
def survey_letter():
    return page([R(9, 7, 16, 9, "iron", "dark"), R(9, 11, 19, 12, "steel", "dark")], lines=(15, 18, 21)) + [E(20, 25, 3.6, 3.4, "blue"), D("snow", (19, 24))]


@icon
def survey_lunch():
    return [R(4, 13, 28, 28, "steel", "cyl", c=2), R(4, 10, 28, 15, "red", "roll", c=1), L([(9, 10), (11, 4), (21, 4), (23, 10)], 1.8, "iron"), R(13, 14, 19, 18, "gold", c=1), D("snow", (7, 12), (8, 12)), S("granite1", (7, 23), (24, 23))]


@icon
def star_chart():
    return [R(3, 3, 29, 29, "tan", c=2), E(16, 16, 11.5, 11.5, "navy", "flat"), S("merced3", (9, 11), (13, 14), (18, 12), (22, 17)), S("merced3", (11, 21), (16, 19), (19, 23)),
            D("snow", (9, 11), (13, 14), (18, 12), (22, 17), (11, 21), (16, 19), (19, 23), (16, 8), (8, 17), (23, 11), (14, 24)), D("oak3", (18, 11), (19, 12), (18, 13), (17, 12)), E(16, 16, 1.4, 1.4, "gold")]
