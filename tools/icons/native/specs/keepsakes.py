import math

from specs.kit import *

ICONS = {}


def icon(f):
    ICONS[f.__name__] = f
    return f


@icon
def crows_book_cover():
    return [R(5, 3, 27, 29, "blue", c=1), R(5, 3, 9, 29, "navy", "cyl"),
            G([(10, 10), (15, 13), (18, 11), (21, 8), (23, 9), (26, 11), (23, 12), (22, 17), (17, 20), (12, 21), (16, 16), (11, 14)], "ink", "flat"), D("snow", (22, 10)), S("merced5", (12, 24), (23, 24)), S("merced4", (14, 26), (21, 26)), D("tan2", (26, 27), (25, 28))]


@icon
def crows_prayer_flag():
    out = [S("tan1", (2, 7), (9, 9), (16, 10), (23, 9), (30, 6), free=True), L([(2, 7), (16, 10), (30, 6)], 1.2, "wood")]
    for x, y, m in ((3, 9, "blue"), (10, 11, "white"), (17, 11, "red"), (24, 9, "lime")):
        out.append(G([(x, y), (x + 5.4, y + .4), (x + 5, y + 15), (x + 2.6, y + 12), (x + .4, y + 17)], m, "cyl"))
    return out + [D("granite2", (5, 15), (12, 17), (19, 17), (26, 15), (5, 18), (19, 20))]


@icon
def old_village_postcard():
    return card("straw") + [R(5, 9, 27, 24, "khaki", "base"), G([(8, 17), (13, 12), (18, 17)], "brown"), R(9, 17, 17, 22, "tan"), R(12, 19, 14, 22, "choc", "dark"), G([(19, 16), (22, 12), (25, 16)], "brown"), R(20, 16, 24, 22, "tan"), S("bark1", (5, 23), (27, 23)), D("bark1", (11, 19), (15, 19), (22, 19))]


@icon
def southside_bird_list():
    return page([E(16, 11, 5, 4, "gold"), E(20, 8, 2.6, 2.6, "red"), G([(22, 7), (25, 8), (22, 9)], "orange"), G([(11, 10), (8, 14), (13, 13)], "ink"), D("ink", (20, 7)), L([(15, 15), (15, 17)], 1, "wood")], lines=(20, 23, 26))


@icon
def housekeeping_iou():
    out = card("straw") + [E(16, 16, 4.6, 5.4, "red", "flat"), C(16, 16, 2, 2.8)]
    out += [R(6, 11, 8.5, 21, "red", "base"), R(22, 11, 24.5, 21, "red", "base"), R(26, 11, 28, 21, "red", "base"), R(22, 19, 28, 21.5, "red", "base", line=False)]
    return out + [S("tan1", (6, 24), (26, 23))]


@icon
def ahwahnee_wedding_ribbon():
    return [G([(14, 16), (6, 27), (10, 26), (11, 29), (18, 18)], "white", "flat"), G([(18, 16), (26, 27), (22, 26), (21, 29), (14, 18)], "cream", "flat"),
            E(8.5, 11, 7.5, 5.5, "white", angle=20), E(23.5, 11, 7.5, 5.5, "white", angle=-20), S("granite3", (5, 10), (11, 13), (5, 13)), S("granite3", (27, 10), (21, 13), (27, 13)), E(16, 14, 4, 4, "cream"), D("pink", (15, 13), (17, 15))]


@icon
def tenaya_map_scrap():
    return [G([(3, 7), (11, 5), (20, 7), (29, 4), (27, 13), (29, 17), (24, 20), (27, 27), (17, 25), (9, 28), (4, 25), (6, 18), (3, 15)], "straw", "flat"), E(14, 14, 6, 4, "blue", "flat", angle=-20), S("poppy", (7, 24), (10, 20), (16, 21), (20, 17), (22, 12)), D("poppy", (21, 11), (23, 13), (23, 11), (21, 13)), S("meadow0", (18, 9), (25, 9)), D("tan0", (8, 9), (22, 23), (16, 10))]


@icon
def stoneman_raft_band():
    return [E(16, 17, 13.5, 10, "orange", "roll"), C(16, 16, 9.5, 6.4), R(9, 23, 23, 27, "paper", c=1), S("bark1", (11, 25), (21, 25)), D("amber3", (5, 13), (6, 12), (26, 21))]


@icon
def el_portal_timetable():
    return [R(6, 3, 26, 29, "paper", c=1), R(8, 5, 24, 11, "navy", "flat"), S("oak3", (10, 8), (22, 8)), S("granite1", (16, 13), (16, 26))] + [S("granite2", (9, y), (13, y)) for y in (15, 18, 21, 24)] + [S("granite2", (19, y), (23, y)) for y in (15, 18, 21, 24)] + [D("poppy", (8, 26), (9, 26), (10, 26))]


@icon
def union_firefall_postcard():
    return card("paper") + [R(5, 9, 27, 24, "navy", "base"), G([(5, 24), (5, 9), (13, 9), (15, 15), (12, 24)], "ink", "flat"), L([(14, 10), (16, 15), (15.5, 22)], 2.6, "flame", "cyl", line=False), D("amber3", (14, 11), (15, 14), (16, 18), (15, 21)), E(17, 23, 4, 1.6, "orange"), D("snow", (21, 12), (25, 15), (19, 11))]


@icon
def illilouette_watercolor():
    return [R(5, 3, 27, 29, "paper"), R(8, 6, 24, 23, "sky", "base"), G([(8, 6), (13, 8), (12, 23), (8, 23)], "stone", "flat"), G([(24, 6), (19, 9), (20, 23), (24, 23)], "stone", "flat"), L([(16, 7), (15, 14), (16.5, 20)], 3, "white", "cyl", line=False), R(8, 20, 24, 23, "leaf", "base", line=False), E(16, 21, 4, 1.6, "white"), S("granite2", (10, 26), (20, 26))]


@icon
def mcgurk_owl_card():
    return [R(6, 3, 26, 29, "paper", c=1), E(16, 17, 8, 9.5, "crust"), E(16, 11, 7.5, 6, "tan"), E(13, 11, 2.8, 2.8, "cream", "flat"), E(19, 11, 2.8, 2.8, "cream", "flat"), D("ink", (13, 11), (19, 11)), G([(15, 13), (17, 13), (16, 16)], "gold"), E(16, 20, 4.5, 4, "khaki"), D("bark2", (14, 19), (17, 20), (15, 22)), L([(9, 26), (23, 26)], 1.6, "wood")]


@icon
def badger_lift_ticket():
    return [L([(16, 8), (10, 3), (18, 2), (22, 6)], 1.4, "metal"), R(7, 7, 25, 29, "paper", c=2), C(16, 10.5, 1.8, 1.8), R(9, 13, 23, 22, "sky", "base"), G([(9, 22), (14, 15), (17, 19), (19, 17), (23, 22)], "white"), R(9, 23, 23, 26, "red", "flat"), S("snow", (12, 24), (20, 24)), S("granite2", (10, 27), (21, 27))]


@icon
def ostrander_ski_basket():
    return [E(16, 17, 13, 11, "crust"), C(16, 17, 8.6, 7), L([(4, 17), (28, 17)], 1.8, "brown"), L([(16, 7), (16, 27)], 1.8, "brown"), E(16, 17, 3.4, 3, "metal"), D("tan3", (8, 10), (9, 9), (10, 8))]


@icon
def sunrise_cook_card():
    return card("paper") + [R(10, 14, 22, 21, "iron", "cyl", c=2), E(16, 14, 6.5, 2, "steel", "flat"), L([(7, 16), (10, 16)], 2, "iron"), L([(22, 16), (25, 16)], 2, "iron"), S("granite3", (13, 11), (14, 9)), S("granite3", (19, 11), (18, 9)), S("granite2", (8, 23), (24, 23)), D("poppy", (5, 9), (6, 9), (5, 10))]


@icon
def north_dome_lens_cap():
    return [E(16, 16, 13, 13, "ink"), E(16, 16, 9.5, 9.5, "iron", "flat"), E(16, 16, 6, 6, "ink"), R(14, 8, 18, 11, "metal"), R(14, 21, 18, 24, "metal"), S("granite3", (7, 10), (10, 7)), D("snow", (8, 9)), S("granite2", (13, 16), (19, 16))]


@icon
def yosemite_point_note():
    return [G([(5, 5), (27, 7), (25, 29), (4, 27)], "yellow", "flat"), E(16, 6.5, 3.4, 3.2, "red"), D("snow", (15, 5)), S("oak0", (9, 13), (23, 14)), S("oak0", (8, 17), (22, 18)), S("oak0", (8, 21), (19, 22)), S("oak1", (19, 28), (25, 23))]


@icon
def eagle_peak_nut_tool():
    return [L([(5, 27), (22, 10)], 3, "steel", "flat"), G([(20, 9), (26, 3), (29, 6), (27, 8), (28, 12), (24, 13)], "metal", "flat"), L([(5, 27), (11, 21)], 4.6, "red"), E(5.5, 26.5, 3, 3, "blue"), C(5.5, 26.5, 1, 1), S("pink", (8, 22), (11, 19)), D("snow", (25, 5))]


@icon
def gaylor_pika_card():
    return [R(5, 3, 27, 29, "paper", c=1), R(5, 3, 27, 7, "lime", "flat"), E(15, 19, 8, 6, "tan"), E(20, 14, 4.6, 4.2, "tan"), E(18, 10, 2.4, 2.6, "khaki"), E(23, 10.5, 2.2, 2.4, "khaki"), D("ink", (21, 13), (22, 13)), D("pink", (24, 15), (18, 10)), L([(8, 25), (24, 25)], 2, "stone"), S("pine3", (23, 18), (26, 16))]


@icon
def tioga_hitch_sign():
    return [R(6, 3, 9.5, 29, "wood", "cyl"), R(8, 6, 28, 21, "brown", "flat", c=1), S("tan3", (12, 10), (12, 17)), S("tan3", (15, 10), (15, 17)), S("tan3", (12, 13), (15, 13)), S("tan3", (19, 14), (24, 14)), S("tan3", (22, 11), (25, 14), (22, 17)), D("granite4", (10, 8), (26, 8), (10, 19), (26, 19))]


@icon
def yosemite_creek_drawing():
    return page([S("merced1", (16, 6), (13, 10), (19, 14), (13, 18), (18, 23), (14, 28)), S("merced3", (17, 6), (14, 10), (20, 14), (14, 18), (19, 23), (15, 28)), G([(8, 16), (11, 11), (13, 16)], "leaf"), G([(19, 27), (22, 22), (25, 27)], "leaf")], lines=())


@icon
def hetch_survey_benchmark():
    return [E(16, 17, 14, 11, "stone"), E(16, 16, 10, 9, "gold"), E(16, 16, 7, 6, "yellow", "flat"), S("oak0", (13, 13), (16, 19), (19, 13)), D("oak0", (16, 12), (11, 16), (21, 16), (16, 21)), D("granite1", (4, 17), (27, 21), (8, 24))]


@icon
def hetch_dam_raise_rivet():
    return [G([(9, 12), (18, 9), (25, 24), (22, 28), (17, 27)], "iron", "flat"), E(12, 10, 9.5, 7.5, "iron", angle=-25), E(11, 9, 4, 3, "metal", angle=-25), D("amber0", (7, 13), (17, 14), (20, 20), (22, 25), (15, 7)), D("snow", (9, 7), (8, 8))]


# High Camp Christmas: an ornament from each camp's tree, on a loop of twine
def _twine(y):
    return L([(16, y), (13.5, y - 3), (16, 2.8), (18.5, y - 3), (16, y)], 1.2, "tan")


@icon
def ornament_glen_aulin():
    pts = []
    for i in range(10):
        a, r = math.radians(-90 + 36 * i), 12 if i % 2 == 0 else 5.4
        pts.append((16 + r * math.cos(a), 18.5 + r * math.sin(a)))
    return [_twine(8), G(pts, "metal", "ball"), E(16, 18.5, 3, 3, "steel"), D("snow", (15, 11), (10, 16), (15, 17)), S("granite2", (19, 21), (22, 26))]


@icon
def ornament_may_lake():
    return [_twine(12), G([(22, 17), (29, 11), (28, 18), (29, 25)], "orange"), G([(3, 18), (8, 12), (16, 11), (24, 17), (24, 20), (16, 25), (8, 24)], "leaf", "ball"),
            G([(5, 20), (22, 20), (16, 24.5), (8, 23.5)], "orange", "flat", line=False), G([(12, 25), (17, 24.5), (16, 28)], "red"), D("snow", (7, 16)), D("ink", (8, 17)),
            D("poppy", (12, 15), (16, 14), (19, 17), (14, 18))]


@icon
def ornament_sunrise():
    out = [_twine(9)]
    for i in range(10):
        a = math.radians(36 * i)
        c, s = math.cos(a), math.sin(a)
        out.append(G([(16 + 6 * c - 3 * s, 18 + 6 * s + 3 * c), (16 + 11.4 * c, 18 + 11.4 * s), (16 + 6 * c + 3 * s, 18 + 6 * s - 3 * c)], "gold" if i % 2 else "yellow"))
    return out + [E(16, 18, 7, 7, "yellow"), D("ink", (13, 17), (19, 17)), S("bark2", (13, 20), (16, 22), (19, 20)), D("snow", (12, 14), (13, 13))]


@icon
def ornament_merced_lake():
    return [_twine(14), L([(9, 9), (22, 25)], 1.6, "wood"), E(8.6, 8.4, 2.6, 3.4, "wood", angle=-40), G([(3, 14), (9, 17), (23, 17), (29, 14), (26, 22), (21, 26), (11, 26), (6, 22)], "tan", "roll"),
            S("bark2", (8, 21), (10, 21)), S("bark2", (14, 23), (17, 23)), S("bark2", (21, 21), (23, 21)), S("poppy", (6, 18), (12, 20), (20, 20), (26, 18))]


@icon
def ornament_vogelsang():
    return [_twine(9), G([(22, 17), (30, 13), (29, 20), (24, 22)], "navy"), G([(3, 14), (8, 11.5), (8, 16)], "orange"), E(16, 19, 9.5, 8, "blue"), E(11, 13.5, 5.6, 5.2, "blue"),
            E(14, 22, 5.6, 4, "cream", "ball", line=False), E(19, 18, 5, 3.4, "navy", angle=20), D("ink", (9, 13)), D("snow", (17, 13), (20, 14), (14, 16)), L([(14, 26), (14, 29)], 1, "orange"), L([(18, 26), (18, 29)], 1, "orange")]
