"""Soft goods the finish pass flattened: the down puffies (quilted baffles),
the flannel shirt (plaid), the paper corsage (flowers on a ribbon) and the
swami belt (a coil of webbing tied with a water knot)."""
from masters._px import Canvas

RED = {"L": "amber1", "B": "accent2", "S": "amber0", "D": "amber0", "z": "granite4", "w": "accent3", "t": "bark1"}

# a down jacket: collar with a V notch, quilted baffles (lit top, red, seam),
# a granite zip, two sleeves hanging at the sides below the body hem
PUFFY = [
    "..LL...LS..",
    "..LLL.LLS..",
    "LLLLLzLLSSS",
    "BB.LLzLL.BS",
    "SS.BBzBS.SS",
    "LL.SSzSS.LS",
    "BB.LLzLL.BS",
    "SS.BBzBS.SS",
    "LL.SSzSS.LS",
    "BB.LLzLL.BS",
    "SS.BBzBS.SS",
    "SS.SSzSS.SS",
]
PUFFY = [r.ljust(12, ".") for r in PUFFY]

TORN = list(PUFFY)
TORN[5] = "LL.SwwSS.LS."
TORN[6] = "BB.wwwLL.BS."
TORN[7] = "SS.BwtBS.SS."


def _grid(rows, legend):
    def paint():
        c = Canvas(12, 12)
        c.grid(0, 0, rows, legend)
        return c.done()
    return paint


def flannel():
    c = Canvas(12, 12)
    shape = [
        "..LL....LL..",
        ".LLLvvvvLSS.",
        "LLBBBvvBBBSS",
        "LBBBBBBBBBBS",
        "LBBSBBBBSBBS",
        "LBBSBBBBSBBS",
        "LBBSBBBBSBBS",
        "SSSSBBBBSSSS",
        "...SBBBBS...",
        "...SBBBBS...",
        "...SBBBBS...",
        "...SSSSSS...",
    ]
    tone = {"L": "accent2", "B": "accent2", "S": "accent2", "v": "bark1"}
    c.grid(0, 0, shape, tone)
    for y, row in enumerate(shape):
        for x, ch in enumerate(row):
            if ch in "BLS":
                vert = x % 4 == 1
                hor = y % 4 == 2
                if vert:
                    c.px(x, y, "bark1")
                elif hor:
                    c.px(x, y, "amber0")
    for y in (4, 6, 8):
        c.px(6, y, "accent3")
    return c.done()


def corsage():
    c = Canvas(12, 12)

    def flower(x, y, light, base, dark, centre):
        c.grid(x, y, [".lb.", "lbbd", "bbdd", ".dd."], {"l": light, "b": base, "d": dark})
        c.px(x + 1, y + 1, centre)
        c.px(x + 2, y + 1, centre)

    # leaves behind
    c.grid(0, 5, ["mm..........", ".mpp....ppm.", "..pp....pp.."], {"m": "meadow2", "p": "pine3"})
    flower(0, 1, "accent3", "accent1", "accent0", "oak3")
    flower(7, 0, "accent3", "granite5", "granite4", "oak2")
    flower(4, 3, "oak3", "oak2", "oak1", "amber1")
    # the red ribbon band with white dots
    c.rect(1, 8, 10, 3, "accent2")
    c.hline(1, 10, 8, "amber1")
    c.hline(1, 10, 10, "amber0")
    for x in (2, 5, 8):
        c.px(x, 9, "accent3")
    return c.done()


SWAMI = [
    "...LLLLLL...",
    ".LLBBBBBBSS.",
    "LLBS....LBSS",
    "LBS......LBS",
    "LBS......LBS",
    "SBBL....SBBS",
    ".SSBBKKBBSS.",
    "...SSKKSS...",
    ".....LS.....",
    ".....LS.....",
]

MASTERS = {
    "puffy_jacket": _grid(PUFFY, RED),
    "torn_puffy": _grid(TORN, RED),
    "flannel_shirt": flannel,
    "paper_corsage": corsage,
    "swami_belt": _grid(SWAMI, {"L": "amber1", "B": "accent2", "S": "amber0", "K": "amber2"}),
}
