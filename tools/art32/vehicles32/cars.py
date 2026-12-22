"""The park's parked cars: nose in, seen from above and behind. Twenty-four
of them, no two alike: cars/car_0..11 and curry/car_0..11 keep their old
sizes (so the scenes' offsets and collisions still fit)."""
from __future__ import annotations

from draw import Art, CANVAS_, CREAM, GLASS, GOLD, INK, LAMP, RED, RUBBER, STEEL, TAIL, WOOD, ramp, rgb

SIZES = [(56, 84), (56, 92), (56, 92), (56, 80), (64, 116)]


def tyres(a: Art, x0, x1, y_front, y_rear):
    """Dark tyres peeking out past the body."""
    for y in (y_front, y_rear):
        for x in (x0 - 3, x1 - 2):
            a.rrect(x, y, 6, 15, 2, INK)
            a.rect(x + 1, y + 1, 4, 13, RUBBER[1])
            for k in range(y + 3, y + 13, 3):
                a.h_(x + 1, k, 4, RUBBER[2])


def shell(a: Art, x0, x1, top, bot, P, nose=7):
    """The body from above: a rounded nose, fenders, a lit left side."""
    a.poly([(x0 + nose, top), (x1 - nose, top), (x1 - 1, top + nose), (x1, top + 22), (x1 - 1, bot),
            (x0 + 1, bot), (x0, top + 22), (x0 + 1, top + nose)], P[2], INK)
    a.v_(x0 + 1, top + nose + 1, bot - top - nose - 2, P[3])
    a.v_(x0 + 2, top + nose, bot - top - nose - 1, P[3])
    a.v_(x0 + 3, top + 10, bot - top - 11, P[4])
    a.v_(x1 - 1, top + nose + 2, bot - top - nose - 3, P[0])
    a.rect(x1 - 4, top + nose, 3, bot - top - nose - 1, P[1])


def nose(a: Art, x0, x1, top, P, round_lamps=False):
    a.h_(x0 + 9, top + 1, x1 - x0 - 17, STEEL[2])
    a.h_(x0 + 10, top + 2, x1 - x0 - 19, STEEL[1])
    for x in (x0 + 4, x1 - 9):
        if round_lamps:
            a.ellipse(x, top + 2, 6, 6, LAMP, INK)
            a.px(x + 2, top + 3, CREAM[4])
        else:
            a.box(x, top + 2, 6, 4, LAMP, r=1)


def hood(a: Art, x0, x1, top, end, P, ribs=False):
    mid = (x0 + x1) // 2
    a.poly([(x0 + 7, top + 6), (x1 - 7, top + 6), (x1 - 6, end), (x0 + 6, end)], P[3])
    a.line([(x0 + 8, top + 7), (x0 + 6, end - 1)], P[4])
    a.line([(x1 - 8, top + 7), (x1 - 6, end - 1)], P[1])
    a.line([(x0 + 9, top + 5), (x1 - 9, top + 5)], P[4])
    a.line([(mid - 8, top + 9), (mid - 10, end - 2)], P[2])
    a.line([(mid + 8, top + 9), (mid + 10, end - 2)], P[2])
    if ribs:
        for k in (-4, 0, 4):
            a.v_(mid + k, top + 8, end - top - 11, P[1])
    a.h_(x0 + 7, end, x1 - x0 - 13, P[0])


def screen(a: Art, x0, x1, y, h, taper=3, split=False, wipers=True):
    """The windshield: wide at the hood, narrowing up to the roof. Seen from
    behind, the hood edge is farther up the picture."""
    a.poly([(x0 + 4, y), (x1 - 4, y), (x1 - 4 - taper, y + h), (x0 + 4 + taper, y + h)], GLASS[1], INK)
    a.line([(x0 + 6, y + 1), (x1 - 6, y + 1)], GLASS[0])
    a.line([(x0 + 7 + taper, y + h - 1), (x1 - 7 - taper, y + h - 1)], GLASS[2])
    a.glint(x0 + 10, y + 2, x1 - x0 - 19, h - 3)
    if wipers:
        a.line([(x0 + 14, y + 2), (x0 + 23, y + 3)], INK)
        a.line([(x0 + 31, y + 2), (x0 + 40, y + 3)], INK)
    if split:
        a.rect((x0 + x1) // 2 - 1, y, 2, h, STEEL[2])


def mirrors(a: Art, x0, x1, y, P):
    for x, s in ((x0 - 4, 2), (x1 - 1, 1)):
        a.box(x, y, 6, 5, P[s], r=2)
        a.h_(x + 2, y + 1, 2, P[4])


def roof(a: Art, x0, x1, y, h, P, inset=6):
    """The roof with its drip rails; side glass shows as a sliver."""
    a.rect(x0 + 3, y, x1 - x0 - 5, h, GLASS[0])
    a.v_(x0 + 4, y + 1, h - 2, GLASS[2])
    a.v_(x0 + 5, y + 1, h - 2, GLASS[1])
    for k in (y + h // 2,):
        a.rect(x0 + 3, k, 3, 2, P[2])
        a.rect(x1 - 5, k, 3, 2, P[1])
    a.rrect(x0 + inset, y, x1 - x0 - 2 * inset + 1, h, 4, INK)
    a.rrect(x0 + inset + 1, y + 1, x1 - x0 - 2 * inset - 1, h - 2, 3, P[3])
    a.h_(x0 + inset + 4, y + 2, x1 - x0 - 2 * inset - 10, P[4])
    a.v_(x0 + inset + 2, y + 4, h - 9, P[4])
    a.rect(x1 - inset - 3, y + 3, 3, h - 6, P[2])


def backlight(a: Art, x0, x1, y, h, P, taper=3, glass=True):
    a.rect(x0 + 3, y, x1 - x0 - 5, h, P[2])
    a.v_(x0 + 3, y, h, P[3])
    a.rect(x1 - 4, y, 2, h, P[1])
    if glass:
        a.poly([(x0 + 6 + taper, y), (x1 - 6 - taper, y), (x1 - 6, y + h - 1), (x0 + 6, y + h - 1)], GLASS[1], INK)
        a.h_(x0 + 9, y + h - 2, x1 - x0 - 17, GLASS[0])
        a.glint(x0 + 14, y + 1, x1 - x0 - 27, h - 2)
        a.line([((x0 + x1) // 2 - 1, y + h - 3), ((x0 + x1) // 2 + 8, y + h - 4)], INK)


def tail(a: Art, x0, x1, y, P, h=10, plate="e8e4d6", spare=False, style=0):
    """The rear face with its lamps, plate, bumper and the rear tyres."""
    w = x1 - x0 + 1
    for x in (x0 + 1, x1 - 9):
        a.rrect(x, y + h, 9, 7, 2, INK)
        a.rect(x + 1, y + h + 1, 7, 4, RUBBER[1])
        a.v_(x + 3, y + h + 1, 4, RUBBER[2])
        a.v_(x + 5, y + h + 1, 4, RUBBER[2])
    a.rect(x0, y, w, h, INK)
    a.rect(x0 + 1, y, w - 2, h - 1, P[1])
    a.h_(x0 + 1, y, w - 2, P[3])
    a.h_(x0 + 1, y + 1, w - 2, P[2])
    a.v_(x0 + 1, y, h - 1, P[2])
    for x in (x0 + 3, x1 - (6 if style else 9)):
        lw, lh = (4, 6) if style else (7, 4)
        a.box(x - 1, y + 2, lw + 2, lh + 2, TAIL[1])
        a.h_(x, y + 3, lw - 1, TAIL[2])
        a.h_(x, y + lh + 2, lw, TAIL[0])
    if not spare:
        a.box((x0 + x1) // 2 - 6, y + 2, 14, 7, rgb(plate))
        for k in range(0, 9, 2):
            a.v_((x0 + x1) // 2 - 3 + k, y + 4, 3 - (k % 4 == 0), rgb("3c5c8c"))
    # bumper
    a.rrect(x0 - 1, y + h - 1, w + 2, 6, 2, INK)
    a.rect(x0, y + h, w, 3, STEEL[1])
    a.h_(x0 + 1, y + h, w - 2, STEEL[3])
    if spare:
        cx = (x0 + x1) // 2
        a.ellipse(cx - 7, y - 4, 15, 15, RUBBER[1], INK)
        a.ellipse(cx - 3, y, 7, 7, STEEL[3], INK)


# ---------------------------------------------------------------- bodies
def sedan(a, P, trim=0):
    x0, x1, h = 4, a.w - 5, a.h
    ty = h - 17
    tyres(a, x0, x1, 9, h - 30)
    shell(a, x0, x1, 1, ty, P)
    nose(a, x0, x1, 1, P)
    hood(a, x0, x1, 1, 22, P)
    screen(a, x0, x1, 23, 11)
    mirrors(a, x0, x1, 30, P)
    roof(a, x0, x1, 34, h - 34 - 32, P)
    backlight(a, x0, x1, h - 32, 9, P)
    a.rect(x0 + 2, h - 23, x1 - x0 - 3, 6, P[2])
    a.h_(x0 + 5, h - 22, x1 - x0 - 10, P[4])
    a.h_(x0 + 8, h - 18, x1 - x0 - 15, P[0])
    tail(a, x0, x1, ty, P)


def coupe(a, P, stripe="efe6cf"):
    sedan(a, P)
    mid = a.w // 2 - 1
    s = rgb(stripe)
    for y0, y1 in ((3, 22), (37, a.h - 36), (a.h - 22, a.h - 18)):
        for x in (mid - 4, mid + 2):
            a.rect(x, y0, 3, y1 - y0, s)


def hatch(a, P, load="bike"):
    x0, x1, h = 4, a.w - 5, a.h
    ty = h - 17
    tyres(a, x0, x1, 8, h - 30)
    shell(a, x0, x1, 1, ty, P, nose=9)
    nose(a, x0, x1, 1, P, round_lamps=True)
    hood(a, x0, x1, 1, 17, P)
    screen(a, x0, x1, 18, 12)
    mirrors(a, x0, x1, 26, P)
    roof(a, x0, x1, 30, h - 30 - 29, P)
    backlight(a, x0, x1, h - 29, 12, P, taper=4)
    if load == "bike":      # a bike on the roof rack
        cx = a.w // 2
        for y in (34, h - 36):
            a.rect(x0 + 6, y, x1 - x0 - 11, 2, STEEL[1])
        a.rrect(cx - 3, 31, 5, 13, 2, RUBBER[0])
        a.rrect(cx - 3, h - 44, 5, 13, 2, RUBBER[0])
        a.v_(cx - 1, 33, 9, STEEL[3])
        a.v_(cx - 1, h - 42, 9, STEEL[3])
        a.line([(cx - 1, 42), (cx - 1, h - 43)], RED[2], 2)
        a.h_(cx - 8, 41, 15, INK)
        a.rect(cx - 3, h - 46, 5, 4, INK)
    elif load == "pad":     # a climber's crash pad and a coil of rope
        a.box(x0 + 9, 33, 26, 15, rgb("3a6488"), r=3)
        a.h_(x0 + 11, 35, 22, rgb("6c9cc0"))
        a.rect(x0 + 17, 33, 3, 15, INK)
        a.rect(x0 + 27, 33, 3, 15, INK)
        a.ellipse(x0 + 17, 50, 11, 8, GOLD[2], INK)
        a.ellipse(x0 + 20, 52, 5, 4, P[3], GOLD[0])
    tail(a, x0, x1, ty, P, style=1)


def wagon(a, P, top="box", woody=False):
    x0, x1, h = 4, a.w - 5, a.h
    ty = h - 17
    tyres(a, x0, x1, 9, h - 30)
    shell(a, x0, x1, 1, ty, P)
    nose(a, x0, x1, 1, P, round_lamps=woody)
    hood(a, x0, x1, 1, 21, P, ribs=woody)
    screen(a, x0, x1, 22, 11)
    mirrors(a, x0, x1, 29, P)
    roof(a, x0, x1, 33, h - 33 - 27, P)
    backlight(a, x0, x1, h - 27, 10, P, taper=2)
    if woody:
        for x in (x0 + 1, x1 - 5):
            a.rect(x, 34, 5, h - 34 - 18, WOOD[3])
            a.v_(x + 2, 36, h - 56, WOOD[2])
            for y in range(34, h - 18, 14):
                a.h_(x, y, 5, WOOD[1])
    for x in (x0 + 7, x1 - 8):
        a.rect(x, 36, 2, h - 68, STEEL[1])
    yb = h - 65
    if top == "box":
        a.box(x0 + 11, 38, x1 - x0 - 21, yb, rgb("4c505c"), r=6)
        a.rrect(x0 + 13, 40, x1 - x0 - 25, yb - 5, 4, rgb("6a707e"))
        a.h_(x0 + 16, 41, x1 - x0 - 32, STEEL[3])
        a.h_(x0 + 13, 38 + yb // 2, x1 - x0 - 25, rgb("4c505c"))
    elif top == "luggage":
        a.box(x0 + 10, 37, 18, 14, rgb("a84438"), r=2)
        a.h_(x0 + 12, 40, 14, rgb("c8604a"))
        a.box(x0 + 29, 39, 10, 17, rgb("3f6e48"), r=4)
        a.box(x0 + 12, 52, 15, 9, WOOD[3], r=1)
        a.v_(x0 + 17, 52, 9, WOOD[1])
        a.v_(x0 + 23, 52, 9, WOOD[1])
    elif top == "kayak":
        cx = a.w // 2 - 1
        a.ellipse(cx - 7, 27, 14, h - 52, rgb("e07a2c"), INK)
        a.v_(cx - 4, 34, h - 68, rgb("f8a850"))
        a.v_(cx + 3, 34, h - 68, rgb("a84e1c"))
        a.ellipse(cx - 4, h // 2 - 5, 8, 11, RUBBER[1], INK)
        for y in (38, h - 36):
            a.rect(cx - 8, y, 16, 2, INK)
    tail(a, x0, x1, ty, P, style=1)


def suv(a, P, top="rails"):
    x0, x1, h = 3, a.w - 4, a.h
    ty = h - 20
    tyres(a, x0, x1, 8, h - 33)
    shell(a, x0, x1, 1, ty, P, nose=5)
    nose(a, x0, x1, 1, P)
    hood(a, x0, x1, 1, 19, P, ribs=True)
    screen(a, x0, x1, 20, 10, taper=2)
    mirrors(a, x0, x1, 26, P)
    roof(a, x0, x1, 30, h - 30 - 29, P, inset=5)
    backlight(a, x0, x1, h - 29, 9, P, taper=1)
    for x in (x0 + 7, x1 - 8):
        a.rect(x, 33, 2, h - 66, STEEL[1])
        a.v_(x, 33, h - 66, STEEL[3])
    if top == "rails":
        a.box(x0 + 14, 36, x1 - x0 - 27, 9, P[2], r=2)          # sunroof
        a.rect(x0 + 16, 38, x1 - x0 - 31, 5, GLASS[1])
        a.glint(x0 + 17, 38, x1 - x0 - 33, 5)
    elif top == "tent":
        a.box(x0 + 8, 34, x1 - x0 - 15, h - 68, CANVAS_[2], r=4)
        for k in range(x0 + 14, x1 - 10, 9):
            a.v_(k, 35, h - 70, CANVAS_[1])
        a.h_(x0 + 11, 36, x1 - x0 - 22, CANVAS_[4])
        a.h_(x0 + 9, h - 42, x1 - x0 - 17, INK)
    tail(a, x0, x1, ty, P, h=13, spare=top == "spare")


def jeep(a, P):
    x0, x1, h = 5, a.w - 6, a.h
    ty = h - 19
    for x in (x0 - 4, x1 - 3):          # separate fenders over big tyres
        for y in (8, h - 34):
            a.rrect(x, y, 8, 20, 3, INK)
            a.rect(x + 1, y + 1, 6, 18, RUBBER[1])
            for k in range(y + 3, y + 17, 3):
                a.h_(x + 1, k, 6, RUBBER[3])
    a.box(x0 + 1, 2, x1 - x0 - 1, ty - 1, P[2], r=3)
    a.v_(x0 + 3, 5, ty - 8, P[4])
    a.rect(x1 - 4, 4, 3, ty - 6, P[1])
    for k in range(x0 + 14, x1 - 12, 4):
        a.rect(k, 3, 2, 5, INK)
    for x in (x0 + 4, x1 - 9):
        a.ellipse(x, 3, 6, 6, LAMP, INK)
    a.box(x0 + 8, 10, x1 - x0 - 15, 14, P[3], r=2)
    a.rect((x0 + x1) // 2 - 2, 11, 5, 12, P[1])
    screen(a, x0, x1, 25, 9, taper=1)
    mirrors(a, x0, x1, 30, P)
    a.box(x0 + 3, 34, x1 - x0 - 5, h - 56, rgb("2b2a35"))      # open tub
    a.rect(x0 + 5, 36, x1 - x0 - 9, h - 60, rgb("45434e"))
    for x in (x0 + 7, x1 - 18):
        a.box(x, 39, 12, 13, rgb("a08058"), r=3)
        a.h_(x + 2, 41, 8, rgb("c8a878"))
    a.box(x0 + 9, 56, 26, h - 80, CANVAS_[2], r=4)
    a.h_(x0 + 12, 58, 20, CANVAS_[4])
    a.rect(x0 + 2, 36, x1 - x0 - 3, 3, INK)                   # roll bar
    a.h_(x0 + 3, 37, x1 - x0 - 5, STEEL[2])
    tail(a, x0, x1, ty, P, h=12, spare=True, style=1)


def pickup(a, P, bed="gear"):
    x0, x1, h = 3, a.w - 4, a.h
    ty = h - 18
    tyres(a, x0, x1, 8, h - 32)
    shell(a, x0, x1, 1, ty, P, nose=4)
    nose(a, x0, x1, 1, P)
    hood(a, x0, x1, 1, 21, P, ribs=True)
    screen(a, x0, x1, 22, 9, taper=2)
    mirrors(a, x0, x1, 27, P)
    roof(a, x0, x1, 31, 15, P, inset=5)
    by, bh = 47, ty - 47
    a.box(x0 + 2, by, x1 - x0 - 3, bh, P[2])
    a.v_(x0 + 3, by + 1, bh - 2, P[4])
    a.rect(x1 - 4, by + 1, 2, bh - 2, P[1])
    if bed == "shell":
        a.box(x0 + 3, by - 1, x1 - x0 - 5, bh + 1, CREAM[2], r=4)
        a.rect(x0 + 7, by + 2, x1 - x0 - 13, bh - 7, CREAM[3])
        a.h_(x0 + 9, by + 3, x1 - x0 - 19, CREAM[4])
        a.rect(x0 + 8, ty - 5, x1 - x0 - 15, 3, GLASS[1])
        a.box(x0 + 18, by + 8, 14, 10, CREAM[1], r=2)
        tail(a, x0, x1, ty, P, h=11, style=1)
        return
    a.box(x0 + 6, by + 3, x1 - x0 - 11, bh - 5, rgb("3b3338"))
    for x in range(x0 + 10, x1 - 8, 5):
        a.v_(x, by + 4, bh - 7, rgb("514850"))
    if bed == "gear":
        a.box(x0 + 9, by + 6, 15, 11, CREAM[3], r=1)
        a.rect(x0 + 10, by + 7, 13, 4, rgb("5487a8"))
        a.box(x0 + 26, by + 5, 15, 9, rgb("3f6e48"), r=4)
        a.h_(x0 + 28, by + 7, 10, rgb("69a060"))
        a.ellipse(x0 + 11, by + 19, 11, 8, GOLD[2], INK)
        a.ellipse(x0 + 14, by + 21, 5, 4, rgb("3b3338"), GOLD[0])
        a.box(x0 + 27, by + 17, 12, 9, rgb("a84438"), r=2)
    elif bed == "wood":
        for j, y in enumerate(range(by + 5, ty - 8, 6)):
            a.box(x0 + 9 + j % 2 * 2, y, x1 - x0 - 19, 7, WOOD[2], r=3)
            a.h_(x0 + 12, y + 2, x1 - x0 - 25, WOOD[3])
            a.ellipse(x1 - 16 + j % 2 * 2, y, 7, 7, WOOD[4], INK)
    elif bed == "hay":
        for y in (by + 5, by + 17):
            a.box(x0 + 9, y, x1 - x0 - 17, 11, GOLD[2], r=1)
            for k in range(x0 + 12, x1 - 10, 3):
                a.v_(k, y + 2 + k % 2, 6, GOLD[1 + 2 * (k % 6 == 0)])
            a.v_(x0 + 18, y + 1, 9, GOLD[0])
            a.v_(x1 - 18, y + 1, 9, GOLD[0])
    a.rect(x0 + 3, ty - 3, x1 - x0 - 5, 3, P[3])
    tail(a, x0, x1, ty, P, h=11, style=1)


def beetle(a, P):
    x0, x1, h = 6, a.w - 7, a.h
    for x in (x0 - 4, x1 - 6):          # round running fenders
        for y, hh in ((7, 22), (h - 36, 26)):
            a.ellipse(x, y, 11, hh, P[2], INK)
            a.v_(x + 3, y + 5, hh - 11, P[4])
    a.rect(x0 - 2, 25, x1 - x0 + 5, h - 56, INK)
    a.rect(x0 - 1, 26, x1 - x0 + 3, h - 58, P[1])
    a.ellipse(x0 + 2, 1, x1 - x0 - 3, 40, P[2], INK)
    a.ellipse(x0 + 9, 4, x1 - x0 - 17, 24, P[3])
    a.v_(a.w // 2 - 1, 6, 17, P[4])
    for x in (x0 + 1, x1 - 6):
        a.ellipse(x, 7, 7, 7, LAMP, INK)
    a.ellipse(x0, h - 42, x1 - x0 + 1, 34, P[2], INK)
    a.ellipse(x0 + 6, h - 40, x1 - x0 - 13, 22, P[3])
    screen(a, x0, x1, 25, 9, taper=3, split=False)
    a.ellipse(x0 + 2, 32, x1 - x0 - 3, h - 62, P[3], INK)
    a.ellipse(x0 + 9, 35, x1 - x0 - 19, h - 76, P[4])
    a.ellipse(x0 + 12, 39, x1 - x0 - 21, h - 76, P[3])
    backlight_y = h - 33
    a.ellipse(x0 + 9, backlight_y, x1 - x0 - 17, 10, GLASS[1], INK)
    a.glint(x0 + 17, backlight_y + 2, 18, 6)
    a.v_(a.w // 2 - 1, backlight_y - 1, 12, P[2])
    for k in range(h - 20, h - 14, 2):
        a.h_(a.w // 2 - 7, k, 14, P[0])
    for x in (x0 + 2, x1 - 7):
        a.box(x, h - 19, 6, 8, TAIL[1], r=2)
        a.px(x + 2, h - 17, TAIL[2])
    a.box(a.w // 2 - 7, h - 13, 13, 6, rgb("e8c860"))
    a.rrect(x0 - 2, h - 8, x1 - x0 + 5, 6, 2, INK)
    a.h_(x0 - 1, h - 7, x1 - x0 + 3, STEEL[4])
    a.h_(x0 - 1, h - 6, x1 - x0 + 3, STEEL[2])
    for x in (x0 - 1, x1 - 6):
        a.rect(x, h - 3, 8, 3, INK)


def van(a, P, top="surf", upper=None):
    """A forward-control bus: flat nose, long roof."""
    x0, x1, h = 4, a.w - 5, a.h
    U = upper or CREAM
    ty = h - 24
    tyres(a, x0, x1, 10, h - 40)
    a.box(x0, 1, x1 - x0 + 1, ty, P[2], r=9)
    a.v_(x0 + 2, 8, ty - 12, P[4])
    a.rect(x1 - 3, 6, 2, ty - 8, P[1])
    for x in (x0 + 4, x1 - 10):
        a.ellipse(x, 3, 7, 7, LAMP, INK)
    a.poly([(a.w // 2 - 1, 12), (x0 + 8, 3), (x1 - 8, 3)], U[2])
    screen(a, x0, x1, 13, 12, taper=1, split=True)
    mirrors(a, x0, x1, 18, P)
    a.rect(x0 + 3, 26, x1 - x0 - 5, ty - 29, GLASS[0])
    a.box(x0 + 5, 26, x1 - x0 - 9, ty - 28, U[2], r=6)
    a.rrect(x0 + 8, 29, x1 - x0 - 15, ty - 36, 5, U[3])
    a.h_(x0 + 12, 30, x1 - x0 - 24, U[4])
    cx = a.w // 2
    if top == "surf":
        for y in (36, ty - 17):
            a.rect(x0 + 6, y, x1 - x0 - 11, 2, STEEL[1])
        a.ellipse(cx - 8, 31, 15, ty - 38, rgb("f0c040"), INK)
        a.v_(cx - 1, 34, ty - 44, rgb("c8503c"))
        a.v_(cx - 5, 40, ty - 56, rgb("fbe08a"))
    elif top == "rack":
        for x in (x0 + 9, x1 - 10):
            a.v_(x, 30, ty - 36, STEEL[1])
        for y in range(32, ty - 9, 9):
            a.h_(x0 + 9, y, x1 - x0 - 18, STEEL[1])
        a.box(x0 + 13, 34, 20, 16, rgb("a84438"), r=4)
        a.box(x0 + 34, 37, 11, 20, rgb("3a6488"), r=4)
        a.box(x0 + 14, 54, 17, 12, CANVAS_[2], r=3)
        a.ellipse(x0 + 33, 61, 12, 10, GOLD[2], INK)
    elif top == "pop":
        a.box(x0 + 9, 32, x1 - x0 - 17, 30, P[3], r=4)
        a.h_(x0 + 13, 34, x1 - x0 - 26, P[4])
        a.box(x0 + 14, 68, 24, ty - 78, U[1], r=2)
        for y in range(70, ty - 12, 3):
            a.h_(x0 + 17, y, 18, U[0])
    backlight(a, x0, x1, ty - 2, 9, P, taper=1)
    tail(a, x0, x1, ty + 7, P, h=11, style=1)


def camper(a, P):
    """A motorhome: a cream box with a cab-over bunk."""
    x0, x1, h = 3, a.w - 4, a.h
    ty = h - 24
    tyres(a, x0 + 1, x1 - 1, 9, h - 40)
    a.box(x0 + 4, 1, x1 - x0 - 7, 24, P[2], r=7)
    nose(a, x0 + 4, x1 - 4, 1, P)
    screen(a, x0 + 3, x1 - 3, 9, 11)
    mirrors(a, x0 + 3, x1 - 3, 16, P)
    a.box(x0, 22, x1 - x0 + 1, ty - 12, CREAM[2], r=6)
    a.rrect(x0 + 3, 25, x1 - x0 - 5, ty - 20, 5, CREAM[3])
    a.v_(x0 + 4, 30, ty - 30, CREAM[4])
    a.h_(x0 + 8, 26, x1 - x0 - 16, CREAM[4])
    a.h_(x0 + 2, 44, x1 - x0 - 3, CREAM[1])
    for x in (x0 + 3, x1 - 5):
        a.rect(x, 48, 3, ty - 46, P[2])
    a.box(x0 + 14, 50, 22, 16, CREAM[1], r=3)          # roof vent and hatch
    a.rect(x0 + 17, 53, 16, 10, GLASS[2])
    a.glint(x0 + 18, 54, 13, 8)
    a.box(x0 + 30, 70, 14, 12, CREAM[1], r=2)
    for y in range(73, 80, 2):
        a.h_(x0 + 33, y, 8, CREAM[0])
    a.v_(x0 + 12, 72, 18, STEEL[1])
    a.rect(x0 + 6, ty + 10 - 12, x1 - x0 - 11, 3, P[2])
    a.box(x0 + 16, ty - 4, 22, 9, GLASS[1])
    a.glint(x0 + 18, ty - 3, 16, 7)
    tail(a, x0, x1, ty + 7, P, h=11, style=1)


# folder -> twelve (body, paint, extras). Index % 5 fixes the size.
FLEET = {
    "cars": [
        (sedan, "3f6f99", {}), (wagon, "3e5e48", {}), (pickup, "7a2e38", {}), (hatch, "b4473a", {}),
        (van, "c49a4c", {}), (coupe, "c23c32", {}), (suv, "8c9298", {}), (pickup, "e2ded2", {"bed": "wood"}),
        (beetle, "6fa8a0", {}), (camper, "a84438", {}), (sedan, "d8d4c8", {}), (wagon, "2f6c74", {"woody": True, "top": "luggage"}),
    ],
    "curry": [
        (hatch, "e0a030", {"load": "pad"}), (suv, "46608c", {"top": "tent"}), (pickup, "4c7a50", {"bed": "hay"}),
        (beetle, "d05a38", {}), (van, "3f7c70", {"top": "rack"}), (sedan, "4a4652", {}),
        (wagon, "a0543c", {"top": "kayak"}), (suv, "5a6a3c", {"top": "spare"}), (jeep, "c8a850", {}),
        (van, "7a5a94", {"top": "pop"}), (coupe, "2f62a8", {}), (pickup, "b8602c", {"bed": "shell"}),
    ],
}


def paint(folder: str, i: int) -> Art:
    body, colour, extra = FLEET[folder][i]
    w, h = SIZES[i % 5]
    a = Art(w, h)
    body(a, ramp(colour), **extra)
    a.outline()
    return a
