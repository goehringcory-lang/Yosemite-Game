"""What makes each High Sierra Camp its own place: the door's colour, what
runs round the foot of the canvas and how the eave is finished. Drawn at
full size on fine.py's canvas (install() has run by the time these paint).

  may_lake     lake blue: a wave band and a scalloped valance
  vogelsang    highest and windiest: a dry-stone wall and guy ropes
  glen_aulin   river cobbles and a green laced hem
  sunrise      dawn colours: a striped band and a row of pennants
  merced_lake  in the forest: a board wainscot and a cedar eave board
"""
from __future__ import annotations

import kit as T

DOORS = {"may_lake": "navy", "vogelsang": "crimson", "glen_aulin": "green", "sunrise": "gold",
         "merced_lake": "cedar"}
PREFIXES = {"may_lake/": "may_lake", "vogelsang/": "vogelsang", "tuolumne/glen_aulin_": "glen_aulin",
            "tuolumne/sunrise_": "sunrise", "merced_lake/": "merced_lake"}


def assign(specs: dict) -> None:
    """Give each camp's tents and halls their camp and its door colour."""
    for name, s in specs.items():
        for prefix, camp in PREFIXES.items():
            if name.startswith(prefix):
                s["camp"] = camp
                s["door"] = DOORS[camp]


def skirt(cv, camp: str | None, x: int, base: int, w: int, seed: int) -> None:
    """The foot of the wall. `x`, `w` and `base` (the floor's top row) are cells."""
    X, B, W = x * 2, base * 2, w * 2
    if camp == "may_lake":
        cv.R(X, B - 8, W, 5, ("navy", 2))
        cv.H_(X, B - 9, W, ("navy", 1))
        cv.H_(X, B - 3, W, ("navy", 1))
        for i in range(W):                          # one line of small waves
            cv.P(X + i, B - 7 + (0, 0, 1, 2, 2, 1)[i % 6], ("navy", 4))
    elif camp == "vogelsang":
        T.stones(cv, x, base - 5, w, 5, seed + 11)
        cv.H_(X, B - 12, W, T.INK)
        cv.H_(X, B - 11, W, ("stone", 5))           # its capstones
        for i in range(X + 7, X + W - 3, 11):
            cv.V_(i, B - 11, 2, ("stone", 2))
    elif camp == "glen_aulin":
        cv.R(X, B - 10, W, 10, ("stone", 1))
        i, n = X, 0
        while i < X + W:                            # round river stones
            sw = min(6 + int(T.h2(n, 3, seed) * 4), X + W - i)
            tall = 8 + int(T.h2(n, 5, seed) * 2)
            tone = 2 + int(T.h2(n, 7, seed) * 3)
            if sw > 3:
                cv.R(i + 1, B - tall, sw - 2, tall, ("stone", tone))
                cv.V_(i, B - tall + 1, tall - 1, ("stone", tone))
                cv.V_(i + sw - 1, B - tall + 2, tall - 2, ("stone", tone - 1))
                cv.H_(i + 2, B - tall, max(1, sw - 5), ("stone", min(5, tone + 1)))
                cv.H_(i + 1, B - 1, sw - 2, ("stone", tone - 1))
            i, n = i + sw, n + 1
    elif camp == "sunrise":
        for dy, c in ((11, ("rose", 1)), (10, ("rose", 0)), (7, ("gold", 2)), (6, ("gold", 2)), (5, ("gold", 1))):
            cv.H_(X, B - dy, W, c)
    elif camp == "merced_lake":
        T.boards(cv, x, base - 5, w, 5, "wood", seed)
        cv.H_(X, B - 12, W, T.INK)
        cv.H_(X, B - 11, W, ("honey", 4))
        cv.H_(X, B - 10, W, ("honey", 2))


def eave(cv, camp: str | None, x0: int, x1: int, eave_cell: int) -> None:
    """The finish along the roof's lower edge. All arguments are cells."""
    X0, X1, y = x0 * 2, x1 * 2 + 1, eave_cell * 2
    span = range(X0, X1 + 1)
    if camp == "may_lake":
        for x in span:
            deep = (1, 3, 4, 4, 3, 1, 0, 0)[(x - X0) % 8]
            cv.V_(x, y - 2, 3, ("navy", 2))
            cv.P(x, y - 2, ("navy", 4))
            cv.V_(x, y + 1, deep, ("navy", 2))
            cv.P(x, y + 1 + deep, T.INK)
    elif camp == "sunrise":
        for x in span:
            k = (x - X0) % 10
            deep = max(0, 5 - abs(k - 4))
            colour = ("crimson", 3) if ((x - X0) // 10) % 2 == 0 else ("gold", 2)
            cv.H_(x, y - 1, 1, ("bark", 2))
            cv.V_(x, y, deep, colour)
            cv.P(x, y + deep, T.INK)
    elif camp == "glen_aulin":
        cv.R(X0, y - 2, X1 - X0 + 1, 4, ("green", 2))
        cv.H_(X0, y - 2, X1 - X0 + 1, ("green", 4))
        cv.H_(X0, y + 1, X1 - X0 + 1, ("green", 1))
        cv.H_(X0, y + 2, X1 - X0 + 1, T.INK)
        for x in range(X0 + 4, X1 - 2, 6):
            cv.P(x, y - 1, ("cream", 4))
            cv.P(x + 1, y, ("cream", 4))
    elif camp == "merced_lake":
        cv.R(X0, y - 2, X1 - X0 + 1, 5, ("cedar", 2))
        cv.H_(X0, y - 2, X1 - X0 + 1, ("cedar", 4))
        cv.H_(X0, y + 2, X1 - X0 + 1, ("cedar", 1))
        cv.H_(X0, y + 3, X1 - X0 + 1, T.INK)
        for x in range(X0 + 3, X1 - 1, 9):
            cv.P(x, y, ("gold", 2))


def ropes(cv, camp: str | None, x0: int, x1: int, eave_cell: int, ground: int) -> None:
    """Vogelsang's guy ropes, from the eave's corners down to their rocks."""
    if camp != "vogelsang":
        return
    y0, y1 = eave_cell * 2 + 2, ground * 2 - 3
    for top, foot in ((x0 * 2 + 5, x0 * 2), (x1 * 2 - 4, x1 * 2 + 1)):
        for y in range(y0, y1):
            x = round(top + (foot - top) * (y - y0) / max(1, y1 - y0))
            cv.P(x, y, ("honey", 4))
            cv.P(x + (1 if foot < top else -1), y, T.INK)
        left = min(max(foot - 3, x0 * 2), x1 * 2 - 5)
        cv.R(left, y1, 7, 5, T.INK)
        cv.R(left + 1, y1 + 1, 5, 3, ("stone", 3))
        cv.H_(left + 2, y1 + 1, 3, ("stone", 5))
