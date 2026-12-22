from specs.kit import *

ICONS = {}


def icon(f):
    ICONS[f.__name__] = f
    return f


@icon
def acorn_flour():
    return bowl([E(16, 14, 9, 7, "cream"), D("tan3", (13, 12), (18, 10), (20, 15), (11, 15), (16, 14))])


@icon
def leached_acorn_meal():
    return bowl([E(16, 15, 10, 6, "tan"), D("tan3", (11, 13), (18, 11), (20, 15)), D("bark1", (14, 14), (17, 16), (9, 16)),
                 E(9, 6, 2, 3, "sky"), E(21, 4.5, 1.6, 2.4, "sky")], "brown")


@icon
def acorn_mush():
    return bowl([E(16, 15, 11, 5, "crust"), S("bark1", (9, 15), (13, 13), (18, 15), (21, 14)), D("tan2", (12, 12), (13, 12)), L([(20, 14), (27, 6)], 2.4, "khaki")], "stone")


@icon
def acorn_cake():
    return [E(16, 22, 12.5, 6, "crust"), R(3.5, 17, 28.5, 22, "crust", "cyl", line=False), E(16, 17, 12.5, 6, "tan"),
            E(14, 11, 9, 4.5, "crust"), R(5, 9, 23, 11, "crust", "cyl", line=False), E(14, 8.5, 9, 4.5, "tan"),
            D("bark1", (11, 8), (16, 7), (14, 10), (19, 9), (9, 17), (22, 18), (20, 15)), D("tan3", (10, 7), (11, 7), (8, 16), (9, 16))]


@icon
def elderberry_sauce():
    out = bowl([E(16, 16, 10.5, 4, "purple", "flat"), D("merced4", (12, 15), (13, 15)), E(18, 15, 2, 2, "blue"), E(13, 17, 2, 2, "blue"), E(22, 17, 2, 2, "blue")], "tan")
    out += [L([(15, 14), (21, 5)], 1.8, "wood"), *leaf(8, 8, 5, 3, 30)]
    for x, y in ((21, 5), (24, 7), (19, 8), (23, 4), (26, 4)):
        out += [E(x, y, 2.2, 2.2, "blue"), D("merced5", (x - 1, y - 1))]
    return out


@icon
def manzanita_cider():
    return cup("white", "orange", "rust")


@icon
def roasted_morels():
    out = [L([(3, 29), (29, 3)], 1.8, "wood")]
    for x, y in ((9, 23), (17, 15), (25, 7)):
        out += [G([(x - 4, y - 2), (x - 1, y - 6), (x + 3, y - 4), (x + 4, y + 1), (x + 1, y + 3), (x - 3, y + 2)], "brown", "ball"),
                D("ink", (x - 2, y - 2), (x, y - 3), (x + 1, y - 1), (x - 1, y), (x + 2, y - 3)), D("tan2", (x - 2, y - 4), (x - 3, y - 1))]
    return out


@icon
def toasted_toyon():
    out = [E(16, 20, 13, 8, "iron", "flat"), E(16, 19, 10.5, 6, "ink", "dark")]
    for x, y in ((11, 18), (17, 16), (22, 19), (14, 22), (19, 22)):
        out += berry(x, y, 3, "crimson")
    return out + [S("granite4", (10, 9), (9, 7), (11, 4), free=True), S("granite4", (19, 9), (21, 6), (19, 3), free=True)]


@icon
def wild_mint_tea():
    return cup("blue", "lime") + leaf(15, 10, 6, 2.8, -15, "lime")


@icon
def spring_greens():
    return bowl([*leaf(10, 13, 6.5, 4.5, -140, "lime"), *leaf(22, 13, 6.5, 4.5, -40, "leaf"), *leaf(16, 10, 6, 4.5, -90, "lime"), *leaf(13, 16, 5, 3.4, 10, "leaf"), *leaf(21, 16, 5, 3.4, 170, "lime"),
                 E(15, 14, 1.8, 1.8, "purple"), E(23, 17, 1.8, 1.8, "yellow")])


@icon
def apple_bread_pudding():
    return [R(3, 16, 29, 27, "white", "cyl", c=3), R(3, 19, 29, 21, "blue", "cyl", line=False),
            G([(5, 17), (6, 10), (12, 8), (18, 10), (25, 9), (27, 17)], "gold", "ball"),
            R(9, 11, 13, 15, "yellow"), R(18, 12, 22, 16, "yellow"), D("bark2", (15, 12), (16, 14), (24, 12), (7, 14), (12, 9), (20, 10)), D("snow", (10, 11), (19, 12))]


@icon
def sack_lunch():
    return [G([(7, 9), (9, 4), (11, 7), (13, 3), (16, 7), (19, 3), (21, 7), (23, 4), (25, 9)], "khaki", "flat"),
            R(7, 8, 25, 29, "khaki", "cyl"), R(7, 9, 25, 12, "tan", "cyl", line=False),
            E(16, 19, 6, 4.5, "paper"), S("poppy", (13, 18), (19, 18)), S("granite1", (13, 21), (18, 21)), S("tan0", (9, 13), (10, 28)), S("tan0", (23, 13), (22, 28))]


@icon
def dry_crusts():
    return [G([(3, 18), (7, 9), (15, 7), (17, 14), (11, 22), (5, 23)], "crust", "flat"), G([(6, 17), (9, 11), (14, 10), (13, 15), (10, 19)], "khaki", "flat"),
            G([(15, 14), (24, 10), (29, 17), (25, 24), (16, 22)], "crust", "flat"), G([(18, 16), (24, 13), (26, 17), (23, 21), (18, 20)], "khaki", "flat"),
            G([(9, 25), (15, 22), (20, 27), (13, 29)], "crust"), D("tan0", (10, 13), (12, 16), (21, 16), (23, 19), (20, 18)), D("bark2", (5, 27), (24, 27), (27, 25), (6, 29))]


@icon
def wildflower_honey_cake():
    return [E(16, 24, 12.5, 4.5, "yellow"), R(3.5, 15, 28.5, 24, "gold", "cyl", line=False), E(16, 14, 12.5, 6, "yellow"),
            S("oak1", (5, 16), (7, 20), (8, 17), (12, 19), (13, 23), (15, 19), (20, 19), (22, 22), (23, 18), (27, 16)),
            *berry(12, 11, 2.6), E(20, 12, 2.6, 2.2, "purple"), E(16, 9, 2.4, 2.2, "white"), D("oak3", (16, 9)), *leaf(23, 9, 3.6, 2, -30), E(9, 14, 1.8, 1.6, "pink")]


@icon
def camp_curry_berry_cobbler():
    out = [R(3, 17, 29, 28, "ink", "cyl", c=4), E(16, 17, 13, 6, "iron", "flat"), E(16, 17, 11, 4.6, "purple", "base")]
    for x, y in ((9, 16), (15, 14), (21, 16), (13, 19), (19, 19)):
        out += [E(x, y, 3.6, 2.6, "gold"), D("oak3", (x - 1, y - 1)), D("oak0", (x + 1, y))]
    return out + [D("merced4", (6, 17), (26, 17), (17, 17))]


@icon
def chanterelle_hand_pie():
    out = [G([(3, 22), (5, 14), (10, 9), (16, 7.5), (22, 9), (27, 14), (29, 22), (26, 25), (6, 25)], "gold", "ball"), S("oak0", (5, 22), (27, 22))]
    for x in range(6, 28, 3):
        out.append(D("oak0", (x, 23), (x, 24)))
    return out + [S("bark1", (12, 13), (10, 17)), S("bark1", (16, 12), (15, 17)), S("bark1", (20, 13), (20, 17)), D("oak3", (8, 14), (9, 13), (10, 12))]


@icon
def bracebridge_spiced_wafer():
    out = [R(5, 6, 26, 28, "crust", c=3)]
    for x in (11, 16, 21):
        out.append(S("bark2", (x - 4, 8), (x + 4, 26)))
    out += [R(3, 14, 28, 21, "red", "roll"), E(15.5, 17.5, 3, 3, "yellow"), D("bark2", (8, 9), (23, 10), (9, 25), (22, 24))]
    return out


@icon
def plum_pudding():
    return [E(16, 25, 13.5, 3.8, "white"), G([(6, 25), (7, 16), (11, 10), (16, 8.5), (21, 10), (25, 16), (26, 25)], "brown", "ball"),
            G([(8, 15), (11, 10), (16, 8.5), (21, 10), (24, 15), (21, 17), (19, 14), (16, 18), (13, 14), (10, 17)], "cream", "ball"),
            *leaf(12, 7, 4.5, 2.4, 20), *leaf(21, 7, 4.5, 2.4, 160), *berry(16, 6.5, 2.8), D("bark3", (10, 21), (15, 22), (20, 20), (22, 23), (12, 24))]


@icon
def camp_apple_pie():
    out = [G([(3, 17), (29, 17), (25, 26), (7, 26)], "steel", "cyl"), E(16, 16, 13.5, 7, "crust"), E(16, 15, 11, 5.5, "gold")]
    for x in (10, 16, 22):
        out.append(S("tan3", (x - 4, 11), (x + 4, 19)))
        out.append(S("oak1", (x + 4, 11), (x - 4, 19)))
    return out + [D("bark2", (16, 15), (15, 15))]


@icon
def survey_rolls():
    out = [E(10, 21, 8, 7, "crust"), E(22, 21, 8, 7, "crust"), E(16, 14, 8.5, 7.5, "gold")]
    out += [S("tan3", (12, 11), (16, 14), (20, 11)), S("tan2", (7, 18), (10, 20)), S("tan2", (20, 18), (24, 19)), D("snow", (11, 11), (12, 10))]
    return out


@icon
def lamon_apple():
    return [G([(4, 15), (7, 10), (12, 9), (16, 11), (20, 9), (25, 10), (28, 15), (27, 22), (22, 28), (18, 27), (16, 28), (14, 27), (10, 28), (5, 22)], "red", "ball"),
            L([(16, 11), (17, 4)], 1.8, "wood"), *leaf(22, 6, 5.5, 3, -20), S("pink", (7, 15), (9, 12), (11, 11)), D("snow", (8, 14), (9, 13)), D("oak3", (21, 16), (23, 20), (19, 22))]


@icon
def degnan_bread():
    out = [G([(3, 26), (3, 17), (6, 11), (12, 8), (21, 8), (26, 11), (29, 17), (29, 26)], "crust", "ball"), R(3, 24, 29, 27, "tan", "flat", line=False)]
    for x in (9, 16, 23):
        out += [S("bark2", (x + 2, 10), (x - 1, 17)), S("tan3", (x + 3, 10), (x, 17))]
    return out


@icon
def pine_nuts():
    out = []
    for x, y, a in ((10, 10, 30), (20, 8, -20), (15, 17, 70), (24, 18, 15), (8, 22, -50), (19, 25, 40)):
        out += [E(x, y, 3.2, 5, "tan", angle=a), D("tan3", (x - 1, y - 2)), D("bark1", (x, y + 2), (x, y + 3))]
    return out


@icon
def sourdough_starter():
    return [R(7, 10, 25, 29, "sky", "cyl", c=3), R(8.5, 17, 23.5, 27.5, "cream", "cyl", c=2, line=False), R(9, 5, 23, 10, "tan", "cyl", c=1),
            L([(8, 11), (24, 11)], 1.6, "red"), D("tan1", (12, 21), (18, 19), (20, 24), (14, 25), (16, 23)), S("snow", (10, 13), (10, 26))]


@icon
def flour_sack():
    return sack("cream", "tan", [R(6, 17, 26, 19, "blue", "cyl", line=False), R(6, 22, 26, 24, "blue", "cyl", line=False), D("oak1", (15, 14), (16, 13), (17, 14), (16, 15))])


@icon
def trail_mix():
    return sack("khaki", "leaf", [E(16, 20, 6, 5, "paper"), E(14, 19, 2, 1.6, "brown"), E(18, 21, 2, 1.6, "brown"), E(18, 18, 1.4, 1.4, "red"), E(14, 22, 1.4, 1.4, "yellow")])


@icon
def dried_apples():
    out = []
    for x, y in ((11, 11), (21, 14), (13, 22)):
        out += [E(x, y, 8, 6.8, "rust", angle=-20), E(x, y, 6.6, 5.4, "cream", angle=-20), E(x, y, 1.8, 1.6, "tan", "dark"), D("bark1", (x, y - 2), (x + 2, y + 1), (x - 2, y + 1))]
    return out


@icon
def whiskey():
    return [R(13, 3, 19, 7, "wood", "cyl"), R(13.5, 6, 18.5, 12, "orange", "cyl"), G([(13, 11), (19, 11), (23, 15), (23, 28), (21, 29), (11, 29), (9, 28), (9, 15)], "rust", "cyl"),
            R(9, 18, 23, 25, "paper", "cyl", line=False), S("bark1", (11, 20), (20, 20)), S("poppy", (12, 22), (19, 22)), S("amber2", (11, 15), (11, 17)), S("snow", (14, 7), (14, 9))]


@icon
def pilot_bread():
    out = [E(18, 18, 11, 10.5, "tan", "flat"), E(14, 15, 11.5, 11, "straw")]
    for y in (9, 13, 17, 21):
        for x in (9, 13, 17, 21):
            if (x - 14) ** 2 + (y - 15) ** 2 < 80:
                out += [D("tan0", (x, y)), D("snow", (x - 1, y))]
    return out


@icon
def cheddar_wedge():
    return [G([(3, 20), (22, 7), (29, 14), (29, 16), (3, 21)], "yellow", "flat"), G([(3, 20), (29, 15), (29, 25), (3, 28)], "gold", "flat"),
            E(11, 23.5, 2, 1.8, "gold", "dark"), E(21, 20, 2.4, 2, "gold", "dark"), E(18, 24, 1.2, 1.2, "gold", "dark"), E(21, 11.5, 1.8, 1.2, "gold", "base"), S("snow", (6, 19), (20, 9))]


@icon
def dried_apricots():
    out = []
    for x, y, a in ((11, 12, -25), (22, 13, 30), (10, 22, 15), (21, 22, -10)):
        out += [E(x, y, 6.8, 6, "orange", angle=a), E(x + .6, y + .4, 2.6, 2.2, "rust", "dark"), D("amber3", (x - 3, y - 3), (x - 2, y - 3))]
    return out


@icon
def beef_jerky():
    out = [R(6, 9, 26, 29, "tan", "cyl", c=2), R(6, 6, 26, 10, "tan", "flat")]
    for x in (8, 12, 16, 20, 24):
        out.append(L([(x, 6), (x - 1, 3)], 1.6, "brown"))
    out += [R(8, 15, 24, 23, "paper", "flat", line=False), S("poppy", (10, 18), (22, 18)), S("bark1", (10, 21), (13, 20), (17, 21), (22, 20))]
    return out


@icon
def chocolate_bar():
    out = [R(5, 3, 23, 29, "choc", c=1)]
    for y in (5, 11):
        for x in (7, 15):
            out.append(R(x, y, x + 6, y + 5, "brown", line=False))
    return out + [G([(4, 17), (8, 15.5), (12, 18), (17, 15), (24, 17), (24, 29), (4, 29)], "steel", "flat"), R(4, 20, 24, 29, "red", "cyl", line=False), R(4, 23, 24, 26, "yellow", "cyl", line=False), S("snow", (6, 18), (10, 17))]


@icon
def king_cobra():
    return [E(16, 6, 7.5, 2.6, "metal", "flat"), D("granite0", (15, 6), (16, 6), (17, 5)), R(8.5, 6, 23.5, 27, "gold", "cyl", c=1), R(8.5, 10, 23.5, 22, "ink", "cyl", line=False),
            G([(16, 11), (20, 13), (18, 17), (19, 20), (16, 18.5), (13, 20), (14, 17), (12, 13)], "yellow", "ball"), D("poppy", (15, 13), (17, 13)), R(8.5, 22, 23.5, 24, "red", "cyl", line=False),
            E(16, 27, 7.5, 2.2, "metal", "cyl"), S("oak3", (10, 8), (10, 9)), S("snow", (10, 24), (10, 26))]


# --------------------------------------------------------------- cooked dishes

def _berries(spots, mat, r=3.2):
    out = []
    for x, y in spots:
        out += berry(x, y, r, mat)
    return out


def _pan(food, mat="ink"):
    return [L([(22, 16), (29, 10)], 2.8, "iron"), E(14, 21, 11.5, 7.5, "iron", "flat"), E(14, 20, 9.5, 5.6, mat, "dark")] + food


@icon
def simmered_berries():
    return bowl([E(16, 16, 10.5, 4, "crimson", "flat"), *_berries(((11, 15), (16, 13), (21, 15), (14, 17), (19, 17)), "pink", 2.8)])


@icon
def berry_medley():
    return bowl(_berries(((9, 15), (22, 15)), "blue", 3.6) + _berries(((15, 11), (20, 11)), "red", 3.4) + _berries(((12, 16), (18, 16)), "purple") + _berries(((15, 17), (24, 17)), "crimson", 2.8), "tan")


@icon
def baked_fruit():
    return bowl([*_berries(((11, 14), (21, 14)), "orange", 5), *_berries(((16, 12),), "red", 5), S("amber3", (9, 11), (12, 10)), D("bark2", (16, 8), (11, 9))], "stone")


@icon
def wilted_greens():
    return bowl([*leaf(11, 15, 7, 3.6, 15, "leaf"), *leaf(21, 14, 7, 3.6, 160, "olive"), *leaf(16, 12, 7, 3.4, -30, "leaf"), *leaf(16, 17, 6, 3, 5, "lime")], "stone")


@icon
def root_hash():
    out = []
    for x, y, m in ((10, 19, "khaki"), (14, 17, "crust"), (18, 20, "gold"), (12, 22, "tan"), (17, 23, "khaki"), (19, 17, "tan"), (9, 21, "gold")):
        out.append(R(x - 2, y - 1.6, x + 2, y + 1.6, m, c=1))
    return _pan(out + [D("meadow1", (13, 20), (16, 18), (20, 22))])


@icon
def mushroom_skewer():
    out = [L([(3, 29), (29, 3)], 1.8, "wood")]
    for x, y, m in ((10, 22, "crust"), (17, 15, "gold"), (23, 9, "crust")):
        out += [E(x, y, 4.4, 4, m, angle=-45), R(x, y, x + 3.4, y + 3.4, "khaki", c=1), D("bark1", (x - 2, y - 1), (x - 1, y - 2))]
    return out


@icon
def mushroom_saute():
    out = []
    for x, y, m in ((10, 19, "crust"), (16, 17, "gold"), (13, 22, "tan"), (19, 21, "crust")):
        out += [E(x, y, 3.6, 2.4, m), R(x - 1, y + 1, x + 1.4, y + 4, "cream")]
    return _pan(out + leaf(18, 17, 3, 1.6, -30, "lime"))


@icon
def herb_tea():
    return cup("steel", "lime", "leaf") + [L([(19, 11), (25, 6)], 1, "olive"), *leaf(25, 5, 4, 2.4, -35, "lime")]


@icon
def berry_acorn_cakes():
    out = []
    for x, y in ((11, 21), (22, 20), (16, 12)):
        out += [E(x, y + 2, 8, 5, "brown"), E(x, y, 8, 5, "crust"), D("lupine", (x - 3, y - 1), (x + 2, y + 1), (x, y - 2)), D("tan2", (x - 4, y - 2), (x - 3, y - 3))]
    return out


@icon
def berry_cobbler():
    return [R(4, 17, 28, 28, "brown", "cyl", c=3), E(16, 17, 12, 5.5, "brown", "flat"), E(16, 17, 10, 4, "crimson"),
            *_berries(((9, 17), (23, 17)), "blue", 2.4), E(14, 14, 5, 4, "gold"), E(20, 15, 4.5, 3.6, "gold"), D("oak3", (12, 12), (13, 12), (19, 13)), D("pink", (16, 19))]


@icon
def mountain_flatbread():
    return [E(16, 18, 13.5, 10.5, "gold", "ball"), E(16, 17, 10.5, 7.5, "yellow"), E(11, 15, 2, 1.6, "crust"), E(19, 20, 2.4, 1.6, "crust"), E(21, 13, 1.6, 1.4, "crust"),
            D("pine3", (13, 19), (17, 13), (23, 18), (15, 16), (10, 20))]


@icon
def camp_stew():
    return [L([(6, 13), (8, 5), (16, 3), (24, 5), (26, 13)], 1.6, "iron"), R(5, 12, 27, 28, "steel", "cyl", c=4), E(16, 13, 11, 4, "metal", "flat"), E(16, 13, 9, 2.6, "rust", "base"),
            R(10, 11.5, 13, 14, "orange", c=0), R(19, 12, 22, 14.5, "khaki"), D("meadow1", (15, 12), (17, 14)), R(5, 18, 27, 20, "iron", "cyl", line=False)]


@icon
def nut_berry_bars():
    out = [G([(3, 17), (17, 13), (21, 19), (7, 24)], "tan"), G([(7, 24), (21, 19), (21, 23), (7, 28)], "brown"),
           G([(12, 9), (25, 5), (29, 12), (16, 16)], "tan"), G([(16, 16), (29, 12), (29, 16), (16, 20)], "brown")]
    return out + [D("snow", (9, 18), (18, 10), (23, 11)), D("poppy", (13, 18), (22, 8), (11, 21)), D("night1", (16, 17), (17, 17), (25, 9), (9, 21)), D("oak3", (13, 16), (20, 12), (15, 20))]


@icon
def roasted_pine_nuts():
    out = []
    for x, y in ((11, 14), (16, 11), (21, 14), (14, 16), (19, 17), (9, 17), (23, 17)):
        out += [E(x, y, 2.4, 3.2, "gold", angle=(x * 17) % 90 - 45), D("oak3", (x - 1, y - 1))]
    return bowl(out, "tan")


@icon
def chocolate_berries():
    out = []
    for x, y in ((10, 15), (16, 12), (22, 15), (14, 17), (20, 17)):
        out += [E(x, y, 3.8, 4, "red"), E(x, y + 1.4, 3.8, 2.8, "choc"), D("bark3", (x - 2, y + 1)), D("meadow0", (x, y - 4), (x - 1, y - 3))]
    return bowl(out, "stone")


@icon
def foragers_hash():
    return bowl([E(16, 15, 10.5, 5, "gold"), *leaf(11, 13, 4.5, 2.6, -30, "lime"), *berry(17, 11, 2.8), *berry(22, 15, 2.6, "purple"), E(14, 16, 3, 2.4, "crust"), E(20, 11, 2.4, 2, "yellow"),
                 D("pink", (13, 10), (14, 9))], "tan")


@icon
def bitter_mush():
    return bowl([E(16, 16, 11, 4.4, "brown", "flat"), D("pine2", (11, 15), (18, 17), (22, 15)), D("tan0", (14, 16), (13, 16)), L([(18, 15), (26, 7)], 2.2, "iron"),
                 S("olive" and "pine3", (9, 9), (10, 7), (8, 4), free=True)], "stone")
