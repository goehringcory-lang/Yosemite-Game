"""Badger Pass chairlift: the haul rope with its chairs, a tower and the
bottom terminal. Sizes and the rope's places match the nodes in
scenes/regions/badger_pass.tscn: ropes 12 px each side of the line, the
bullwheel on row 16, the terminal's line at x 64 with its wheel on row 28."""
from __future__ import annotations

from draw import Art, CREAM, GLASS, GOLD, INK, LAMP, SHADOW, STEEL, WOOD, rgb

CHAIR = [rgb(c) for c in ("1b2c52", "2c4a7c", "4470a4", "74a0c8")]
ROOF = [rgb(c) for c in ("123a34", "1f5a44", "2f7a4c", "479652", "72b35a")]
ORANGE = [rgb("a8481c"), rgb("e0862c")]


def chair(a, x, y):
    """A triple seen from above and in front: grip, hanger, back and seat."""
    a.rect(x - 2, y, 5, 3, STEEL[0])
    a.h_(x - 1, y, 3, STEEL[3])
    a.v_(x, y + 3, 5, STEEL[1])
    a.h_(x - 7, y + 7, 15, INK)
    for dx in (-8, 7):
        a.v_(x + dx, y + 8, 8, STEEL[1])
    a.box(x - 7, y + 8, 15, 6, CHAIR[2], r=1)
    a.h_(x - 6, y + 9, 13, CHAIR[3])
    a.box(x - 8, y + 13, 17, 5, CHAIR[1])
    a.h_(x - 7, y + 14, 15, CHAIR[2])
    for dx in (-2, 3):
        a.v_(x + dx, y + 9, 4, CHAIR[1])
    a.h_(x - 5, y + 19, 11, STEEL[2])
    for dx in (-5, 5):
        a.v_(x + dx, y + 17, 3, STEEL[1])


def rope():
    a = Art(80, 580)
    for x in (28, 52):
        a.v_(x, 16, 564, STEEL[1])
        a.v_(x + 1, 16, 564, INK)
    a.rect(28, 14, 26, 2, STEEL[1])
    for i, y in enumerate(range(44, 556, 40)):
        chair(a, 28 if i % 2 == 0 else 52, y)
    return a


def tower():
    a = Art(44, 80)
    a.ellipse(14, 71, 24, 7, SHADOW)
    a.box(13, 70, 18, 8, STEEL[3], r=2)                   # footing
    a.h_(15, 71, 14, STEEL[4])
    a.poly([(20, 8), (24, 8), (27, 72), (17, 72)], STEEL[2], INK)
    a.line([(20, 10), (18, 70)], STEEL[4])
    a.line([(21, 10), (20, 70)], STEEL[3])
    a.line([(24, 10), (25, 70)], STEEL[1], 2)
    for y, c in ((52, ORANGE[1]), (56, CREAM[3]), (60, ORANGE[0])):
        a.rect(19, y, 7, 4, c)
    for y in range(22, 50, 4):                            # ladder
        a.h_(20, y, 5, INK)
    a.box(3, 4, 38, 6, STEEL[2])
    a.h_(4, 5, 36, STEEL[4])
    for x in (10, 34):                                    # sheave trains
        a.box(x - 5, 9, 11, 5, STEEL[1], r=2)
        for dx in (-3, 2):
            a.ellipse(x + dx - 1, 10, 4, 4, STEEL[3], INK)
    a.rect(18, 1, 9, 4, GOLD[2])
    return a


def terminal():
    a = Art(104, 100)
    a.ellipse(14, 90, 92, 10, SHADOW)
    a.box(44, 86, 40, 12, WOOD[3])                        # loading ramp
    for y in range(89, 97, 3):
        a.h_(45, y, 38, WOOD[1])
    a.h_(45, 87, 38, WOOD[4])
    for x in (46, 78):                                    # frame
        a.box(x, 30, 6, 58, STEEL[2])
        a.v_(x + 1, 31, 56, STEEL[4])
    a.line([(51, 34), (78, 60)], STEEL[1], 2)
    a.line([(78, 34), (51, 60)], STEEL[1], 2)
    a.box(44, 32, 42, 6, STEEL[1])
    a.h_(45, 33, 40, STEEL[3])
    a.ellipse(48, 23, 33, 11, STEEL[2], INK)              # bullwheel
    a.ellipse(51, 24, 27, 6, STEEL[3])
    a.h_(52, 29, 25, STEEL[0])
    a.box(58, 16, 14, 11, STEEL[1], r=2)                  # drive
    a.h_(60, 18, 10, STEEL[3])
    a.box(62, 12, 6, 5, GOLD[2], r=2)
    a.box(3, 58, 34, 36, WOOD[2])                         # operator's shack
    for y in range(63, 92, 5):
        a.h_(4, y, 32, WOOD[0])
        a.h_(4, y + 1, 32, WOOD[3])
    a.box(7, 66, 14, 12, GLASS[2], edge=INK)
    a.box(8, 67, 12, 10, GLASS[2], edge=CREAM[3])
    a.glint(9, 68, 10, 8)
    a.box(24, 68, 11, 26, WOOD[1])
    a.rect(26, 71, 7, 8, GLASS[1])
    a.rect(32, 82, 2, 2, GOLD[2])
    a.poly([(0, 60), (6, 49), (34, 49), (40, 60)], ROOF[2], INK)
    a.line([(7, 50), (33, 50)], ROOF[4])
    a.line([(5, 54), (35, 54)], ROOF[3])
    a.h_(1, 59, 39, ROOF[0])
    a.box(27, 42, 5, 9, STEEL[1])
    return a


PICTURES = {"badger_pass/lift_rope": rope, "badger_pass/lift_tower": tower,
            "badger_pass/lift_terminal": terminal}
