"""Yard things in the same hand as the buildings: name boards, corrals,
sheds and outhouses, the Wawona covered bridge, Camp Curry's amphitheater,
the geology hut and the old railroad caboose.

Each painter takes the art-grid size, its spec and a seed, like special.py."""
from __future__ import annotations

import kit as T
import tents


# ------------------------------------------------------------- name boards
def board(w: int, h: int, s: dict, seed: int) -> T.Canvas:
    """A name board on posts. `lines` are (text, colour); y0 to y1 its rows."""
    cv = T.Canvas(w, h)
    ground = h - 2 - s.get("drop", 0)
    x0, x1, y0, y1 = s.get("x0", 1), s.get("x1", w - 2), s["y0"], s["y1"]
    ramp = s.get("ramp", "bark")
    foot = s.get("foot")                        # what the posts stand in
    fh = {"wall": 6, "blocks": 5}.get(foot, 0)
    for px in s.get("posts", []):
        cv.rect(px - 2, s.get("post_top", y0 - 3), 5, ground - s.get("post_top", y0 - 3) + 1, T.INK)
        cv.v_(px - 1, s.get("post_top", y0 - 3) + 1, ground - s.get("post_top", y0 - 3), ("wood", 4))
        cv.v_(px, s.get("post_top", y0 - 3) + 1, ground - s.get("post_top", y0 - 3), ("wood", 3))
        cv.v_(px + 1, s.get("post_top", y0 - 3) + 1, ground - s.get("post_top", y0 - 3), ("wood", 1))
        if foot == "blocks":
            cv.rect(px - 5, ground - fh + 1, 11, fh, T.INK)
            T.stones(cv, px - 4, ground - fh + 2, 9, fh - 1, seed + px, rows=4, light=1)
            cv.h_(px - 4, ground - fh + 2, 9, ("stone", 5))
        elif not foot:
            cv.h_(px - 3, ground, 7, ("stone", 2))
    if foot == "wall":
        cv.rect(2, ground - fh, w - 4, fh + 1, T.INK)
        T.stones(cv, 3, ground - fh + 1, w - 6, fh, seed, rows=6, light=1)
        cv.h_(3, ground - fh + 1, w - 6, ("stone", 5))
    elif foot == "boulders":
        for cx, rw, rh in ((9, 9, 8), (w - 10, 9, 8), (w // 2, 11, 5)):
            boulder(cv, cx, ground, rw, rh)
    if s.get("piers"):                          # stone piers at each end
        pw = s["piers"]
        for px in (1, w - 1 - pw):
            cv.rect(px - 1, s["pier_top"], pw + 2, ground - s["pier_top"] + 1, T.INK)
            T.stones(cv, px, s["pier_top"] + 1, pw, ground - s["pier_top"], seed + px, light=1)
            cv.shade(px + pw - 2, s["pier_top"] + 4, 2, ground - s["pier_top"] - 3, -1)
            cv.rect(px - 1, s["pier_top"], pw + 2, 4, T.INK)
            cv.h_(px, s["pier_top"] + 1, pw, ("stone", 5))
            cv.h_(px, s["pier_top"] + 2, pw, ("stone", 4))
    bw, bh = x1 - x0 + 1, y1 - y0 + 1
    cv.rect(x0, y0, bw, bh, T.INK)
    cv.rect(x0 + 1, y0 + 1, bw - 2, bh - 2, (ramp, 2))
    for y in range(y0 + 7, y1 - 2, 6):          # the joints between its planks
        cv.h_(x0 + 1, y, bw - 2, (ramp, 1))
    edge = s.get("edge", "honey")
    cv.h_(x0 + 1, y0 + 1, bw - 2, (edge, 3))
    cv.v_(x0 + 1, y0 + 1, bh - 2, (edge, 2))
    cv.v_(x1 - 1, y0 + 1, bh - 2, (edge, 1))
    cv.h_(x0 + 1, y1 - 1, bw - 2, (edge, 1))
    lines = s["lines"]
    gap = s.get("gap", 8)
    ty = y0 + (bh - (gap * (len(lines) - 1) + 5) + 1) // 2 + s.get("nudge", 0)
    for i, (text, c) in enumerate(lines):
        narrow = T.text_width(text) > bw - 6
        tw = T.text_width(text, narrow)
        tx, yy = x0 + (bw - tw + 1) // 2, ty + i * gap
        cv.rect(tx - 1, yy - 1, tw + 2, 7, (ramp, 2))
        T.letters(cv, tx, yy + 1, text, T.INK if ramp != "cream" else ("cream", 2), narrow)
        T.letters(cv, tx, yy, text, c, narrow)
    for lx in s.get("lamps", []):
        cv.v_(lx, y1 + 1, 2, T.INK)
        T.lantern(cv, lx, y1 + 2)
    if s.get("beads"):
        for i, x in enumerate(range(x0 + 5, x1 - 3, 6)):
            cv.put(x, y0 + 3, (("crimson", 3), ("glass", 3), ("gold", 2))[i % 3])
    return cv


def boulder(cv: T.Canvas, cx: int, ground: int, rw: int, rh: int) -> None:
    for j in range(rh * 2 + 1):
        y = ground - rh * 2 + j + rh // 2
        if y > ground:
            break
        d = (j - rh) / rh
        half = int(rw * max(0.0, 1 - d * d) ** 0.5) if j < rh else rw
        cv.rect(cx - half, y, half * 2 + 1, 1, T.INK)
        if half > 1 and j:
            cv.rect(cx - half + 1, y, half * 2 - 1, 1, ("stone", 3))
            cv.rect(cx - half + 1, y, max(1, half - j // 2), 1, ("stone", 4))
            cv.rect(cx + half - max(1, j // 2), y, max(1, j // 2), 1, ("stone", 2))


# ------------------------------------------------------------------ corral
def pole(cv: T.Canvas, x: int, y: int, w: int) -> None:
    cv.rect(x, y - 1, w, 4, T.INK)
    cv.h_(x, y, w, ("honey", 3))
    cv.h_(x, y + 1, w, ("honey", 1))


def picket(cv: T.Canvas, cx: int, top: int, bottom: int) -> None:
    cv.rect(cx - 2, top, 5, bottom - top + 1, T.INK)
    cv.v_(cx - 1, top + 1, bottom - top, ("honey", 3))
    cv.v_(cx, top + 1, bottom - top, ("honey", 2))
    cv.v_(cx + 1, top + 1, bottom - top, ("honey", 0))
    cv.h_(cx - 1, top + 1, 3, ("honey", 4))


def corral_back(w: int, h: int, s: dict, seed: int) -> T.Canvas:
    cv = T.Canvas(w, h)
    for y in (4, 8):
        pole(cv, 1, y, w - 2)
    for i in range(6):
        picket(cv, 2 + round(i * (w - 5) / 5), 0, 11)
    for cx in (2, w - 3):                       # the sides, seen end on
        for y in range(12, h - 1, 11):
            cv.rect(cx - 1, y, 3, min(11, h - 1 - y), T.INK)
            cv.v_(cx, y, min(11, h - 1 - y), ("honey", 2))
        for y in range(18, h - 1, 11):
            picket(cv, cx, y, min(y + 6, h - 2))
    # hay
    cv.rect(10, 13, 15, 9, T.INK)
    cv.rect(11, 14, 13, 7, ("gold", 1))
    cv.rect(11, 14, 13, 3, ("gold", 2))
    cv.h_(12, 14, 9, ("gold", 3))
    for x in (14, 20):
        cv.v_(x, 14, 7, ("honey", 1))
    # the trough
    tx = w - 25
    cv.rect(tx, 14, 19, 8, T.INK)
    cv.rect(tx + 1, 15, 17, 3, ("glass", 2))
    cv.h_(tx + 2, 15, 7, ("glass", 3))
    cv.rect(tx + 1, 18, 17, 3, ("wood", 3))
    cv.h_(tx + 1, 20, 17, ("wood", 1))
    cv.v_(tx + 9, 18, 3, ("wood", 1))
    return cv


def corral_front(w: int, h: int, s: dict, seed: int) -> T.Canvas:
    cv = T.Canvas(w, h)
    for y in (3, 7):
        pole(cv, 1, y, w - 2)
    a, b = w * 2 // 5, w * 13 // 20             # the gate
    cv.rect(a, 1, b - a + 1, 10, T.INK)
    for y in (2, 5, 8):
        cv.h_(a + 1, y, b - a - 1, ("honey", 4))
        cv.h_(a + 1, y + 1, b - a - 1, ("honey", 2))
    for i in range(b - a - 1):
        cv.put(a + 1 + i, 8 - i * 7 // (b - a), ("honey", 3))
    for u in (2, w // 5 + 2, a, b, w * 4 // 5 + 1, w - 3):
        picket(cv, u, 0, h - 2)
    return cv


def hitch(w: int, h: int, s: dict, seed: int) -> T.Canvas:
    cv = T.Canvas(w, h)
    for i in range(4):
        picket(cv, 2 + round(i * (w - 6) / 3), 1, h - 2)
    cv.rect(1, 1, w - 2, 5, T.INK)
    cv.h_(1, 2, w - 2, ("honey", 4))
    cv.h_(1, 3, w - 2, ("honey", 3))
    cv.h_(1, 4, w - 2, ("honey", 1))
    for x, c in ((14, "crimson"), (40, "gold")):   # a halter and a coil of lead rope
        cv.rect(x - 1, 3, 6, 7, T.INK)
        cv.rect(x, 3, 4, 6, (c, 2))
        cv.rect(x + 1, 5, 2, 3, T.INK)
    return cv


def loads(w: int, h: int, s: dict, seed: int) -> T.Canvas:
    """Kyacks, a duffel and a lash cinch waiting for the mules."""
    cv = T.Canvas(w, h)
    b = h - 2
    for x, r in ((0, "honey"), (10, "wood")):
        cv.rect(x, b - 8, 11, 9, T.INK)
        cv.rect(x + 1, b - 7, 9, 7, (r, 2))
        cv.h_(x + 1, b - 7, 9, (r, 4))
        cv.h_(x + 1, b - 4, 9, (r, 1))
        cv.rect(x + 4, b - 5, 3, 3, ("gold", 2))
    cv.rect(21, b - 6, 10, 7, T.INK)
    cv.rect(22, b - 5, 8, 5, ("canvas", 3))
    cv.h_(22, b - 5, 7, ("canvas", 4))
    cv.h_(22, b - 1, 8, ("canvas", 1))
    for x in (24, 28):
        cv.v_(x, b - 5, 5, ("honey", 1))
    return cv


# ------------------------------------------------------------------- sheds
def shed(w: int, h: int, s: dict, seed: int) -> T.Canvas:
    """Washhouses, showers and toilets: plank walls and one or two doors."""
    cv = T.Canvas(w, h)
    ground = h - 2 - s.get("drop", 0)
    eave, fl = s["eave"], s.get("floor_h", 3)
    base = ground - fl + 1
    top = eave + 1
    ridge = 4 if s.get("pipe") is not None else 1
    if s.get("wall") == "stone":
        T.stones(cv, 3, top, w - 6, base - top, seed, light=1)
    else:
        T.boards(cv, 3, top, w - 6, base - top, s.get("wall", "wood"), seed)
        T.corner_posts(cv, 3, top, w - 6, base - top, "honey")
    cv.shade(3, top, w - 6, 3, -1)
    T.foundation(cv, 2, base, w - 4, fl, seed)
    for dx in s["doors"]:
        dh = min(14, base - top - 3)
        T.door(cv, dx, base - 1, dh, s.get("door", "green"), "honey", glass=False, lit=False)
        cv.rect(dx - 2, base - dh + 2, 5, 3, (s.get("door", "green"), 1))
        cv.rect(dx - 1, base - dh + 2, 2, 3, ("cream", 4))      # the cut-out moon
        cv.put(dx, base - dh + 3, (s.get("door", "green"), 1))
    T.eave_trim(cv, 1, w - 2, eave + 1, "honey", rafters=True)
    T.roof(cv, 1, w - 2, ridge, eave, s["roof"], seed, plain=s["roof"] == "tin")
    if s.get("moss"):
        T.moss(cv, s["moss"], 4, w - 9, ridge + 4, eave - 3, seed)
    if s.get("pipe") is not None:
        T.stovepipe(cv, s["pipe"], 0, ridge + 5)
    cv.outline()
    return cv


# ------------------------------------------------------------ odd buildings
def geology_hut(w: int, h: int, s: dict, seed: int) -> T.Canvas:
    """The stone lookout hut on the rim: open windows over the view."""
    cv = T.Canvas(w, h)
    ground = h - 2 - s.get("drop", 0)
    eave = 16
    T.stones(cv, 2, eave + 1, w - 4, ground - eave, seed, light=1)
    cv.shade(2, eave + 1, w - 4, 4, -1)
    cv.shade(w - 6, eave + 1, 4, ground - eave, -1)
    mid = w // 2
    for a, b in ((8, mid - 9), (mid + 8, w - 9)):      # a wide opening each side
        cv.rect(a - 1, 23, b - a + 3, 11, T.INK)
        cv.rect(a, 24, b - a + 1, 5, ("glass", 3))      # sky beyond
        cv.rect(a, 28, b - a + 1, 4, ("lupine", 0))     # and the far ridge
        for x in range(a, b + 1):
            up = (3, 2, 1, 1, 2, 3, 2, 1, 0, 1, 2, 3)[(x - a) % 12]
            cv.v_(x, 25 + up, 4, ("slate", 3))
        cv.rect(a, 30, b - a + 1, 2, ("leaf", 0))
        cv.h_(a - 2, 32, b - a + 5, ("stone", 5))
        cv.h_(a - 2, 33, b - a + 5, ("stone", 3))
    cv.rect(mid - 6, 22, 13, ground - 21, T.INK)        # the doorway
    cv.rect(mid - 5, 23, 11, ground - 22, ("bark", 0))
    cv.rect(mid - 5, ground - 3, 11, 4, ("stone", 2))
    cv.h_(mid - 5, ground, 11, ("stone", 4))
    cv.rect(mid - 3, 26, 7, 5, ("cream", 3))            # the exhibit on its back wall
    cv.h_(mid - 2, 28, 5, ("glass", 1))
    cv.h_(mid - 2, 27, 3, ("leaf", 1))
    T.eave_trim(cv, 0, w - 1, eave + 1, "wood")
    T.roof(cv, 0, w - 1, 2, eave, "shake", seed)
    T.moss(cv, 4, 6, w - 12, 5, 9, seed)
    T.sign(cv, mid, eave + 4, "GEOLOGY HUT")
    cv.outline()
    return cv


def covered_bridge(w: int, h: int, s: dict, seed: int) -> T.Canvas:
    """The far side of the Wawona covered bridge, looking in under its roof:
    plank wall, king-post trusses and small windows on the river."""
    cv = T.Canvas(w, h)
    eave = 17
    T.boards(cv, 0, eave + 1, w, h - eave - 1, "bark", seed, plank=6)
    cv.shade(0, eave + 1, w, 6, -1)
    bays = 5
    bw = (w - 8) / bays
    for i in range(bays):                       # windows between the trusses
        cx = round(4 + bw * (i + 0.5))
        cv.rect(cx - 5, 26, 11, 9, T.INK)
        cv.rect(cx - 4, 27, 9, 7, ("glass", 3))
        cv.h_(cx - 4, 27, 9, ("glass", 4))
        cv.rect(cx - 4, 31, 9, 3, ("leaf", 1))
        for k in range(-4, 5, 2):
            cv.put(cx + k, 30, ("leaf", 2))
        cv.h_(cx - 5, 34, 11, ("honey", 3))
    for i in range(bays):                       # braces, clear of the windows
        a, b = round(4 + bw * i), round(4 + bw * (i + 1))
        cx = (a + b) // 2                       # a V under each window
        for d in (-1, 1):
            for k in range(cx - a - 2):
                cv.rect(cx + d * k - 1, h - 7 - k, 4, 1, T.INK)
                cv.put(cx + d * k, h - 7 - k, ("honey", 3))
                cv.put(cx + d * k + 1, h - 7 - k, ("honey", 1))
    for i in range(bays + 1):                   # and the posts
        x = min(round(4 + bw * i) - 2, w - 6)
        cv.rect(x - 1, eave + 1, 6, h - eave - 1, T.INK)
        cv.v_(x, eave + 1, h - eave - 1, ("honey", 3))
        cv.rect(x + 1, eave + 1, 2, h - eave - 1, ("honey", 2))
        cv.v_(x + 3, eave + 1, h - eave - 1, ("honey", 1))
    cv.shade(0, eave + 1, w, 5, -1)
    cv.rect(0, h - 5, w, 4, ("honey", 2))       # the bottom chord
    cv.h_(0, h - 5, w, ("honey", 4))
    cv.h_(0, h - 2, w, ("honey", 0))
    cv.h_(0, h - 6, w, T.INK)
    cv.h_(0, h - 1, w, T.INK)
    for y in range(1, eave + 1):                # the roof runs off both ends
        for x in range(w):
            cv.put(x, y, T.shingle("shake", x, eave - y, seed))
    cv.h_(0, 1, w, ("shake", 4))
    cv.h_(0, 2, w, ("shake", 3))
    cv.h_(0, 0, w, T.INK)
    cv.roof[1:eave + 1] = True
    T.moss(cv, 6, 4, w - 12, 5, eave - 4, seed)
    cv.h_(0, eave + 1, w, ("honey", 2))
    cv.h_(0, eave + 2, w, T.INK)
    return cv


def bridge_side(w: int, h: int, s: dict, seed: int) -> T.Canvas:
    """The near side of the covered bridge, a low wall in front of you."""
    cv = T.Canvas(w, h)
    cv.rect(0, 1, w, h - 1, T.INK)
    T.boards(cv, 0, 5, w, h - 7, "wood", seed, plank=6)
    cv.h_(0, 2, w, ("honey", 4))
    cv.h_(0, 3, w, ("honey", 2))
    cv.h_(0, 4, w, T.INK)
    cv.h_(0, h - 2, w, ("bark", 1))
    for i in range(6):
        x = min(round(4 + (w - 8) / 5 * i) - 2, w - 6)
        cv.rect(x - 1, 1, 6, h - 2, T.INK)
        cv.rect(x, 2, 4, h - 4, ("honey", 2))
        cv.v_(x, 2, h - 4, ("honey", 3))
        cv.v_(x + 3, 2, h - 4, ("honey", 1))
    return cv


def amphitheater(w: int, h: int, s: dict, seed: int) -> T.Canvas:
    """Camp Curry's outdoor stage and its rows of log benches."""
    cv = T.Canvas(w, h)
    T.stones(cv, 0, 20, w, h - 20, seed, rows=7)
    cv.shade(0, 20, w, 5, -1)
    # the stage: a wall, two curtains and a screen
    a, b = 16, w - 17
    cv.rect(a, 0, b - a + 1, 19, T.INK)
    T.boards(cv, a + 1, 1, b - a - 1, 17, "honey", seed)
    for x0 in (a + 1, b - 9):
        for i in range(9):
            cv.v_(x0 + i, 9, 9, ("crimson", (3, 2, 1)[i % 3]))
        cv.h_(x0, 9, 9, ("gold", 2))
    mid = w // 2
    cv.rect(mid - 13, 9, 27, 9, T.INK)
    cv.rect(mid - 12, 10, 25, 8, ("cream", 4))
    cv.rect(mid - 12, 16, 25, 2, ("cream", 3))
    cv.rect(a, 0, b - a + 1, 9, T.INK)
    cv.rect(a + 1, 1, b - a - 1, 7, ("green", 1))
    cv.h_(a + 1, 1, b - a - 1, ("green", 3))
    tw = T.text_width("CAMP CURRY")
    T.letters(cv, mid - tw // 2, 2, "CAMP CURRY", ("cream", 4))
    cv.rect(a - 3, 18, b - a + 7, 6, T.INK)
    cv.rect(a - 2, 19, b - a + 5, 2, ("honey", 4))
    cv.rect(a - 2, 21, b - a + 5, 2, ("wood", 2))
    # five rows of benches either side of the aisle
    for i in range(5):
        y = 28 + i * 7
        for x0, x1 in ((3, mid - 6), (mid + 5, w - 4)):
            cv.rect(x0, y - 1, x1 - x0 + 1, 5, T.INK)
            cv.h_(x0 + 1, y, x1 - x0 - 1, ("honey", 4))
            cv.h_(x0 + 1, y + 1, x1 - x0 - 1, ("honey", 3))
            cv.h_(x0 + 1, y + 2, x1 - x0 - 1, ("honey", 1))
            for x in range(x0 + 9, x1 - 2, 11):
                cv.v_(x, y, 3, ("honey", 1))
    cv.rect(mid - 4, 24, 8, h - 24, ("stone", 4))
    for y in range(24, h, 4):
        cv.h_(mid - 4, y, 8, ("stone", 5))
        cv.h_(mid - 4, y + 3, 8, ("stone", 2))
    cv.v_(mid - 5, 24, h - 24, T.INK)
    cv.v_(mid + 4, 24, h - 24, T.INK)
    return cv


def caboose(w: int, h: int, s: dict, seed: int) -> T.Canvas:
    """The Yosemite Valley Railroad's red caboose; the scene lays its track."""
    cv = T.Canvas(w, h)
    rail = h - 3
    for x in (13, w - 14):                      # platforms at both ends
        cv.rect(x - 11, 43, 23, 5, T.INK)
        cv.rect(x - 10, 44, 21, 2, ("wood", 3))
        for k in range(-10, 11, 4):
            cv.v_(x + k, 26, 18, ("iron", 1))
        cv.rect(x - 11, 25, 23, 3, T.INK)
        cv.h_(x - 10, 26, 21, ("gold", 2))
    a, b = 13, w - 14
    cv.rect(a, 18, b - a + 1, 28, T.INK)
    for i in range(b - a - 1):                  # red tongue-and-groove sides
        k = i % 5
        cv.v_(a + 1 + i, 19, 26, ("crimson", 1 if k == 0 else 2))
    cv.shade(a + 1, 19, b - a - 1, 3, -1)
    cv.h_(a + 1, 43, b - a - 1, ("gold", 1))
    for cx in (a + 14, w // 2 + 0, b - 14):
        if cx == w // 2:
            continue
        T.pane(cv, cx - 4, 23, 9, 11, "cream", True, "gold")
        cv.h_(cx - 5, 34, 11, ("cream", 4))
        cv.h_(cx - 5, 35, 11, T.INK)
    tw = T.text_width("Y.V.R.R.")
    T.letters(cv, w // 2 - tw // 2, 27, "Y.V.R.R.", ("gold", 3))
    cv.h_(w // 2 - 14, 34, 29, ("gold", 1))
    c0, c1 = w // 2 - 15, w // 2 + 15           # the cupola
    cv.rect(c0, 4, c1 - c0 + 1, 10, T.INK)
    cv.rect(c0 + 1, 5, c1 - c0 - 1, 9, ("crimson", 2))
    for cx in (w // 2 - 7, w // 2 + 7):
        T.pane(cv, cx - 4, 6, 9, 6, "cream", True)
    for x0, x1, y in ((c0 - 3, c1 + 3, 1), (a - 5, b + 5, 13)):
        cv.rect(x0, y, x1 - x0 + 1, 6 if y > 5 else 4, T.INK)
        cv.h_(x0 + 1, y + 1, x1 - x0 - 1, ("slate", 3))
        cv.rect(x0 + 1, y + 2, x1 - x0 - 1, 3 if y > 5 else 1, ("slate", 1))
        cv.roof[y + 1:y + (5 if y > 5 else 3), x0 + 1:x1] = True
    cv.rect(a + 2, 46, b - a - 3, 3, T.INK)
    for cx in (20, 33, w - 34, w - 21):         # wheels
        for j in range(-5, 6):
            half = int((30 - j * j) ** 0.5)
            cv.rect(cx - half, rail - 6 + j, half * 2 + 1, 1, T.INK)
            if abs(j) < 5:
                inner = int((19 - j * j) ** 0.5) if j * j < 19 else 0
                cv.rect(cx - inner, rail - 6 + j, inner * 2 + 1, 1, ("iron", 1))
        cv.rect(cx - 3, rail - 9, 3, 2, ("iron", 2))
        cv.rect(cx - 1, rail - 7, 3, 3, ("iron", 3))
    return cv


def flagpole(w: int, h: int, s: dict, seed: int) -> T.Canvas:
    """Three frames of the flag rippling on its pole."""
    cv = T.Canvas(w, h)
    fw = w // 3
    waves = ([0, 0, 1, 1, 1, 0, 0, 0, -1, -1, -1, 0, 0, 1, 1, 1], [0, 1, 1, 1, 0, 0, -1, -1, -1, 0, 0, 1, 1, 1, 0, 0],
             [0, 1, 1, 0, 0, -1, -1, -1, 0, 0, 1, 1, 1, 0, 0, -1])
    for f in range(3):
        o = f * fw
        cv.rect(o + 3, 3, 4, h - 6, T.INK)
        cv.v_(o + 4, 3, h - 6, ("cream", 4))
        cv.v_(o + 5, 3, h - 6, ("cream", 1))
        cv.rect(o + 3, 0, 4, 4, T.INK)
        cv.rect(o + 4, 1, 2, 2, ("gold", 3))
        cv.rect(o + 1, h - 6, 8, 5, T.INK)
        cv.rect(o + 2, h - 5, 6, 3, ("stone", 3))
        cv.h_(o + 2, h - 5, 6, ("stone", 5))
        for i, d in enumerate(waves[f]):
            x, y = o + 7 + i, 6 + d
            cv.v_(x, y - 1, 13, T.INK)
            fold = d < 0                        # the hollows are in shade
            for j in range(11):
                if i < 7 and j < 6:
                    c = ("navy", 1 if fold else 2)
                    if i % 2 == 1 and j % 2 == 1:
                        c = ("cream", 4)
                elif j % 2 == 0:
                    c = ("crimson", 2 if fold else 3)
                else:
                    c = ("cream", 3 if fold else 4)
                cv.put(x, y + j, c)
        cv.v_(o + 23, 5 + waves[f][-1], 13, T.INK)
    return cv


# ------------------------------------------------------------------- specs
WHITE, GOLD = ("cream", 4), ("gold", 2)
YARD = {
    "curry/entrance_sign": {"paint": board, "x0": 0, "x1": 71, "y0": 0, "y1": 21, "posts": [5, 66], "post_top": 1, "drop": 0,
                            "foot": "blocks", "ramp": "green", "lines": [("CAMP CURRY", WHITE), ("EST 1899", GOLD)],
                            "lamps": [14, 57]},
    "ahwahnee/entrance_sign": {"paint": board, "x0": 5, "x1": 46, "y0": 2, "y1": 23, "foot": "boulders", "beads": True,
                               "lines": [("THE", GOLD), ("AHWAHNEE", WHITE)], "nudge": 1, "gap": 7},
    "el_portal/park_sign": {"paint": board, "x0": 9, "x1": 102, "y0": 6, "y1": 25, "piers": 12, "pier_top": 5, "ramp": "wood",
                            "lines": [("YOSEMITE", WHITE), ("NATIONAL PARK", WHITE)]},
    "tuolumne/entrance_sign": {"paint": board, "x0": 1, "x1": 72, "y0": 1, "y1": 22, "posts": [10, 63], "post_top": 1, "drop": 1,
                               "foot": "wall", "lines": [("TUOLUMNE", WHITE), ("MEADOWS", WHITE), ("ELEV 8600 FT", GOLD)], "gap": 6},
    "tuolumne/sunrise_camp_sign": {"paint": board, "x0": 0, "x1": 75, "y0": 1, "y1": 27, "posts": [7, 68], "foot": "wall",
                                   "lines": [("SUNRISE", WHITE), ("HIGH SIERRA CAMP", WHITE), ("ELEV 9400", GOLD)]},
    "tuolumne/glen_aulin_camp_sign": {"paint": board, "x0": 0, "x1": 69, "y0": 2, "y1": 19, "posts": [9, 60], "post_top": 0,
                                      "lines": [("GLEN AULIN", WHITE), ("HIGH SIERRA CAMP", GOLD)], "gap": 7},
    "may_lake/camp_sign": {"paint": board, "x0": 0, "x1": 69, "y0": 3, "y1": 21, "posts": [8, 61],
                           "lines": [("MAY LAKE", WHITE), ("H.S.C. 9270", GOLD)]},
    "vogelsang/camp_sign": {"paint": board, "x0": 1, "x1": 78, "y0": 3, "y1": 20, "posts": [8, 71], "post_top": 1, "drop": 1,
                            "lines": [("VOGELSANG", WHITE), ("HIGH SIERRA CAMP", GOLD)], "gap": 7},
    "buildings/camp4_sar_sign": {"paint": board, "x0": 0, "x1": 49, "y0": 1, "y1": 23, "posts": [9, 40], "drop": 1,
                                 "lines": [("SAR", WHITE), ("RESCUE", GOLD), ("SITE", GOLD)], "gap": 6},
    "lyell/boundary_sign": {"paint": board, "x0": 1, "x1": 94, "y0": 3, "y1": 26, "posts": [11, 84], "drop": 0,
                            "lines": [("DONOHUE PASS 11056", WHITE), ("YOSEMITE NATL PARK", GOLD), ("ANSEL ADAMS WILD.", GOLD)],
                            "gap": 7},
    "curry/trail_post_closed": {"paint": board, "x0": 0, "x1": 33, "y0": 3, "y1": 13, "posts": [17], "post_top": 5,
                                "ramp": "crimson", "edge": "crimson", "lines": [("CLOSED", WHITE)]},
    "tuolumne/sunrise_meadow_sign": {"paint": board, "x0": 0, "x1": 29, "y0": 1, "y1": 11, "posts": [15], "post_top": 2,
                                     "lines": [("CAMP", WHITE)]},
    "may_lake/water_sign": {"paint": board, "x0": 0, "x1": 39, "y0": 0, "y1": 16, "posts": [20], "post_top": 1,
                            "lines": [("NO SWIM", WHITE), ("WATER", WHITE)], "gap": 7},
    "buildings/stables_corral_back": {"paint": corral_back},
    "buildings/stables_corral_front": {"paint": corral_front},
    "buildings/stables_hitch": {"paint": hitch},
    "buildings/stables_loads": {"paint": loads},
    "tuolumne/glen_aulin_washhouse": {"paint": shed, "roof": "shake", "eave": 12, "doors": [11, 26], "pipe": 19},
    "tuolumne/glen_aulin_toilet": {"paint": shed, "roof": "cedar", "eave": 14, "doors": [10], "pipe": 16, "wall": "stone",
                                   "drop": 1, "floor_h": 4},
    "may_lake/shower_house": {"paint": shed, "roof": "slate", "eave": 13, "doors": [12, 31], "pipe": 22, "moss": 1},
    "may_lake/vault_toilet": {"paint": shed, "roof": "shake", "eave": 10, "doors": [12], "pipe": 19, "moss": 1},
    "vogelsang/restroom": {"paint": shed, "roof": "cedar", "eave": 18, "doors": [16], "pipe": 27, "drop": 1},
    "may_lake/dining_kitchen": {"paint": tents.hall, "camp": "may_lake", "door": "navy", "eave": 44, "x1": 98, "door_x": 50, "door_lit": True, "pipe": 18,
                                "windows": [(14, True), (30, True), (69, True), (85, True)], "sign": "MAY LAKE",
                                "sign_x": 50, "sign_drop": -6, "lanterns": [40, 60],
                                "extra": tents.stone_wing(96, 53, "slate", None, 138, [(107, True)], 128, eave=30)},
    "tuolumne/sunrise_cookhouse": {"paint": tents.hall, "camp": "sunrise", "door": "gold", "eave": 32, "x0": 44, "x1": 130, "door_x": 76, "door_lit": True,
                                   "floor": "stone", "windows": [(58, True), (94, True), (108, True), (121, True)],
                                   "extra": tents.stone_wing(0, 47, "cedar", None, 18, [(10, True), (36, False)], 23, eave=30)},
    "glacier/geology_hut": {"paint": geology_hut, "drop": 1},
    "wawona/bridge_back": {"paint": covered_bridge},
    "wawona/bridge_front": {"paint": bridge_side},
    "curry/amphitheater": {"paint": amphitheater},
    "curry/flagpole": {"paint": flagpole},
    "el_portal/caboose": {"paint": caboose},
}
