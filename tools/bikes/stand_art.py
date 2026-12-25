#!/usr/bin/env python3
"""Paints what the Bike Share stands on and under: Tina's canopy at Curry
Village, the sign at the other hubs, the steel racks, and the wheel and
tools by the canopy. One painted cell is one game pixel, as in
tools/art32/outdoor32, whose canvas this borrows.

    python3 tools/bikes/stand_art.py [--out DIR]

writes assets/sprites/bikes/*.png. The blue is Yosemite Conservancy's; its
logo isn't drawn here or anywhere in the game, only its name in words.
"""
from __future__ import annotations

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "art32", "outdoor32"))

import draw  # noqa: E402
import signs  # noqa: E402
from draw import Canvas, rgba  # noqa: E402

OUT = os.path.join(ROOT, "assets", "sprites", "bikes")
# Yosemite Conservancy's blue (00539b) with its shadows and lights, and the
# bikes' own steel and tires (scripts/player/person_pass.gd).
draw.RAMPS["share"] = ["0c1634", "123062", "0f4c90", "1f66ae", "5594cc", "9cc8ea"]
draw.RAMPS["tire"] = ["1a1820", "3e3c48", "626070", "8c8a96", "b8b6bc", "e2ded8"]

# A rack's slots stand this far apart, and a bike in one heads up the screen
# and to the right (BikeRack.SPACING and WAY).
SPACING = 22
# Where a parked bike's front wheel meets the ground, from its middle.
FRONT = (12, -5)
HOOP_W, HOOP_H = 10, 15


def pictogram(cv: Canvas, x: int, y: int, c: str) -> None:
    """A bicycle in white, 25 wide and 15 tall, as on a road sign."""
    for cx in (x + 5, x + 19):
        ring = cv.mask_ellipse(cx, y + 9, 5.3, 5.3) & ~cv.mask_ellipse(cx, y + 9, 3.6, 3.6)
        cv.fill(ring, c)
    for a, b in (((5, 9), (9, 3)), ((9, 3), (16, 3)), ((16, 3), (12, 9)), ((12, 9), (9, 3)), ((5, 9), (12, 9)),
                 ((15, 1), (19, 9)), ((15, 1), (18, 0))):
        cv.line(x + a[0], y + a[1], x + b[0], y + b[1], c)
    cv.hl(x + 7, y + 1, 5, c)


def panel(cv: Canvas, x: int, y: int, w: int, h: int, base: int = 2) -> None:
    """A painted steel sign: blue, with a pale line round it."""
    cv.box(x, y, w, h, "share", base)
    for yy in (y + 2, y + h - 3):
        cv.hl(x + 3, yy, w - 6, "white4")
    for xx in (x + 2, x + w - 3):
        cv.vl(xx, y + 3, h - 6, "white4")


def sign() -> Canvas:
    """The board at a hub: a bicycle and BIKE SHARE, on two steel posts."""
    cv = Canvas(66, 58, 5)
    for px in (10, 52):
        cv.pole(px, 30, 5, 28, "steel", cap=False)
    panel(cv, 0, 0, 66, 40)
    pictogram(cv, 20, 7, "white5")
    signs.text(cv, "BIKE SHARE", 33, 27, "white5", shadow="share0")
    return cv


def helmet(cv: Canvas, x: int, y: int, ramp: str) -> None:
    """A helmet on the counter, 12 wide and 8 tall, front to the left."""
    m = cv.mask_ellipse(x + 5.5, y + 6, 6, 6)
    m[y + 7:] = False
    cv.fill(draw.grown(m), "ink")
    cv.fill(m, rgba(ramp, 3))
    cv.fill(m & cv.mask_ellipse(x + 3.5, y + 3, 3.4, 2.4), rgba(ramp, 5))
    for k, vx in enumerate((x + 2, x + 5, x + 8)):                  # vents
        cv.line(vx, y + 5, vx + 2, y + 2, rgba(ramp, 1))
    cv.hl(x, y + 6, 12, rgba(ramp, 2))
    cv.hl(x, y + 7, 12, "ink")


def stand() -> Canvas:
    """Tina's stand: a blue canopy on steel legs over a counter with loaner
    helmets, a bell and a stack of maps."""
    w, h = 108, 104
    cv = Canvas(w, h, 11)
    for px in (15, 89):                                             # back legs
        cv.rect(px, 44, 4, 44, "ink")
        cv.vl(px + 1, 45, 42, "steel2")
        cv.vl(px + 2, 45, 42, "steel1")
    # the counter: a pale top, a cloth to the ground in front
    cv.box(12, 74, 84, 9, "wood", 4)
    cv.hl(14, 76, 80, "wood5")
    cv.box(13, 82, 82, 19, "white", 3)
    for x in range(20, 92, 9):                                      # its folds
        cv.vl(x, 85, 14, "white2")
        cv.vl(x + 1, 85, 14, "white4")
    cv.rect(14, 96, 80, 4, "share3")                                # and its hem
    cv.hl(14, 96, 80, "share4")
    cv.rect(37, 85, 34, 11, "share2")
    cv.hl(37, 85, 34, "share3")
    signs.text(cv, "FREE", 54, 87, "white5", shadow="share0")
    for i, ramp in enumerate(("white", "share", "white")):
        helmet(cv, 17 + i * 14, 67, ramp)
    # a bell, and maps in a box
    cv.ellipse(66, 72, 5, 4.5, "ink")
    cv.ellipse(66, 71.5, 4, 3.5, "gold3")
    cv.ellipse(65, 70, 2, 1.4, "gold5")
    cv.rect(60, 75, 13, 2, "ink")
    cv.box(77, 66, 14, 10, "wood", 2)
    for i, c in enumerate(("white4", "green4", "white5", "green5")):
        cv.rect(79 + i * 3, 62 + i % 2, 2, 5, c)
        cv.hl(79 + i * 3, 61 + i % 2, 2, "ink")
    for px in (3, 101):                                             # front legs
        cv.rect(px, 44, 5, 60, "ink")
        cv.vl(px + 1, 45, 57, "steel4")
        cv.vl(px + 2, 45, 57, "steel3")
        cv.vl(px + 3, 45, 57, "steel1")
        cv.rect(px - 1, 100, 7, 4, "ink")
        cv.hl(px, 101, 5, "steel3")
    # the canopy: four panels up to a peak, the near one full on
    peak, eave = 3, 31
    roof = cv.mask_poly([(45, peak), (62, peak), (107, eave), (0, eave)])
    cv.fill(draw.grown(roof), "ink")
    cv.fill(roof, "share3")
    left = cv.mask_poly([(45, peak), (48, peak), (18, eave), (0, eave)])
    right = cv.mask_poly([(59, peak), (62, peak), (107, eave), (89, eave)])
    cv.fill(left & roof, "share4")
    cv.fill(right & roof, "share2")
    for (x0, x1) in ((48, 18), (59, 89)):                           # the ribs
        cv.line(x0, peak, x1, eave, "share1")
    cv.line(47, peak + 1, 17, eave, "share5")
    # folds where the cloth hangs between the ribs
    for x, y, n in ((40, 18, 12), (58, 12, 9), (66, 23, 13), (34, 25, 9)):
        cv.hl(x, y, n, "share2")
        cv.hl(x + 1, y + 1, n - 2, "share4")
    cv.hl(44, peak, 19, "share5")
    # the valance, lettered
    cv.rect(0, eave, w, 15, "ink")
    cv.rect(1, eave + 1, w - 2, 12, "share2")
    cv.hl(1, eave + 1, w - 2, "share4")
    cv.rect(1, eave + 12, w - 2, 1, "share1")
    for x in range(1, w - 1, 9):                                    # its scallops
        cv.rect(x + 8, eave + 13, 1, 2, "ink")
        cv.hl(x, eave + 13, 8, "share2")
        cv.px(x, eave + 14, (0, 0, 0, 0))
        cv.px(x + 8, eave + 14, (0, 0, 0, 0))
        cv.hl(x + 1, eave + 14, 6, "ink")
    signs.text(cv, "BIKE SHARE", 54, eave + 4, "white5", bold=True, shadow="share0")
    # shade under it
    cv.shade(cv.mask_poly([(6, 47), (102, 47), (102, 53), (6, 50)]), -1)
    return cv


def rack(slots: int) -> Canvas:
    """The hoops of a rack of [param slots], one for each bike's front
    wheel, on a rail along the ground."""
    w = SPACING * (slots - 1) + HOOP_W + 8
    cv = Canvas(w, HOOP_H + 3, slots)
    cv.rect(0, HOOP_H - 1, w, 4, "ink")
    cv.hl(1, HOOP_H, w - 2, "steel4")
    cv.hl(1, HOOP_H + 1, w - 2, "steel2")
    for i in range(slots):
        x = 4 + i * SPACING
        out = cv.mask_ellipse(x + HOOP_W / 2 - 0.5, 5, HOOP_W / 2, 5)
        out[5:HOOP_H, x:x + HOOP_W] = True
        hole = cv.mask_ellipse(x + HOOP_W / 2 - 0.5, 5.5, HOOP_W / 2 - 3, 2.5)
        hole[5:HOOP_H - 1, x + 3:x + HOOP_W - 3] = True
        cv.fill(out & ~hole, "ink")
        cv.vl(x + 1, 4, HOOP_H - 4, "steel4")
        cv.vl(x + HOOP_W - 2, 4, HOOP_H - 4, "steel2")
        cv.hl(x + 3, 1, HOOP_W - 6, "steel5")
        cv.px(x + 2, 2, "steel5")
        cv.px(x + HOOP_W - 3, 2, "steel3")
        cv.px(x + 1, 3, "steel4")
        cv.px(x + HOOP_W - 2, 3, "steel3")
    return cv


def toolbox() -> Canvas:
    """A toolbox, a pump and a wheel waiting to be trued."""
    cv = Canvas(46, 26, 3)
    cx, cy = 33, 13
    ring = cv.mask_ellipse(cx, cy, 12, 12)
    cv.fill(ring, "ink")
    cv.fill(cv.mask_ellipse(cx, cy, 11, 11), "tire1")
    cv.fill(cv.mask_ellipse(cx, cy, 9.2, 9.2), "tire4")
    cv.fill(cv.mask_ellipse(cx, cy, 8, 8), (0, 0, 0, 0))
    for dx, dy in ((8, 0), (4, 7), (-4, 7), (-8, 0), (-4, -7), (4, -7)):
        cv.line(cx, cy, cx + dx, cy + dy, "tire3")
    cv.rect(cx - 2, cy - 2, 4, 4, "ink")
    cv.rect(cx - 1, cy - 1, 2, 2, "tire5")
    cv.box(0, 14, 24, 12, "red", 3)
    cv.hl(1, 18, 22, "red1")
    cv.rect(9, 17, 5, 3, "steel4")
    cv.rect(7, 11, 10, 4, "ink")
    cv.hl(8, 12, 8, "steel3")
    cv.rect(18, 2, 3, 13, "ink")                                    # the pump
    cv.vl(19, 5, 10, "share4")
    cv.rect(15, 1, 9, 3, "ink")
    cv.hl(16, 2, 7, "darkwood4")
    return cv


def paints() -> Canvas:
    """The old fleet's paint cans by your cabin, on a crate, with a brush
    across them, and one open in front (CampPiece puts your bike's color
    in it)."""
    cv = Canvas(36, 30, 7)
    cv.box(0, 15, 26, 13, "oldwood", 3)                             # the crate
    cv.rect(1, 21, 24, 1, "ink")
    cv.hl(1, 16, 24, "oldwood5")
    cv.hl(1, 22, 24, "oldwood4")
    for x in (3, 21):
        cv.vl(x, 17, 3, "oldwood1")
        cv.vl(x, 23, 3, "oldwood1")
    for x, y, label in ((2, 4, "purple"), (14, 4, "green")):        # shut cans
        cv.box(x, y, 10, 12, "steel", 3)
        cv.hl(x + 1, y + 1, 8, "steel5")
        cv.hl(x + 1, y + 2, 8, "steel2")
        cv.rect(x + 1, y + 5, 8, 5, label + "3")
        cv.vl(x + 1, y + 5, 5, label + "4")
        cv.vl(x + 8, y + 5, 5, label + "1")
    cv.rect(6, 1, 15, 3, "ink")                                     # the brush
    cv.hl(7, 2, 8, "wood4")
    cv.hl(15, 2, 2, "steel4")
    cv.hl(17, 2, 3, "canvas4")
    cv.box(23, 17, 12, 13, "steel", 3)                              # the open one
    cv.hl(24, 18, 10, "steel5")
    cv.rect(25, 19, 8, 2, "steel1")
    cv.vl(33, 20, 9, "steel1")
    return cv


def cans() -> Canvas:
    """A strip of open paint cans, one for each color your own bike comes in
    (BikePainter.PAINTS, in its order), for the menu."""
    ramps = (("orange", 3), ("purple", 3), ("green", 2), ("red", 2), ("blue", 3), ("iron", 3))
    cv = Canvas(32 * len(ramps), 32, 5)
    for i, (ramp, base) in enumerate(ramps):
        x = i * 32
        cv.fill(cv.mask_ellipse(x + 15.5, 8, 12, 5), "ink")
        cv.rect(x + 4, 8, 24, 18, "ink")
        cv.fill(cv.mask_ellipse(x + 15.5, 26, 12, 4), "ink")
        body = cv.mask_ellipse(x + 15.5, 26, 11, 3)
        body[8:26, x + 5:x + 27] = True
        cv.fill(body, "steel3")
        for xx, c in ((5, "steel5"), (6, "steel4"), (24, "steel2"), (25, "steel1"), (26, "steel1")):
            cv.vl(x + xx, 9, 17, c)
        band = body.copy()                                          # its label
        band[:14] = False
        band[25:] = False
        cv.fill(band, rgba(ramp, base))
        for xx, d in ((5, 2), (6, 1), (7, 1), (23, -1), (24, -1), (25, -2), (26, -2)):
            cv.vl(x + xx, 14, 11, rgba(ramp, base + d))
        cv.fill(cv.mask_ellipse(x + 15.5, 8, 11, 4), "steel5")
        cv.fill(cv.mask_ellipse(x + 15.5, 8.6, 10, 3.2), "steel1")
        cv.fill(cv.mask_ellipse(x + 15.5, 9, 9, 2.6), rgba(ramp, base))
        cv.hl(x + 10, 8, 7, rgba(ramp, base + 2))
        cv.hl(x + 9, 9, 4, rgba(ramp, base + 1))
        for xx, n in ((19, 6), (20, 9), (21, 4)):                   # and a run down the side
            cv.vl(x + xx, 11, n, rgba(ramp, base + (1 if xx == 19 else 0)))
    return cv


PICTURES = {"paints": paints, "paint_cans": cans, "stand": stand, "sign": sign, "rack_3": lambda: rack(3), "rack_5": lambda: rack(5), "rack_6": lambda: rack(6),
            "toolbox": toolbox}


def main() -> None:
    out = OUT
    if "--out" in sys.argv:
        out = sys.argv[sys.argv.index("--out") + 1]
    os.makedirs(out, exist_ok=True)
    for name, painter in PICTURES.items():
        painter().image().save(os.path.join(out, name + ".png"))
        print("wrote", name)


if __name__ == "__main__":
    main()
