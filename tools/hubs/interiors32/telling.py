"""The pieces that say what a room is for, painted natively at 32px like the
rest of the park's furniture (3/4 from the front, lit from the upper left,
flat planes, a dark rim). room_dressing.py places them.
"""
from __future__ import annotations

from kit import C, Canvas, hash2, math  # noqa: F401

OAK = ["B1", "B2", "B3", "T1"]
HONEY = ["B2", "B3", "T1", "T2"]
IRON = ["K0", "G0", "G1", "G2"]
BRASS = ["O0", "O1", "O2", "O3"]


def finish(cv: Canvas, rim: str = "B0", light: bool = True) -> Canvas:
    if light:
        cv.rim(0.6, -0.6)
    cv.outline(rim)
    return cv


def shadow(cv: Canvas, cx: float, cy: float, rx: float, ry: float) -> None:
    cv.ellipse(cx, cy, rx, ry, "B0")
    cv.ellipse(cx, cy, rx * 0.7, ry * 0.6, "K0")


def leg(cv: Canvas, x: int, y: int, h: int, w: int = 3, ramp=OAK) -> None:
    cv.rect(x, y, w, h, ramp[1])
    cv.vline(x, y, h, ramp[2])
    cv.hline(x, y + h - 1, w, ramp[0])


def sack(cv: Canvas, x: int, y: int, w: int, h: int, body="T2", lit="T3", dark="T1", tie="B1") -> None:
    """A full cloth sack standing with its neck tied, its bottom at y + h."""
    cv.ellipse(x + w / 2, y + h * 0.62, w / 2, h * 0.38, body)
    cv.poly([(x + 3, y + h * 0.6), (x + w * 0.34, y + 4), (x + w * 0.66, y + 4), (x + w - 3, y + h * 0.6)], body)
    cv.ellipse(x + w * 0.34, y + h * 0.52, w * 0.17, h * 0.24, lit)
    cv.ellipse(x + w * 0.76, y + h * 0.68, w * 0.16, h * 0.24, dark)
    nx = x + w // 2
    cv.poly([(nx - 5, y), (nx + 5, y), (nx + 2, y + 5), (nx - 2, y + 5)], body)
    cv.hline(nx - 4, y + 5, 8, tie)
    cv.line(nx + 3, y + 6, nx + 7, y + 10, tie)


def sequoia_round() -> Canvas:
    """A slice of a fallen giant sequoia set up on a timber cradle: thick red
    bark, pale sapwood, rings a person could count for an afternoon, with
    little flags on the old ones."""
    cv = Canvas(96, 100)
    shadow(cv, 48, 96, 42, 3)
    for x in (16, 70):
        cv.rect(x, 82, 10, 14, OAK[1])
        cv.vline(x, 82, 14, OAK[3])
        cv.hline(x, 82, 10, OAK[2])
    cv.rect(10, 88, 76, 5, OAK[1])
    cv.hline(10, 88, 76, OAK[2])
    cx, cy, r = 48, 47, 43
    cv.ellipse(cx, cy, r, r, "B1")
    for k in range(88):
        a = k / 88 * math.tau
        ri = r - 1 - hash2(k, 1, 31) * 4
        cv.line(cx + math.cos(a) * (r - 6), cy + math.sin(a) * (r - 6), cx + math.cos(a) * ri, cy + math.sin(a) * ri,
                "A0" if k % 3 == 0 else ("B2" if k % 3 == 1 else "B0"))
    cv.ellipse(cx, cy, r - 6, r - 6, "T2")
    cv.ellipse(cx, cy, r - 9, r - 9, "A1")
    for i, rr in enumerate(range(r - 11, 3, -4)):
        ox, oy = (r - 11 - rr) * 0.09, (r - 11 - rr) * 0.05
        cv.ellipse(cx + ox, cy + oy, rr, rr * 0.99, "B3")
        cv.ellipse(cx + ox, cy + oy, rr - 1, rr * 0.99 - 1, "A1" if i % 3 else "T1")
    cv.ellipse(cx + 3.5, cy + 2, 3, 3, "B2")
    # the drying check out from the heart
    cv.line(cx + 4, cy + 2, cx + 17, cy + 29, "B1")
    cv.line(cx + 5, cy + 2, cx + 18, cy + 27, "B2")
    # paper flags on a few rings
    for (fx, fy) in ((24, 34), (33, 52), (60, 30), (44, 45)):
        cv.vline(fx, fy, 6, "B0")
        cv.rect(fx + 1, fy, 8, 5, "N")
        cv.hline(fx + 2, fy + 2, 5, "G2")
    return finish(cv)


def strongbox() -> Canvas:
    """An express company's green strongbox, iron strapped, its hasp locked,
    with a canvas coin bag on the lid."""
    cv = Canvas(46, 44)
    shadow(cv, 23, 41, 21, 3)
    cv.rect(4, 19, 38, 21, "P1")
    cv.rect(4, 19, 38, 2, "P0")
    cv.rect(4, 12, 38, 8, "P2")
    cv.hline(4, 12, 38, "P3")
    for x in (7, 36):
        cv.rect(x, 12, 4, 28, IRON[2])
        cv.vline(x, 12, 28, IRON[3])
        for y in (15, 24, 35):
            cv.px(x + 2, y, "G4")
    cv.rect(20, 18, 7, 9, BRASS[1])
    cv.hline(20, 18, 7, BRASS[3])
    cv.px(23, 22, "K0")
    cv.vline(23, 23, 2, "K0")
    cv.rect(13, 30, 19, 6, "P0")
    for k, x in enumerate(range(15, 30, 3)):
        cv.vline(x, 31, 4, BRASS[2])
        cv.hline(x, 31 + (k % 2) * 3, 2, BRASS[2])
    sack(cv, 14, 2, 16, 14, "T1", "T2", "T0", "A0")
    return finish(cv)


def mail_sacks() -> Canvas:
    """Two canvas mail sacks, one spilling letters."""
    cv = Canvas(58, 48)
    shadow(cv, 29, 45, 27, 3)
    sack(cv, 24, 2, 30, 43, "T1", "T2", "T0", "B1")
    sack(cv, 3, 14, 28, 31)
    for y in (27, 30):
        cv.hline(9, y, 16, "W1")
    for k in range(3):
        cv.vline(12 + k * 5, 27, 4, "W1")
    for (x, y) in ((26, 38), (32, 41), (40, 37)):
        cv.rect(x, y, 10, 6, "N")
        cv.line(x, y, x + 5, y + 3, "G4")
        cv.line(x + 9, y, x + 5, y + 3, "G4")
        cv.px(x + 8, y + 1, "R")
    return finish(cv)


def parcel_scale() -> Canvas:
    """A brass beam scale on an iron platform, a parcel tied with string on it."""
    cv = Canvas(46, 62)
    shadow(cv, 23, 59, 20, 3)
    cv.rect(6, 50, 32, 9, IRON[2])
    cv.hline(6, 50, 32, "G4")
    cv.rect(6, 56, 32, 3, IRON[1])
    cv.rect(34, 8, 4, 44, IRON[2])
    cv.vline(34, 8, 44, IRON[3])
    cv.rect(5, 8, 36, 3, BRASS[1])
    cv.hline(5, 8, 36, BRASS[3])
    for x in range(8, 32, 4):
        cv.vline(x, 11, 2, BRASS[0])
    cv.rect(13, 11, 5, 6, IRON[1])
    cv.ellipse(36, 6, 4, 4, BRASS[2])
    cv.px(35, 4, "N")
    # the parcel
    cv.rect(9, 36, 24, 14, "T1")
    cv.rect(9, 32, 24, 5, "T2")
    cv.vline(20, 32, 18, "B1")
    cv.hline(9, 42, 24, "B1")
    cv.rect(23, 39, 7, 3, "N")
    return finish(cv)


def bread_rack() -> Canvas:
    """A baker's rack with the morning's loaves: rounds scored across the top,
    long loaves, and a tray of rolls."""
    cv = Canvas(70, 80)
    shadow(cv, 35, 77, 32, 3)
    for x in (4, 63):
        leg(cv, x, 6, 71, 3)
    cv.rect(7, 8, 56, 60, "B0")
    for y in (27, 47, 67):
        cv.rect(3, y, 64, 4, HONEY[2])
        cv.hline(3, y, 64, HONEY[3])
        cv.hline(3, y + 3, 64, HONEY[0])
    cv.rect(3, 5, 64, 4, HONEY[1])
    cv.hline(3, 5, 64, HONEY[3])
    for x in (15, 35, 55):
        cv.ellipse(x, 20, 9, 7, "O0")
        cv.ellipse(x - 1, 19, 8, 5.5, "O1")
        cv.ellipse(x - 3, 17, 4, 2.5, "O2")
        cv.line(x - 4, 20, x + 3, 15, "T3")
        cv.line(x - 1, 22, x + 6, 17, "T3")
    for i, (x, y) in enumerate(((10, 35), (37, 35), (23, 41))):
        cv.ellipse(x + 12, y + 3, 13, 4, "O1")
        cv.hline(x + 4, y + 1, 16, "O2")
        for k in range(4):
            cv.line(x + 5 + k * 5, y + 5, x + 8 + k * 5, y, "T2")
    cv.rect(10, 62, 50, 5, IRON[3])
    for k in range(6):
        cv.ellipse(15 + k * 8, 60, 4, 3.5, "O1")
        cv.ellipse(14 + k * 8, 59, 2.5, 2, "O2")
    return finish(cv)


def flour_sacks() -> Canvas:
    """Flour sacks stacked by the wall with a scoop stood in the open one."""
    cv = Canvas(56, 50)
    shadow(cv, 28, 47, 26, 3)
    sack(cv, 26, 4, 27, 43, "N", "N", "G4", "R")
    sack(cv, 3, 16, 28, 31, "T3", "N", "T2", "W1")
    for x, y in ((11, 32), (34, 27)):
        cv.rect(x, y, 12, 7, "W3")
        cv.hline(x + 2, y + 2, 8, "N")
        cv.hline(x + 2, y + 4, 6, "N")
    cv.line(16, 17, 9, 6, IRON[3])
    cv.line(17, 17, 10, 6, "G4")
    cv.rect(7, 3, 5, 4, HONEY[1])
    return finish(cv)


def paint_table() -> Canvas:
    """A painter's table: a palette loaded with color, brushes standing in a
    jar, tubes rolled up from the end, and a rag."""
    cv = Canvas(60, 54)
    shadow(cv, 30, 51, 27, 3)
    for x in (6, 51):
        leg(cv, x, 30, 21)
    cv.rect(6, 42, 48, 3, OAK[1])
    cv.rect(3, 22, 54, 8, HONEY[2])
    cv.hline(3, 22, 54, HONEY[3])
    cv.rect(3, 29, 54, 4, HONEY[0])
    cv.ellipse(20, 24, 14, 6, "T1")
    cv.ellipse(19, 23, 13, 5, "T2")
    cv.ellipse(28, 25, 3, 2, HONEY[0])
    for k, c in enumerate(("R", "A2", "O3", "P3", "W3", "N")):
        x = 9 + k * 4
        cv.rect(x, 20 + abs(k - 2) // 2, 3, 3, c)
    cv.rect(40, 12, 11, 12, "W4")
    cv.vline(41, 13, 10, "N")
    cv.rect(40, 18, 11, 6, "W2")
    for k, c in enumerate(("R", "W3", "O2", "P2")):
        cv.line(42 + k * 2, 12, 37 + k * 5, 1 + k % 2 * 2, "B2")
        cv.rect(36 + k * 5, 0 + k % 2 * 2, 3, 3, c)
    for x, c in ((30, "W2"), (36, "A1")):
        cv.rect(x, 24, 8, 3, "G4")
        cv.rect(x + 2, 24, 3, 3, c)
    cv.poly([(46, 27), (55, 26), (54, 40), (50, 36), (47, 39)], "T3")
    cv.px(50, 30, "R")
    cv.px(52, 33, "W2")
    return finish(cv)


def coal_bin() -> Canvas:
    """A plank bin heaped with blacksmith's coal, the shovel stuck in it."""
    cv = Canvas(58, 48)
    shadow(cv, 29, 45, 27, 3)
    cv.ellipse(27, 24, 23, 11, "K0")
    for k in range(34):
        x = 7 + int(hash2(k, 1, 9) * 36)
        y = 15 + int(hash2(k, 2, 9) * 12)
        cv.rect(x, y, 4, 3, "K1")
        cv.hline(x, y, 3, "G1" if k % 3 else "G2")
    cv.rect(3, 26, 48, 19, OAK[1])
    for y in (26, 32, 38):
        cv.hline(3, y, 48, OAK[2])
        cv.hline(3, y + 5, 48, OAK[0])
    for x in (4, 47):
        cv.rect(x, 25, 4, 20, IRON[2])
        cv.px(x + 1, 29, "G4")
        cv.px(x + 1, 40, "G4")
    cv.line(40, 22, 53, 3, HONEY[1])
    cv.line(41, 22, 54, 3, HONEY[2])
    cv.hline(50, 2, 7, HONEY[1])
    cv.poly([(35, 19), (43, 17), (44, 27), (37, 28)], IRON[3])
    return finish(cv)


def bellows() -> Canvas:
    """A leather forge bellows on its stand, nozzle toward the fire."""
    cv = Canvas(62, 46)
    shadow(cv, 31, 43, 28, 3)
    for x in (14, 45):
        leg(cv, x, 24, 19)
    cv.poly([(4, 17), (38, 5), (55, 14), (55, 24), (38, 31)], "B1")
    for k in range(4):
        cv.line(8 + k * 2, 18 + k, 53, 14 + k * 3, "B0" if k % 2 else "B2")
    cv.poly([(4, 16), (38, 3), (56, 12), (38, 16)], HONEY[2])
    cv.line(6, 16, 37, 4, HONEY[3])
    cv.rect(0, 16, 7, 4, IRON[2])
    cv.hline(0, 16, 7, "G4")
    cv.rect(52, 9, 9, 3, HONEY[1])
    for k in range(6):
        cv.px(14 + k * 7, 22 - k // 2, BRASS[2])
    return finish(cv)


def pack_rack() -> Canvas:
    """Loaner packs hung on a rail, sleeping pads rolled along the shelf over
    them: what you borrow before a night out."""
    cv = Canvas(94, 72)
    shadow(cv, 47, 69, 44, 3)
    for x in (3, 88):
        leg(cv, x, 6, 63)
    cv.rect(3, 16, 88, 4, HONEY[2])
    cv.hline(3, 16, 88, HONEY[3])
    for k, c in enumerate(("P2", "A1", "W2", "O1", "P2")):
        x = 8 + k * 16
        cv.ellipse(x + 6, 11, 8, 5, c)
        cv.ellipse(x + 1, 11, 3, 4.5, "K1")
        cv.vline(x + 8, 6, 10, "B0")
    cv.rect(3, 28, 88, 3, IRON[2])
    cv.hline(3, 28, 88, "G4")
    for k, (body, lit, dark) in enumerate((("A1", "A2", "A0"), ("W2", "W3", "W1"), ("P2", "P3", "P1"), ("O1", "O2", "O0"))):
        x = 9 + k * 20
        cv.vline(x + 8, 27, 5, "B0")
        cv.rect(x + 1, 32, 15, 29, body)
        cv.rect(x + 2, 30, 13, 3, body)
        cv.rect(x + 1, 32, 15, 9, lit)
        cv.hline(x + 1, 41, 15, dark)
        cv.rect(x + 3, 46, 11, 11, dark)
        cv.rect(x + 3, 46, 11, 2, lit)
        cv.px(x + 8, 49, "N")
        cv.vline(x + 1, 44, 15, "K1")
        cv.vline(x + 15, 44, 15, "K1")
    return finish(cv)


def soup_table() -> Canvas:
    """The kitchen's side table: the big soup pot with its ladle, bowls
    stacked, and bread on a board."""
    cv = Canvas(90, 58)
    shadow(cv, 45, 55, 42, 3)
    for x in (6, 81):
        leg(cv, x, 34, 21)
    cv.rect(3, 28, 84, 6, HONEY[2])
    cv.hline(3, 28, 84, HONEY[3])
    cv.rect(3, 34, 84, 7, "N")
    for x in range(5, 86, 8):
        cv.rect(x, 34, 4, 7, "R")
    cv.hline(3, 40, 84, "A0")
    cv.rect(10, 8, 28, 22, "G2")
    cv.vline(13, 9, 20, "G4")
    cv.vline(36, 9, 20, "G1")
    cv.ellipse(24, 9, 15, 4, "G4")
    cv.ellipse(24, 9, 12, 2.5, "O1")
    for x in (6, 37):
        cv.rect(x, 13, 5, 3, "G1")
    cv.line(30, 9, 40, 1, "G3")
    cv.line(31, 9, 41, 1, "G1")
    for k in range(5):
        cv.ellipse(52, 27 - k * 4, 9, 3, "N")
        cv.hline(44, 27 - k * 4, 16, "W2")
    cv.rect(64, 25, 21, 4, HONEY[0])
    cv.ellipse(73, 22, 9, 5, "O1")
    cv.ellipse(71, 20, 6, 3, "O2")
    cv.line(70, 22, 75, 18, "T3")
    return finish(cv)


def pie_cart() -> Canvas:
    """A wheeled dessert cart: two pies and a layer cake."""
    cv = Canvas(64, 56)
    shadow(cv, 32, 53, 29, 3)
    for x in (6, 55):
        leg(cv, x, 24, 25, 3, HONEY)
    for y in (24, 40):
        cv.rect(3, y, 58, 5, HONEY[2])
        cv.hline(3, y, 58, HONEY[3])
        cv.hline(3, y + 4, 58, HONEY[0])
    for x in (8, 56):
        cv.ellipse(x, 50, 4, 4, IRON[1])
        cv.px(x, 50, BRASS[3])
    for x, fill in ((15, "A0"), (33, "O1")):
        cv.ellipse(x, 21, 9, 4, "T1")
        cv.ellipse(x, 20, 7, 3, fill)
        cv.line(x - 5, 20, x + 4, 18, "O3")
        cv.line(x - 3, 22, x + 5, 20, "O3")
    cv.ellipse(51, 23, 9, 3, "G4")
    cv.rect(44, 11, 15, 12, "B1")
    cv.hline(44, 17, 15, "N")
    cv.ellipse(51, 11, 7.5, 3, "N")
    cv.rect(50, 7, 3, 3, "R")
    for k in range(4):
        cv.rect(12 + k * 10, 36, 7, 4, "N")
        cv.hline(12 + k * 10, 36, 7, "G4")
    return finish(cv)


def butter_churn() -> Canvas:
    """A stave churn with its dasher up and a crock beside it."""
    cv = Canvas(48, 54)
    shadow(cv, 24, 51, 21, 3)
    cv.poly([(6, 20), (22, 20), (25, 50), (3, 50)], HONEY[1])
    for x in (8, 13, 18):
        cv.line(x, 21, x - 2 + (x > 12) * 4, 49, HONEY[2] if x == 8 else HONEY[0])
    for y in (25, 43):
        cv.hline(4, y, 21, IRON[2])
        cv.hline(4, y + 1, 21, IRON[1])
    cv.ellipse(14, 20, 9, 3, HONEY[2])
    cv.rect(13, 2, 3, 18, HONEY[2])
    cv.hline(10, 2, 9, HONEY[1])
    cv.ellipse(36, 41, 10, 10, "T2")
    cv.ellipse(33, 38, 5, 6, "T3")
    cv.rect(29, 28, 14, 6, "B2")
    cv.hline(29, 28, 14, "B3")
    cv.hline(28, 45, 17, "W1")
    return finish(cv)


def washtub() -> Canvas:
    """A galvanized tub with a washboard and the wash half done."""
    cv = Canvas(52, 46)
    shadow(cv, 26, 43, 23, 3)
    cv.poly([(4, 24), (48, 24), (43, 42), (9, 42)], "G3")
    for x in (12, 22, 32, 40):
        cv.vline(x, 26, 15, "G2")
    cv.vline(7, 26, 10, "G5")
    cv.ellipse(26, 24, 22, 6, "G4")
    cv.ellipse(26, 24, 19, 4.5, "W3")
    for x, y in ((14, 24), (19, 23), (36, 25), (30, 26)):
        cv.ellipse(x, y, 3, 2, "N")
    cv.rect(22, 4, 16, 22, HONEY[1])
    cv.rect(24, 8, 12, 14, "G3")
    for y in range(10, 22, 3):
        cv.hline(24, y, 12, "G5")
        cv.hline(24, y + 1, 12, "G1")
    cv.hline(22, 4, 16, HONEY[3])
    cv.poly([(38, 22), (48, 22), (49, 33), (45, 35), (42, 26)], "W2")
    cv.vline(45, 24, 9, "W3")
    return finish(cv)


def spinning_wheel() -> Canvas:
    """A spinning wheel with a hank of wool on the distaff."""
    cv = Canvas(66, 62)
    shadow(cv, 33, 59, 29, 3)
    cv.poly([(8, 40), (58, 44), (58, 48), (8, 44)], HONEY[2])
    for x0, x1 in ((12, 7), (20, 23), (54, 59)):
        cv.line(x0, 44, x1, 58, HONEY[1])
        cv.line(x0 + 1, 44, x1 + 1, 58, HONEY[2])
    cx, cy, r = 21, 23, 18
    for a in range(0, 360, 3):
        t = math.radians(a)
        for rr, c in ((r, HONEY[1]), (r - 1, HONEY[2])):
            cv.px(cx + round(rr * math.cos(t)), cy + round(rr * math.sin(t)), c)
    for k in range(8):
        t = math.radians(k * 45 + 12)
        cv.line(cx, cy, cx + (r - 2) * math.cos(t), cy + (r - 2) * math.sin(t), HONEY[1])
    cv.ellipse(cx, cy, 4, 4, HONEY[0])
    cv.px(cx - 1, cy - 1, HONEY[3])
    cv.rect(45, 22, 4, 22, HONEY[1])
    cv.vline(45, 22, 22, HONEY[2])
    cv.line(46, 28, 59, 28, IRON[3])
    cv.rect(50, 26, 6, 5, "N")
    cv.line(cx, cy - r, 52, 26, "G4")
    cv.line(cx, cy + r, 52, 30, "G4")
    cv.rect(55, 6, 3, 38, HONEY[1])
    cv.ellipse(56, 11, 8, 9, "T3")
    cv.ellipse(53, 8, 4, 4, "N")
    cv.hline(50, 13, 13, "R")
    return finish(cv)


def ball_chain() -> Canvas:
    """An iron ball and leg chain left on the boards."""
    cv = Canvas(42, 24)
    shadow(cv, 21, 20, 19, 3)
    cv.ellipse(11, 12, 9, 9, IRON[2])
    cv.ellipse(9, 10, 6, 6, IRON[3])
    cv.rect(6, 6, 2, 2, "G4")
    for k in range(5):
        x = 19 + k * 4
        cv.frame(x, 14 + (k % 2) * 2, 5, 4, IRON[3] if k % 2 else "G3")
    cv.frame(37, 12, 5, 8, "G3")
    return finish(cv, "K0")


def gear_stand() -> Canvas:
    """A barrel of walking sticks and ice axes with coils of rope hung on it:
    the high-country counter's stock."""
    cv = Canvas(46, 70)
    shadow(cv, 23, 67, 20, 3)
    for k, x in enumerate((9, 16, 23, 30, 36)):
        top = 5 + (k * 7) % 11
        lean = (k - 2) * 2
        cv.line(x, 48, x + lean, top, HONEY[1])
        cv.line(x + 1, 48, x + lean + 1, top, HONEY[2])
        if k in (1, 3):
            cv.hline(x + lean - 4, top, 10, IRON[3])
            cv.hline(x + lean - 4, top + 1, 4, IRON[2])
        else:
            cv.rect(x + lean - 1, top, 4, 6, "B1")
    cv.rect(7, 40, 32, 26, OAK[1])
    for x in range(10, 38, 5):
        cv.vline(x, 41, 24, OAK[2] if x < 24 else OAK[0])
    for y in (43, 60):
        cv.hline(6, y, 34, IRON[2])
        cv.hline(6, y + 1, 34, IRON[1])
    cv.ellipse(23, 40, 17, 4, OAK[3])
    cv.ellipse(23, 40, 14, 2.5, "B0")
    for cx, c, d in ((14, "A1", "A0"), (33, "W3", "W1")):
        for r, col_ in ((8, c), (6, d), (5, c), (3, None)):
            if col_:
                cv.ellipse(cx, 52, r * 0.8, r, col_)
            else:
                cv.ellipse(cx, 52, r * 0.8, r, OAK[1])
        cv.vline(cx, 40, 5, d)
    return finish(cv)


def palm_stand() -> Canvas:
    """A kentia palm in a glazed pot on a low stand, for the glass room."""
    cv = Canvas(62, 82)
    shadow(cv, 31, 79, 18, 3)
    for k, (a, n) in enumerate(((-168, 26), (-12, 26), (-145, 30), (-36, 30), (-118, 34), (-64, 34), (-92, 36))):
        t = math.radians(a)
        pts = []
        for i in range(n):
            droop = (i / n) ** 2 * 14
            pts.append((31 + math.cos(t) * i, 46 + math.sin(t) * i + droop))
        for i, (x, y) in enumerate(pts):
            if 6 < i and i % 4 == 0:
                leaf = 9 - int(abs(i / n - 0.55) * 9)
                cv.poly([(x - 2, y), (x + 2, y), (x - leaf * 0.4, y + leaf)], "P2" if k % 2 else "M0")
                cv.poly([(x - 1, y - 1), (x + 2, y + 1), (x + leaf * 0.8, y + leaf * 0.6)], "M1" if k % 2 else "P3")
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            cv.line(x0, y0, x1, y1, "P1")
    cv.poly([(19, 46), (43, 46), (39, 66), (23, 66)], "W1")
    cv.vline(22, 49, 14, "W3")
    cv.vline(23, 49, 14, "W2")
    cv.rect(18, 45, 27, 4, "W2")
    cv.hline(18, 45, 27, "W4")
    cv.hline(22, 56, 19, BRASS[2])
    cv.rect(17, 66, 29, 4, OAK[2])
    cv.hline(17, 66, 29, OAK[3])
    for x in (19, 41):
        leg(cv, x, 70, 9)
    return finish(cv)


def trunk_stack() -> Canvas:
    """Guests' trunks and a valise piled to go out to the tents."""
    cv = Canvas(62, 56)
    shadow(cv, 31, 53, 29, 3)
    for x, y, w, h, body, lit in ((4, 32, 52, 20, "B1", "B2"), (9, 16, 40, 16, "P1", "P2"), (18, 5, 24, 11, "A0", "A1")):
        cv.rect(x, y, w, h, body)
        cv.rect(x, y, w, 4, lit)
        for sx in (x + 5, x + w - 8):
            cv.rect(sx, y, 3, h, "O0")
            cv.vline(sx, y, h, "O1")
        cv.rect(x + w // 2 - 3, y + 3, 6, 4, BRASS[2])
    cv.hline(26, 3, 9, "B0")
    cv.vline(26, 3, 3, "B0")
    cv.vline(34, 3, 3, "B0")
    for x, y, c in ((17, 40, "N"), (33, 43, "W3"), (27, 24, "O3")):
        cv.rect(x, y, 9, 6, c)
        cv.hline(x + 2, y + 2, 5, "R")
    return finish(cv)


ART = {
    "sequoia_round": sequoia_round,
    "strongbox": strongbox,
    "mail_sacks": mail_sacks,
    "parcel_scale": parcel_scale,
    "bread_rack": bread_rack,
    "flour_sacks": flour_sacks,
    "paint_table": paint_table,
    "coal_bin": coal_bin,
    "bellows": bellows,
    "pack_rack": pack_rack,
    "soup_table": soup_table,
    "pie_cart": pie_cart,
    "butter_churn": butter_churn,
    "washtub": washtub,
    "spinning_wheel": spinning_wheel,
    "ball_chain": ball_chain,
    "gear_stand": gear_stand,
    "palm_stand": palm_stand,
    "trunk_stack": trunk_stack,
}
