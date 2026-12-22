"""Canvas: tent cabins, the camps' dining halls and the Tuolumne lodge and
store. Cloth is drawn as clean sewn panels with a lit side and a fold, over
a wooden deck or a stone floor, with a real door you can see.

Each painter takes the art-grid size, its spec and a seed, like special.py."""
from __future__ import annotations

import camps
import kit as T


# ------------------------------------------------------------------ parts
# Everything here is drawn at full size: cells in, game pixels out (cv.R/P
# from fine.py, which paint.py installs).
def floor(cv: T.Canvas, kind: str, x: int, y: int, w: int, ground: int, seed: int) -> None:
    """What the tent stands on, from row `y` down to `ground`."""
    X, Y, W, G = x * 2, y * 2, w * 2, ground * 2 + 1
    if kind in ("deck", "piers"):
        T.deck(cv, x, y, w, "honey")
    if kind == "deck":
        cv.R(X + 2, Y + 6, W - 4, G - Y - 5, ("bark", 1))
        for i in range(X + 10, X + W - 6, 14):
            cv.V_(i, Y + 6, G - Y - 5, ("bark", 0))
            cv.V_(i + 1, Y + 6, G - Y - 5, ("bark", 2))
        cv.H_(X + 2, Y + 6, W - 4, ("bark", 0))
    elif kind == "piers":
        for i in range(3):
            px = X + 2 + i * (W - 16) // 2
            cv.R(px - 1, Y + 6, 14, G - Y - 5, T.INK)
            cv.R(px, Y + 6, 12, G - Y - 6, ("stone", 3))
            cv.H_(px, Y + 6, 12, ("stone", 1))
            cv.H_(px, Y + 7, 12, ("stone", 2))
            cv.H_(px + 1, Y + 8, 6, ("stone", 4))
            cv.V_(px + 11, Y + 8, max(0, G - Y - 9), ("stone", 2))
    else:
        cv.H_(X, Y, W, ("stone", 5))
        cv.H_(X, Y + 1, W, ("stone", 4))
        cv.R(X, Y + 2, W, G - Y - 1, ("stone", 3))
        for n, i in enumerate(range(X + 18, X + W - 4, 22)):
            cv.V_(i, Y + 2, G - Y - 1, ("stone", 1))
            cv.V_(i + 1, Y + 2, G - Y - 1, ("stone", 4))
            cv.H_(i - 12 + n % 3, Y + 4 + n % 2, 3, ("stone", 2))
        cv.H_(X, G, W, ("stone", 2))


def plank_door(cv: T.Canvas, cx: int, bottom: int, h: int, color: str, w: int = 9, screen: bool = False,
               lit: bool = False) -> None:
    x, y = cx - w // 2, bottom - h + 1
    X, Y, W, H = x * 2, y * 2, w * 2, h * 2
    B = Y + H                                       # one past the last row
    cv.R(X - 3, Y - 3, W + 6, H + 3, T.INK)
    cv.R(X - 2, Y - 2, W + 4, H + 2, ("honey", 3))
    cv.H_(X - 2, Y - 2, W + 4, ("honey", 4))
    cv.V_(X + W + 1, Y - 2, H + 2, ("honey", 1))
    cv.R(X - 1, Y - 1, W + 2, H + 1, T.INK)
    cv.R(X, Y, W, H, (color, 2))
    cv.V_(X, Y, H, (color, 3))
    cv.V_(X + W - 1, Y, H, (color, 1))
    if screen:
        gh = H - 15
        cv.R(X + 3, Y + 3, W - 6, gh, T.INK)
        cv.R(X + 4, Y + 4, W - 8, gh - 2, ("iron", 1))
        for j in range(gh - 2):                     # the mesh, and one glint
            for i in range((j % 2), W - 8, 2):
                cv.P(X + 4 + i, Y + 4 + j, ("iron", 0))
        for k in range(min(gh - 4, W - 10)):
            cv.P(X + W - 6 - k, Y + 5 + k, ("iron", 3))
        if lit:
            cv.Light(X + 4, Y + 4, W - 8, gh - 2, Y + 3 + gh // 2)
        cv.R(X + 3, Y + gh + 5, W - 6, H - gh - 8, (color, 1))
        cv.H_(X + 3, Y + gh + 5, W - 6, (color, 0))
        cv.H_(X + 3, B - 4, W - 6, (color, 3))
    else:
        for i in range(4, W - 2, 5):
            cv.V_(X + i, Y, H, (color, 1))
            cv.V_(X + i + 1, Y, H, (color, 3))
        for yy in (Y + 4, B - 6):                   # two braces and their nails
            cv.R(X + 1, yy, W - 2, 3, (color, 3))
            cv.H_(X + 1, yy + 3, W - 2, (color, 0))
            cv.P(X + 2, yy + 1, ("iron", 1))
            cv.P(X + W - 3, yy + 1, ("iron", 1))
    ky = Y + H // 2 + 3
    cv.R(X + W - 5, ky, 3, 3, T.INK)
    cv.R(X + W - 5, ky, 2, 2, ("gold", 3))


def flap(cv: T.Canvas, x: int, y: int, w: int, h: int, lit: bool, ramp: str = "canvas") -> None:
    """A screened window with its canvas flap rolled up above it."""
    X, Y, W, H = x * 2, y * 2, w * 2, h * 2
    cv.R(X - 2, Y - 2, W + 4, H + 4, T.INK)
    cv.R(X - 1, Y - 1, W + 2, H + 2, (ramp, 1))     # the stitched edge
    cv.R(X, Y, W, H, ("glass", 0))
    cv.R(X, Y + H // 2, W, H - H // 2, ("glass", 1))
    cv.H_(X + 1, Y + H - 1, W - 2, ("glass", 2))
    for k in range(min(H - 3, 6)):
        cv.P(X + W - 4 - k, Y + 2 + k, ("glass", 2))
    if lit:
        cv.Light(X, Y, W, H, Y + H // 2)
    cv.V_(X + W // 2, Y, H, ("iron", 0))            # the screen's one stay
    cv.R(X - 3, Y - 7, W + 6, 7, T.INK)             # the rolled flap
    for i, c in enumerate((4, 4, 3, 2, 1)):
        cv.H_(X - 2, Y - 6 + i, W + 4, (ramp, c))
    for tx in (X + 3, X + W - 5):                   # its ties
        cv.V_(tx, Y - 7, 7, ("honey", 1))
        cv.V_(tx + 1, Y - 7, 7, ("honey", 3))


# ------------------------------------------------------------- deck things
def towel(cv, x, b, a, z):
    """A towel over a short rail."""
    X, B = x * 2, b * 2
    cv.R(X - 2, B - 18, 22, 2, T.INK)
    cv.H_(X - 1, B - 18, 20, ("honey", 3))
    for px in (X - 2, X + 18):
        cv.R(px, B - 18, 2, 20, T.INK)
    cv.R(X + 2, B - 20, 14, 16, T.INK)
    for i in range(12):
        band = a if (i // 3) % 2 == 0 else z
        cv.V_(X + 3 + i, B - 19, 14 - (i % 3 == 1), (band, 3))
        cv.P(X + 3 + i, B - 16, (band, 2))
    cv.H_(X + 3, B - 19, 12, (z, 4 if len(T.RAMPS[z]) > 4 else 3))


def cooler(cv, x, b, a, z):
    X, B = x * 2, b * 2
    cv.R(X, B - 12, 20, 14, T.INK)
    cv.R(X + 1, B - 11, 18, 4, ("cream", 4))
    cv.H_(X + 1, B - 8, 18, ("cream", 2))
    cv.R(X + 1, B - 6, 18, 7, (a, 2))
    cv.H_(X + 1, B - 6, 18, (a, 1))
    cv.V_(X + 1, B - 5, 5, (a, 3))
    cv.R(X + 8, B - 8, 4, 4, T.INK)
    cv.H_(X + 9, B - 7, 2, ("iron", 3))


def pack(cv, x, b, a, z):
    X, B = x * 2, b * 2
    cv.R(X + 2, B - 18, 16, 20, T.INK)
    cv.R(X + 3, B - 17, 14, 18, (a, 2))
    cv.V_(X + 3, B - 17, 18, (a, 3))
    cv.H_(X + 4, B - 17, 12, (a, 3))
    cv.V_(X + 16, B - 16, 17, (a, 1))
    cv.R(X + 5, B - 8, 10, 7, T.INK)                # the lid pocket
    cv.R(X + 6, B - 7, 8, 5, (a, 1))
    cv.H_(X + 6, B - 7, 8, (a, 3))
    for sx in (X + 6, X + 13):                      # straps and buckles
        cv.V_(sx, B - 14, 6, ("honey", 2))
        cv.P(sx, B - 9, ("gold", 3))
    cv.R(X + 1, B - 23, 18, 6, T.INK)               # a rolled mat on top
    cv.H_(X + 2, B - 22, 16, (z, 3))
    cv.R(X + 2, B - 21, 16, 3, (z, 2))
    for sx in (X + 5, X + 14):
        cv.V_(sx, B - 22, 4, ("bark", 1))


def chair(cv, x, b, a, z):
    """A folding camp chair with a cloth back and seat."""
    X, B = x * 2, b * 2
    for px in (X, X + 16):
        cv.R(px - 1, B - 22, 4, 24, T.INK)
        cv.V_(px, B - 21, 22, ("honey", 3))
        cv.V_(px + 1, B - 21, 22, ("honey", 1))
    cv.R(X + 3, B - 22, 13, 10, T.INK)
    cv.R(X + 3, B - 21, 13, 7, (a, 3))
    cv.H_(X + 3, B - 15, 13, (a, 2))
    cv.R(X - 2, B - 10, 22, 7, T.INK)
    cv.R(X - 1, B - 9, 20, 2, (a, 4 if len(T.RAMPS[a]) > 4 else 3))
    cv.R(X - 1, B - 7, 20, 3, (a, 1))


def chest(cv, x, b, a, z):
    """A camp trunk with a lantern on it."""
    X, B = x * 2, b * 2
    cv.R(X, B - 10, 20, 12, T.INK)
    cv.R(X + 1, B - 9, 18, 10, (a, 2))
    cv.R(X + 1, B - 9, 18, 2, (a, 3))
    cv.H_(X + 1, B - 7, 18, (a, 1))
    for sx in (X + 3, X + 15):
        cv.V_(sx, B - 9, 10, ("iron", 2))
    cv.R(X + 8, B - 7, 4, 4, ("gold", 2))
    cv.P(X + 9, B - 6, T.INK)
    cv.R(X + 6, B - 20, 10, 11, T.INK)              # the lantern
    cv.R(X + 7, B - 18, 8, 7, ("gold", 3))
    cv.V_(X + 10, B - 18, 7, ("gold", 1))
    cv.H_(X + 7, B - 19, 8, ("iron", 2))
    cv.H_(X + 7, B - 11, 8, ("iron", 1))
    cv.H_(X + 8, B - 23, 6, T.INK)
    cv.V_(X + 8, B - 22, 3, T.INK)
    cv.V_(X + 13, B - 22, 3, T.INK)


def boots(cv, x, b, a, z):
    """A pair of hiking boots, toes to the right."""
    X, B = x * 2, b * 2
    for i in (0, 9):
        cv.R(X + i, B - 12, 7, 14, T.INK)
        cv.R(X + i + 5, B - 5, 5, 7, T.INK)
        cv.R(X + i + 1, B - 11, 5, 11, ("honey", 1))
        cv.V_(X + i + 1, B - 11, 11, ("honey", 2))
        cv.R(X + i + 3, B - 4, 6, 4, ("honey", 2))
        cv.H_(X + i + 4, B - 4, 4, ("honey", 3))
        cv.H_(X + i + 1, B, 8, ("bark", 1))          # the sole
        cv.H_(X + i + 1, B - 11, 5, ("crimson", 3))  # sock cuff
        for k in range(3):                           # laces
            cv.H_(X + i + 3, B - 9 + k * 2, 2, ("cream", 3))


def _end(cv, X, Y):
    """One split stick seen end on."""
    cv.R(X + 1, Y, 8, 8, T.INK)
    cv.R(X, Y + 1, 10, 6, T.INK)
    cv.R(X + 1, Y + 1, 8, 6, ("honey", 2))
    cv.R(X + 2, Y + 1, 6, 5, ("honey", 3))
    cv.R(X + 3, Y + 2, 4, 3, ("honey", 4))
    cv.R(X + 4, Y + 3, 2, 1, ("honey", 1))


def logs(cv, x, b, a, z):
    """A few sticks of stove wood, where there is little room."""
    for px, py in ((x, b - 3), (x + 4, b - 3), (x + 2, b - 6)):
        _end(cv, px * 2, py * 2)


def wood(cv, x, b, a, z):
    """Split stove wood."""
    for j, n in enumerate((3, 2, 1)):
        for i in range(n):
            _end(cv, (x + i * 4 + j * 2) * 2, (b - 3 - j * 3) * 2)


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
    camps.skirt(cv, s.get("camp"), wx + 3, base, ww - 6, seed)
    floor(cv, s.get("floor", "deck"), 1, base, w - 2, ground, seed)
    if s.get("full_deck"):                  # the deck out to the picture's edges
        for px in (1, w * 2 - 2):           # (the outline takes the last pixel)
            cv.R(px, base * 2, 1, 5, ("honey", 2))
    dx = s["door_x"]
    dh = min(s.get("door_h", 13), base - top - 3)
    plank_door(cv, dx, base - 1, dh, s.get("door", "wood"), screen=s.get("screen", True), lit=s.get("lit", False))
    if s.get("win_x") is not None:
        flap(cv, s["win_x"] - 4, top + 6, 8, 5, s.get("lit", False), cloth)
    for name, at, a, z in s.get("things", []):
        THINGS[name](cv, at, base, a, z)
    T.canvas_roof(cv, 1, w - 2, ridge, eave, cloth, inset=s.get("inset", 5))
    if trim:                                # a painted board along the eave
        for dy, c in enumerate((min(4, len(T.RAMPS[trim]) - 1), 3, 2, 1)):
            cv.H_(2, eave * 2 - 2 + dy, (w - 2) * 2, (trim, c))
    else:                                   # or the cloth's own hem, laced down
        cv.H_(2, eave * 2, (w - 2) * 2, (cloth, 2))
        for x in range(8, w * 2 - 8, 12):
            cv.R(x, eave * 2, 2, 2, ("honey", 1))
    cv.H_(2, eave * 2 + 2, (w - 2) * 2, T.INK)
    if trim:
        cv.roof[eave - 1:eave + 1] = False
    if s.get("patch"):                      # one neat sewn patch
        px, py = s["patch"]
        cv.R(px * 2, py * 2, 12, 10, ("canvas", 2))
        cv.R(px * 2 + 1, py * 2 + 1, 10, 8, ("canvas", 4))
        for k in range(1, 11, 3):                   # its stitches
            cv.P(px * 2 + k, py * 2 + 2, ("canvas", 1))
            cv.P(px * 2 + k, py * 2 + 7, ("canvas", 1))
        cv.roof[py:py + 5, px:px + 6] = True
    if s.get("pipe") is not None:
        T.stovepipe(cv, s["pipe"], 0, ridge + 6)
        collar(cv, s["pipe"], ridge + 6)
    camps.eave(cv, s.get("camp"), 1, w - 2, eave)
    camps.ropes(cv, s.get("camp"), 1, w - 2, eave, ground)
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
            post3(cv, px, top, base - top)
    if s.get("wall") not in ("wood", "open"):
        camps.skirt(cv, s.get("camp"), wx + 3, base, ww - 6, seed)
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
            plank_door(cv, dx, base - 1, min(15, base - top - 3), s.get("door", "wood"), screen=True, lit=s.get("door_lit", False))
        for x in s.get("lanterns", []):
            T.lantern(cv, x, base - 14)
    T.canvas_roof(cv, x0, x1, ridge, eave, inset=s.get("inset", 7), panel=11)
    if s.get("trim"):                       # a scalloped valance along the eave
        t = s["trim"]
        for x in range(x0 * 2, x1 * 2 + 2):
            deep = (2, 3, 4, 5, 5, 5, 5, 4, 3, 2, 1, 1)[(x - x0 * 2) % 12]
            cv.V_(x, eave * 2 - 2, 2 + deep, (t, 2))
            cv.V_(x, eave * 2 - 2, 2, (t, 4 if len(T.RAMPS[t]) > 4 else 3))
            cv.P(x, eave * 2 + deep - 1, (t, 1))
            cv.P(x, eave * 2 + deep, T.INK)
    else:
        cv.H_(x0 * 2, eave * 2, (x1 - x0 + 1) * 2, ("canvas", 2))
        for x in range(x0 * 2 + 8, x1 * 2 - 4, 12):
            cv.R(x, eave * 2, 2, 2, ("honey", 1))
        cv.H_(x0 * 2, eave * 2 + 2, (x1 - x0 + 1) * 2, T.INK)
    camps.eave(cv, s.get("camp"), x0, x1, eave)
    if pipe is not None:
        T.stovepipe(cv, pipe, 0, ridge + 6)
        collar(cv, pipe, ridge + 6)
    if s.get("sign"):
        T.sign(cv, s.get("sign_x", (x0 + x1) // 2), eave + s.get("sign_drop", -4), s["sign"], room=x1 - x0 - 10)
    if dx is not None:
        T.steps(cv, dx, base + 1, ground, w=13, ramp="stone" if s.get("floor") == "stone" else "honey")
    if s.get("extra"):
        s["extra"](cv, s, seed, eave, base, ground)
    cv.outline()
    return cv


def post3(cv, x: int, y: int, h: int) -> None:
    """A squared corner post."""
    X, Y, H = x * 2, y * 2, h * 2
    cv.R(X, Y, 6, H, ("honey", 2))
    cv.V_(X, Y, H, ("honey", 4))
    cv.V_(X + 1, Y, H, ("honey", 3))
    cv.V_(X + 5, Y, H, ("honey", 0))
    for k in range(3, H - 4, 11):
        cv.V_(X + 3, Y + k, 4, ("honey", 1))


def collar(cv, x: int, y: int) -> None:
    """The plate where a stovepipe leaves the canvas."""
    X, Y = x * 2, y * 2
    cv.R(X - 8, Y, 18, 4, ("iron", 1))
    cv.H_(X - 7, Y, 16, ("iron", 3))
    cv.H_(X - 7, Y + 1, 16, ("iron", 2))


def openside(cv: T.Canvas, x: int, y: int, w: int, h: int) -> None:
    """The dining hall with its walls rolled up: long tables inside."""
    X, Y, W, H = x * 2, y * 2, w * 2, h * 2
    cv.R(X, Y, W, H, ("iron", 0))
    cv.R(X, Y + H // 2, W, H - H // 2, ("bark", 0))
    ty = Y + H - 22
    for i in range(X + 6, X + W - 28, 34):
        for lx in (i + 3, i + 22):                  # trestle legs
            cv.R(lx, ty + 4, 3, 12, ("honey", 1))
            cv.V_(lx, ty + 4, 12, ("honey", 2))
        cv.R(i, ty, 28, 2, ("honey", 4))
        cv.R(i, ty + 2, 28, 2, ("honey", 2))
        cv.R(i, ty + 10, 28, 2, ("wood", 2))        # the bench
        for k in (5, 18):                           # plates and cups
            cv.H_(i + k, ty - 1, 6, ("cream", 4))
            cv.H_(i + k + 1, ty - 2, 4, ("cream", 3))
        cv.R(i + 13, ty - 7, 4, 7, ("navy", 3))
        cv.V_(i + 13, ty - 7, 7, ("navy", 4))
    for i, c in enumerate((4, 4, 3, 3, 2, 1)):      # the rolled wall
        cv.H_(X, Y + 1 + i, W, ("canvas", c))
    for i in range(X, X + W, 34):
        cv.R(i, Y, 6, H, ("honey", 2))
        cv.R(i, Y, 2, H, ("honey", 3))
        cv.V_(i + 5, Y, H, ("honey", 0))
        cv.V_(i + 6, Y + 8, H - 8, T.INK)
        cv.V_(i + 2, Y + 3, 4, ("bark", 1))         # ties round the roll
    cv.R(X, Y + H - 8, W, 8, ("honey", 2))
    cv.H_(X, Y + H - 8, W, ("honey", 4))
    for i in range(X + 9, X + W, 13):
        cv.V_(i, Y + H - 7, 6, ("honey", 1))
    cv.H_(X, Y + H - 1, W, ("honey", 1))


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
    "may_lake/staff_tent_0": {"paint": tent, "full_deck": True, "eave": 18, "ridge": 5, "floor": "piers", "floor_h": 5, "door_x": 17,
                              "things": [("boots", 23, "", "")], "door_h": 11},
    "may_lake/staff_tent_1": {"paint": tent, "full_deck": True, "eave": 18, "ridge": 5, "floor": "piers", "floor_h": 5, "door_x": 17,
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
camps.assign(TENTS)
