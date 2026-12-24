"""The small flying and swimming things, at the game's own grain (one art
pixel to a game pixel): butterflies, dragonflies, grasshoppers, a bumblebee,
a bat, and trout seen in the water. One sheet, assets/sprites/critters.png,
of 24x24 cells (scripts/world/critter_sheet.gd has its rows and frames).
Everything with a head faces right; the game mirrors it.
"""
from __future__ import annotations

import numpy as np

from pose import EYE, Fig, add, mix, rgb

CELL = 24
COLUMNS = 4


def _fig():
    # x = 0 in the middle, y = 0 three pixels up from the bottom of the cell
    return Fig(CELL, CELL, 20, 12)


def _alpha(img, colour_px, alpha):
    img[colour_px, 3] = alpha
    return img


# ------------------------------------------------------------ butterflies

## Field marks. "fore"/"hind" are the upperside, "under" the folded wings.
BUTTERFLIES = {
    # western tiger swallowtail: yellow, black tiger stripes, black borders,
    # tails on the hindwings
    "tiger_swallowtail": {"fore": "f4d44a", "hind": "f4d44a", "edge": "2e2430", "stripes": "2e2430", "tails": True, "spot": "4a7ad8", "under": "f0dc80", "size": 1.12},
    # California sister: dark, a white band down both wings, an orange patch
    # inside the forewing tip
    "california_sister": {"fore": "3a2c34", "hind": "3a2c34", "band": "f4f0e4", "tip_patch": "e8862c", "under": "7a6a88", "size": 1.0},
    # Lorquin's admiral: black with a cream band, the orange running right out
    # to the very tip
    "lorquins_admiral": {"fore": "30262c", "hind": "30262c", "band": "f0e8d0", "tip": "e8862c", "under": "9a5a3a", "size": 0.95},
    # cabbage white: white, a charcoal forewing tip and one dot
    "cabbage_white": {"fore": "f6f3e6", "hind": "f6f3e6", "tip": "70686e", "dot": "4a4248", "under": "e8e6b4", "size": 0.86},
    # California tortoiseshell: ragged orange with black blotches and a dark
    # border; underside like dead bark
    "california_tortoiseshell": {"fore": "d8742a", "hind": "cc6a28", "edge": "3a2a26", "blotch": "2e2226", "ragged": True, "under": "5a4a42", "size": 0.95},
    # mourning cloak: maroon-brown, a cream border with blue dots inside it
    "mourning_cloak": {"fore": "5a2c30", "hind": "5a2c30", "border": "efd98c", "dots": "6a9ae8", "ragged": True, "under": "44343a", "size": 1.05},
    # Behr's sulphur: the high meadows' greenish sulphur
    "behrs_sulphur": {"fore": "a8c46c", "hind": "b4cc78", "edge": "6a7a4a", "dot": "f4f0e0", "under": "c4d47c", "size": 0.82},
    # Sierra Nevada parnassian: waxy white, gray checks, red spots
    "sierra_parnassian": {"fore": "eeece2", "hind": "eeece2", "checks": "6a646c", "red": "d8402c", "under": "e4e0d2", "size": 1.0},
    # Boisduval's blue: a small blue, dark margin, white fringe
    "boisduvals_blue": {"fore": "6a8ee0", "hind": "7a9ce4", "edge": "3a3a66", "fringe": "f4f2ec", "under": "c8c4c0", "under_dots": "3a3238", "size": 0.66},
}
BUTTERFLY_ORDER = list(BUTTERFLIES)


def _mirror(pts, side):
    return [(x * side, y) for x, y in pts]


def butterfly(look: dict, frame: int):
    """0 spread flat, 1 wings half up, 2 nearly shut (as it flies); 3 shut
    over its back, seen side on, standing and sipping."""
    f = _fig()
    s = look["size"]
    if frame == 3:
        return _folded(f, look, s)
    w = [1.0, 0.72, 0.36][frame]
    cy = -10.0 - frame * 0.5
    up = frame * 0.9
    wings = []
    for side in (-1, 1):
        fore = [(0.4, -0.5), (3.0 * w, -5.6 - up), (9.6 * w, -7.4 - up), (10.0 * w, -4.4 - up * 0.6), (6.4 * w, 0.0), (0.8, 1.0)]
        hind = [(0.4, 0.2), (6.4 * w, 0.0), (7.6 * w, 3.4), (4.6 * w, 6.6), (1.4 * w, 5.8), (0.4, 2.0)]
        if look.get("ragged"):
            fore = fore[:3] + [(8.2 * w, -5.6 - up), (10.2 * w, -3.4 - up * 0.5)] + fore[4:]
            hind = hind[:2] + [(8.4 * w, 3.0), (6.0 * w, 3.8), (5.2 * w, 7.0)] + hind[4:]
        for shape, color in ((hind, look["hind"]), (fore, look["fore"])):
            pts = [(x * s * side, cy + y * s) for x, y in shape]
            m = f.paint(f.poly(pts), color, 1.4, 0, True)
            wings.append((side, color == look["fore"] and shape is fore, shape, m))
    for side, is_fore, shape, m in wings:
        def p(x, y):
            return (x * w * s * side, cy + (y - (up if y < 0 else 0)) * s)
        if look.get("edge"):
            outer = shape[1:-1]
            f.mark(f.path([(x * s * side, cy + y * s) for x, y in outer], [0.9] * len(outer)), look["edge"], m)
        if look.get("border"):
            outer = shape[1:-1]
            line = [(x * s * side, cy + y * s) for x, y in outer]
            f.mark(f.path(line, [1.35] * len(line)), look["border"], m, 1)
            for x, y in ([(7.6, -4.6), (5.6, -1.4)] if is_fore else [(5.4, 2.0), (3.6, 4.4)]):
                f.speckle([p(x, y)], look["dots"])
        if look.get("stripes"):
            for a, b in ([((3.0, -5.6), (2.4, -0.4)), ((6.2, -6.6), (4.8, -2.4))] if is_fore else [((3.4, 0.0), (2.2, 3.4))]):
                f.mark(f.cap(p(*a), p(*b), 0.55), look["stripes"], m)
        if look.get("band"):
            a, b = ((6.6, -5.0), (2.6, 0.4)) if is_fore else ((3.4, 0.8), (1.8, 4.6))
            f.mark(f.cap(p(*a), p(*b), 0.95 * max(w, 0.6)), look["band"], m, 1)
        if look.get("tip_patch") and is_fore:
            f.mark(f.ell(p(7.6, -5.6), 1.9 * max(w, 0.5), 1.5), look["tip_patch"], m, 1)
        if look.get("tip") and is_fore:
            f.mark(f.ell(p(9.4, -6.6), 3.0 * max(w, 0.5), 2.6), look["tip"], m, 0)
        if look.get("dot") and is_fore:
            f.speckle([p(5.6, -3.4)], look["dot"])
        if look.get("dot") and not is_fore:
            f.speckle([p(4.0, 2.4)], look["dot"])
        if look.get("blotch"):
            for x, y in ([(3.4, -4.2), (6.4, -5.4), (4.4, -1.6)] if is_fore else [(3.4, 2.0)]):
                f.mark(f.ell(p(x, y), 1.1 * max(w, 0.5), 0.9), look["blotch"], m)
        if look.get("checks"):
            for x, y in ([(3.6, -4.0), (6.2, -5.6), (8.4, -6.0)] if is_fore else []):
                f.mark(f.ell(p(x, y), 0.9, 0.9), look["checks"], m)
            f.speckle([p(5.0, -2.2) if is_fore else p(4.2, 2.6)], look["red"])
            f.speckle([add(p(5.0, -2.2) if is_fore else p(4.2, 2.6), (side, 0))], look["red"])
        if look.get("fringe"):
            outer = shape[2:-1]
            for x, y in outer:
                f.speckle([(x * s * side - side * 0.6, cy + y * s)], look["fringe"])
        if look.get("spot") and not is_fore:
            f.speckle([p(3.4, 5.0)], look["spot"])
            f.speckle([p(2.0, 4.6)], "e8702c")
        if look.get("tails") and not is_fore:
            a = (4.4 * w * s * side, cy + 6.2 * s)
            f.stroke(a, (a[0] + side * 1.0 * w, a[1] + 2.4), look["edge"])
    body = "3a2c34"
    f.paint(f.cap((0, cy - 1.6 * s), (0, cy + 3.6 * s), 0.9 * s), body, 1.2, 0, True)
    for side in (-1, 1):
        f.stroke((side * 0.6, cy - 3.0 * s), (side * 2.8, cy - 6.6 * s), "3a2c34")
        f.dot(side * 2.8, cy - 7.0 * s, "8a6a50")
    return f.image()


def _folded(f, look, s):
    under = look["under"]
    hind = [(-0.6, -5.0), (-6.4, -8.6), (-8.0, -5.2), (-5.6, -2.8), (-1.0, -3.4)]
    fore = [(-0.4, -5.6), (-2.6, -13.6), (-6.6, -15.0), (-7.0, -10.6), (-3.4, -6.2)]
    for shape in (fore, hind):
        m = f.paint(f.poly([(x * s, y * s - (1.0 - s) * 3) for x, y in shape]), under, 1.6, 0, True)
        edge = look.get("edge") or look.get("border") or look.get("checks")
        if edge:
            line = [(x * s, y * s - (1.0 - s) * 3) for x, y in shape[1:4]]
            f.mark(f.path(line, [0.8] * len(line)), edge, m)
        if look.get("stripes"):
            f.mark(f.cap((-3.0 * s, -12.0 * s), (-2.4 * s, -6.0 * s), 0.5), look["stripes"], m)
        if look.get("band"):
            f.mark(f.cap((-6.0 * s, -11.0 * s), (-3.0 * s, -5.0 * s), 0.8), look["band"], m, 1)
        if look.get("red"):
            f.speckle([(-4 * s, -6 * s), (-4 * s, -10 * s)], look["red"])
        if look.get("under_dots"):
            f.speckle([(-3 * s, -7 * s), (-5 * s, -6 * s), (-4 * s, -10 * s), (-5 * s, -12 * s)], look["under_dots"])
    if look.get("tails"):
        f.stroke((-7.6 * s, -5.0 * s), (-10.0 * s, -3.6 * s), "2e2430")
    body = "3a2c34"
    f.paint(f.cap((-3.2 * s, -2.6), (1.6 * s, -4.2), 0.9 * s), body, 1.0, 0, True)
    f.paint(f.ell((2.6 * s, -4.8), 1.2, 1.2), body, 1.0)
    for x in (-2.0, 0.0, 1.0):
        f.dot(x, -2, body)
        f.dot(x + 0.4, -1, body)
    f.stroke((3.2 * s, -5.8), (5.6 * s, -10.0), body)
    f.stroke((3.8 * s, -4.2), (5.6, -1.4), "8a6a50")  # the proboscis, sipping
    f.dot(3.0 * s, -5.2, EYE)
    return f.image()


# ------------------------------------------------------------ dragonflies

DRAGONS = {
    "darner": {"body": "3a84d0", "head": "6ac0e0", "rings": "1e3a66"},
    "skimmer": {"body": "b0662c", "head": "c8925a", "rings": "5a3420"},
    "high_darner": {"body": "4a9aa8", "head": "8ad0c0", "rings": "24444e"},
    "four_spot": {"body": "a8883c", "head": "c4ac6a", "rings": "4a3a20", "spots": "4a3020"},
}
DRAGON_ORDER = list(DRAGONS)
WING = "dcecf8"


def dragonfly(look: dict, frame: int):
    """0 wings up, 1 wings down, 2 perched with them held flat."""
    f = _fig()
    cy = -10.0
    shapes = {
        0: [((1.0, cy - 1), (4.5, cy - 8.5)), ((-1.0, cy - 1), (-4.5, cy - 8.0))],
        1: [((1.0, cy + 1), (4.0, cy + 7.0)), ((-1.0, cy + 1), (-4.5, cy + 6.5))],
        2: [((1.0, cy - 1), (2.0, cy - 9.0)), ((-1.0, cy - 1), (-4.0, cy - 8.0)),
            ((1.0, cy + 1), (2.0, cy + 9.0)), ((-1.0, cy + 1), (-4.0, cy + 8.0))],
    }[frame]
    wing_masks = []
    for a, b in shapes:
        m = f.paint(f.path([a, mix(a, b, 0.55), b], [0.5, 1.5, 0.9]), WING, 1.0)
        wing_masks.append(m)
        if look.get("spots"):
            f.mark(f.ell(mix(a, b, 0.6), 0.9, 0.9), look["spots"], m)
    bm = f.paint(f.path([(-10.5, cy + 0.4), (-2.0, cy)], [0.55, 1.0]), look["body"], 1.2, 0, True)
    for x in (-8.5, -6.0, -3.5):
        f.mark(f.cap((x, cy - 1.5), (x, cy + 1.5), 0.45), look["rings"], bm)
    f.paint(f.ell((0.4, cy), 2.4, 1.8), look["body"], 1.8, 0, True)
    f.paint(f.ell((3.6, cy - 0.2), 1.7, 1.7), look["head"], 1.6, 0, True)
    f.dot(4.0, cy - 1.0, EYE)
    img = f.image()
    wings = np.zeros(img.shape[:2], bool)
    for m in wing_masks:
        wings |= f.whole(m)
    wings &= np.all(np.abs(img[..., :3].astype(int) - np.array(rgb(WING))) < 60, axis=-1)
    return _alpha(img, wings, 165)


# ------------------------------------------------------------ grasshoppers

HOPPERS = {"meadow": "e8e2c8", "red": "e0662c", "yellow": "e8c23a"}
HOPPER_ORDER = list(HOPPERS)


def grasshopper(wing: str, frame: int):
    """0 sitting; 1 and 2 in the air, hindwings flashing up and down."""
    f = _fig()
    coat, dark = "8a7a4a", "4e4230"
    y = -3.0
    if frame:
        d = -1 if frame == 1 else 1
        for dx, dim in ((1.6, 1), (-0.6, 0)):
            tip = (-6.0 + dx, y + d * 6.0)
            m = f.paint(f.poly([(0.0 + dx, y), (-1.0 + dx, y + d * 5.0), tip, (-4.0 + dx, y + d * 1.0)]), wing, 1.6, dim, True)
            f.mark(f.cap((-1.0 + dx, y + d * 5.0), tip, 0.8), dark, m)
    f.paint(f.path([(-4.6, y + 0.4), (1.0, y)], [0.9, 1.6]), coat, 1.6, 0, True)
    f.paint(f.ell((2.8, y - 0.6), 1.7, 1.7), coat, 1.6, 0, True)
    # the long hind leg: folded up, or trailing
    knee = (-3.4, y - 3.4) if not frame else (-4.6, y + 0.6)
    foot = (-4.6, -0.6) if not frame else (-8.0, y + 2.0)
    f.paint(f.path([(0.0, y + 0.4), knee], [1.0, 0.6]), coat, 1.0, 0, True)
    f.stroke(knee, foot, dark)
    if not frame:
        f.stroke((1.4, y + 1.4), (2.0, -0.6), dark)
        f.stroke((3.0, y + 0.8), (4.2, -0.6), dark)
    f.stroke((3.8, y - 1.8), (6.0, y - 4.0), dark)
    f.dot(3.4, y - 1.2, EYE)
    return f.image()


# ------------------------------------------------------------ bumblebee, bat

def bee(frame: int):
    """A yellow-faced bumblebee: a yellow face and collar, black body, one
    yellow band near the tail."""
    f = _fig()
    y = -10.0
    d = -1.0 if frame % 2 == 0 else 0.6
    wm = f.paint(f.ell((-0.8, y - 3.0 + (0 if frame % 2 == 0 else 1.4)), 1.6, 2.4 + d * -0.4, -30), WING, 1.2)
    m = f.paint(f.ell((-1.2, y), 3.6, 2.8), "2c2630", 2.8, 0, True)
    f.mark(f.ell((-3.0, y), 0.8, 3.2), "f0c43a", m, 1)
    f.mark(f.ell((1.0, y - 0.6), 1.3, 2.6), "f0c43a", m, 1)
    f.paint(f.ell((2.8, y + 0.2), 1.6, 1.7), "f0d05a", 1.6, 0, True)
    f.dot(3.2, y, EYE)
    for x in (-2.0, 0.0, 1.6):
        f.dot(x, y + 3.2, "2c2630")
    img = f.image()
    wm = f.whole(wm) & np.all(np.abs(img[..., :3].astype(int) - np.array(rgb(WING))) < 60, axis=-1)
    return _alpha(img, wm, 170)


def bat(frame: int):
    """From below against the dusk: wings up, level, down, level."""
    f = _fig()
    y = -10.0
    lift = [-4.6, -0.6, 3.4, -0.6][frame]
    span = [8.6, 10.6, 8.0, 9.6][frame]
    fur, skin = "4a3a3c", "3a2e38"
    for side in (-1, 1):
        wrist = (side * span * 0.55, y + lift * 0.7 - 1.4)
        tip = (side * span, y + lift)
        f.paint(f.poly([(side * 1.0, y - 1.4), wrist, tip, (side * span * 0.72, y + lift * 0.6 + 1.4),
                        (side * span * 0.5, y + lift * 0.3 + 0.6), (side * span * 0.34, y + lift * 0.2 + 2.6), (side * 1.0, y + 1.6)]), skin, 1.2)
        f.stroke((side * 1.4, y - 1.2), wrist, "6a5056")
        f.stroke(wrist, tip, "6a5056")
    f.paint(f.ell((0, y + 0.4), 1.9, 2.6), fur, 2.0, 0, True)
    f.paint(f.ell((0, y - 2.6), 1.7, 1.5), fur, 1.6, 0, True)
    f.paint(f.poly([(-2.0, y - 3.0), (-1.8, y - 5.6), (-0.2, y - 3.6)]), fur, 0.8)
    f.paint(f.poly([(2.0, y - 3.0), (1.8, y - 5.6), (0.2, y - 3.6)]), fur, 0.8)
    return f.image()


# ------------------------------------------------------------ fish in water

WATER_TROUT = {
    "rainbow": {"back": "5e7a50", "side": "d8d4c0", "stripe": "e07a8c"},
    "brown": {"back": "8a6a34", "side": "d8ac54", "stripe": None},
    "brook": {"back": "3e5640", "side": "d87a3c", "stripe": None},
}
TROUT_ORDER = list(WATER_TROUT)


def leaper(look: dict, frame: int):
    """A trout clear of the water: 0 nose up going out, 1 level at the top,
    2 nose down going back in."""
    f = _fig()
    y = -9.0
    a = [-32.0, 0.0, 32.0][frame]
    import math
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))

    def p(x, dy):
        return (x * c - dy * s, y + x * s + dy * c)

    f.paint(f.poly([p(-4.6, 0), p(-8.4, -2.8), p(-7.2, 0), p(-8.4, 2.8)]), look["back"], 1.2, 0, True)
    m = f.paint(f.path([p(-5, 0), p(-1, 0), p(3, 0), p(6.4, 0.3)], [0.8, 2.2, 2.3, 1.0]), look["side"], 2.2, 0, True)
    f.mark(f.path([p(-6, -1.8), p(0, -2.1), p(6, -1.4)], [1.0, 1.3, 0.9]), look["back"], m)
    if look["stripe"]:
        f.mark(f.path([p(-4, 0), p(3.4, 0)], [0.6, 0.6]), look["stripe"], m, 1)
    else:
        f.speckle([p(-2, -1), p(0, 0.4), p(2, -0.6)], "7a2c24")
    f.paint(f.poly([p(-0.4, -2.0), p(-2.4, -3.8), p(1.6, -2.4)]), look["back"], 1.0)
    f.dot(*p(4.6, -0.6), EYE)
    return f.image()


def shadow_fish(frame: int):
    """A trout holding in the current, seen from above through the water:
    a dim shape, its tail working."""
    f = _fig()
    y = -10.0
    w = [-1.6, 0.0, 1.6, 0.0][frame]
    f.paint(f.path([(-7.6, y + w), (-5.0, y + w * 0.4), (-1.0, y), (3.0, y), (6.0, y)], [0.3, 0.9, 2.1, 2.3, 1.2]), "26383a", 2.0)
    f.paint(f.poly([(-6.6, y + w * 0.8), (-9.6, y + w - 2.0), (-8.8, y + w), (-9.6, y + w + 2.0)]), "26383a", 1.0)
    for side in (-1, 1):
        f.paint(f.poly([(1.0, y + side * 1.6), (-1.4, y + side * 3.8), (2.6, y + side * 1.8)]), "26383a", 0.8)
    img = f.image(rim=False)
    img[img[..., 3] > 0, 3] = 120
    return img


def rows() -> list[list[np.ndarray]]:
    out = [[butterfly(BUTTERFLIES[k], i) for i in range(4)] for k in BUTTERFLY_ORDER]
    out += [[dragonfly(DRAGONS[k], i) for i in range(3)] for k in DRAGON_ORDER]
    out += [[grasshopper(HOPPERS[k], i) for i in range(3)] for k in HOPPER_ORDER]
    out += [[bee(i) for i in range(2)], [bat(i) for i in range(4)]]
    out += [[leaper(WATER_TROUT[k], i) for i in range(3)] for k in TROUT_ORDER]
    out += [[shadow_fish(i) for i in range(4)]]
    return out


def critters() -> np.ndarray:
    all_rows = rows()
    out = np.zeros((CELL * len(all_rows), CELL * COLUMNS, 4), np.uint8)
    for r, row in enumerate(all_rows):
        for c, cell in enumerate(row):
            out[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL] = cell
    return out
