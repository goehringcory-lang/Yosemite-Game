"""Canvas: tent cabins, the camps' dining halls and the Tuolumne lodge and
store. Cloth is drawn as clean sewn panels with a lit side and a fold, over
a wooden deck or a stone floor, with a real door you can see.

Each painter takes the art-grid size, its spec and a seed, like special.py."""
from __future__ import annotations

import kit as T


# ------------------------------------------------------------------ parts
def floor(cv: T.Canvas, kind: str, x: int, y: int, w: int, ground: int, seed: int) -> None:
    """What the tent stands on, from row `y` down to `ground`."""
    if kind == "deck":
        T.deck(cv, x, y, w, "honey")
        cv.rect(x + 1, y + 3, w - 2, ground - y - 2, ("bark", 1))
        for i in range(x + 5, x + w - 3, 7):
            cv.v_(i, y + 3, ground - y - 2, ("bark", 0))
        cv.h_(x + 1, y + 3, w - 2, ("bark", 0))
    elif kind == "piers":
        T.deck(cv, x, y, w, "honey")
        n = 3
        for i in range(n):
            px = x + 1 + i * (w - 8) // (n - 1)
            cv.rect(px - 1, y + 3, 8, ground - y - 2, T.INK)
            cv.rect(px, y + 3, 6, ground - y - 3, ("stone", 3))
            cv.h_(px, y + 3, 6, ("stone", 2))
            cv.h_(px + 1, y + 4, 3, ("stone", 4))
    else:
        cv.h_(x, y, w, ("stone", 5))
        cv.rect(x, y + 1, w, ground - y, ("stone", 3))
        for i in range(x + 9, x + w - 2, 11):
            cv.v_(i, y + 1, ground - y, ("stone", 2))
        cv.h_(x, ground, w, ("stone", 2))


def plank_door(cv: T.Canvas, cx: int, bottom: int, h: int, color: str, w: int = 9, screen: bool = False,
               lit: bool = False) -> None:
    x, y = cx - w // 2, bottom - h + 1
    cv.rect(x - 2, y - 2, w + 4, h + 2, T.INK)
    cv.rect(x - 1, y - 1, w + 2, h + 1, ("honey", 3))
    cv.v_(x + w, y - 1, h + 1, ("honey", 1))
    cv.rect(x, y, w, h, (color, 2))
    cv.v_(x, y, h, (color, 3))
    cv.v_(x + w - 1, y, h, (color, 1))
    if screen:
        g = h - 7
        cv.rect(x + 1, y + 1, w - 2, g, T.INK)
        cv.rect(x + 2, y + 2, w - 4, g - 2, ("iron", 1))
        for k in range(min(g - 2, w - 4)):  # one glint across the mesh
            cv.put(x + w - 3 - k, y + 2 + k, ("iron", 2))
        if lit:
            cv.light(x + 2, y + 2, w - 4, g - 2, y + 2 + g // 2)
        cv.rect(x + 2, y + g + 2, w - 4, h - g - 4, (color, 1))
        cv.h_(x + 2, bottom - 2, w - 4, (color, 3))
    else:
        for i in range(2, w - 1, 3):
            cv.v_(x + i, y, h, (color, 1))
        cv.h_(x + 1, y + 2, w - 2, (color, 3))
        cv.h_(x + 1, bottom - 2, w - 2, (color, 3))
    cv.put(x + w - 2, y + h // 2 + 1, ("gold", 3))


def flap(cv: T.Canvas, x: int, y: int, w: int, h: int, lit: bool, ramp: str = "canvas") -> None:
    """A screened window with its canvas flap rolled up above it."""
    cv.rect(x - 1, y - 1, w + 2, h + 2, T.INK)
    cv.rect(x, y, w, h, ("glass", 0))
    cv.rect(x, y + h // 2, w, h - h // 2, ("glass", 1))
    cv.h_(x + 1, y + h - 1, w - 2, ("glass", 2))
    if lit:
        cv.light(x, y, w, h, y + h // 2)
    cv.rect(x - 1, y - 3, w + 2, 3, T.INK)
    cv.h_(x - 1, y - 3, w + 2, (ramp, 4))
    cv.h_(x - 1, y - 2, w + 2, (ramp, 2))
    for tx in (x + 1, x + w - 2):
        cv.v_(tx, y - 3, 2, ("honey", 1))


# ------------------------------------------------------------- deck things
def towel(cv, x, b, a, z):
    """A towel over a short rail."""
    cv.rect(x - 1, b - 9, 11, 1, T.INK)
    for px in (x - 1, x + 9):
        cv.v_(px, b - 9, 10, T.INK)
    cv.rect(x + 1, b - 10, 7, 8, T.INK)
    for i in range(5):
        cv.v_(x + 2 + i, b - 9, 6, (a if i % 2 else z, 3 if a != "crimson" or i % 2 == 0 else 2))


def cooler(cv, x, b, a, z):
    cv.rect(x, b - 6, 10, 7, T.INK)
    cv.rect(x + 1, b - 5, 8, 2, ("cream", 4))
    cv.rect(x + 1, b - 3, 8, 3, (a, 2))
    cv.h_(x + 1, b - 3, 8, (a, 1))
    cv.h_(x + 4, b - 1, 2, (a, 4 if len(T.RAMPS[a]) > 4 else 3))


def pack(cv, x, b, a, z):
    cv.rect(x + 1, b - 9, 8, 10, T.INK)
    cv.rect(x + 2, b - 8, 6, 8, (a, 2))
    cv.v_(x + 2, b - 8, 8, (a, 3))
    cv.h_(x + 2, b - 8, 6, (a, 3))
    cv.rect(x + 3, b - 4, 4, 3, (a, 1))
    cv.h_(x + 3, b - 6, 4, ("honey", 3))
    cv.rect(x + 1, b - 11, 8, 3, T.INK)     # a rolled mat on top
    cv.h_(x + 2, b - 10, 6, (z, 2))


def chair(cv, x, b, a, z):
    """A folding camp chair with a cloth back and seat."""
    for px in (x, x + 8):
        cv.rect(px - 1, b - 11, 3, 12, T.INK)
        cv.v_(px, b - 10, 10, ("honey", 3))
    cv.rect(x + 1, b - 11, 7, 5, T.INK)
    cv.rect(x + 1, b - 10, 7, 3, (a, 3))
    cv.h_(x + 1, b - 8, 7, (a, 2))
    cv.rect(x - 1, b - 5, 11, 4, T.INK)
    cv.h_(x, b - 4, 9, (a, 4 if len(T.RAMPS[a]) > 4 else 3))
    cv.h_(x, b - 3, 9, (a, 1))


def chest(cv, x, b, a, z):
    """A camp trunk with a lantern on it."""
    cv.rect(x, b - 5, 10, 6, T.INK)
    cv.rect(x + 1, b - 4, 8, 4, (a, 2))
    cv.h_(x + 1, b - 4, 8, (a, 3))
    cv.rect(x + 4, b - 3, 2, 1, ("gold", 3))
    cv.rect(x + 3, b - 10, 5, 5, T.INK)
    cv.rect(x + 4, b - 9, 3, 3, ("gold", 3))
    cv.h_(x + 4, b - 7, 3, ("gold", 2))
    cv.h_(x + 4, b - 11, 3, T.INK)


def boots(cv, x, b, a, z):
    """A pair of hiking boots, toes to the right."""
    for i in (0, 4):
        cv.rect(x + i, b - 6, 4, 7, T.INK)
        cv.rect(x + i + 1, b - 2, 4, 3, T.INK)
        cv.rect(x + i + 1, b - 5, 2, 4, ("honey", 1))
        cv.v_(x + i + 1, b - 5, 4, ("honey", 2))
        cv.h_(x + i + 1, b - 1, 3, ("honey", 2))
        cv.put(x + i + 2, b - 4, ("crimson", 3))


def logs(cv, x, b, a, z):
    """A few sticks of stove wood, where there is little room."""
    for px, py in ((x, b - 3), (x + 4, b - 3), (x + 2, b - 6)):
        cv.rect(px, py, 5, 4, T.INK)
        cv.rect(px + 1, py + 1, 3, 2, ("honey", 3))
        cv.put(px + 2, py + 1, ("honey", 1))


def wood(cv, x, b, a, z):
    """Split stove wood."""
    for j, n in enumerate((3, 2, 1)):
        for i in range(n):
            px, py = x + i * 4 + j * 2, b - 3 - j * 3
            cv.rect(px, py, 5, 4, T.INK)
            cv.rect(px + 1, py + 1, 3, 2, ("honey", 3))
            cv.put(px + 2, py + 1, ("honey", 1))


THINGS = {"towel": towel, "cooler": cooler, "pack": pack, "chair": chair, "chest": chest, "boots": boots, "wood": wood, "logs": logs}


# ------------------------------------------------------------------- tents
def tent(w: int, h: int, s: dict, seed: int) -> T.Canvas:
    """One tent cabin."""
    cv = T.Canvas(w, h)
    ground = h - 2 - s.get("drop", 0)
    eave = s["eave"]
    fl = s.get("floor_h", 4)
    base = ground - fl + 1                  # the floor's top row
    ridge = s.get("ridge", 3 if s.get("pipe") is not None else 1)
    trim, cloth = s.get("trim"), s.get("cloth", "canvas")
    wx, ww = 3, w - 6
    top = eave + 1
    T.canvas_wall(cv, wx, top, ww, base - top, cloth)
    if s.get("frame", True):                # the wooden frame at its corners
        for px in (wx, wx + ww - 3):
            cv.rect(px, top, 3, base - top, ("honey", 2))
            cv.v_(px, top, base - top, ("honey", 3))
            cv.v_(px + 2, top, base - top, ("honey", 0))
    floor(cv, s.get("floor", "deck"), 1, base, w - 2, ground, seed)
    dx = s["door_x"]
    dh = min(s.get("door_h", 13), base - top - 3)
    plank_door(cv, dx, base - 1, dh, s.get("door", "wood"), screen=s.get("screen", True), lit=s.get("lit", False))
    if s.get("win_x") is not None:
        flap(cv, s["win_x"] - 4, top + 6, 8, 5, s.get("lit", False), cloth)
    for name, at, a, z in s.get("things", []):
        THINGS[name](cv, at, base, a, z)
    T.canvas_roof(cv, 1, w - 2, ridge, eave, cloth, inset=s.get("inset", 5))
    if trim:                                # a painted board along the eave
        cv.h_(1, eave - 1, w - 2, (trim, 3))
        cv.h_(1, eave, w - 2, (trim, 2))
    else:                                   # or the cloth's own hem, laced down
        cv.h_(1, eave, w - 2, (cloth, 2))
        for x in range(4, w - 4, 6):
            cv.put(x, eave, ("honey", 1))
    cv.h_(1, eave + 1, w - 2, T.INK)
    if trim:
        cv.roof[eave - 1:eave + 1] = False
    if s.get("patch"):                      # one neat sewn patch
        px, py = s["patch"]
        cv.rect(px, py, 6, 5, ("canvas", 2))
        cv.rect(px + 1, py + 1, 4, 3, ("canvas", 4))
        cv.roof[py:py + 5, px:px + 6] = True
    if s.get("pipe") is not None:
        T.stovepipe(cv, s["pipe"], 0, ridge + 6)
        cv.rect(s["pipe"] - 3, ridge + 6, 7, 2, ("iron", 2))
        cv.h_(s["pipe"] - 3, ridge + 7, 7, ("iron", 0))
    if s.get("number"):
        t = s["number"]
        tw = T.text_width(t)
        x, y = dx - tw // 2 - 3, eave - 1
        cv.rect(x, y, tw + 5, 9, T.INK)
        cv.rect(x + 1, y + 1, tw + 3, 7, ("green", 1))
        cv.h_(x + 1, y + 1, tw + 3, ("green", 2))
        T.letters(cv, x + 3 - 1, y + 2, t, ("cream", 4))
    if s.get("floor", "deck") == "deck":
        T.steps(cv, dx, base + 1, ground, w=11, ramp="honey")
    elif s.get("floor") == "piers":
        T.steps(cv, dx, base + 2, ground, w=9, ramp="honey")
    cv.outline()
    return cv


def hall(w: int, h: int, s: dict, seed: int) -> T.Canvas:
    """A long dining tent, or a boarded hall under a canvas roof."""
    cv = T.Canvas(w, h)
    ground = h - 2 - s.get("drop", 0)
    eave, fl = s["eave"], s.get("floor_h", 4)
    base = ground - fl + 1
    top = eave + 1
    pipe = s.get("pipe")
    ridge = 4 if pipe is not None else 2
    x0 = s.get("x0", 1)
    x1 = s.get("x1", w - 2)
    wx, ww = x0 + 2, x1 - x0 - 3
    if s.get("wall") == "wood":
        T.boards(cv, wx, top, ww, base - top, "wood", seed)
        T.corner_posts(cv, wx, top, ww, base - top, "honey")
        cv.shade(wx, top, ww, 5, -1)
    elif s.get("wall") == "open":
        openside(cv, wx, top, ww, base - top)
    else:
        T.canvas_wall(cv, wx, top, ww, base - top, panel=10)
        for px in (wx, wx + ww - 3):
            cv.rect(px, top, 3, base - top, ("honey", 2))
            cv.v_(px + 2, top, base - top, ("honey", 0))
    floor(cv, s.get("floor", "deck"), x0, base, x1 - x0 + 1, ground, seed)
    for u, lit in s.get("windows", []):
        if s.get("wall") == "wood":
            T.window(cv, u, top + 6, 9, "cream", lit, seed + u, w=9, curtain="crimson")
        else:
            flap(cv, u - 4, top + 6, 8, 6, lit)
    dx = s.get("door_x")
    if dx is not None:
        if s.get("wall") == "wood":
            T.door(cv, dx, base - 1, 15, "green", "cream", lit=True)
        else:
            plank_door(cv, dx, base - 1, min(15, base - top - 3), "wood", screen=True, lit=s.get("door_lit", False))
        for x in s.get("lanterns", []):
            T.lantern(cv, x, base - 14)
    T.canvas_roof(cv, x0, x1, ridge, eave, inset=s.get("inset", 7), panel=11)
    if s.get("trim"):                       # a scalloped valance along the eave
        t = s["trim"]
        for x in range(x0, x1 + 1):
            deep = 3 if (x - x0) % 6 in (1, 2, 3, 4) else 2
            for j in range(-1, deep):
                cv.put(x, eave + j, (t, 3 if j < 0 else 2 if j < deep - 1 else 1))
            cv.put(x, eave + deep, T.INK)
    else:
        cv.h_(x0, eave, x1 - x0 + 1, ("canvas", 2))
        for x in range(x0 + 4, x1 - 2, 6):
            cv.put(x, eave, ("honey", 1))
        cv.h_(x0, eave + 1, x1 - x0 + 1, T.INK)
    if pipe is not None:
        T.stovepipe(cv, pipe, 0, ridge + 6)
        cv.rect(pipe - 3, ridge + 6, 7, 2, ("iron", 2))
        cv.h_(pipe - 3, ridge + 7, 7, ("iron", 0))
    if s.get("sign"):
        T.sign(cv, s.get("sign_x", (x0 + x1) // 2), eave + s.get("sign_drop", -4), s["sign"], room=x1 - x0 - 10)
    if dx is not None:
        T.steps(cv, dx, base + 1, ground, w=13, ramp="stone" if s.get("floor") == "stone" else "honey")
    if s.get("extra"):
        s["extra"](cv, s, seed, eave, base, ground)
    cv.outline()
    return cv


def openside(cv: T.Canvas, x: int, y: int, w: int, h: int) -> None:
    """The dining hall with its walls rolled up: long tables inside."""
    cv.rect(x, y, w, h, ("iron", 0))
    cv.rect(x, y + h // 2, w, h - h // 2, ("bark", 0))
    ty = y + h - 11
    for i in range(x + 3, x + w - 14, 17):
        cv.rect(i, ty, 14, 2, ("honey", 3))
        cv.h_(i, ty + 1, 14, ("honey", 1))
        cv.v_(i + 2, ty + 2, 6, ("honey", 1))
        cv.v_(i + 11, ty + 2, 6, ("honey", 1))
        cv.h_(i, ty + 5, 14, ("wood", 2))
        cv.rect(i + 3, ty - 2, 2, 2, ("cream", 4))
        cv.rect(i + 8, ty - 3, 2, 3, ("navy", 3))
    cv.rect(x, y + 1, w, 3, ("canvas", 3))      # the rolled wall
    cv.h_(x, y + 3, w, ("canvas", 1))
    for i in range(x, x + w, 17):
        cv.rect(i, y, 3, h, ("honey", 2))
        cv.v_(i, y, h, ("honey", 3))
        cv.v_(i + 2, y, h, ("honey", 0))
        cv.v_(i + 3, y + 4, h - 4, T.INK)
    cv.rect(x, y + h - 4, w, 4, ("honey", 2))
    cv.h_(x, y + h - 4, w, ("honey", 4))
    cv.h_(x, y + h - 1, w, ("honey", 1))


def stone_wing(x: int, w: int, roof: str, pipe: int | None, stack: int | None, windows, door, sign: str | None = None,
               eave: int = 27):
    """The stone kitchen or store at one end of a dining hall."""
    def paint(cv: T.Canvas, s: dict, seed: int, _eave: int, _base: int, ground: int) -> None:
        cv.rect(x, eave + 1, w, ground - eave, T.INK)
        base = ground - 2
        T.stones(cv, x + 2, eave + 1, w - 4, base - eave - 1, seed)
        cv.shade(x + 2, eave + 1, w - 4, 4, -1)
        T.foundation(cv, x + 1, base, w - 2, ground - base + 1, seed)
        for u, lit in windows:
            T.window(cv, u, eave + 7, 9, "honey", lit, seed + u)
        T.door(cv, door, base - 1, 15, "navy", "honey", lit=False)
        T.eave_trim(cv, x, x + w - 1, eave + 1, "honey", rafters=not sign)
        T.roof(cv, x, x + w - 1, 6, eave, roof, seed)
        if stack is not None:
            T.chimney(cv, stack, 1, 12, seed=seed)
            cv.smoke = (s["pipe"], 0) if s.get("pipe") else cv.smoke
        if pipe is not None:
            T.stovepipe(cv, pipe, 0, 12)
        if sign:
            T.sign(cv, x + w // 2, eave + 5, sign, room=w - 4)
        T.steps(cv, door, base, ground, w=13)
    return paint


# ------------------------------------------------------------------- specs
def curry(n: int) -> dict:
    """Curry Village's numbered tents: the numbers and trim they have always had."""
    trim = ("green", "honey", "navy", "crimson")[(n // 2) % 4]
    kind = (n * 3 + n // 5) % 5
    right = [("towel", 32, "crimson", "cream"), ("pack", 31, "green", "navy"), ("cooler", 32, "navy", "cream"),
             ("chair", 32, "cedar", "cream"), ("towel", 32, "navy", "cream")][kind]
    left = [None, ("boots", 5, "", ""), None, ("chest", 5, "cedar", ""), ("wood", 5, "", "")][(kind + n // 3) % 5]
    s = {"paint": tent, "eave": 18, "drop": 1, "trim": trim, "door_x": 22, "number": str(200 + n * 3 + n // 7 * 2),
         "door": ("green", "wood", "navy", "crimson")[(n // 2) % 4], "floor_h": 5, "things": [t for t in (left, right) if t],
         "inset": 8, "win_x": None if left else 9}
    if n % 4 == 1:
        s["pipe"] = 31
    elif n % 5 == 3:
        s["patch"] = (30, 7)
    return s


def hsc(i: int, **more) -> dict:
    """The High Sierra Camps' white tents on their decks."""
    left = i % 2 == 1
    s = {"paint": tent, "eave": 19, "floor": "piers", "floor_h": 6, "pipe": 11 if left else 32,
         "door_x": 30 if left else 13, "win_x": 12 if left else 32, "inset": 5}
    s.update(more)
    return s


TENTS = {f"curry/tent_cabin_{n}": curry(n) for n in range(64)}
TENTS.update({
    "may_lake/hsc_tent_0": hsc(0, pipe=34, things=[("boots", 20, "", "")]),
    "may_lake/hsc_tent_1": hsc(1, things=[("towel", 17, "navy", "cream")], win_x=9, door_x=33),
    "may_lake/hsc_tent_2": hsc(0, pipe=34, things=[("towel", 20, "crimson", "cream")], win_x=35, door_x=12),
    "may_lake/hsc_tent_3": hsc(1, things=[("logs", 17, "", "")], win_x=9, door_x=32),
    "may_lake/staff_tent_0": {"paint": tent, "eave": 18, "ridge": 5, "floor": "piers", "floor_h": 5, "door_x": 17,
                              "things": [("boots", 23, "", "")], "door_h": 11},
    "may_lake/staff_tent_1": {"paint": tent, "eave": 18, "ridge": 5, "floor": "piers", "floor_h": 5, "door_x": 17,
                              "pipe": 26, "door_h": 11},
    "vogelsang/hsc_tent_0": hsc(0, floor="deck", drop=1, floor_h=5, lit=True, door="green"),
    "vogelsang/hsc_tent_1": hsc(1, floor="deck", drop=1, floor_h=5, lit=True, door="green"),
    "vogelsang/hsc_tent_2": hsc(0, floor="deck", drop=1, floor_h=5, lit=True, door="green",
                                things=[("pack", 20, "crimson", "gold")], win_x=34, door_x=12),
    "merced_lake/crew_tent": {"paint": tent, "eave": 15, "floor": "stone", "door_x": 22, "win_x": 9, "pipe": 31,
                              "lit": True, "door_h": 12, "door": "wood", "floor_h": 3},
    "merced_lake/dining_tent": {"paint": hall, "eave": 23, "floor": "stone", "door_x": 41, "door_lit": True,
                                "windows": [(12, True), (28, True), (54, True), (66, True)], "sign": None},
    "merced_lake/bathhouse": {"paint": hall, "eave": 18, "floor": "stone", "door_x": 29,
                              "windows": [(12, True), (40, False)], "inset": 5},
    "vogelsang/dining_tent": {"paint": hall, "eave": 32, "x0": 47, "x1": 148, "door_x": 98, "door_lit": True, "pipe": 130,
                              "windows": [(60, True), (78, True), (118, True), (137, True)], "sign": "DINING",
                              "sign_x": 98, "sign_drop": -5, "floor_h": 4,
                              "extra": stone_wing(1, 49, "shake", None, 14, [(35, True)], 14, eave=28)},
    "tuolumne/glen_aulin_dining_hall": {"paint": hall, "eave": 30, "drop": 1, "x1": 75, "wall": "open", "floor_h": 3,
                                        "extra": stone_wing(72, 39, "green", 101, None, [(81, True)], 97, "STORE", eave=24)},
    "tuolumne/lodge_tent": {"paint": hall, "eave": 32, "drop": 1, "wall": "wood", "door_x": 47, "pipe": 73, "trim": "green",
                            "windows": [(15, True), (31, False), (64, True), (82, False)], "sign": "TUOLUMNE LODGE",
                            "sign_drop": -5, "floor_h": 3, "lanterns": [38, 56]},
    "tuolumne/store_tent": {"paint": hall, "eave": 36, "drop": 1, "wall": "wood", "door_x": 59, "pipe": 91, "trim": "green",
                            "windows": [(15, False), (33, False), (87, True), (105, True)], "sign": "STORE  GRILL",
                            "sign_drop": -5, "floor_h": 3, "lanterns": [50, 68], "sign_x": 50},
})
for _i in range(4):
    TENTS[f"merced_lake/guest_tent_{_i}"] = {
        "paint": tent, "eave": 17, "floor": "stone", "door_x": 24, "win_x": 10, "lit": True, "floor_h": 4,
        "door": ("wood", "green", "wood", "navy")[_i]}
    TENTS[f"tuolumne/glen_aulin_tent_cabin_{_i}"] = {
        "paint": tent, "eave": 17, "floor": "stone", "door_x": 16, "pipe": 24, "floor_h": 4, "door": "green",
        "things": [[("logs", 22, "", "")], [("boots", 22, "", "")], [("towel", 22, "gold", "cream")],
                   [("logs", 22, "", "")]][_i] if _i != 2 else [("pack", 22, "crimson", "gold")], "inset": 4}
    TENTS[f"white_wolf/tent_cabin_{_i}"] = {
        "paint": tent, "eave": 17, "floor": "stone", "door_x": 16, "pipe": 24, "floor_h": 4, "door": "wood", "trim": "green",
        "things": [[("logs", 22, "", "")], [("pack", 22, "navy", "gold")], [("boots", 22, "", "")],
                   [("cooler", 22, "crimson", "")]][_i], "inset": 4}
for _i in range(2):
    TENTS[f"tuolumne/glen_aulin_staff_tent_{_i}"] = {
        "paint": tent, "eave": 15, "floor": "stone", "door_x": 14, "pipe": 21, "floor_h": 3, "door": "green", "door_h": 12,
        "things": [[("boots", 19, "", "")], []][_i], "inset": 4}
for _i in range(3):
    TENTS[f"tuolumne/sunrise_tent_cabin_{_i}"] = {
        "paint": tent, "eave": 18, "floor": "stone", "door_x": 20, "pipe": 30, "floor_h": 5, "door": "wood", "inset": 7,
        "win_x": [None, 9, None][_i],
        "things": [[("logs", 28, "", "")], [("towel", 28, "crimson", "cream")], [("pack", 28, "navy", "cedar")]][_i]}
    # the search and rescue team's khaki cabins at Camp 4
    TENTS[f"buildings/camp4_sar_cabin_{_i}"] = {
        "paint": tent, "eave": 18, "drop": 3, "floor": "piers", "floor_h": 6, "door_x": 13, "win_x": 34, "pipe": 31,
        "cloth": "khaki", "trim": "cedar", "lit": True, "inset": 7,
        "things": [[("cooler", 19, "crimson", "")], [("pack", 20, "navy", "gold")], [("logs", 20, "", "")]][_i]}
