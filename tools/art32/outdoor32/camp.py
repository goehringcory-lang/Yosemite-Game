"""Camp gear and small tents."""
from __future__ import annotations

import numpy as np

from draw import noise, rgba
from paint import prop


# ------------------------------------------------------------- chairs, coolers
@prop("clutter/camp_chair", ramp="olive")
@prop("curry/chair_0", ramp="red")
@prop("curry/chair_1", ramp="green")
@prop("curry/chair_2", ramp="blue")
@prop("curry/chair_3", ramp="gold")
def chair(cv, x0, y0, w, h, ramp):
    """A folding camp chair from the front: slung back, seat, crossed legs, arms."""
    cx = x0 + w // 2
    bw = w - 8
    bx = cx - bw // 2
    back_h = h * 45 // 100
    seat_y = y0 + back_h + 2
    foot = y0 + h - 1
    for sx in (bx - 1, bx + bw - 1):            # frame behind the back
        cv.rect(sx, y0 + 1, 3, seat_y - y0, "ink")
        cv.vl(sx + 1, y0 + 2, seat_y - y0 - 2, "steel4")
    # crossed legs
    for a, b in ((bx - 1, bx + bw), (bx + bw, bx - 1)):
        cv.line(a, seat_y + 3, b - 1, foot - 1, "ink", 3)
    cv.line(bx, seat_y + 4, bx + bw - 1, foot - 1, "steel4")
    cv.line(bx + bw - 1, seat_y + 4, bx, foot - 1, "steel2")
    for sx in (bx - 2, bx + bw - 1):
        cv.rect(sx, foot - 1, 3, 2, "ink")
    cv.box(bx, y0, bw, back_h, ramp)
    cv.hl(bx + 2, y0 + 3, bw - 4, rgba(ramp, 5))
    cv.hl(bx + 1, y0 + back_h - 4, bw - 2, rgba(ramp, 2))
    cv.hl(bx + 1, y0 + back_h - 3, bw - 2, rgba(ramp, 4))
    cv.box(bx - 1, seat_y - 1, bw + 2, 6, ramp, 3)
    cv.hl(bx, seat_y, bw, rgba(ramp, 4))
    cv.hl(bx, seat_y + 3, bw, rgba(ramp, 1))
    for sx in (bx - 4, bx + bw - 1):            # armrests
        cv.box(sx, seat_y - 5, 5, 4, "oldwood", 3)
        cv.vl(sx + 2, seat_y - 1, 3, "steel3")


@prop("clutter/camp_cooler", "curry/cooler", ramp="red")
@prop("clutter/ice_chest", ramp="blue")
def cooler(cv, x0, y0, w, h, ramp):
    lid = max(6, h * 30 // 100)
    foot = y0 + h
    cv.box(x0 + 1, y0 + lid, w - 2, h - lid, ramp, 3)
    cv.box(x0, y0 + 2, w, lid, "white", 4)
    cv.hl(x0 + 2, y0 + 3, w // 3, "white5")
    cx = x0 + w // 2
    if h > 26:                                  # a lifting handle over the lid
        cv.rect(cx - 6, y0, 12, 3, "ink")
        cv.hl(cx - 5, y0 + 1, 10, "iron4")
    cv.box(cx - 3, y0 + lid - 1, 6, 6, "steel", 3)
    cv.hl(x0 + 3, y0 + lid + 5, w - 6, rgba(ramp, 2))
    cv.hl(x0 + 3, y0 + lid + 6, w - 6, rgba(ramp, 4))
    for sx in (x0 + 2, x0 + w - 6):             # corner guards and handles
        cv.rect(sx, foot - 5, 4, 4, rgba("steel", 2))
        cv.rect(sx + 1, foot - 5, 2, 1, "steel4")
    cv.rect(cx - 5, y0 + lid + 9, 10, max(2, h - lid - 14), "white4")
    cv.hl(cx - 3, y0 + lid + 10, 6, rgba(ramp, 2))


@prop("tuolumne/ice_chest")
def ice_box(cv, x0, y0, w, h):
    """The store's ice chest: a white chest freezer with ICE on its front."""
    cv.box(x0, y0 + 6, w, h - 9, "white", 4)
    cv.box(x0, y0, w, 8, "steel", 4)
    cv.hl(x0 + 3, y0 + 2, w - 6, "steel5")
    cv.rect(x0 + w // 2 - 6, y0 + 7, 12, 3, "ink")
    cv.hl(x0 + w // 2 - 5, y0 + 8, 10, "iron4")
    for sx in (x0 + 2, x0 + w - 7):
        cv.rect(sx, y0 + h - 3, 5, 3, "ink")
    # letters I C E, 5 wide
    ty, tx = y0 + 14, x0 + w // 2 - 11
    for k, rows in enumerate((("11111", "00100", "00100", "00100", "00100", "00100", "00100", "00100", "11111"),
                              ("01111", "11000", "10000", "10000", "10000", "10000", "10000", "11000", "01111"),
                              ("11111", "10000", "10000", "10000", "11110", "10000", "10000", "10000", "11111"))):
        for j, r in enumerate(rows):
            for i, c in enumerate(r):
                if c == "1":
                    cv.px(tx + k * 8 + i + 1, ty + j + 1, "blue1")
                    cv.px(tx + k * 8 + i, ty + j, "blue4")
    cv.hl(x0 + 4, y0 + h - 8, w - 8, "white2")


@prop("clutter/camp_jug")
def jug(cv, x0, y0, w, h):
    cv.box(x0 + 1, y0 + 5, w - 2, h - 5, "blue", 3)
    cv.box(x0 + 3, y0 + 2, w - 6, 5, "blue", 3)
    cv.box(x0 + w // 2 - 3, y0, 6, 4, "white", 3)
    cv.vl(x0 + 4, y0 + 7, h - 10, "blue5")
    cv.hl(x0 + 3, y0 + h // 2 + 1, w - 6, "blue2")
    cv.hl(x0 + 3, y0 + h // 2 + 2, w - 6, "blue4")
    cv.rect(x0 + w - 6, y0 + h - 7, 3, 3, "ink")   # spigot
    cv.px(x0 + w - 5, y0 + h - 6, "white4")


@prop("clutter/camp_stove")
def stove(cv, x0, y0, w, h):
    """A two-burner camp stove with its lid up as a windscreen."""
    lid = h // 2
    cv.box(x0 + 1, y0, w - 2, lid + 1, "green", 3)
    cv.rect(x0 + 4, y0 + 3, w - 8, lid - 4, "green2")
    cv.box(x0, y0 + lid, w, h - lid, "green", 3)
    cv.rect(x0 + 2, y0 + lid + 1, w - 4, 3, "iron1")
    for bx in (x0 + 7, x0 + w - 8):
        cv.hl(bx - 3, y0 + lid + 2, 7, "steel3")
        cv.px(bx, y0 + lid + 1, "steel5")
    for bx in (x0 + w // 2 - 4, x0 + w // 2 + 3):
        cv.rect(bx, y0 + h - 5, 2, 2, "steel5")
    for sx in (x0, x0 + 1, x0 + w - 2, x0 + w - 1):
        cv.vl(sx, y0 + 3, lid - 3, "steel2")


@prop("clutter/camp_lantern")
def lantern(cv, x0, y0, w, h):
    cx = x0 + w // 2
    top = y0
    cv.pole(cx - 3, y0 + 14, 6, h - 14, "wood", cap=False)
    cv.rect(cx - 2, top, 4, 2, "ink")
    cv.box(cx - w // 2, top + 2, w, 4, "green", 3)
    cv.box(cx - 5, top + 5, 10, 9, "glow", 3)
    cv.rect(cx - 2, top + 8, 3, 4, "glow5")
    for sx in (cx - 5, cx + 4):
        cv.vl(sx, top + 6, 7, "iron2")
    cv.box(cx - w // 2 + 1, top + 13, w - 2, 4, "green", 2)


@prop("clutter/camp_boots")
def boots(cv, x0, y0, w, h):
    bw = w // 2 - 1
    for i, bx in enumerate((x0, x0 + w - bw)):
        cv.box(bx + 1, y0 + i, bw - 3, h - i - 3, "darkwood", 3)
        cv.box(bx, y0 + h - 7, bw, 5, "darkwood", 3)
        cv.rect(bx, y0 + h - 2, bw, 2, "ink")
        cv.hl(bx + 2, y0 + 1 + i, bw - 5, "darkwood5")
        for k in range(3):
            cv.hl(bx + 3, y0 + 3 + i + k * 2, bw - 7, "gold4")


@prop("clutter/camp_haulbag")
def haulbag(cv, x0, y0, w, h):
    cv.box(x0, y0 + 4, w, h - 4, "red", 3)
    cv.box(x0 + 2, y0 + 1, w - 4, 6, "red", 4)
    cv.line(x0 + 4, y0, x0 + w - 5, y0, "ink", 1)
    for sx in (x0 + 4, x0 + w - 7):
        cv.vl(sx, y0 + 7, h - 9, "iron1")
        cv.vl(sx + 1, y0 + 7, h - 9, "iron3")
        cv.rect(sx, y0 + 10, 3, 3, "steel4")
    cv.hl(x0 + 2, y0 + h - 7, w - 4, "red1")
    cv.hl(x0 + 2, y0 + h - 6, w - 4, "red4")
    cv.px(x0 + w // 2, y0 + 14, "white4")


@prop("clutter/camp_rope")
def rope(cv, x0, y0, w, h):
    """A coiled climbing rope, ring on ring, with its tail run out."""
    cx, cy = x0 + w // 2 - 2, y0 + h // 2
    rx, ry = (w - 4) / 2, h / 2 - 1
    cv.ellipse(cx, cy, rx + 1, ry + 1, "ink")
    for k, col in enumerate(("red3", "red4", "red2", "red4", "red3", "red1")):
        cv.ellipse(cx - (k % 2), cy - k * 0.4, rx - k * 1.5, ry - k * 0.9, col)
    cv.ellipse(cx, cy - 1, max(1, rx - 9), max(1, ry - 5), "ink")
    for i in range(0, w - 6, 5):
        cv.px(x0 + 3 + i, cy + 3 + (i % 2), "gold4")
    cv.line(cx + rx - 3, cy + 2, x0 + w - 2, y0 + h - 2, "ink", 3)
    cv.line(cx + rx - 3, cy + 2, x0 + w - 3, y0 + h - 2, "red4")


@prop("clutter/camp_crashpad", "buildings/camp4_crash_pad")
def crashpad(cv, x0, y0, w, h):
    ramp = "blue" if w < 50 else "red"
    cv.box(x0, y0, w, h, ramp, 3)
    fold = y0 + h * 60 // 100
    cv.hl(x0 + 1, fold, w - 2, "ink")
    cv.hl(x0 + 1, fold + 1, w - 2, rgba(ramp, 4))
    cv.rect(x0 + 1, fold + 2, w - 2, y0 + h - fold - 3, rgba(ramp, 2))
    cv.hl(x0 + 3, y0 + 3, w - 6, rgba(ramp, 4))
    for sx in (x0 + w // 4, x0 + w * 3 // 4 - 3):
        cv.rect(sx, y0 + 1, 4, h - 2, "iron1")
        cv.vl(sx + 1, y0 + 2, h - 4, "iron3")
        cv.box(sx - 1, fold - 3, 6, 5, "steel", 3)
    cv.rect(x0 + w // 2 - 5, y0 + 6, 10, 4, "white3")
    cv.hl(x0 + w // 2 - 3, y0 + 8, 6, rgba(ramp, 1))


@prop("clutter/suitcases")
def suitcases(cv, x0, y0, w, h):
    s = w * 58 // 100
    cv.box(x0 + 2, y0, s - 4, h * 45 // 100, "green", 3)
    cv.box(x0, y0 + h * 40 // 100, s, h - h * 40 // 100, "wood", 3)
    for sx in (x0 + 4, x0 + s - 6):
        cv.vl(sx, y0 + h * 40 // 100 + 1, h - h * 40 // 100 - 2, "gold4")
    cv.hl(x0 + 7, y0 + h * 40 // 100 - 1, 6, "ink")
    # a hat box
    cv.ellipse(x0 + s + (w - s) / 2, y0 + h - 8, (w - s) / 2 + 0.5, 8, "ink")
    cv.ellipse(x0 + s + (w - s) / 2, y0 + h - 8, (w - s) / 2 - 0.5, 7, "canvas3")
    cv.ellipse(x0 + s + (w - s) / 2, y0 + h - 11, (w - s) / 2 - 1.5, 3, "canvas5")
    cv.hl(x0 + s + 1, y0 + h - 7, w - s - 2, "red3")


@prop("vogelsang/pack_boxes")
def pack_boxes(cv, x0, y0, w, h):
    """Mule panniers and a canvas-wrapped top load, roped down."""
    half = w // 2
    by = y0 + h * 40 // 100
    for i, bx in enumerate((x0, x0 + half)):
        cv.box(bx, by, half, y0 + h - by, "wood", 3 - i)
        for yy in range(by + 6, y0 + h - 2, 7):
            cv.hl(bx + 1, yy, half - 2, rgba("wood", 1))
            cv.hl(bx + 1, yy + 1, half - 2, rgba("wood", 4 - i))
        cv.rect(bx + half // 2 - 4, by + 9, 8, 4, "iron2")
        cv.hl(bx + half // 2 - 3, by + 10, 6, "steel4")
        for sx in (bx + 2, bx + half - 5):
            cv.rect(sx, y0 + h - 5, 3, 3, "iron3")
    cv.ellipse(x0 + half, y0 + h * 30 // 100, half - 6, h * 30 // 100, "ink")
    m = cv.mask_ellipse(x0 + half, y0 + h * 30 // 100, half - 7, h * 30 // 100 - 1)
    cv.fill(m, "canvas3")
    cv.fill(m & cv.mask_ellipse(x0 + half - 6, y0 + h * 22 // 100, half - 14, h * 18 // 100), "canvas4")
    cv.fill(m & ~cv.mask_ellipse(x0 + half - 3, y0 + h * 24 // 100, half - 5, h * 30 // 100), "canvas2")
    for sx in (x0 + half - 12, x0 + half + 11):
        cv.line(sx, y0 + 2, sx + (2 if sx > x0 + half else -2), by + 4, "wood2")


# ------------------------------------------------------------- hung washing
@prop("clutter/camp_clothesline", "curry/clothesline", "merced_lake/clothesline")
def clothesline(cv, x0, y0, w, h):
    for px in (x0, x0 + w - 6):
        cv.pole(px, y0, 6, h, "wood")
    ly = y0 + 5
    inner = w - 12
    for i in range(inner):
        sag = int(round(3 * np.sin(np.pi * i / max(1, inner - 1))))
        cv.px(x0 + 6 + i, ly + sag, "canvas4")
        cv.px(x0 + 6 + i, ly + sag + 1, "ink")
    items = ["red", "white", "blue", "gold", "green", "canvas"]
    n = max(2, inner // 17)
    slot = inner / n
    for k in range(n):
        ramp = items[(k + cv.seed) % len(items)]
        iw = int(slot) - 4
        ix = int(x0 + 6 + k * slot + 2)
        sag = int(round(3 * np.sin(np.pi * (ix + iw / 2 - x0 - 6) / max(1, inner - 1))))
        ih = min(h - 16, 14 + (k * 7 + cv.seed) % 10)
        top = ly + sag
        if (k + cv.seed) % 3 == 1:                  # a shirt, sleeves out
            cv.box(ix, top + 1, iw, 7, ramp, 3)
            cv.box(ix + 2, top + 5, iw - 4, ih - 4, ramp, 3)
            cv.rect(ix + 3, top + 6, iw - 6, 2, rgba(ramp, 3))
        else:                                       # a towel with its stripe
            cv.box(ix + 1, top + 1, iw - 2, ih, ramp, 3)
            cv.hl(ix + 2, top + ih - 4, iw - 4, "gold4" if ramp != "gold" else "red3")
            cv.vl(ix + iw // 2, top + 4, ih - 8, rgba(ramp, 2))
        for cx in (ix + 2, ix + iw - 4):
            cv.rect(cx, top - 1, 2, 4, "oldwood4")


@prop("buildings/camp4_sar_shirts")
def sar_shirts(cv, x0, y0, w, h):
    """The rescue team's yellow shirts on their line."""
    for px in (x0, x0 + w - 7):
        cv.pole(px, y0 + 6, 7, h - 6, "wood")
    cv.ellipse(x0 + w - 4, y0 + 4, 4, 4, "ink")
    cv.ellipse(x0 + w - 4, y0 + 4, 3, 3, "red3")
    cv.line(x0 + 7, y0 + 13, x0 + w - 8, y0 + 13, "canvas4")
    cv.line(x0 + 7, y0 + 14, x0 + w - 8, y0 + 14, "ink")
    sw = (w - 14) // 3
    for k in range(3):
        sx = x0 + 7 + k * sw + 2
        top = y0 + 14 + (2 if k == 1 else 0)
        iw = sw - 4
        cv.box(sx, top, iw, 11, "gold", 4)
        cv.box(sx + 5, top + 8, iw - 10, h - 34, "gold", 4)
        cv.rect(sx + 6, top + 9, iw - 12, 2, "gold4")
        cv.hl(sx + iw // 2 - 3, top + 1, 6, "gold1")
        cv.hl(sx + 7, top + 13, iw - 14, "red3")
        cv.hl(sx + 7, top + 16, iw - 14, "gold2")


# ------------------------------------------------------------- tarps and racks
def _tarp(cv, x0, y0, w, h, ramp):
    cv.box(x0, y0, w, h, ramp, 2)
    cv.hl(x0 + 2, y0 + 2, w - 4, rgba(ramp, 4))
    for k in range(5):                              # creases
        sx = x0 + 6 + int(noise(k, 1, cv.seed) * (w - 24))
        sy = y0 + 4 + int(noise(k, 2, cv.seed) * (h - 10))
        cv.line(sx, sy, sx + 9, sy + 3, rgba(ramp, 1))
        cv.line(sx, sy - 1, sx + 9, sy + 2, rgba(ramp, 3))
    for gx, gy in ((x0 + 2, y0 + 2), (x0 + w - 4, y0 + 2), (x0 + 2, y0 + h - 4), (x0 + w - 4, y0 + h - 4)):
        cv.rect(gx, gy, 2, 2, "steel4")


def _coil(cv, cx, cy, ramp):
    cv.ellipse(cx, cy, 11, 8, "ink")
    for r, k in ((10, 3), (8, 4), (6, 2), (5, 4), (3, 3)):
        cv.ellipse(cx, cy, r, r * 0.7, rgba(ramp, k))
    cv.ellipse(cx, cy, 2, 1.4, "ink")


def _rack(cv, x, y, n):
    """Cams laid out in a row: trigger, stem, sling."""
    for i in range(n):
        ramp = ["red", "gold", "blue", "green", "purple"][i % 5]
        sx = x + i * 5
        cv.rect(sx - 1, y - 1, 5, 6, "ink")
        cv.rect(sx, y, 3, 3, rgba(ramp, 3))
        cv.hl(sx, y, 3, rgba(ramp, 5))
        cv.vl(sx + 1, y + 4, 6, "steel4")
        cv.vl(sx + 1, y + 10, 5 - i % 2, rgba(ramp, 2))


@prop("buildings/camp4_tarp_rack")
def tarp_rack(cv, x0, y0, w, h):
    _tarp(cv, x0, y0, w, h, "blue")
    _coil(cv, x0 + 14, y0 + 16, "red")
    _coil(cv, x0 + 30, y0 + h - 14, "green")
    _rack(cv, x0 + 44, y0 + 8, 6)
    for i in range(6):                              # draws and biners
        cx = x0 + 46 + i * 5
        cv.ellipse(cx, y0 + h - 12, 2.6, 4, "ink")
        cv.ellipse(cx, y0 + h - 12, 1.8, 3, "steel4")
        cv.ellipse(cx, y0 + h - 12, 0.6, 1.6, "ink")


@prop("buildings/camp4_tarp_bigwall")
def tarp_bigwall(cv, x0, y0, w, h):
    _tarp(cv, x0, y0, w, h, "iron")
    haulbag(cv, x0 + 4, y0 + 2, 22, h - 6)
    for k in range(2):                              # etriers
        ex = x0 + 32 + k * 9
        for yy in range(y0 + 6, y0 + h - 8, 7):
            cv.box(ex, yy, 8, 6, "purple", 4)
            cv.rect(ex + 2, yy + 2, 4, 2, "iron2")
    _rack(cv, x0 + 53, y0 + 6, 4)
    cv.box(x0 + 53, y0 + h - 16, 20, 11, "blue", 2)
    cv.hl(x0 + 55, y0 + h - 12, 16, "steel4")


@prop("buildings/camp4_sar_litter")
def litter(cv, x0, y0, w, h):
    """The rescue litter on its sawhorses, a coil of rope beside it."""
    lw = w - 18
    for sx in (x0 + 8, x0 + lw - 18):
        cv.line(sx + 3, y0 + 18, sx - 2, y0 + h - 3, "ink", 4)
        cv.line(sx + 6, y0 + 18, sx + 11, y0 + h - 3, "ink", 4)
        cv.line(sx + 4, y0 + 19, sx - 1, y0 + h - 3, "wood4", 2)
        cv.line(sx + 7, y0 + 19, sx + 12, y0 + h - 3, "wood2", 2)
    cv.box(x0, y0 + 2, lw, 18, "orange", 3)
    cv.rect(x0 + 4, y0 + 6, lw - 8, 10, "iron1")
    for xx in range(x0 + 6, x0 + lw - 6, 5):
        cv.vl(xx, y0 + 6, 10, "steel2")
    cv.hl(x0 + 4, y0 + 11, lw - 8, "steel4")
    for xx in range(x0 + 14, x0 + lw - 8, 18):
        cv.rect(xx, y0 + 4, 5, 14, "red3")
        cv.vl(xx, y0 + 4, 14, "red5")
        cv.rect(xx + 1, y0 + 9, 3, 4, "steel4")
    cv.rail(x0, y0 + 1, lw, 3, "steel")
    _coil(cv, x0 + w - 10, y0 + 22, "iron")
    cv.line(x0 + w - 12, y0 + 6, x0 + w - 6, y0 + 16, "steel4", 2)


@prop("buildings/camp4_slackline", whole=False)
def slackline(cv, x0, y0, w, h):
    n = w - 16
    mid = y0 + h // 2
    for i in range(n):
        sag = int(round((h / 2 - 3) * np.sin(np.pi * i / (n - 1))))
        cv.px(x0 + 8 + i, mid + sag - 2, "ink")
        cv.px(x0 + 8 + i, mid + sag - 1, "gold4")
        cv.px(x0 + 8 + i, mid + sag, "gold2")
        cv.px(x0 + 8 + i, mid + sag + 1, "ink")
    for sx in (x0, x0 + w - 9):
        cv.box(sx, mid - 5, 9, 7, "blue", 3)
    cv.box(x0 + 12, mid - 4, 8, 6, "steel", 3)


# ------------------------------------------------------------- tents
def _guys(cv, x0, y0, w, h, ax, ay):
    for sx in (x0, x0 + w - 1):
        cv.line(sx, y0 + h - 2, ax, ay, "oldwood3")
        cv.rect(sx - (1 if sx > x0 else 0), y0 + h - 4, 2, 4, "ink")


@prop("tent", ramp="orange")
@prop("lamon/camp_tent", ramp="canvas")
@prop("buildings/camp4_tent_canvas", ramp="canvas")
def a_frame(cv, x0, y0, w, h, ramp):
    """A ridge tent from the front: two lit walls, an open door tied back."""
    cx = x0 + w // 2
    top = y0 + 3
    foot = y0 + h - 3
    half = w // 2 - 5
    _guys(cv, x0, y0, w, h, cx, top + (foot - top) // 3)
    body = [(cx, top), (cx + half, foot), (cx - half, foot)]
    cv.poly([(cx, top - 2), (cx + half + 2, foot + 1), (cx - half - 2, foot + 1)], "ink")
    cv.poly(body, rgba(ramp, 3))
    cv.poly([(cx, top + 1), (cx, foot), (cx - half + 1, foot)], rgba(ramp, 4))
    for k in (0.45, 0.78):                          # seams and the folds by them
        cv.line(cx, top + 1, cx - int(half * k), foot - 1, rgba(ramp, 3))
        cv.line(cx + 1, top + 2, cx + int(half * k) + 1, foot - 1, rgba(ramp, 2))
    cv.line(cx, top, cx - half, foot, rgba(ramp, 5))
    cv.line(cx, top, cx + half, foot, rgba(ramp, 2))
    dw = half * 45 // 100
    dt = top + (foot - top) * 36 // 100
    cv.poly([(cx, dt - 1), (cx + dw + 1, foot), (cx - dw - 1, foot)], "ink")
    cv.poly([(cx, dt), (cx + dw, foot), (cx - dw, foot)], "char1")
    cv.poly([(cx, dt + 1), (cx - dw // 3, foot - 6), (cx - dw, foot)], rgba(ramp, 2))   # flap tied back
    cv.line(cx, dt + 1, cx - dw // 3, foot - 6, rgba(ramp, 4))
    cv.line(cx - dw // 3, foot - 6, cx - dw, foot, rgba(ramp, 1))
    cv.rect(cx - dw // 3 - 2, foot - 8, 3, 2, "wood2")
    cv.poly([(cx - 1, foot - 6), (cx + dw - 3, foot - 6), (cx + dw - 1, foot - 1), (cx - 3, foot - 1)], "red2")
    cv.hl(cx - 1, foot - 6, dw - 2, "red4")          # sleeping bag inside
    cv.pole(cx - 2, y0, 4, 8, "wood", cap=False)
    cv.hl(cx - half + 1, foot, half * 2 - 1, rgba(ramp, 1))


@prop("buildings/camp4_tent_dome_0", ramp="orange")
@prop("buildings/camp4_tent_dome_1", ramp="green")
@prop("buildings/camp4_tent_dome_2", ramp="blue")
@prop("buildings/camp4_tent_dome_3", ramp="gold")
def dome(cv, x0, y0, w, h, ramp):
    """A dome tent: fly panels, two crossing poles, a zipped door, guy lines."""
    cx = x0 + w // 2
    foot = y0 + h - 3
    half = w // 2 - 4
    top = y0 + 2
    _guys(cv, x0, y0, w, h, cx - half // 2, top + 8)
    _guys(cv, x0, y0, w, h, cx + half // 2, top + 8)
    pts = [(cx - half, foot)]
    for i in range(0, 21):
        a = np.pi * (1 - i / 20)
        pts.append((cx + np.cos(a) * half, foot - np.sin(a) ** 0.78 * (foot - top)))
    pts.append((cx + half, foot))
    m = cv.mask_poly(pts)
    grown = m.copy()
    grown[1:] |= m[:-1]
    grown[:-1] |= m[1:]
    grown[:, 1:] |= m[:, :-1]
    grown[:, :-1] |= m[:, 1:]
    cv.fill(grown, "ink")
    cv.fill(m, rgba(ramp, 3))
    cv.fill(m & cv.mask_ellipse(cx - half * 0.55, top + (foot - top) * 0.35, half * 0.55, (foot - top) * 0.45),
            rgba(ramp, 4))
    cv.fill(m & cv.mask_ellipse(cx - half * 0.62, top + (foot - top) * 0.25, half * 0.2, (foot - top) * 0.16),
            rgba(ramp, 5))
    ys, xs = np.mgrid[0:cv.h, 0:cv.w]
    cv.fill(m & (xs > cx + half * 0.55), rgba(ramp, 2))
    for s in (-1, 1):                               # the pole sleeves
        prev = None
        for i in range(15):
            t = i / 14
            p = (round(cx + s * half * (0.92 - 1.5 * t)), round(foot - np.sin(t * 2.2) * (foot - top) * 0.98))
            if prev and m[min(p[1], cv.h - 1), min(max(p[0], 0), cv.w - 1)]:
                cv.line(*prev, *p, rgba(ramp, 1))
                cv.line(prev[0], prev[1] - 1, p[0], p[1] - 1, rgba(ramp, 4))
            prev = p
    dw = max(7, half * 42 // 100)
    dt = foot - (foot - top) * 62 // 100
    door = cv.mask_ellipse(cx, foot, dw, foot - dt) & (ys <= foot)
    cv.fill(cv.mask_ellipse(cx, foot, dw + 1, foot - dt + 1) & (ys <= foot), "ink")
    cv.fill(door, rgba(ramp, 2))
    cv.vl(cx, dt + 1, foot - dt, "ink")             # zip
    cv.vl(cx + 1, dt + 2, foot - dt - 1, rgba(ramp, 4))
    cv.rect(cx - 1, dt + (foot - dt) // 2, 3, 2, "white4")
    cv.rect(cx - 1, y0, 3, 4, "ink")
    cv.px(cx, y0 + 1, "steel5")
    cv.hl(cx - half + 2, foot - 1, half * 2 - 3, rgba(ramp, 1))


@prop("buildings/camp4_tent_tarp")
def tarp_tent(cv, x0, y0, w, h):
    """A blue tarp slung over a line, a bag and a mat under it."""
    cx = x0 + w // 2
    foot = y0 + h - 3
    half = w // 2 - 4
    top = y0 + 5
    _guys(cv, x0, y0, w, h, cx, top + 14)
    cv.poly([(cx, top - 2), (cx + half + 3, foot - 3), (cx - half - 3, foot - 3)], "ink")
    cv.poly([(cx, top), (cx + half + 1, foot - 4), (cx - half - 1, foot - 4)], "blue3")
    cv.poly([(cx, top), (cx, foot - 4), (cx - half - 1, foot - 4)], "blue4")
    cv.poly([(cx, top + 14), (cx + half - 9, foot), (cx - half + 9, foot)], "ink")
    cv.poly([(cx, top + 16), (cx + half - 11, foot - 1), (cx - half + 11, foot - 1)], "char1")
    cv.line(cx, top, cx - half, foot - 4, "blue5")
    cv.line(cx, top, cx + half, foot - 4, "blue2")
    for k in (0.35, 0.68):
        cv.line(cx, top + 2, cx - int(half * k), top + 2 + int((foot - 6 - top) * k), "blue3")
        cv.line(cx, top + 2, cx + int(half * k), top + 2 + int((foot - 6 - top) * k), "blue2")
    cv.box(cx - 16, foot - 9, 32, 9, "green", 3)
    cv.box(cx - 13, foot - 13, 24, 7, "red", 3)
    cv.rect(cx + 6, foot - 12, 5, 5, "white3")
    cv.ellipse(cx + half - 20, foot - 6, 5, 5, "ink")
    cv.ellipse(cx + half - 20, foot - 6, 4, 4, "gold3")
    cv.px(cx + half - 22, foot - 8, "gold5")
    cv.line(cx - 4, y0 + 1, cx + 6, y0 + 1, "oldwood3")
    cv.pole(cx - 2, y0, 4, 8, "wood", cap=False)
