"""Wearables and a few kit pieces redrawn by hand: binoculars, bear canister,
haul bag, knit caps, scarf, bandana, wild mint."""
from masters._px import Canvas


def _g(rows, legend):
    c = Canvas(max(len(r) for r in rows), len(rows))
    c.grid(0, 0, rows, legend)
    return c.done()


def binoculars():
    return _g([
        ".lmm....lmm.",
        ".ddd....ddd.",
        "lmmmd..lmmmd",
        "lmmmdmmlmmmd",
        "lmmmdmmdmmmd",
        "lmmmd..lmmmd",
        "lmmmd..lmmmd",
        "ymmmo..ymmmo",
        "yoooo..yoooo",
        "oglvo..oglvo",
        "ooooo..ooooo",
    ], {"l": "granite3", "m": "granite2", "d": "granite1", "y": "oak2",
        "o": "oak0", "g": "merced5", "v": "merced1"})


def bear_canister():
    return _g([
        ".dddddddddd.",
        "dlllmmmmmmdd",
        "dmmmmmmmmmdd",
        ".dddddddddd.",
        ".lmmmmmmmmd.",
        ".lmmbmmbmmd.",
        ".lmmbbbbmmd.",
        ".lmmbmmbmmd.",
        ".lmmbbbbmmd.",
        ".lmmmbbmmmd.",
        ".lmmmmmmmdd.",
        "..dddddddd..",
    ], {"l": "granite2", "m": "granite1", "d": "granite0", "b": "granite4"})


def haul_bag():
    return _g([
        "....gggg....",
        "....g..g....",
        "..hhghhghh..",
        "..lhghhghd..",
        "..ddgddgdd..",
        "..lagdagdd..",
        "..lagdagdd..",
        "..lagdagdd..",
        "..lagdagdd..",
        "..lagdagdd..",
        "..laaaaaad..",
        "...dddddd...",
    ], {"l": "amber3", "a": "amber2", "d": "amber1", "h": "amber3",
        "g": "granite2"})


def knit(rows, legend):
    return lambda: _g(rows, legend)


TASSEL_ROWS = [
    "....tTtt....",
    "...tttttt...",
    "...t.tt.t...",
    "....lmmmm...",
    "..llmmmmmm..",
    ".lmmsmmsmmd.",
    ".lmmsmmsmmd.",
    "lckckckckckk",
    "lckckckckckk",
    "lckckckckckk",
]


def tassel(**lg):
    return lambda: _g(TASSEL_ROWS, lg)


def sparkle(base):
    def paint():
        a = base()
        c = Canvas(12, 12)
        c.a[:a.shape[0], :a.shape[1]] = a
        for x, y in ((10, 0), (10, 1), (10, 3), (10, 4), (9, 2), (11, 2)):
            c.px(x, y, "merced5")
        c.px(10, 2, "accent3")
        return c.done()
    return paint


POM_ROWS = [
    "....WWww....",
    "...WWwwww...",
    "...wwwwwd...",
    "....wwdd....",
    "....lmmm....",
    "..llmmmmmm..",
    ".lmmsmmsmmd.",
    ".lmmsmmsmmd.",
    "lckckckckckk",
    "lckckckckckk",
    "lckckckckckk",
]

BEANIE_ROWS = [
    "....lllm....",
    "..lllmmmmm..",
    ".llmmmmmmmd.",
    ".lmmsmmsmmd.",
    ".lmmsmmsmmd.",
    ".lmsmmsmmmd.",
    ".lmsmmsmmmd.",
    "lckckckckckk",
    "lckckckckckk",
    "lckckckckckk",
]

NORDIC_ROWS = [
    "....WWww....",
    "...WWwwww...",
    "...wwwwwd...",
    "....wwdd....",
    "....lmmm....",
    "..llmmmmmm..",
    ".lmmmmmmmmd.",
    ".lsssssssdd.",
    ".lwmwmwmwmd.",
    ".lsssssssdd.",
    "lckckckckckk",
    "lckckckckckk",
]


def bandana():
    return _g([
        "kkkkkkkkkkkk",
        "lllllllllllk",
        "lmmwmmmmwmmd",
        ".lmmmmmwmmd.",
        ".lmwmmmmmmd.",
        "..lmmmmwmd..",
        "...lmwmmd...",
        "....lmmd....",
        ".....mdd....",
        "......d.....",
    ], {"k": "merced1", "l": "merced3", "m": "merced2", "d": "merced1", "w": "accent3"})


def scarf():
    return _g([
        "..llpppppp..",
        ".lpppppppppd",
        "lpp......ppd",
        "lp........pd",
        "lpp......ppd",
        ".lpppppppppd",
        "...plp.ppd..",
        "...plp.ppd..",
        "...ppp.ppd..",
        "...p.p.p.d..",
        "...p.p.p.d..",
    ], {"p": "accent0", "l": "accent1", "d": "night1"})


LEAF = [
    "..l..",
    ".lvm.",
    "mvvvm",
    ".mvm.",
    "mvvvm",
]


def mint():
    c = Canvas(12, 12)
    cols = {"l": "meadow2", "m": "meadow1", "v": "meadow0"}
    def leaf(x, y, rows=5):
        c.grid(x, y, LEAF[:rows], cols)
    c.vline(6, 4, 11, "pine2")
    c.hline(2, 6, 9, "pine2")
    c.hline(6, 9, 10, "pine2")
    leaf(4, 0, 4)
    leaf(0, 4)
    leaf(7, 5)
    c.px(6, 4, "pine2")
    return c.done()


def mk(rows, **lg):
    return lambda: _g(rows, lg)


TASSEL = dict(m="oak2", l="oak3", d="oak1", c="accent2", k="bark1", t="accent2", T="amber0", s="oak1")
GOLD = dict(m="oak3", l="amber3", d="oak2", c="oak2", k="oak1", t="amber1", T="amber2", s="oak2")

MASTERS = {
    "binoculars": binoculars,
    "bear_canister": bear_canister,
    "haul_bag": haul_bag,
    "tassel_cap": mk(TASSEL_ROWS, **TASSEL),
    "golden_tassel_cap": sparkle(mk(TASSEL_ROWS, **GOLD)),
    "yerba_buena": mint,
    "summer_bandana": bandana,
    "wool_scarf": scarf,
    "wool_beanie": mk(BEANIE_ROWS, m="granite2", l="granite3", d="granite1", s="granite1", c="granite2", k="granite1"),
    "pom_toboggan": mk(POM_ROWS, m="accent2", l="amber0", d="bark1", s="bark1", c="accent2", k="bark1",
                       w="granite5", W="accent3"),
    "nordic_toboggan": mk(NORDIC_ROWS, m="merced1", l="merced2", d="merced0", s="merced0", c="merced1", k="merced0",
                          w="accent3", W="accent3"),
}
STAND = {"bear_canister", "haul_bag"}
