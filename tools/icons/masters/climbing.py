"""Climbing gear: shoes, crampons, axes, ledges, harnesses, ropes (16-px masters)."""
import math

from masters._px import Canvas

MASTERS = {}
STAND = set()


def _sub(rows, legend):
    return {"legend": legend, "rows": rows}


# ---------------------------------------------------------------- shoes
# side view, toe to the right: dark rubber sole, a rubber rand wrapping the
# pointed toe, a coloured upper, a dark ankle opening at the top back, a heel
SHOE = [
    "LLLLLL......",
    "LkkkkBS.....",
    "LBBBBBBBS...",
    "LBBBBBBBBRS.",
    "DBBBBBBBBRRR",
    "DSBBBBBBSRRR",
    "NNNNNNNNNNNN",
    "KKKKKKKKKKK.",
]


def _shoe_grid(L, B, S, D, extra=""):
    rows = [list(r) for r in SHOE]
    if extra == "laces":
        for x, y in ((5, 2), (6, 3), (4, 3), (7, 4), (5, 4)):
            rows[y][x] = "C"
    elif extra == "velcro":
        for y in (2, 3, 4):
            rows[y][4] = "C"
            rows[y][5] = "C"
        for y in (3, 4, 5):
            rows[y][7] = "C"
    rows = ["".join(r) for r in rows]
    return rows


def _legend(L, B, S, D, C):
    return {"L": L, "B": B, "S": S, "D": D, "C": C, "k": "night1", "R": "granite1",
            "N": "granite2", "K": "night1"}


def _shoe(L, B, S, D, C, extra=""):
    return _sub(_shoe_grid(L, B, S, D, extra), _legend(L, B, S, D, C))


MASTERS["green_slippers"] = _shoe("meadow2", "meadow0", "pine2", "pine1", "meadow3")
MASTERS["blue_lace_ups"] = _shoe("merced3", "merced2", "merced1", "merced0", "merced5", "laces")
MASTERS["purple_velcros"] = _shoe("accent1", "accent0", "night1", "night0", "accent3", "velcro")


def golden():
    c = Canvas(12, 12)
    c.grid(0, 4, _shoe_grid("oak3", "oak2", "oak1", "oak0"), _legend("oak3", "oak2", "oak1", "oak0", "accent3"))
    # tiny sparkle
    c.px(10, 0, "accent3")
    c.px(10, 1, "oak3")
    c.px(9, 1, "oak3")
    c.px(11, 1, "oak3")
    c.px(10, 2, "oak3")
    return c.done()


MASTERS["golden_slippers"] = golden
STAND |= {"green_slippers", "blue_lace_ups", "purple_velcros", "golden_slippers"}

def _approach():
    c = Canvas(12, 12)
    back = [
        ".DDDD....",
        "DLLCBD...",
        "DLCBBBDD.",
        "DLBCBBBSD",
        "NNNNNNNNN",
        "nnnnnnnnn",
    ]
    front = [
        ".DDDD....",
        "DLCLCD...",
        "DLCBCBDD.",
        "DLBCBBBSD",
        "DLBBBSSSD",
        "NNNNNNNNN",
        "nnnnnnnnn",
    ]
    lg = {"L": "tan2", "B": "tan1", "S": "tan0", "D": "tan0", "C": "tan3",
          "N": "granite4", "n": "granite3"}
    c.grid(0, 0, back, lg)
    c.grid(3, 3, front, lg)
    return c.done()


MASTERS["approach_shoes"] = _approach
STAND.add("approach_shoes")

MASTERS["climbing_shoes"] = _sub([
    ".DDDDD......",
    "DLLBBBD.....",
    "DLBBBBBDD...",
    "DBBBBBBBBDD.",
    "GGGGGGGGGGGD",
    "....DDDDD...",
    "...DLLBBBD..",
    "...DLBBBBBDD",
    "...DBBBBBBBD",
    "...GGGGGGGGG",
], {"L": "amber2", "B": "amber1", "D": "amber0", "G": "granite4"})
STAND.add("climbing_shoes")

# ---------------------------------------------------------------- hardware
MASTERS["crampons"] = _sub([
    ".DDDD..DDDD.",
    ".LBBS..LBBS.",
    "sLBBSssLBBSs",
    ".LDDS..LDDS.",
    "sLBBSssLBBSs",
    ".LBBS..LBBS.",
    "sLBBSssLBBSs",
    ".LDDS..LDDS.",
    "sLBBSssLBBSs",
    ".LBBS..LBBS.",
    "..s.s..s.s..",
], {"L": "granite4", "B": "granite3", "S": "granite2", "D": "granite1", "s": "granite5"})

def _ice_axe():
    c = Canvas(12, 12)
    # head: pick curving down on the left, adze on the right
    c.hline(2, 9, 0, "granite4")
    c.hline(1, 10, 1, "granite3")
    c.hline(0, 3, 2, "granite3")
    c.px(0, 3, "granite3")
    c.px(0, 4, "granite2")
    c.hline(4, 10, 2, "granite2")
    c.px(10, 2, "granite3")
    # a 2-px shaft down to the right, with a spike
    for y in range(2, 11):
        x = 3 + (y - 2) * 7 // 8
        c.px(x, y, "tan2")
        c.px(x + 1, y, "tan1")
    c.px(9, 10, "granite4")
    c.px(10, 10, "granite3")
    c.px(10, 11, "granite5")
    c.px(11, 11, "granite3")
    return c.done()


MASTERS["ice_axe"] = _ice_axe

MASTERS["portaledge"] = _sub([
    ".....aa.....",
    "....a..a....",
    "...A....A...",
    "..A......A..",
    ".A........A.",
    "FFFFFFFFFFFF",
    "FLLLLLLLLLSF",
    "FBBBBBBBBBSF",
    "FFFFFFFFFFFF",
    ".F........F.",
], {"a": "granite4", "A": "amber1", "F": "granite2", "L": "tan2", "B": "tan1", "S": "tan0"})

MASTERS["ascenders"] = _sub([
    ".LLLS..LLLS.",
    "LBDDBSLBDDBS",
    "LBDDBSLBDDBS",
    "LBDDBSLBDDBS",
    "LBBBBSLBBBBS",
    "DDDDDDDDDDDD",
    ".ALLB..ALLB.",
    "AALBBS.AALBB",
    "AAABBS.AAABB",
    ".AABBS..AABB",
    "..DDDD...DDD",
][0:6] + [
    ".aaaa..aaaa.",
    "aAAAAsaAAAAs",
    "aAAAAsaAAAAs",
    "aAAAAsaAAAAs",
    ".dddd..dddd.",
], {"L": "granite4", "B": "granite3", "S": "granite2", "D": "granite1",
    "a": "amber2", "A": "amber1", "s": "amber0", "d": "amber0"})

def _aiders():
    c = Canvas(12, 12)
    # a small carabiner at the top, two webbing ladders hanging from it
    for x in range(3, 9):
        c.px(x, 0, "granite4")
        c.px(x, 2, "granite2")
    c.px(2, 1, "granite4")
    c.px(3, 1, "granite4")
    c.px(8, 1, "granite2")
    c.px(9, 1, "granite2")
    for x0 in (0, 7):
        for y in range(3, 12):
            c.px(x0, y, "amber2")
            c.px(x0 + 4, y, "amber0")
        for y in (4, 7, 10):
            c.hline(x0 + 1, x0 + 3, y, "amber1")
            c.px(x0, y, "amber1")
            c.px(x0 + 4, y, "amber0")
    return c.done()


MASTERS["aiders"] = _aiders

def _quickdraw():
    c = Canvas(12, 12)
    biner = [
        ".LLLLLL.",
        "LLL..SSS",
        "LL....SS",
        "LL....SS",
        ".LSSSSS.",
    ]
    lg = {"L": "granite4", "S": "granite2"}
    c.grid(2, 0, biner, lg)
    c.grid(2, 7, biner, lg)
    # the dogbone sling between them, looping through both
    for y in range(3, 9):
        c.px(4, y, "merced3")
        c.px(5, y, "merced2")
        c.px(6, y, "merced1")
    return c.done()


MASTERS["quickdraw"] = _quickdraw

MASTERS["belay_device"] = _sub([
    "..LLLLL.....",
    ".L.....S....",
    "L...rr..S...",
    "L...rr..S...",
    ".LLLLLLLLLL.",
    "LBBBBBBBBBBS",
    "LBDDDBBDDDBS",
    "LBDDDBBDDDBS",
    "LBDDDBBDDDBS",
    "LBBBBBBBBBBS",
    ".SSSSSSSSSS.",
], {"L": "granite4", "B": "granite3", "S": "granite2", "D": "granite0", "r": "accent2"})

# ---------------------------------------------------------------- harnesses
def _harness(L, B, S, D, K, padded=False):
    # seen from the front and a little above: the waist belt as an open
    # loop, the belay loop, and the two leg loops
    belt = [
        "..LLLLLLLL..",
        ".LBBBBBBBBS.",
        "LBDDDDDDDDBS" if padded else "LB........BS",
        "LB........BS",
        ".SBBKKBBBBS.",
    ]
    if padded:
        belt[2] = "LBBBBBBBBBBS"
        belt[3] = "LD........DS"
    rows = belt + [
        "..SSSLSSSS..",
        ".LLL.LS.LLL.",
        "LBBBSLSLBBBS",
        "LB.BS..LB.BS",
        "LB.BS..LB.BS",
        "LBBBS..LBBBS",
        ".SSS....SSS.",
    ]
    return _sub(rows, {"L": L, "B": B, "S": S, "D": D, "K": K})


MASTERS["harness"] = _harness("granite3", "granite2", "granite1", "granite0", "amber1")
MASTERS["alpine_harness"] = _harness("amber2", "amber1", "amber0", "bark1", "granite4")
MASTERS["sport_harness"] = _harness("accent3", "accent1", "accent2", "accent0", "granite4")
MASTERS["big_wall_harness"] = _harness("merced3", "merced2", "merced1", "merced0", "amber2", padded=True)



# ---------------------------------------------------------------- ropes
def _coil(L, B, S, D, tail=True):
    def paint():
        c = Canvas(12, 12)
        cx = cy = 5.5
        for y in range(12):
            for x in range(12):
                d = math.hypot(x - cx, y - cy)
                if d > 5.9 or d < 1.7:
                    continue
                band = int(d - 1.7)
                tone = B if band % 2 == 0 else S
                if band % 2 == 0 and (x + y) < 10 and (x < cx or y < cy) and d > 4.0:
                    tone = L
                if d > 5.0 and (x + y) > 12:
                    tone = D if band % 2 else S
                c.px(x, y, tone)
        if tail:
            for i, x in enumerate(range(8, 12)):
                c.px(x, 8 + i // 2 + 1 if x < 11 else 11, B)
        return c.done()
    return paint


MASTERS["rope"] = _coil("tan3", "tan2", "tan1", "tan0")
MASTERS["rope_70"] = _coil("merced3", "merced2", "merced1", "merced0")
