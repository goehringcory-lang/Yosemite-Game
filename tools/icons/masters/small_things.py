"""Small things: trout flies, fly rod, skis, climbing bits, glasses, shoe,
slackline, snow thermometer. Hand-drawn in a 12x12 box, light from upper left."""
from masters._px import Canvas

G = {"h": "granite3", "H": "granite1", "l": "granite5", "m": "granite4", "s": "granite2", "k": "granite0"}


def spec(legend, rows):
    return {"legend": dict(G, **legend), "rows": rows}


# shared steel J-hook, rows 6-11 under every fly (eye left, point back up at right)
HOOK = [
    "hhhmmmmmmmm.",
    "hkhhhhhhhhhs",
    "hhh.......hs",
    ".......m..hs",
    ".......mhhhs",
    "........sss.",
]


def fly(legend, top):
    return spec(legend, top + HOOK)


def nut():
    c = Canvas(12, 12)
    for t in range(7):
        x, y = 3 + t, 8 - t
        c.px(x, y, "granite5" if t > 1 else "granite4")
        c.px(x + 1, y, "granite3")
        c.px(x, y + 1, "granite2") if t < 6 else None
    for x in range(8, 12):
        c.px(x, 1, "granite5" if x < 11 else "granite4")
        c.px(x, 2, "granite3")
    c.px(11, 2, "granite4")
    c.px(11, 3, "granite3")
    c.px(11, 4, "granite2")
    c.px(10, 3, "granite2")
    # grip and leash loop
    for t in range(3):
        x, y = 2 - t, 9 + t
        c.px(x, y, "merced2")
        c.px(x + 1, y, "merced1")
        c.px(x + 2, y, "merced0") if t < 2 else None
    for (x, y) in ((0, 7), (0, 8), (0, 9), (1, 7), (2, 7)):
        c.px(x, y, "accent2")
    return c.done()


def coil():
    c = Canvas(12, 12)
    cx, cy = 4.0, 7.0
    for y in range(12):
        for x in range(12):
            d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
            if d < 1.5:
                c.px(x, y, "oak0") if d < 1.0 else None
            elif d <= 4.6:
                if d < 2.3:
                    n = "oak1"
                elif d < 3.4:
                    n = "oak3"
                else:
                    n = "oak2"
                if (x - cx) + (y - cy) > 4.4:
                    n = "oak1"
                c.px(x, y, n)
    # ratchet on top
    c.rect(7, 1, 5, 5, "granite3")
    c.hline(7, 11, 1, "granite5")
    c.vline(7, 1, 5, "granite4")
    c.hline(8, 11, 5, "granite2")
    c.vline(11, 2, 5, "granite2")
    c.px(9, 3, "granite0")
    c.px(10, 3, "granite0")
    c.rect(9, 0, 3, 1, "accent2")
    c.px(11, 0, "amber0")
    return c.done()



MASTERS = {
    "elk_hair_caddis": fly({"T": "tan3", "t": "tan2", "b": "tan1", "d": "tan0", "B": "bark2"}, [
        "....TT......",
        "...TTTt.....",
        "..TTTtttt...",
        "..TTtttttdd.",
        "..dttttdddd.",
        "...bBbBbBbB.",
    ]),
    "parachute_adams": fly({"w": "granite5", "W": "granite4", "g": "granite4", "G": "granite3", "s": "granite2", "r": "bark3", "R": "bark2", "B": "bark1"}, [
        ".....wW.....",
        ".....wW.....",
        "..rrrwWRR...",
        ".rrrrrRRRRB.",
        "..ggggGGGs..",
        "...gggGGss..",
    ]),
    "woolly_bugger": fly({"o": "pine2", "O": "pine1", "p": "pine3", "q": "pine0", "n": "night0", "N": "night1"}, [
        "...p.pp.p...",
        "..pOoOoOop..",
        "..qOoOoOOqNN",
        "..qOoOoOOqnn",
        "..NOoOoOqnnn",
        "...qOoOqq...",
    ]),
    "royal_wulff": fly({"W": "granite5", "w": "granite4", "v": "granite3", "r": "accent2", "e": "amber0", "p": "pine2", "P": "pine1", "b": "bark3", "B": "bark2"}, [
        "..WW...WW...",
        "..WWw.wWWw..",
        "...Ww.wWw...",
        "...bbbbbb...",
        "..ppPrrPPpbB",
        "..pPPrrePPBB",
    ]),
    "fly_rod": spec({"T": "tan3", "t": "tan2", "b": "tan1", "G": "bark3", "g": "bark2", "d": "bark1", "r": "accent2"}, [
        "..........Tt",
        ".........Tt.",
        "........Tt..",
        ".......Tt...",
        "......Tt....",
        ".....Tt.....",
        "....GGg.....",
        "...GGgd.....",
        "..GGgdhhh...",
        ".GGgdhlmhs.r",
        "GGdd.hhhhs..",
        "......hsss..",
    ]),
    "skis": spec({"T": "merced3", "t": "merced2", "b": "merced1", "a": "accent2"}, [
        "..........TT",
        ".........TT.",
        "...lmm..TTt.",
        "...hhs.TTt..",
        "TTTTTTTTtt..",
        "ttttttttt...",
        "..........TT",
        ".........TT.",
        "...lmm..TTt.",
        "...hhs.TTt..",
        "TTTTTTTTtt..",
        "ttttttttt...",
    ]),
    "rusty_piton": spec({"r": "amber1", "R": "amber0"}, [
        ".......hhh..",
        "......lmmhH.",
        "......lmkhH.",
        "......lmkhH.",
        ".......hhH..",
        ".....lmhrs..",
        "....lmhhss..",
        "...lmrhss...",
        "..lmhhRss...",
        ".lmhhss.....",
        "lmhrss......",
        "hss.........",
    ]),
    "lost_headlamp": spec({"b": "merced2", "B": "merced1", "d": "merced0", "y": "amber3", "Y": "amber2", "u": "amber1", "w": "accent3"}, [
        "...lmmmmH...",
        "bbbhhhhhhBbb",
        "bBBhhhhhhBBd",
        "ddBhwyyyhBdd",
        "...hyyyyhs..",
        "...hyYYYhs..",
        "...hYYYuhs..",
        "...sssssss..",
    ]),
    "glacier_glasses": spec({"o": "bark3", "B": "bark2", "e": "bark1", "g": "granite1", "G": "granite0", "w": "granite4"}, [
        "..gg....gg..",
        "ogwggBBgwggo",
        "oggggBBggggo",
        "BgGGg..gGGgB",
        "e.GG....GG.e",
    ]),
    "snow_thermometer": spec({"c": "accent3", "w": "granite5", "g": "granite4", "r": "accent2", "R": "amber0", "y": "amber2", "t": "granite2"}, [
        "....cwg.....",
        "....cwg.....",
        "....crg.tt..",
        "....crg.....",
        "....crg.tt..",
        "....crg.....",
        "....crg.tt..",
        "....crg.....",
        "....crg.tt..",
        "...yrrrg....",
        "...rrrrR....",
        "....RRR.....",
    ]),
    "eagle_peak_nut_tool": nut,
    "railroad_spike": spec({"r": "amber0", "R": "amber1", "o": "granite4", "d": "granite2"}, [
        "llllll......",
        "lhhhhH......",
        "lhrhhHooooo.",
        "lhhhhhhhhrrd",
        "lhhHhhhhsssd",
        "lhhhhHsssss.",
        "sssssss.....",
    ]),
    "lost_sunglasses": spec({"b": "merced1", "m": "merced2", "g": "merced3"}, [
        "kk........kk",
        "kkkkkkkkkkkk",
        "kggmmkkggmmk",
        "kmmbbkkmmbbk",
        "kmbbbkkmbbbk",
        ".kbbbk.kbbbk",
        "..kkk....kk.",
    ]),
    "mule_shoe": spec({"r": "amber0"}, [
        "...lhhhhH...",
        "..lhhhhhhH..",
        ".lhhhhhhhhH.",
        "lhhhhhhhhhhH",
        "lhhh....hhHH",
        "lkh......hkH",
        "lhh......hhH",
        "lkh......hkH",
        "lhh......hhH",
        "lkh......hkH",
        "sss......sss",
    ]),
    "travel_slackline": coil,
    # a High Sierra Camp sack lunch: a brown paper bag, its top rolled
    # over, the guest's name in marker
    "sack_lunch": spec({"t": "tan3", "u": "tan2", "v": "tan1", "w": "tan0", "i": "granite1"}, [
        "............",
        "....t.tt.u..",
        "...tuuuuuvv.",
        "...vvwvvwvw.",
        "..tttttttuv.",
        "..tuuuuuuuv.",
        "..tuiiiiuuv.",
        "..tuuuuuuuv.",
        "..tuuiiiuuv.",
        "..tuuuuuuuv.",
        "..tuuuuuuuv.",
        "..vvvvvvvvw.",
    ]),
    # Tie Sing's kitchen (TieSingKitchen): the Chief's letter with a tin of
    # baking powder for the survey camp at Ostrander Lake
    "survey_letter": spec({"w": "granite5", "g": "granite4", "s": "granite3", "i": "granite1", "r": "accent2", "t": "merced3", "T": "merced2", "d": "merced1"}, [
        "............",
        ".wwwwwwwwg..",
        ".wgiiiiigs..",
        ".wgggggggs..",
        ".wgiiigggs..",
        ".wggrrgggs..",
        ".sssrrssss..",
        "......tttT..",
        "......tTTd..",
        "......tTTd..",
        "......tTTd..",
        "......dddd..",
    ]),
    # lunch for the plane table: rolls and a pudding tied up in white linen
    "survey_lunch": spec({"w": "granite5", "g": "granite4", "s": "granite3", "k": "tan1", "b": "bark2"}, [
        "............",
        ".....kk.....",
        "....k..k....",
        ".....kk.....",
        "...wwkkgg...",
        "..wwgwwggs..",
        ".wwgwwwggss.",
        ".wgwwwwggss.",
        ".wwwwwgggss.",
        ".wwwwggggss.",
        "..sssssssss.",
        "............",
    ]),
    # a steamed plum pudding: a dark dome of dried fruit, a pale glaze on top
    "plum_pudding": spec({"a": "amber2", "A": "amber3", "b": "bark3", "B": "bark2", "d": "bark1", "D": "bark0", "f": "accent2", "w": "granite5", "g": "granite4"}, [
        "............",
        "....AAa.....",
        "...AbbBa....",
        "..bbfbBBB...",
        "..bBBBfBd...",
        ".bbBfBBBdd..",
        ".bBBBBfBdd..",
        ".BBfBBBddd..",
        ".BBBBBdddD..",
        "wwwwwwwwwwg.",
        ".ggggggggg..",
        "............",
    ]),
    # an apple pie in a tin plate, the crust slashed for steam
    "camp_apple_pie": spec({"c": "amber3", "C": "amber2", "u": "amber1", "s": "bark2", "t": "granite4", "T": "granite3", "d": "granite2"}, [
        "............",
        "............",
        "............",
        "...cccccC...",
        "..cccCcccC..",
        ".ccsccCsccC.",
        ".cccCccccCu.",
        ".cCccscCCuu.",
        ".tCCCCCuuuT.",
        ".ttttttTTTd.",
        "..TTTTTTdd..",
        "............",
    ]),
    # two sourdough rolls from the survey kitchen
    "survey_rolls": spec({"c": "amber3", "C": "amber2", "u": "amber1", "U": "amber0", "s": "tan3"}, [
        "............",
        "............",
        "......ccC...",
        ".....cscCC..",
        "..ccCcCCuu..",
        ".csCCCuuuU..",
        ".cCCCuUuuU..",
        ".CCuuUUUU...",
        "..uuUUU.....",
        "............",
        "............",
        "............",
    ]),
}
