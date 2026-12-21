"""The Ahwahnee, the LeConte Memorial Lodge and the Glacier Point Hotel's
foundations, painted at full size with fine.py's parts.

Unlike the specs, positions here are game pixels. Each keeps its old
picture's size, door and footprint, so the scenes don't change.
"""
from __future__ import annotations

import math

import fine as F
import kit as T

INK = T.INK
h2 = T.h2


# ============================================================ The Ahwahnee
def _sash(cv, x, y, w, h, lit, seed, bars=2, arch=False):
    """A casement in a dark frame on a granite or cream sill."""
    cv.R(x - 2, y - 2, w + 4, h + 4, INK)
    cv.R(x - 1, y - 1, w + 2, h + 2, ("cedar", 1))
    cv.H_(x - 1, y - 1, w + 2, ("cedar", 3))
    for j in range(h):
        c = 2 if j < h // 3 else 1
        cv.H_(x, y + j, w, ("glass", c))
    for k in range(min(w, h) - 3):                  # the sky in the pane
        if k < w - 1:
            cv.P(x + w - 3 - k, y + 1 + k, ("glass", 3))
    cv.H_(x, y, w, ("glass", 0))
    if lit:
        cv.Light(x, y, w, h, y + h // 2)
    for i in range(1, bars):
        cv.V_(x + i * w // bars, y, h, ("cedar", 1))
    cv.H_(x, y + h * 2 // 5, w, ("cedar", 1))
    if arch:
        for i, cut in enumerate((4, 2, 1)):
            cv.H_(x, y + i, cut, ("cedar", 1))
            cv.H_(x + w - cut, y + i, cut, ("cedar", 1))
    cv.H_(x - 2, y + h + 1, w + 4, ("stone", 5))
    cv.H_(x - 2, y + h + 2, w + 4, ("stone", 3))
    cv.H_(x - 2, y + h + 3, w + 4, INK)


def _timber(cv, x, y, w, h, seed):
    """Concrete stained and grained to look like redwood siding."""
    cv.R(x, y, w, h, ("cedar", 2))
    for j in range(y, y + h, 5):
        cv.H_(x, j, w, ("cedar", 1))
        cv.H_(x, j + 1, w, ("cedar", 3))
    for i in range(w * h // 130):
        px, py = x + int(h2(i, 1, seed) * (w - 6)), y + 2 + int(h2(i, 2, seed) * (h - 4))
        cv.H_(px, py, 3 + i % 4, ("cedar", 1 if i % 3 else 3))


def _beam(cv, x, y, w, h=5):
    cv.R(x, y, w, h, ("wood", 3))
    cv.H_(x, y, w, ("wood", 4))
    cv.H_(x, y + h - 2, w, ("wood", 1))
    cv.H_(x, y + h - 1, w, INK)
    for i in range(x + 7, x + w - 3, 16):
        cv.R(i, y + 1, 3, 2, ("cedar", 1))


def _frieze(cv, x, y, w):
    """The stencilled spandrel band: stepped diamonds in red, gold and blue."""
    cv.R(x, y, w, 17, ("bark", 1))
    cv.H_(x, y, w, ("gold", 2))
    cv.H_(x, y + 1, w, ("crimson", 2))
    cv.H_(x, y + 15, w, ("crimson", 2))
    cv.H_(x, y + 16, w, ("gold", 1))
    cx = x + 10
    while cx < x + w - 8:
        for d in range(-6, 7):
            r = 6 - abs(d)
            step = r - r % 2
            cv.H_(cx - step, y + 8 + d, step * 2 + 1, ("crimson", 3 if d < 0 else 2))
        for d in range(-3, 4):
            r = 3 - abs(d)
            cv.H_(cx - r, y + 8 + d, r * 2 + 1, ("gold", 3 if d < 0 else 2))
        cv.R(cx - 1, y + 7, 3, 3, ("glass", 2))
        nx = cx + 10
        if nx < x + w - 4:
            for d in range(-3, 4):
                cv.H_(nx - 2, y + 8 + d, 1 + 3 - abs(d), ("glass", 3 if d < 0 else 2))
        cx += 20


def _slates(cv, x0, x1, y0, y1, slope, seed):
    """A hipped slate roof, its ends falling `slope` rows per pixel."""
    for y in range(y0, y1 + 1):
        inset = int((y1 - y) / slope)
        a, b = x0 + inset, x1 - inset
        F._course(cv, "sage", a, b, y, y1, seed, course=6, tile=9)
        cv.H_(a, y, 2, ("sage", 4))
        cv.H_(b - 3, y, 4, ("sage", 1))
        cv.P(a - 1, y, INK)
        cv.P(b + 1, y, INK)
        cv.Roof(a, y, b - a + 1)
    inset = int((y1 - y0) / slope)
    a, b = x0 + inset, x1 - inset
    for dy, c in enumerate((4, 4, 3, 1)):
        cv.H_(a, y0 + dy, b - a + 1, ("sage", c))
    cv.H_(a, y0 - 1, b - a + 1, INK)
    cv.R(x0, y1 + 1, x1 - x0 + 1, 2, ("cedar", 3))
    cv.R(x0, y1 + 3, x1 - x0 + 1, 2, ("cedar", 1))
    cv.H_(x0, y1 + 5, x1 - x0 + 1, INK)


def _dormer(cv, cx, peak, base, half, seed, lit=True, window=True):
    """A steep timbered gable breaking the roof."""
    n = base - peak
    for i in range(n + 1):
        y, w = peak + i, max(1, round(half * i / n))
        cv.H_(cx - w - 2, y, w * 2 + 5, INK)
        cv.H_(cx - w - 1, y, w + 1, ("sage", 4 if i % 6 else 2))
        cv.H_(cx + 1, y, w + 1, ("sage", 2 if i % 6 else 1))
        inner = w - 8
        if inner >= 0:
            cv.H_(cx - inner - 2, y, inner * 2 + 5, INK)
            cv.H_(cx - inner - 1, y, inner + 1, ("wood", 4))
            cv.H_(cx + 1, y, inner + 1, ("wood", 2))
        if inner >= 4:
            core = inner - 3
            cv.H_(cx - core, y, core * 2 + 1, ("cedar", 2))
            for x in range(cx - core, cx + core + 1):
                if (x - cx) % 7 == 0:
                    cv.P(x, y, ("cedar", 1))
                elif (x - cx) % 7 == 1:
                    cv.P(x, y, ("cedar", 3))
        cv.Roof(cx - w - 1, y, w * 2 + 3)
    _beam(cv, cx - half + 8, base - 5, half * 2 - 15)
    if window:
        _sash(cv, cx - 7, base - 23, 14, 15, lit, seed)
    cv.V_(cx, peak - 5, 6, ("iron", 2))


def _pier(cv, x, y, w, h, seed):
    """One of the granite piers that rise through the walls."""
    cv.R(x - 1, y, w + 2, h, INK)
    F._masonry(cv, x, y, w, h, seed, "stone", course=11, light=1, grain=(9, 11))
    cv.R(x, y, 2, h, ("stone", 5))
    cv.Shade(x + w - 5, y, 5, h, -1)


def _chimney(cv, cx, top, bottom, seed):
    x, w = cx - 13, 26
    _pier(cv, x, top + 8, w, bottom - top - 8, seed)
    cv.R(x - 4, top, w + 8, 10, INK)
    cv.H_(x - 3, top + 1, w + 6, ("stone", 5))
    cv.R(x - 3, top + 2, w + 6, 4, ("stone", 4))
    cv.R(x - 3, top + 6, w + 6, 3, ("stone", 2))
    for px in (cx - 8, cx + 2):
        cv.R(px - 1, top - 6, 8, 7, INK)
        cv.R(px, top - 5, 6, 5, ("cedar", 3))
        cv.V_(px + 4, top - 5, 5, ("cedar", 1))


def _wing(cv, x, w, top, eave, ground, seed, gable):
    stone_top = 280
    _slates(cv, x + 2, x + w - 3, top, eave, 2.6 if gable else 2.2, seed)
    _timber(cv, x + 2, eave + 6, w - 4, stone_top - 18 - eave - 6, seed)
    cv.Shade(x + 2, eave + 6, w - 4, 6, -1)
    cols = (x + 17, x + w // 2 - 7, x + w - 31)
    rows = [eave + 15] if stone_top - eave < 90 else [eave + 13, eave + 47]
    for j, wy in enumerate(rows):
        for i, wx in enumerate(cols):
            _sash(cv, wx, wy, 14, 19, h2(i + x, j, 3) < 0.4, seed)
        if len(rows) > 1 and j == 0:
            _beam(cv, x + 2, wy + 25, w - 4)
    for px in (x + 8, x + w // 2 - 19, x + w // 2 + 16, x + w - 12):
        cv.R(px, eave + 6, 4, stone_top - 24 - eave, ("wood", 3))
        cv.V_(px, eave + 6, stone_top - 24 - eave, ("wood", 4))
        cv.V_(px + 3, eave + 6, stone_top - 24 - eave, ("wood", 1))
    _frieze(cv, x + 2, stone_top - 18, w - 4)
    cv.R(x + 1, stone_top - 1, w - 2, ground - stone_top + 2, INK)
    F._masonry(cv, x + 2, stone_top, w - 4, ground - stone_top, seed + 2, "stone", course=13, light=0, grain=(14, 16))
    cv.Shade(x + 2, stone_top, w - 4, 4, -1)
    if gable:
        _dormer(cv, x + w // 2, top - 9, eave + 2, 34, seed)
        for wx in (x + 24, x + w - 40):
            _sash(cv, wx, 304, 16, 30, h2(wx, 1, 9) < 0.5, seed)
    else:
        for i in range(3):
            _sash(cv, x + 19 + i * 29, 305, 18, 62, h2(x + i, 2, 9) < 0.7, seed, bars=3, arch=True)


def _shrubs(cv, ground, skip):
    x, i = 14, 0
    while x < cv.W - 18:
        if skip[0] - 10 < x < skip[1] + 4:
            x = skip[1] + 6
            continue
        tall = h2(i, 1, 41) < 0.14
        r = 9 + int(h2(i, 2, 41) * 6)
        cy = ground + 4
        if tall:
            for y in range(ground - 24, ground + 12):
                half = 1 + (y - ground + 24) * 8 // 36
                half -= (y % 7) // 3
                cv.H_(x - half - 1, y, half * 2 + 3, INK)
                cv.H_(x - half, y, half + 1, ("green", 3 if y % 7 < 3 else 2))
                cv.H_(x + 1, y, half, ("green", 1))
        else:
            for dy in range(-r, r // 2 + 1):
                half = int(math.sqrt(max(0, r * r - dy * dy * 1.7)) * 1.25)
                if half < 1:
                    continue
                cv.H_(x - half - 1, cy + dy, half * 2 + 3, INK)
                cv.H_(x - half, cy + dy, half * 2 + 1, ("leaf", 1 if dy > 0 else 2))
            for k in range(14):
                lx = x + int((h2(i, k, 43) - 0.55) * r * 1.8)
                ly = cy + int((h2(i, k, 47) - 0.75) * r)
                cv.H_(lx, ly, 3, ("leaf", 3 if ly < cy - 2 else 2))
                cv.P(lx + 1, ly + 1, ("leaf", 1))
        x += r * 2 + 1 + int(h2(i, 3, 41) * 5)
        i += 1


def ahwahnee(w: int, h: int, s: dict, seed: int) -> F.Canvas:
    cv = F.Canvas(w, h)
    ground = cv.H - 13                              # 403
    # the wings, outer first
    _wing(cv, 2, 112, 147, 208, ground - 22, 5, True)
    _wing(cv, cv.W - 114, 112, 147, 208, ground - 22, 11, True)
    _wing(cv, 110, 114, 127, 181, ground - 12, 7, False)
    _wing(cv, cv.W - 224, 114, 127, 181, ground - 12, 13, False)
    # ------------------------------------------------------- the main block
    x0, x1 = 222, 673
    _timber(cv, x0, 100, x1 - x0, 160, seed)
    cv.Shade(x0, 108, x1 - x0, 7, -1)
    cols = [262 + i * 32 for i in range(12)]
    for j, wy in enumerate((118, 154, 190, 226)):
        for i, wx in enumerate(cols):
            _sash(cv, wx, wy, 16, 18, h2(i, j, 17) < 0.42, seed + i)
            if (i + j * 2) % 4 == 1 and j:          # little balconies
                cv.R(wx - 5, wy + 18, 26, 3, ("wood", 4))
                for bx in range(wx - 4, wx + 20, 4):
                    cv.R(bx, wy + 21, 2, 6, ("wood", 3))
                cv.H_(wx - 5, wy + 27, 26, ("wood", 1))
                cv.H_(wx - 5, wy + 28, 26, INK)
        if j < 3:
            _beam(cv, x0, wy + 29, x1 - x0)
    for px in [x - 9 for x in cols] + [cols[-1] + 23]:
        cv.R(px, 107, 3, 151, ("wood", 3))
        cv.V_(px, 107, 151, ("wood", 4))
        cv.V_(px + 2, 107, 151, ("wood", 1))
    _slates(cv, x0 - 1, x1, 22, 101, 2.9, seed)
    for cx, top in ((262, 16), (392, 4), (512, 4), (648, 12)):
        _chimney(cv, cx, top + 4, 78 if cx in (392, 512) else 76, seed + cx)
    for cx in (316, 449, 581):
        _dormer(cv, cx, 28, 102, 46, seed + cx)
    for cx in (382, 515):
        _dormer(cv, cx, 74, 102, 19, seed + cx, window=False)
        _sash(cv, cx - 4, 90, 9, 9, cx == 382, seed)
    # ------------------------------------------- frieze and the dining room
    _frieze(cv, x0, 258, x1 - x0)
    cv.R(x0, 276, x1 - x0, ground - 276, ("stone", 2))
    F._masonry(cv, x0, 276, x1 - x0, ground - 276, seed + 4, "stone", course=13, light=1, grain=(13, 15))
    cv.R(452, 281, 192, 7, ("stone", 4))            # the dining room's lintel
    cv.H_(452, 281, 192, ("stone", 5))
    cv.H_(452, 288, 192, INK)
    for i, cx in enumerate((478, 525, 573, 620)):
        _sash(cv, cx - 17, 297, 34, 90, True, seed + i, bars=4, arch=True)
        for gy in (333, 351, 369):
            cv.H_(cx - 17, gy, 34, ("cedar", 1))
        cv.V_(cx, 297, 90, ("cedar", 2))
    _sash(cv, 259, 310, 13, 74, True, seed, bars=2, arch=True)
    for px in (222, 643):
        _pier(cv, px, 101, 30, ground - 101, seed + px)
        for ly in (195, 355):
            cv.R(px + 12, ly, 6, 8, INK)
            cv.R(px + 13, ly + 1, 4, 6, ("gold", 3))
            cv.Light(px + 13, ly + 1, 4, 6, ly + 4)
    # ------------------------------------------------------- porte-cochère
    cv.R(286, 316, 138, ground - 316, ("bark", 0))
    door = 356
    for side, sx in enumerate((door - 36, door + 23)):
        _sash(cv, sx, 334, 13, 60, True, seed + side, bars=2)
    cv.R(door - 19, 317, 39, ground - 317, INK)
    _sash(cv, door - 16, 320, 33, 12, True, seed, bars=5)
    for k, lx in enumerate((door - 16, door + 1)):
        cv.R(lx, 337, 16, ground - 338, ("wood", 2))
        cv.V_(lx, 337, ground - 338, ("wood", 4))
        cv.V_(lx + 15, 337, ground - 338, ("wood", 1))
        _sash(cv, lx + 3, 342, 10, 30, True, seed + k)
        F._panel(cv, lx + 3, 379, 10, ground - 383, "wood")
        cv.R(door - 3 + k * 5, 374, 2, 3, ("gold", 3))
    for px in (266, 424):
        _pier(cv, px, 318, 20, ground - 318, seed + px)
    for lx in (300, 406):                           # lanterns beside the door
        cv.V_(lx + 3, 316, 8, ("iron", 2))
        cv.R(lx, 323, 8, 13, INK)
        cv.R(lx + 1, 325, 6, 9, ("gold", 2))
        cv.R(lx + 2, 325, 3, 7, ("gold", 3))
        cv.Light(lx + 1, 325, 6, 9, 330)
    cv.R(262, 297, 187, 20, INK)
    cv.R(263, 297, 185, 14, ("wood", 2))
    cv.H_(263, 298, 185, ("wood", 4))
    cv.R(263, 311, 185, 5, ("cedar", 1))
    for i in range(272, 440, 15):
        cv.R(i, 301, 9, 7, ("bark", 2))
        cv.R(i + 2, 303, 5, 5, ("gold", 2))
        cv.R(i + 3, 305, 3, 3, ("crimson", 2))
    _slates(cv, 260, 450, 246, 291, 3.2, seed + 3)
    # ---------------------------------------------------------- front steps
    for i, y in enumerate(range(ground - 3, cv.H - 3, 4)):
        half = 44 + i * 5
        cv.R(door - half - 1, y, half * 2 + 3, 5, INK)
        cv.R(door - half, y, half * 2 + 1, 2, ("stone", 5))
        cv.R(door - half, y + 2, half * 2 + 1, 2, ("stone", 3))
    _shrubs(cv, ground - 4, (door - 52, door + 52))
    cv.finish()
    return cv


# ================================================= LeConte Memorial Lodge
def _halfmoon(cv, cx, base, r, lit):
    for dy in range(r + 3):
        half = int(math.sqrt(max(0, (r + 2) ** 2 - dy * dy)))
        cv.H_(cx - half, base - dy, half * 2 + 1, INK)
    for dy in range(1, r + 1):
        half = int(math.sqrt(r * r - dy * dy))
        cv.H_(cx - half, base - dy, half * 2 + 1, ("glass", 2 if dy > r // 2 else 1))
        if lit:
            cv.Light(cx - half, base - dy, half * 2 + 1, 1, base - r // 2)
    for dx in (-r // 2, 0, r // 2):
        cv.V_(cx + dx, base - int(math.sqrt(r * r - dx * dx)), int(math.sqrt(r * r - dx * dx)), ("honey", 2))
    cv.H_(cx - r - 2, base, r * 2 + 5, ("stone", 5))
    cv.H_(cx - r - 2, base + 1, r * 2 + 5, ("stone", 3))
    cv.H_(cx - r - 2, base + 2, r * 2 + 5, INK)


def _cap(cv, x, y, w):
    cv.R(x - 1, y - 1, w + 2, 7, INK)
    cv.H_(x, y, w, ("stone", 5))
    cv.R(x, y + 1, w, 3, ("stone", 4))
    cv.H_(x, y + 4, w, ("stone", 2))


def leconte(w: int, h: int, s: dict, seed: int) -> F.Canvas:
    """John White's lodge: a steep shingled roof, hipped over the door,
    between two granite wings with tall stone parapets."""
    cv = F.Canvas(w, h)
    mid = cv.W // 2
    foot = 160                                      # the porch line
    # the wings
    for side in (-1, 1):
        x = mid - 94 if side < 0 else mid + 42
        cv.R(x - 1, 108, 54, foot - 108, INK)
        F._masonry(cv, x, 108, 52, foot - 108, seed + side, "stone", course=9, light=1, grain=(9, 9))
        for y in range(84, 108):                    # the parapet's stepped gable
            half = 8 + (y - 84) * 18 // 24
            cx = x + 26
            cv.H_(cx - half - 1, y, half * 2 + 3, INK)
            k = (y - 84) % 8
            cv.H_(cx - half, y, half * 2 + 1, ("stone", 1 if k == 7 else 4 if k == 0 else 3))
            if k < 7:                               # staggered joints
                for jx in range(cx - 30 + ((y - 84) // 8 % 2) * 6, cx + half, 12):
                    if jx > cx - half:
                        cv.P(jx, y, ("stone", 1))
        F._masonry(cv, x + 17, 90, 19, 18, seed + 3, "stone", course=9, light=1)
        for y in range(84, 108):
            half = 8 + (y - 84) * 18 // 24
            cv.H_(x + 26 - half, y, 3, ("stone", 5))
            cv.H_(x + 24 + half, y, 3, ("stone", 2))
        _cap(cv, x + 17, 79, 19)
        _halfmoon(cv, x + 26, 134, 14, True)
        for sx in (x + 8, x + 39):                  # the open shutters
            cv.R(sx - 1, 120, 7, 16, INK)
            cv.R(sx, 121, 5, 14, ("honey", 2))
            for j in range(123, 134, 3):
                cv.H_(sx, j, 5, ("honey", 1))
        _cap(cv, x - 1, 107, 9)
        _cap(cv, x + 44, 107, 9)
        cv.Shade(x + (44 if side > 0 else 0), 113, 8, foot - 113, -1)
    # the front wall
    cv.R(mid - 45, 112, 91, foot - 112, INK)
    F._masonry(cv, mid - 44, 112, 89, foot - 112, seed + 9, "stone", course=10, light=1, grain=(10, 10))
    cv.Shade(mid - 44, 112, 89, 9, -1)
    # casements, then the arched door
    for wx in (mid - 37, mid + 20):
        _sash(cv, wx, 128, 17, 21, True, seed, bars=3)
        cv.V_(wx + 8, 128, 21, ("cedar", 1))
    for dy in range(44):
        y = foot - 1 - dy
        half = 14 if dy < 30 else int(14 * math.sqrt(max(0, 1 - ((dy - 30) / 14.0) ** 2)))
        cv.H_(mid - half - 4, y, half * 2 + 9, INK)
        cv.H_(mid - half - 3, y, half * 2 + 7, ("stone", 5 if dy % 8 else 2))
        cv.H_(mid - half, y, half * 2 + 1, INK)
        if half > 2:
            cv.H_(mid - half + 1, y, half * 2 - 1, ("wood", 2))
            for dx in range(-half + 2, half - 1, 5):
                cv.P(mid + dx, y, ("wood", 1))
                cv.P(mid + dx + 1, y, ("wood", 3))
    cv.V_(mid, 119, 41, INK)
    for wx in (mid - 9, mid + 3):
        _sash(cv, wx, 130, 7, 12, True, seed, bars=2)
    for dx in (-4, 3):
        cv.R(mid + dx, 148, 2, 3, ("gold", 3))
    # the great roof: a steep hip whose eaves break and flare
    peak, eave = 16, 114
    for y in range(peak, eave + 1):
        t = (y - peak) / (eave - peak)
        half = int(3 + 53 * t + (max(0, y - (eave - 14)) * 0.9))
        a, b = mid - half, mid + half
        F._course(cv, "cedar", a, b, y, eave, seed, course=6, tile=7)
        # the three-sided hip over the entrance
        fold = int(half * 0.56)
        cv.Shade(a, y, half - fold, 1, 1)
        cv.Shade(mid + fold, y, b - mid - fold + 1, 1, -1)
        for hx, c in ((mid - fold, 4), (mid + fold, 1)):
            cv.R(hx, y, 2, 1, ("cedar", c))
        cv.P(a - 1, y, INK)
        cv.P(b + 1, y, INK)
        cv.Roof(a, y, half * 2 + 1)
    half = int(3 + 53 + 14 * 0.9)
    cv.H_(mid - half, eave + 1, half * 2 + 1, ("wood", 4))
    cv.R(mid - half, eave + 2, half * 2 + 1, 2, ("wood", 2))
    cv.H_(mid - half, eave + 4, half * 2 + 1, INK)
    for x in range(mid - half + 6, mid + half - 6, 11):
        cv.R(x, eave + 4, 4, 4, INK)
        cv.R(x + 1, eave + 4, 2, 3, ("wood", 3))
    # the flue at the peak
    cv.R(mid - 7, 4, 15, 18, INK)
    F._masonry(cv, mid - 6, 8, 13, 13, seed, "stone", course=5)
    _cap(cv, mid - 8, 3, 17)
    cv.smoke = (mid // 2, 3)
    # porch, low walls and eight stone steps
    for i in range(6):
        cv.H_(mid - 40 - i, foot + i, 81 + i * 2, ("stone", 5 if i == 0 else 4 if i < 4 else 3))
    cv.H_(mid - 46, foot + 6, 93, INK)
    for i in range(4):
        y = foot + 7 + i * 3
        half = 30 + i * 3
        cv.R(mid - half - 1, y, half * 2 + 3, 3, INK)
        cv.H_(mid - half, y, half * 2 + 1, ("stone", 5))
        cv.H_(mid - half, y + 1, half * 2 + 1, ("stone", 3))
    for side in (-1, 1):
        x = mid + side * 49 - (30 if side > 0 else 0) if False else (mid - 80 if side < 0 else mid + 45)
        cv.R(x - 1, foot - 1, 38, 13, INK)
        F._masonry(cv, x, foot, 36, 11, seed + side + 5, "stone", course=6)
        _cap(cv, x - 1, foot - 4, 38)
    cv.finish()
    return cv


# ======================================== the Glacier Point Hotel's footings
def _wall(cv, x, y, w, h, seed, gaps=()):
    """A broken granite footing: its sunlit top and a low south face."""
    cv.R(x - 1, y - 1, w + 2, h + 2, INK)
    F._masonry(cv, x, y, w, h, seed, "stone", course=7, light=1, grain=(7, 9))
    top = max(3, h - 6)
    cv.R(x, y, w, top, ("stone", 4))
    i = x
    k = 0
    while i < x + w:
        bw = 6 + int(h2(k, 1, seed) * 9)
        cv.V_(min(i + bw, x + w - 1), y, top, ("stone", 1))
        cv.H_(i, y, min(bw, x + w - i), ("stone", 5))
        if h2(k, 2, seed) < 0.3:
            cv.R(i + 1, y + 1, min(bw - 2, x + w - i - 1), top - 1, ("stone", 3))
        if h2(k, 3, seed) < 0.22:
            cv.R(i + 2, y, 4, 2, ("leaf", 1))
            cv.P(i + 3, y, ("leaf", 3))
        i += bw + 1
        k += 1
    cv.H_(x, y + top, w, ("stone", 1))


def _tuft(cv, x, y, seed):
    for dx, ht, c in ((0, 2, 1), (1, 5, 2), (2, 3, 1), (3, 6, 2), (4, 4, 2), (5, 5, 1), (6, 2, 2)):
        ht = max(1, ht - int(h2(x, dx, seed) * 3))
        cv.V_(x + dx, y - ht, ht, ("leaf", c))
    cv.H_(x, y, 7, ("leaf", 0))


def hotel_ruin(w: int, h: int, s: dict, seed: int) -> F.Canvas:
    """What the 1969 fire left: footings, a few steps and the hearth."""
    cv = F.Canvas(w, h)
    W, H = cv.W, cv.H
    # the floor: old duff and gravel
    cv.R(4, 6, W - 8, H - 18, ("khaki", 1))
    for i in range(900):
        x, y = 6 + int(h2(i, 1, seed) * (W - 16)), 8 + int(h2(i, 2, seed) * (H - 24))
        if i % 9 == 0:
            cv.R(x, y, 3, 2, ("shake", 3))
            cv.H_(x, y + 2, 3, ("khaki", 0))
        else:
            cv.H_(x, y, 1 + i % 3, ("khaki", 2 if i % 4 else 0))
    for i in range(24):
        x, y = 12 + int(h2(i, 3, seed) * (W - 34)), 18 + int(h2(i, 4, seed) * (H - 36))
        for k in range(1 + i % 3):
            _tuft(cv, x + k * 5, y + (k % 2) * 3, seed + i)
    # walls: back, sides, the room divisions and the broken front
    _wall(cv, 3, 3, W - 24, 13, seed + 1)
    _wall(cv, W - 22, 7, 19, 9, seed + 2)
    for k, y in enumerate(range(16, H - 24, 9)):
        _wall(cv, 3 + (k % 3 == 1), y, 11, 8, seed + 3 + k)
        if k != 4:
            _wall(cv, W - 15, y, 11, 8, seed + 20 + k)
    for k, y in enumerate((16, 25, 34, 43)):
        _wall(cv, 87, y, 8, 8, seed + 30 + k)
    for y in (16, 25, 34):
        _wall(cv, 168, y, 8, 8, seed + y)
    _wall(cv, 95, 42, 24, 11, seed + 40)
    _wall(cv, 137, 42, 31, 11, seed + 41)
    for x, wd, k in ((3, 45, 0), (62, 27, 1), (90, 66, 2), (158, 42, 3), (203, 42, 4)):
        _wall(cv, x, H - 23 + (k % 2), wd, 15, seed + 50 + k)
    # the hearth
    cv.R(197, 20, 30, 24, INK)
    F._masonry(cv, 198, 27, 28, 16, seed + 60, "stone", course=8, light=1)
    cv.R(195, 20, 34, 7, INK)
    cv.H_(196, 21, 32, ("stone", 5))
    cv.R(196, 22, 32, 4, ("stone", 3))
    cv.R(206, 31, 13, 12, ("ink", 0))
    cv.R(208, 40, 9, 3, ("iron", 1))
    # the front step, and stones that have rolled
    for i in range(3):
        y = H - 9 + i * 3
        cv.R(103 - i * 4, y, 44 + i * 8, 3, INK)
        cv.H_(104 - i * 4, y, 42 + i * 8, ("stone", 5))
        cv.H_(104 - i * 4, y + 1, 42 + i * 8, ("stone", 3))
    for x, y, r in ((52, H - 12, 6), (232, 52, 5), (60, 26, 4), (120, 30, 3)):
        for dy in range(-r, r // 2 + 1):
            half = int(math.sqrt(max(0, r * r - dy * dy)) * 1.3)
            cv.H_(x - half - 1, y + dy, half * 2 + 3, INK)
            cv.H_(x - half, y + dy, half * 2 + 1, ("stone", 5 if dy < -r // 2 else 4 if dy < 0 else 2))
    cv.finish()
    return cv


# ================================================ the Indian Village, Lamon
def _round(cv, cx, y, half, ramp, lean=True):
    """One row of something round: inked ends, lit left, shaded right."""
    cv.H_(cx - half - 1, y, half * 2 + 3, INK)
    cv.H_(cx - half, y, half * 2 + 1, (ramp, 2))
    if lean and half > 3:
        cv.H_(cx - half, y, half * 2 // 3, (ramp, 3))
        cv.H_(cx + half // 2, y, half - half // 2 + 1, (ramp, 1))


def umacha(w, h, s, seed):
    """A cone of incense-cedar bark slabs over a frame of poles."""
    cv = F.Canvas(w, h)
    cx, top, ground = cv.W // 2, 10, cv.H - 3
    for y in range(top, ground + 1):
        half = 2 + (y - top) * (cv.W // 2 - 6) // (ground - top)
        _round(cv, cx, y, half, "bark")
        cv.Roof(cx - half, y, half * 2 + 1) if y < ground - 12 else None
    for k in range(-4, 5):                          # the slabs' edges
        for y in range(top + 4 + abs(k) * 3, ground - 1):
            x = cx + k * (y - top) * (cv.W // 2 - 8) // (4 * (ground - top))
            cv.P(x, y, ("bark", 0))
            cv.P(x + 1, y, ("bark", 3 if k < 1 else 2))
    for i in range(70):                             # torn ends and grain
        y = top + 8 + int(h2(i, 1, seed) * (ground - top - 14))
        half = 2 + (y - top) * (cv.W // 2 - 6) // (ground - top)
        x = cx - half + 2 + int(h2(i, 2, seed) * max(1, half * 2 - 5))
        cv.H_(x, y, 2 + i % 3, ("bark", 0 if i % 3 else 4))
    for dx, dy in ((-6, -9), (-2, -8), (3, -10), (7, -7)):   # pole tips
        for k in range(10):
            x, y = cx + dx * (10 - k) // 12, top + dy + k
            cv.R(x - 1, y, 3, 1, INK)
            cv.P(x, y, ("honey", 2))
    for y in range(ground - 24, ground + 1):        # the doorway
        half = 7 if y > ground - 18 else 7 - (ground - 18 - y)
        cv.H_(cx - half - 2, y, half * 2 + 5, ("bark", 4))
        cv.H_(cx - half, y, half * 2 + 1, INK)
    for x, r in ((8, 4), (15, 3), (cv.W - 15, 3), (cv.W - 8, 4)):
        for dy in range(-r, 2):
            half = int(math.sqrt(max(0, r * r - dy * dy)) * 1.4)
            cv.H_(x - half - 1, ground + dy, half * 2 + 3, INK)
            cv.H_(x - half, ground + dy, half * 2 + 1, ("stone", 5 if dy < -r // 2 else 3))
    cv.finish()
    return cv


def _granary(cv, cx, top, floor_y, ground, half, seed, boughs=True, ramp="honey"):
    """An acorn chuckah: a basket of brush on posts under a thatched cap."""
    for px in (cx - half + 4, cx - 2, cx + half - 7):
        cv.R(px - 1, floor_y, 6, ground - floor_y, INK)
        cv.R(px, floor_y, 2, ground - floor_y, ("wood", 3))
        cv.R(px + 2, floor_y, 2, ground - floor_y, ("wood", 1))
    cv.R(cx - half + 2, floor_y + (ground - floor_y) // 2, half * 2 - 4, 3, ("wood", 2))
    body_top = top + 16
    for y in range(body_top, floor_y + 1):
        t = (y - body_top) / max(1, floor_y - body_top)
        wd = half - 5 + int(4 * math.sin(math.pi * min(1.0, t * 1.1)))
        _round(cv, cx, y, wd, ramp)
    for i in range((floor_y - body_top) * half // 5):     # the woven brush
        x = cx - half + 6 + int(h2(i, 1, seed) * (half * 2 - 14))
        y = body_top + 2 + int(h2(i, 2, seed) * (floor_y - body_top - 6))
        for k in range(4):
            cv.P(x + k // 2 * (1 if i % 2 else -1), y + k, (ramp, 0 if i % 3 == 0 else 4 if i % 3 == 1 else 1))
    for y in range(body_top + 9, floor_y - 3, 13):        # grapevine lashings
        cv.H_(cx - half + 3, y, half * 2 - 5, ("bark", 1))
        cv.H_(cx - half + 3, y + 1, half * 2 - 5, ("wood", 3))
    for y in range(top, body_top + 3):              # the cap of bark or boughs
        t = (y - top) / (body_top + 2 - top)
        wd = 2 + int((half - 1) * t)
        _round(cv, cx, y, wd, "leaf" if boughs else "wood")
        cv.Roof(cx - wd, y, wd * 2 + 1)
    for i in range(half * 3):
        t = h2(i, 5, seed)
        y = top + 4 + int(t * (body_top - top - 4))
        wd = 1 + int((half - 2) * (y - top) / (body_top + 2 - top))
        x = cx - wd + int(h2(i, 6, seed) * max(1, wd * 2 - 2))
        ramp2 = "leaf" if boughs else "wood"
        for k in range(3):
            cv.P(x + k, y + k, (ramp2, 3 if x < cx else 0))
            cv.Roof(x + k, y + k, 1)
    cv.R(cx - 1, top - 4, 3, 5, INK)
    cv.V_(cx, top - 3, 4, ("wood", 3))


def chuckah(w, h, s, seed):
    cv = F.Canvas(w, h)
    _granary(cv, cv.W // 2, 6, cv.H - 26, cv.H - 3, cv.W // 2 - 3, seed, boughs=False)
    cv.finish()
    return cv


def chuckah_built(w, h, s, seed):
    cv = F.Canvas(w, h)
    cx, ground = cv.W // 2, cv.H - 5
    for dy in range(-6, 4):
        half = int(30 * math.sqrt(max(0, 1 - (dy / 7.0) ** 2)))
        cv.H_(cx - half, ground + dy, half * 2 + 1, ("khaki", 1 if dy > -2 else 2))
    _granary(cv, cx, 7, cv.H - 32, ground, cv.W // 2 - 10, seed)
    cv.finish()
    return cv


def chuckah_empty(w, h, s, seed):
    """The frame waiting to be filled, with a heap of brush beside it."""
    cv = F.Canvas(w, h)
    ground = cv.H - 5
    for dy in range(-6, 4):
        half = int(36 * math.sqrt(max(0, 1 - (dy / 7.0) ** 2)))
        cv.H_(40 - half, ground + dy, half * 2 + 1, ("khaki", 1 if dy > -2 else 2))
    for px, top in ((22, 6), (52, 8)):
        cv.R(px - 1, top, 7, ground - top, INK)
        cv.R(px, top + 1, 2, ground - top - 1, ("wood", 3))
        cv.R(px + 2, top + 1, 3, ground - top - 1, ("wood", 1))
        for y in range(top + 7, ground - 3, 9):
            cv.H_(px + 1, y, 2, ("wood", 4))
    for y in (16, ground - 18):
        cv.R(18, y - 1, 44, 6, INK)
        cv.H_(19, y, 42, ("honey", 3))
        cv.R(19, y + 1, 42, 2, ("honey", 1))
    for y in range(ground - 20, ground + 2):
        half = (y - (ground - 21)) * 12 // 22
        _round(cv, 64, y, half, "wood")
    for i in range(46):
        y = ground - 17 + int(h2(i, 1, seed) * 16)
        half = (y - (ground - 21)) * 11 // 22
        x = 64 - half + int(h2(i, 2, seed) * max(1, half * 2 - 3))
        for k in range(3):
            cv.P(x + k, y - k * (i % 2), ("honey", 3 if i % 3 else 0))
    for bx, by in ((6, ground - 7), (9, ground - 2), (20, ground - 1)):
        cv.R(bx - 1, by - 3, 14, 6, INK)
        cv.R(bx, by - 2, 12, 4, ("gold", 1))
        cv.H_(bx, by - 2, 12, ("gold", 2))
    cv.finish()
    return cv


# ============================================= Camp Curry's amphitheater
def amphitheater(w, h, s, seed):
    cv = F.Canvas(w, h)
    mid, ground = cv.W // 2, cv.H - 2
    cv.R(31, 1, cv.W - 62, 42, INK)                 # the stage house
    F.boards(cv, 16, 16, 64, 6, "wood", seed)
    for side, x0 in enumerate((34, cv.W - 54)):     # red curtains in folds
        cv.R(x0, 18, 20, 26, ("crimson", 2))
        for i in range(0, 20, 5):
            cv.V_(x0 + i, 18, 26, ("crimson", 1))
            cv.R(x0 + i + 1, 18, 2, 26, ("crimson", 3))
        cv.H_(x0, 18, 20, ("gold", 2))
    cv.R(mid - 26, 20, 52, 18, INK)                 # the screen
    cv.R(mid - 25, 21, 50, 16, ("cream", 4))
    cv.H_(mid - 25, 36, 50, ("cream", 2))
    cv.R(32, 2, cv.W - 64, 15, ("green", 1))
    cv.H_(32, 2, cv.W - 64, ("green", 3))
    cv.H_(32, 16, cv.W - 64, INK)
    text = "CAMP CURRY"
    F.letters(cv, (cv.w - T.text_width(text)) // 2, 2, text, ("cream", 4))
    cv.R(25, 44, cv.W - 50, 10, INK)                # the stage's lip
    cv.R(26, 45, cv.W - 52, 3, ("honey", 4))
    cv.R(26, 48, cv.W - 52, 5, ("honey", 1))
    for x in range(39, cv.W - 28, 17):
        cv.V_(x, 45, 8, ("honey", 0))
    for row in range(5):                            # log benches either side
        y = 56 + row * 14
        for x0, x1 in ((6, mid - 7), (mid + 8, cv.W - 6)):
            F._masonry(cv, x0 - 5, y - 2, x1 - x0 + 10, 13, seed + row, "stone", course=7)
            cv.R(x0 - 1, y - 1, x1 - x0 + 2, 9, INK)
            cv.H_(x0, y, x1 - x0, ("honey", 4))
            cv.R(x0, y + 1, x1 - x0, 3, ("honey", 3))
            cv.R(x0, y + 4, x1 - x0, 3, ("honey", 1))
            for i in range((x1 - x0) // 14):
                cv.H_(x0 + 3 + i * 14 + int(h2(i, row, seed) * 6), y + 2 + i % 3, 5, ("honey", 2))
            for ex in (x0, x1 - 4):
                cv.R(ex, y + 1, 4, 5, ("honey", 4))
                cv.R(ex + 1, y + 2, 2, 3, ("honey", 2))
    cv.R(mid - 6, 55, 12, ground - 55, ("stone", 4))
    for y in range(55, ground, 7):
        cv.H_(mid - 6, y, 12, ("stone", 5))
        cv.H_(mid - 6, y + 6, 12, ("stone", 2))
    cv.finish()
    return cv


LANDMARKS = {
    "buildings/umacha": {"paint": umacha},
    "buildings/chuckah": {"paint": chuckah},
    "lamon/chuckah_built": {"paint": chuckah_built},
    "lamon/chuckah_empty": {"paint": chuckah_empty},
    "curry/amphitheater": {"paint": amphitheater},
    "ahwahnee/hotel": {"paint": ahwahnee},
    "buildings/leconte_lodge": {"paint": leconte},
    "glacier/hotel_ruin": {"paint": hotel_ruin},
}
