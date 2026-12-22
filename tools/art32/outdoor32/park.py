"""Fire rings, water, garden pieces, ruins, festival props and the rest."""
from __future__ import annotations

import numpy as np

from draw import noise, rgba
from paint import prop


def _ring(cv, cx, cy, rx, ry, n, back, ramp="stone"):
    """Half a ring of stones: the far half (back) or the near half."""
    for i in range(n):
        a = (i + 0.5) / n * 6.2832
        sx, sy = cx + np.cos(a) * rx, cy + np.sin(a) * ry
        if (np.sin(a) < 0) == back:
            cv.stone(sx, sy, max(3, rx * 0.22), max(2.4, ry * 0.3), ramp, 3, i)


def _ash(cv, cx, cy, rx, ry):
    cv.ellipse(cx, cy, rx, ry, "char1")
    cv.ellipse(cx, cy, rx * 0.7, ry * 0.65, "char2")
    for i in range(18):
        x = cx + (noise(i, 1, cv.seed) - 0.5) * rx * 1.3
        y = cy + (noise(i, 2, cv.seed) - 0.5) * ry * 1.1
        cv.rect(x, y, 2, 1, "char4" if i % 3 else "stone3")


def _fire_ring(cv, x0, y0, w, h, ember=True, grate=False, seats=False):
    cx, cy = x0 + (w - 1) / 2, y0 + h * 0.56
    rx, ry = w * 0.40, h * 0.30
    n = max(8, int(w / 6))
    _ring(cv, cx, cy, rx, ry, n, True)
    _ash(cv, cx, cy, rx * 0.86, ry * 0.86)
    cv.line(cx - rx * 0.55, cy + 2, cx + rx * 0.4, cy - 3, "ink", 5)
    cv.line(cx - rx * 0.55, cy + 2, cx + rx * 0.4, cy - 3, "darkwood2", 3)
    cv.line(cx - rx * 0.35, cy - 3, cx + rx * 0.45, cy + 2, "ink", 5)
    cv.line(cx - rx * 0.35, cy - 3, cx + rx * 0.45, cy + 2, "darkwood3", 3)
    if ember:
        for i in range(4):
            cv.rect(cx - 6 + i * 4, cy + (i % 2) * 2 - 1, 2, 2, "orange3" if i % 2 else "glow3")
    if grate:
        top = cy - ry - 4
        for xx in range(int(cx - rx * 0.6), int(cx + rx * 0.6), 4):
            cv.line(xx, top, xx - 2, top + 9, "iron3")
        for yy in (top, top + 9):
            cv.hl(cx - rx * 0.65, yy, rx * 1.3, "ink")
            cv.hl(cx - rx * 0.65, yy + 1, rx * 1.3, "iron4")
    _ring(cv, cx, cy, rx, ry, n, False)


@prop("tuolumne/glen_aulin_fire_ring", "may_lake/fire_ring")
def ring_small(cv, x0, y0, w, h):
    _fire_ring(cv, x0, y0, w, h)


@prop("buildings/camp4_fire_ring_cold")
def ring_camp4(cv, x0, y0, w, h):
    _fire_ring(cv, x0, y0, w, h, ember=False, grate=True)


@prop("tuolumne/sunrise_fire_ring")
def ring_seats(cv, x0, y0, w, h):
    """The camp's ring with stumps to sit on around it."""
    seats = [(0.04, 0.22), (0.5, 0.0), (0.96, 0.18), (0.04, 0.78), (0.96, 0.76), (0.5, 0.96)]
    for i, (fx, fy) in enumerate(seats):
        sx = x0 + 8 + fx * (w - 17)
        sy = y0 + 5 + fy * (h - 19)
        cv.box(sx - 8, sy, 17, 12, "darkwood", 3)
        cv.ellipse(sx, sy, 8.6, 4, "ink")
        cv.ellipse(sx, sy, 7.6, 3, "wood4")
        cv.ellipse(sx, sy, 4, 1.4, "wood3")
    _fire_ring(cv, x0 + w // 2 - 26, y0 + h // 2 - 20, 52, 38)


@prop("lamon/mortar_slab")
def mortar_slab(cv, x0, y0, w, h):
    """A granite outcrop with grinding holes worn into it and a stone pestle."""
    cv.stone(x0 + w / 2 - 0.5, y0 + h * 0.6, w / 2 - 1, h * 0.38, "stone", 3, 3)
    for fx, fy, r in ((0.2, 0.55, 6), (0.42, 0.66, 5), (0.64, 0.5, 6), (0.8, 0.66, 5)):
        cx, cy = x0 + w * fx, y0 + h * fy
        cv.ellipse(cx, cy, r, r * 0.55, "stone5")
        cv.ellipse(cx, cy - 0.6, r - 1, r * 0.55 - 1, "stone0")
        cv.ellipse(cx + 1, cy + 0.4, r - 3, r * 0.55 - 2, "stone1")
    cv.line(x0 + w * 0.6, y0 + 3, x0 + w * 0.64, y0 + h * 0.48, "ink", 7)
    cv.line(x0 + w * 0.6 + 1, y0 + 4, x0 + w * 0.64 + 1, y0 + h * 0.46, "stone4", 4)
    cv.vl(x0 + int(w * 0.6) + 2, y0 + 5, 10, "stone5")


@prop("tuolumne/glen_aulin_water_tap")
def water_tap(cv, x0, y0, w, h):
    cv.pole(x0 + 3, y0, 10, h - 6, "wood")
    cv.stone(x0 + w / 2 - 0.5, y0 + h - 4, w / 2 - 1, 3.5)
    cv.box(x0 + 11, y0 + 8, 8, 4, "steel", 3)
    cv.box(x0 + 15, y0 + 10, 4, 6, "steel", 3)
    cv.rect(x0 + 12, y0 + 4, 3, 5, "blue3")
    cv.hl(x0 + 10, y0 + 4, 7, "blue4")
    for yy in (y0 + 18, y0 + 22, y0 + 27):
        cv.rect(x0 + 16, yy, 2, 3, "blue4")
        cv.px(x0 + 16, yy, "blue5")


@prop("tuolumne/sunrise_spring_box")
def spring_box(cv, x0, y0, w, h):
    cv.box(x0, y0 + 2, w - 8, h - 6, "stone", 4)
    cv.plank(x0 - 0, y0, w - 8, 9, "oldwood", 3)
    cv.hl(x0 + w // 2 - 8, y0 + 3, 10, "iron2")
    for yy in range(y0 + 16, y0 + h - 8, 8):
        cv.hl(x0 + 1, yy, w - 10, "stone2")
    for i, xx in enumerate(range(x0 + 7, x0 + w - 12, 13)):
        cv.vl(xx + (i % 2) * 5, y0 + 10, 6, "stone2")
    cv.box(x0 + w - 11, y0 + h - 17, 7, 4, "iron", 3)
    cv.vl(x0 + w - 6, y0 + h - 13, 8, "blue4")
    cv.vl(x0 + w - 7, y0 + h - 13, 8, "blue5")
    cv.stone(x0 + w - 7, y0 + h - 4, 6.5, 3.5, "stone", 2)
    cv.ellipse(x0 + w - 6, y0 + h - 5, 4, 1.6, "blue4")


@prop("curry/fountain")
def drinking_fountain(cv, x0, y0, w, h):
    cx = x0 + w // 2 - 2
    cv.box(cx - 8, y0 + 12, 16, h - 12, "stone", 3)
    for i in range(14):
        cv.rect(cx - 6 + int(noise(i, 1, cv.seed) * 11), y0 + 16 + int(noise(i, 2, cv.seed) * (h - 24)), 2, 1,
                "stone2" if i % 2 else "stone4")
    cv.box(cx - 12, y0 + 7, 24, 8, "stone", 4)
    cv.rect(cx - 9, y0 + 8, 18, 3, "blue3")
    cv.hl(cx - 7, y0 + 8, 5, "blue5")
    cv.box(cx - 2, y0 + 3, 4, 6, "steel", 3)
    cv.vl(cx + 3, y0, 7, "blue5")
    cv.px(cx + 4, y0 + 1, "blue4")
    cv.box(cx + 8, y0 + 16, 7, 5, "steel", 3)
    cv.box(cx - 10, y0 + h - 5, 20, 5, "stone", 2)


@prop("may_lake/hay_bales")
def hay_bales(cv, x0, y0, w, h):
    def bale(x, y, bw, bh):
        cv.box(x, y, bw, bh, "gold", 3)
        for i in range(bw * bh // 9):
            sx = x + 1 + int(noise(i, x, cv.seed) * (bw - 5))
            sy = y + 1 + int(noise(i, y, cv.seed + 1) * (bh - 2))
            cv.hl(sx, sy, 3, "gold4" if i % 3 else "gold2")
        for sx in (x + bw // 4, x + bw * 3 // 4):
            cv.vl(sx, y + 1, bh - 2, "wood2")
            cv.vl(sx + 1, y + 1, bh - 2, "gold5")
        for i in range(5):
            cv.px(x + 3 + i * (bw // 5), y - 1, "gold4")
    half = w // 2
    bale(x0, y0 + h // 2, half + 1, h - h // 2)
    bale(x0 + half, y0 + h // 2 + 1, w - half, h - h // 2 - 1)
    bale(x0 + half // 2, y0 + 1, half + 2, h // 2)


@prop("el_portal/gas_pump", ramp="white", trim="red")
@prop("tuolumne/gas_pump", ramp="red", trim="white")
def gas_pump(cv, x0, y0, w, h, ramp, trim):
    cx = x0 + w // 2 - 2
    bw = w - 8
    cv.ellipse(cx, y0 + 7, 7.5, 7.5, "ink")                   # the globe
    cv.ellipse(cx, y0 + 7, 6.5, 6.5, "white4")
    cv.ellipse(cx - 2, y0 + 5, 2.4, 2.4, "white5")
    cv.hl(cx - 4, y0 + 8, 9, "red3")
    cv.box(cx - 4, y0 + 13, 8, 5, "steel", 3)
    cv.box(cx - bw // 2, y0 + 17, bw, h - 22, ramp, 3)
    cv.box(cx - bw // 2 - 2, y0 + h - 7, bw + 4, 7, "iron", 3)
    cv.box(cx - bw // 2 + 3, y0 + 21, bw - 6, min(13, h - 33), "steel", 3)
    cv.rect(cx - bw // 2 + 5, y0 + 23, bw - 10, min(9, h - 37), "white5")
    for yy in (y0 + 25, y0 + 27):
        cv.hl(cx - bw // 2 + 6, yy, bw - 13, "ink")
    cv.rect(cx - bw // 2 + 1, y0 + min(37, h - 13), bw - 2, 5 if h > 50 else 3, rgba(trim, 3))
    hx = x0 + w - 3
    cv.line(cx + bw // 2, y0 + 26, hx, y0 + 30, "ink", 2)     # hose and nozzle
    cv.line(hx, y0 + 30, hx, y0 + h - 18, "ink", 2)
    cv.line(hx, y0 + h - 18, cx + bw // 2, y0 + h - 12, "ink", 2)
    cv.box(hx - 3, y0 + 28, 6, 8, "iron", 3)


@prop("el_portal/mailboxes")
def mailboxes(cv, x0, y0, w, h):
    cv.plank(x0, y0 + h - 14, w, 5, "darkwood", 3)
    for px in (x0 + 6, x0 + w - 12):
        cv.pole(px, y0 + h - 11, 6, 11, "darkwood", cap=False)
    n = 4
    bw = (w - 4) // n
    for i, (ramp, base) in enumerate((("steel", 3), ("iron", 2), ("steel", 2), ("green", 2))):
        x = x0 + 2 + i * bw
        d = [1, 3, 0, 2][i]
        cv.ellipse(x + bw / 2 - 1, y0 + 6 + d, bw / 2 - 0.5, 6, "ink")
        cv.box(x, y0 + 5 + d, bw - 1, h - 18 - d, ramp, base)
        cv.ellipse(x + bw / 2 - 1, y0 + 6 + d, bw / 2 - 1.5, 5, rgba(ramp, base))
        cv.hl(x + 3, y0 + 2 + d, bw - 7, rgba(ramp, base + 2))
        cv.rect(x + bw // 2 - 2, y0 + 8 + d, 3, 2, "gold4")
        if i % 2 == 0:
            cv.vl(x + bw - 4, y0 + d, 8, "ink")
            cv.rect(x + bw - 3, y0 + d, 4, 3, "red3")


@prop("el_portal/freight_platform")
def freight_platform(cv, x0, y0, w, h):
    deck = y0 + h * 50 // 100
    for px in range(x0 + 3, x0 + w - 6, (w - 10) // 6):
        cv.pole(px, deck + 8, 7, y0 + h - deck - 8, "darkwood", cap=False)
    cv.plank(x0, deck, w, 7, "wood", 3)
    cv.plank(x0, deck + 6, w, 6, "darkwood", 3)
    # freight waiting on the deck
    cv.box(x0 + 10, deck - 19, 24, 20, "wood", 3)
    cv.line(x0 + 12, deck - 17, x0 + 31, deck - 2, "wood1", 2)
    cv.box(x0 + 32, deck - 13, 18, 14, "darkwood", 3)
    for i in range(3):
        cx = x0 + 60 + i * 13
        cv.box(cx, deck - 14 - (i == 1) * 2, 14, 15 + (i == 1) * 2, "canvas", 3)
        cv.hl(cx + 4, deck - 12 - (i == 1) * 2, 6, "wood2")
    bx = x0 + w - 24
    cv.box(bx, deck - 22, 16, 23, "wood", 3)
    for yy in (deck - 17, deck - 5):
        cv.hl(bx + 1, yy, 14, "iron3")


@prop("tioga/gate_pier")
def gate_pier(cv, x0, y0, w, h):
    cv.rect(x0, y0 + 6, w, h - 6, "ink")
    yy, row = y0 + 7, 0
    while yy < y0 + h - 1:
        rh = min(13, y0 + h - 1 - yy)
        xs = [x0 + 1, x0 + w // 2 + (5 if row % 2 else -5), x0 + w - 1]
        for a, b in zip(xs, xs[1:]):
            cv.box(a, yy, b - a, rh, "stone", 3 if noise(a, row, cv.seed) < 0.6 else 2, edge=False)
            cv.vl(b - 1, yy, rh, "stone0")
        cv.hl(x0 + 1, yy + rh - 1, w - 2, "stone0")
        yy += rh
        row += 1
    cv.box(x0, y0, w, 8, "stone", 4)
    for i in range(w):
        if noise(i, 3, cv.seed) < 0.6:
            cv.vl(x0 + i, y0 + h - 4 - int(noise(i, 4, cv.seed) * 3), 4, "leaf2")


@prop("high_sierra/festival/costume_trunk")
def costume_trunk(cv, x0, y0, w, h):
    cv.box(x0, y0 + 10, w, h - 10, "wood", 3)
    cv.box(x0 + 1, y0, w - 2, 12, "red", 3)
    cv.hl(x0 + 4, y0 + 2, w - 8, "red5")
    for sx in (x0 + 5, x0 + w - 9):
        cv.vl(sx, y0 + 1, h - 2, "gold3")
        cv.vl(sx + 1, y0 + 1, h - 2, "gold4")
    for cx, cy in ((x0, y0 + 10), (x0 + w - 4, y0 + 10), (x0, y0 + h - 4), (x0 + w - 4, y0 + h - 4)):
        cv.box(cx, cy, 4, 4, "gold", 3)
    cv.box(x0 + w // 2 - 4, y0 + 9, 8, 8, "gold", 3)
    cv.px(x0 + w // 2, y0 + 13, "ink")
    cv.poly([(x0 + 12, y0 + 9), (x0 + 22, y0 + 9), (x0 + 19, y0 + 15), (x0 + 13, y0 + 14)], "purple3")
    cv.poly([(x0 + w - 16, y0 + 9), (x0 + w - 11, y0 + 9), (x0 + w - 12, y0 + 24), (x0 + w - 16, y0 + 22)], "teal4")


@prop("high_sierra/festival/scope_tripod")
def scope_tripod(cv, x0, y0, w, h):
    cx, hy = x0 + w * 0.56, y0 + 19
    foot = y0 + h - 1
    for fx in (x0 + 8, x0 + w - 4, x0 + w * 0.55):
        cv.line(cx - 1, hy, fx - 1, foot - 2, "ink", 4)
        cv.line(cx, hy, fx, foot - 2, "wood4", 2)
    cv.box(cx - 5, hy - 4, 10, 8, "iron", 2)
    a, b = (x0 + 4, y0 + 20), (x0 + w - 5, y0 + 3)
    cv.line(a[0] - 1, a[1] - 3, b[0] - 1, b[1] - 3, "ink", 9)
    cv.line(a[0], a[1] - 2, b[0], b[1] - 2, "olive2", 7)
    cv.line(a[0], a[1] - 2, b[0], b[1] - 2, "olive4", 2)
    cv.box(b[0] - 3, b[1] - 3, 8, 10, "iron", 2)
    cv.box(a[0] - 3, a[1] - 3, 7, 7, "iron", 3)
    cv.line(cx + 2, hy - 9, cx - 2, hy - 2, "gold4", 3)
    cv.box(x0, foot - 9, 12, 10, "gold", 3)


@prop("high_sierra/festival/space_rocket")
def space_rocket(cv, x0, y0, w, h):
    """The Space Camp rocket, cardboard and foil."""
    cx = x0 + w // 2
    foot = y0 + h
    bw = w // 2 + 2
    for s in (-1, 1):
        cv.poly([(cx + s * bw // 2, foot - 36), (cx + s * (w // 2 - 1), foot - 1), (cx + s * bw // 2, foot - 8)], "ink")
        cv.poly([(cx + s * bw // 2, foot - 32), (cx + s * (w // 2 - 3), foot - 3), (cx + s * bw // 2, foot - 9)],
                "gold3" if s < 0 else "gold2")
    cv.box(cx - bw // 2, y0 + 26, bw, h - 28, "gold", 3)
    cv.vl(cx - bw // 2 + 3, y0 + 28, h - 32, "gold5")
    cv.vl(cx + bw // 2 - 4, y0 + 28, h - 32, "gold2")
    cone = [(cx, y0), (cx + bw // 2, y0 + 27), (cx - bw // 2, y0 + 27)]
    cv.poly([(cx, y0), (cx + bw // 2 + 1, y0 + 28), (cx - bw // 2 - 1, y0 + 28)], "ink")
    cv.poly(cone[:1] + [(cx + bw // 2 - 1, y0 + 26), (cx - bw // 2 + 1, y0 + 26)], "steel4")
    cv.poly([(cx, y0 + 2), (cx + bw // 2 - 2, y0 + 26), (cx + 2, y0 + 26)], "steel3")
    for yy in (y0 + 10, y0 + 18):
        cv.hl(cx - (yy - y0) * bw // 54, yy, (yy - y0) * bw // 27, "steel2")
    cv.ellipse(cx, y0 + 40, 7.5, 7.5, "ink")
    cv.ellipse(cx, y0 + 40, 6.5, 6.5, "steel4")
    cv.ellipse(cx, y0 + 40, 4.5, 4.5, "blue4")
    cv.ellipse(cx - 1.5, y0 + 38, 1.6, 1.6, "blue5")
    for yy in (y0 + 53, y0 + 58, y0 + 63):
        cv.rect(cx - 6, yy, 12, 2, "red3")
    for yy in (y0 + 32, foot - 26):
        for xx in range(cx - bw // 2 + 3, cx + bw // 2 - 2, 4):
            cv.px(xx, yy + 14 if yy < foot - 30 else yy, "iron3")
    cv.box(cx - 7, foot - 8, 14, 8, "iron", 2)


@prop("high_sierra/festival/recycling_cage")
def recycling_cage(cv, x0, y0, w, h):
    top = y0 + 10
    cv.rect(x0 + 2, top, w - 4, h - 12, "char1")
    cols = ["steel", "blue", "green", "gold"]
    for i in range(60):
        sx = x0 + 6 + int(noise(i, 1, cv.seed) * (w - 16))
        sy = top + 8 + int(noise(i, 2, cv.seed) * (h - 32)) + 4
        ramp = cols[i % 4]
        cv.box(sx, sy, 8, 6, ramp, 3)
        cv.hl(sx + 2, sy + 1, 4, rgba(ramp, 5))
    for xx in range(x0 + 6, x0 + w - 3, 7):
        cv.vl(xx, top, h - 12, "steel2")
    for yy in range(top + 8, y0 + h - 4, 9):
        cv.hl(x0 + 2, yy, w - 4, "steel3")
    cv.box(x0, top - 2, w, 5, "steel", 3)
    cv.box(x0, y0 + h - 5, w, 5, "steel", 2)
    for xx in (x0, x0 + w // 2 - 2, x0 + w - 5):
        cv.box(xx, top, 5, h - 10, "steel", 3)
    cv.box(x0 + w // 2 - 14, y0, 28, 11, "white", 4)
    cv.hl(x0 + w // 2 - 2, y0 + 8, 1, "ink")
    from signs import text
    text(cv, "CANS", x0 + w // 2, y0 + 2, "green2")


@prop("buildings/headstone_0", "buildings/headstone_1", "buildings/headstone_2")
def headstone(cv, x0, y0, w, h):
    cx = x0 + w // 2
    top = y0 + 1
    kind = cv.seed % 3
    cv.ellipse(cx - 0.5, top + w / 2 - 1, w / 2 - 1.5, w / 2 - 1, "ink")
    cv.box(x0 + 1, top + w // 2 - 2, w - 2, h - w // 2 - 2, "stone", 3 if kind else 4)
    cv.ellipse(cx - 0.5, top + w / 2 - 1, w / 2 - 2.5, w / 2 - 2, "stone4" if not kind else "stone3")
    cv.rect(x0 + 2, top + w // 2 - 1, w - 4, 3, "stone4" if not kind else "stone3")
    for i in range(3):
        cv.hl(x0 + 5, top + w // 2 + i * 4, w - 10, "stone1")
    for i in range(w):
        if noise(i, 1, cv.seed) < 0.75:
            n = 2 + int(noise(i, 2, cv.seed) * 4)
            cv.vl(x0 + i, y0 + h - n, n, "leaf3" if i % 3 else "leaf2")


@prop("buildings/headstone_clark")
def clark_stone(cv, x0, y0, w, h):
    """Galen Clark's rough granite marker, his name cut in it."""
    cv.stone(x0 + w / 2 - 0.5, y0 + h / 2 + 0.5, w / 2 - 1, h / 2 - 1, "stone", 3, 7)
    from signs import text
    text(cv, "CLARK", x0 + w // 2, y0 + h // 2 - 4, "stone0", bold=True, shadow="stone5")
    for i in range(w - 6):
        if noise(i, 3, cv.seed) < 0.6:
            cv.vl(x0 + 3 + i, y0 + h - 3 - int(noise(i, 4, cv.seed) * 2), 3, "leaf3")


@prop("buildings/crow_cairn")
def cairn(cv, x0, y0, w, h):
    sizes = [(0.5, 9), (0.42, 8), (0.34, 7), (0.27, 7), (0.2, 6), (0.13, 6)]
    y = y0 + h
    for i, (fw, fh) in enumerate(sizes):
        y -= fh
        cx = x0 + w / 2 + (noise(i, 1, cv.seed) - 0.5) * 5 - 0.5
        cv.stone(cx, max(y + fh / 2, y0 + fh / 2), w * fw - 1, fh / 2, "stone", 3, i)


@prop("ahwahnee/log_stump", "curry/stump")
def stump(cv, x0, y0, w, h):
    if w > 40:                                  # the old one's slim trunk
        x0, y0, w, h = x0 + 5, y0 + 4, w - 10, h - 4
    top = y0 + h * 22 // 100
    for s, rx in ((0, x0), (1, x0 + w - 9)):
        cv.poly([(rx + 4, y0 + h - 12), (rx + (9 if s else 0), y0 + h - 1), (rx + 9 - s * 9, y0 + h - 3)], "darkwood2")
    cv.box(x0 + 4, top, w - 8, y0 + h - top - 1, "darkwood", 3)
    for xx in range(x0 + 7, x0 + w - 7, 4):
        cv.vl(xx, top + 6, y0 + h - top - 10 - int(noise(xx, 1, cv.seed) * 5), "darkwood1")
        cv.vl(xx + 1, top + 6, y0 + h - top - 12, "darkwood4")
    cx = x0 + (w - 1) / 2
    cv.ellipse(cx, top, w / 2 - 3, top - y0, "ink")
    for k, col in enumerate(("darkwood2", "wood5", "wood4", "wood5", "wood4", "wood3")):
        cv.ellipse(cx, top, (w / 2 - 4) * (1 - k * 0.17), (top - y0 - 1) * (1 - k * 0.17), col)
    cv.line(cx, top, cx + w * 0.3, top + 2, "wood2")
    cv.outline()
