"""Boats pulled up on a bank: a rental raft on the Merced, a canoe and a
kayak for Tenaya Lake."""
from __future__ import annotations

from draw import Art, CREAM, GOLD, INK, SHADOW, STEEL, WOOD, ramp, rgb


def raft():
    """A six-seat inflatable, paddles stowed: about twelve feet by six."""
    a = Art(104, 56)
    P = ramp("e0782c")
    a.rrect(4, 14, 100, 41, 20, SHADOW)
    a.box(1, 6, 100, 44, P[2], r=20)
    a.rrect(4, 8, 93, 8, 4, P[3])
    a.h_(14, 9, 72, P[4])
    a.rrect(4, 41, 93, 7, 4, P[1])
    a.box(13, 17, 75, 23, rgb("3f4050"), r=9)             # floor
    a.rect(17, 20, 68, 3, rgb("2b2a35"))
    for x in (28, 50, 70):                                # thwarts
        a.box(x, 15, 9, 27, P[2], r=3)
        a.v_(x + 2, 17, 22, P[4])
    for x in range(8, 96, 11):                            # safety line
        a.line([(x, 12), (x + 5, 15), (x + 11, 12)], CREAM[3])
    for y, x in ((24, 14), (34, 40)):                     # paddles
        a.line([(x, y), (x + 36, y - 2)], WOOD[3], 2)
        a.box(x + 35, y - 6, 12, 8, rgb("e0b040"), r=3)
        a.box(x - 3, y - 2, 6, 5, WOOD[2], r=1)
    a.box(56, 29, 10, 9, rgb("3a6488"), r=3)              # dry bag
    a.outline()
    return a


def canoe():
    """A sixteen-foot canoe, hauled out and seen from above and a side."""
    a = Art(132, 36)
    P = ramp("3f7c4c")
    a.ellipse(6, 16, 124, 19, SHADOW)
    hull = [(1, 12), (16, 6), (46, 3), (86, 3), (116, 6), (131, 12), (116, 22), (86, 28), (46, 28), (16, 22)]
    a.poly(hull, P[2], INK)
    a.line([(16, 24), (46, 29), (86, 29), (116, 24)], P[0])
    a.poly([(8, 12), (22, 8), (48, 6), (84, 6), (110, 8), (124, 12), (110, 17), (84, 20), (48, 20), (22, 17)],
           WOOD[2], INK)
    for x in range(20, 116, 8):                           # ribs
        a.v_(x, 9, 10, WOOD[1])
    a.line([(3, 12), (16, 7), (46, 4), (86, 4), (116, 7), (129, 12)], WOOD[4], 2)
    for x in (34, 66, 96):                                # seats and yoke
        a.box(x, 5, 6, 17, WOOD[3])
        a.v_(x + 1, 7, 13, WOOD[4])
    a.line([(40, 17), (92, 9)], INK, 4)
    a.line([(40, 17), (92, 9)], WOOD[4], 2)
    a.box(90, 5, 14, 7, WOOD[3], r=2)
    a.h_(40, 24, 52, P[4])
    a.outline()
    return a


def kayak():
    a = Art(92, 24)
    P = ramp("d0402e")
    a.ellipse(4, 10, 86, 13, SHADOW)
    a.poly([(1, 10), (20, 4), (46, 2), (72, 4), (91, 10), (72, 16), (46, 19), (20, 16)], P[2], INK)
    a.line([(5, 9), (22, 5), (46, 3), (70, 5), (86, 9)], P[4])
    a.line([(8, 13), (24, 16), (46, 18), (68, 16), (82, 13)], P[0])
    a.ellipse(34, 6, 24, 10, rgb("2b2a35"), INK)
    a.ellipse(38, 8, 12, 6, rgb("454656"))
    for x in (14, 68):
        a.box(x, 7, 9, 7, P[3], edge=P[0], r=2)
    a.line([(18, 18), (76, 1)], INK, 3)                   # paddle across it
    a.line([(18, 18), (76, 1)], STEEL[3], 1)
    for x, y in ((11, 16), (73, 0)):
        a.box(x, y, 11, 6, GOLD[2], r=2)
    a.outline()
    return a


PICTURES = {"boats/raft": raft, "boats/canoe": canoe, "boats/kayak": kayak}
