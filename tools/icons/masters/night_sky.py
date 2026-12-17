"""The night sky line (Dara Whitlow's quests): the red headlamp filter, the
sky quality meter, the planisphere and the green laser pointer. Hand-drawn
in a 12x12 box, light from upper left."""


def spec(legend, rows):
    return {"legend": legend, "rows": rows}


MASTERS = {
    # a round red lens in a black rubber rim, with its clip tab
    "red_lens": spec({"k": "granite0", "g": "granite1", "R": "amber0", "r": "accent2", "h": "amber2", "w": "accent3"}, [
        ".....gg.....",
        ".....kk.....",
        "...kkkkkk...",
        "..kRrrrrRk..",
        ".kRrhwrrrRk.",
        ".kRrhrrrrRk.",
        ".kRrrrrrrRk.",
        ".kRrrrrrrRk.",
        ".kRRrrrrRRk.",
        "..kRRRRRRk..",
        "...kkkkkk...",
    ]),
    # a black box with a lens on top and a red readout
    "sky_quality_meter": spec({"k": "granite0", "g": "granite1", "m": "granite2", "l": "merced3", "L": "merced5",
                               "n": "night0", "r": "accent2", "b": "granite3"}, [
        "....mLl.....",
        "....mlm.....",
        "..gggggggk..",
        "..gkkkkkgk..",
        "..gknrnrgk..",
        "..gkrnrngk..",
        "..gkkkkkgk..",
        "..gggggggk..",
        "..ggbbgggk..",
        "..ggbbgggk..",
        "..gggggggk..",
        "..kkkkkkkk..",
    ]),
    # a round star wheel in a card holder, stars in the window
    "star_chart": spec({"c": "tan3", "C": "tan2", "d": "tan1", "n": "night1", "N": "night0", "s": "granite5", "y": "oak3", "r": "accent2"}, [
        ".....rr.....",
        "cccccccccccd",
        "cccnnnnnccCd",
        "ccnnsnnnnccd",
        "cnnnnnnsnncd",
        "cnsnnynnnncd",
        "cnnnnnnnsncd",
        "cnnnsnnnnncd",
        "ccnnnnnsnccd",
        "cccnnnnnccCd",
        "dddddddddddd",
    ]),
    # a slim pointer aimed up and right, its beam leaving the tip
    "green_laser": spec({"k": "granite0", "g": "granite2", "h": "granite3", "b": "meadow3", "B": "meadow1", "p": "meadow2"}, [
        "...........b",
        "..........bp",
        ".........bp.",
        "........bB..",
        ".......pB...",
        "......hk....",
        ".....hgk....",
        "....hgk.....",
        "...hbk......",
        "..hgk.......",
        ".hgk........",
        "hkk.........",
    ]),
}
