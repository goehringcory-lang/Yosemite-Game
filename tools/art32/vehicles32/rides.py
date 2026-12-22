"""Everything else that rolls or flies: the grove shuttle, Camp 4's bus, the
Wawona stagecoach, the railroad caboose, the rescue helicopter and bicycles.
Sizes match the pictures they replace (the bike and rack are larger, to fit a
person)."""
from __future__ import annotations

import math

import text
from draw import (Art, CANVAS_, CREAM, GLASS, GOLD, GREEN, INK, LAMP, OLDWOOD, RED, RUBBER, SHADOW, STEEL, TAIL,
                  WOOD, h2, ramp, rgb)


def pane(a, x, y, w, h, frame=STEEL[1], r=2):
    a.box(x, y, w, h, GLASS[1], r=r)
    a.rect(x + 1, y + h - h // 3 - 1, w - 2, h // 3, GLASS[0])
    a.h_(x + 2, y + 1, w - 4, GLASS[2])
    a.glint(x + 3, y + 2, w - 6, h - 4)


def shuttle():
    a = Art(216, 100)
    G, C = GREEN, CREAM
    a.rrect(60, 3, 80, 12, 4, INK)                       # roof unit
    a.rrect(61, 4, 78, 11, 3, G[3])
    for x in range(72, 130, 6):
        a.v_(x, 7, 5, G[1])
    a.box(6, 11, 205, 72, G[2], r=11)
    a.h_(14, 13, 188, G[4])
    a.h_(10, 14, 197, G[3])
    a.rect(8, 16, 2, 58, G[3])
    a.rect(7, 56, 203, 17, C[3])                         # the cream belt
    a.h_(7, 56, 203, C[4])
    a.h_(7, 72, 203, C[1])
    a.rect(7, 74, 203, 8, G[1])
    a.h_(7, 74, 203, G[0])
    for k, x in enumerate(range(14, 147, 22)):           # side windows
        pane(a, x, 21, 20, 31)
        a.h_(x + 1, 30, 18, STEEL[2])
        if k in (1, 2, 4):                               # riders
            hx = x + 6 + k % 3
            a.ellipse(hx, 37, 8, 8, GLASS[0])
            a.rect(hx - 3, 44, 14, 7, GLASS[0])
    pane(a, 186, 20, 22, 40, r=5)                        # windscreen
    for x in (157, 171):                                 # doors
        a.box(x, 20, 14, 59, STEEL[2])
        pane(a, x + 2, 24, 10, 28, r=1)
        pane(a, x + 2, 56, 10, 17, r=1)
    a.v_(170, 45, 12, STEEL[4])
    title = "GROVE SHUTTLE"
    text.write(a, 107 - text.width(title) // 2, 61, title, G[0])
    a.box(184, 13, 24, 6, rgb("2b2a35"))                 # destination board
    for x in range(187, 206, 3):
        a.px(x, 15 + x % 2, GOLD[2])
    a.box(208, 64, 6, 7, LAMP, r=2)
    a.box(5, 62, 5, 9, TAIL[1], r=1)
    a.box(204, 74, 10, 8, STEEL[1], r=2)
    a.box(3, 74, 10, 8, STEEL[1], r=2)
    a.line([(207, 24), (214, 22)], INK, 2)               # mirror
    a.box(210, 22, 5, 12, STEEL[1], r=2)
    for cx in (50, 164):
        a.ellipse(cx - 19, 63, 39, 39, INK)
        a.rect(cx - 20, 83, 41, 20, (0, 0, 0, 0))
        a.wheel(cx, 83, 16)
    a.outline()
    return a


def camp4_van():
    """The climbers' old bus, painted the way it's been patched for years."""
    a = Art(120, 76)
    P, C = ramp("c25e30"), CREAM
    for x in (30, 84):                                   # roof rack
        a.v_(x, 8, 6, STEEL[1])
    a.h_(22, 9, 76, WOOD[2])
    a.h_(22, 10, 76, WOOD[0])
    a.box(32, 2, 20, 8, rgb("3a6488"), r=3)             # crash pad and pack
    a.h_(34, 4, 16, rgb("6c9cc0"))
    a.v_(38, 3, 6, INK)
    a.v_(46, 3, 6, INK)
    a.box(56, 3, 14, 7, GREEN[2], r=3)
    a.ellipse(74, 2, 13, 8, GOLD[2], INK)
    a.ellipse(78, 4, 5, 4, (0, 0, 0, 0), INK)
    a.box(4, 12, 112, 51, P[2], r=10)
    a.rrect(5, 13, 110, 26, 8, C[3])
    a.h_(12, 14, 94, C[4])
    a.rect(5, 39, 110, 3, ramp("e8983c")[2])
    a.h_(5, 42, 110, P[3])
    a.rect(6, 56, 108, 6, P[1])
    for x in (10, 30, 50, 70):
        pane(a, x, 18, 17, 18, r=3)
    pane(a, 91, 18, 22, 18, r=6)
    a.poly([(72, 19), (86, 19), (86, 34), (72, 30)], CANVAS_[2])   # a curtain
    a.v_(76, 20, 11, CANVAS_[1])
    a.v_(81, 20, 13, CANVAS_[1])
    a.v_(48, 17, 44, P[0])                               # sliding door seams
    a.v_(88, 17, 44, P[0])
    a.h_(79, 45, 6, STEEL[4])
    for x, y, c in ((16, 45, "3f6e48"), (23, 50, "e0b040"), (34, 46, "3a6488")):
        a.box(x, y, 6, 5, rgb(c), r=1)
    a.box(111, 45, 6, 8, LAMP, r=2)
    a.box(3, 45, 4, 10, TAIL[1], r=1)
    a.box(1, 56, 14, 7, STEEL[2], r=2)
    a.box(105, 56, 14, 7, STEEL[2], r=2)
    for cx in (28, 92):
        a.ellipse(cx - 13, 50, 27, 27, INK)
        a.wheel(cx, 63, 11)
    a.outline()
    return a


def spoked(a, cx, cy, r, spokes=12):
    for k in range(spokes):
        t = k * 2 * math.pi / spokes
        a.line([(cx, cy), (cx + round((r - 3) * math.cos(t)), cy + round((r - 3) * math.sin(t)))], GOLD[2])
    for w, c in ((0, INK), (1, GOLD[2]), (2, GOLD[1]), (3, INK)):
        a.d.ellipse([cx - r + w, cy - r + w, cx + r - w, cy + r - w], outline=c)
    a.d.arc([cx - r + 1, cy - r + 1, cx + r - 1, cy + r - 1], 180, 280, fill=GOLD[3])
    a.ellipse(cx - 4, cy - 4, 9, 9, GOLD[1], INK)
    a.ellipse(cx - 1, cy - 2, 3, 3, GOLD[3])


def stagecoach():
    """A Concord coach: the egg of a body slung on leather braces, the
    driver's box up front and the mail boot behind."""
    a = Art(160, 104)
    R = ramp("a8342c")
    a.line([(36, 80), (2, 84)], WOOD[1], 3)              # tongue
    a.line([(36, 79), (2, 83)], WOOD[3], 1)
    a.h_(34, 76, 92, INK)                                # reach and axles
    a.rect(34, 73, 92, 3, WOOD[1])
    # driver's box
    a.poly([(20, 34), (46, 34), (50, 56), (30, 56), (28, 46), (20, 44)], R[1], INK)
    a.box(24, 30, 24, 6, rgb("5a3428"), r=2)             # seat cushion
    a.line([(22, 46), (10, 52), (12, 56)], INK, 3)       # footboard
    a.line([(21, 45), (11, 51)], WOOD[3], 1)
    a.line([(28, 30), (18, 14)], INK, 1)                 # whip
    # mail boot
    a.poly([(116, 38), (142, 50), (146, 66), (116, 68)], rgb("4a2c22"), INK)
    a.line([(122, 45), (122, 66)], rgb("6a412a"), 2)
    a.line([(134, 52), (134, 65)], rgb("6a412a"), 2)
    # body
    a.poly([(44, 24), (118, 24), (124, 40), (118, 62), (104, 72), (60, 72), (48, 62), (42, 40)], R[2], INK)
    a.line([(46, 27), (44, 40), (49, 58)], R[4])
    a.line([(116, 27), (121, 40), (116, 60)], R[0], 3)
    a.line([(52, 66), (62, 70), (102, 70), (112, 65)], R[0], 2)
    a.rect(42, 21, 79, 5, INK)                           # roof and luggage rail
    a.h_(43, 22, 77, rgb("e9e3d0"))
    a.h_(43, 24, 77, CANVAS_[1])
    a.h_(46, 14, 70, INK)
    for x in range(46, 117, 14):
        a.v_(x, 14, 8, INK)
    a.box(50, 9, 24, 13, rgb("7a5236"), r=3)
    a.v_(56, 10, 11, WOOD[0])
    a.v_(68, 10, 11, WOOD[0])
    a.box(78, 13, 18, 9, rgb("3f6e48"), r=2)
    a.box(98, 11, 14, 11, CANVAS_[2], r=4)
    for x, w in ((51, 15), (71, 22), (98, 15)):          # windows
        pane(a, x, 29, w, 18, r=3)
    a.rect(52, 30, 5, 16, rgb("c9a86a"))                 # rolled leather curtains
    a.rect(108, 30, 4, 16, rgb("c9a86a"))
    a.box(68, 27, 28, 43, R[2], edge=GOLD[1], r=3)       # door
    pane(a, 72, 30, 20, 17, r=3)
    a.h_(86, 52, 5, GOLD[3])
    a.h_(46, 49, 21, GOLD[2])
    a.h_(97, 49, 24, GOLD[2])
    title = "U.S. MAIL"
    text.write(a, 72 - text.width(title) // 2, 57, title, GOLD[3], R[0])
    a.line([(40, 58), (64, 75), (100, 75), (126, 58)], rgb("4a2c22"), 3)   # thoroughbrace
    spoked(a, 38, 81, 21)
    spoked(a, 122, 76, 26, 14)
    a.outline()
    return a


def caboose():
    """The Yosemite Valley Railroad's red caboose; the scene lays its track."""
    a = Art(208, 120)
    R = ramp("a8403a")
    for x0 in (3, 176):                                  # end platforms
        a.box(x0, 92, 30, 8, WOOD[2])
        a.h_(x0 + 1, 93, 28, WOOD[4])
        for x in range(x0 + 4, x0 + 28, 7):
            a.v_(x, 54, 38, INK)
            a.v_(x + 1, 54, 38, STEEL[1])
        a.box(x0 + 1, 50, 28, 5, GOLD[2])
    for x in (8, 196):                                   # ladder steps
        for y in (103, 109):
            a.box(x - 3, y, 10, 3, STEEL[1])
    a.box(28, 38, 152, 62, R[2])
    for x in range(30, 178, 9):
        a.v_(x, 39, 60, R[1])
        a.v_(x + 1, 39, 60, R[3])
    a.rect(29, 39, 150, 6, R[1])
    a.rect(29, 39, 150, 2, R[0])
    a.h_(29, 93, 150, GOLD[1])
    a.h_(29, 94, 150, GOLD[2])
    for x in (44, 144):                                  # windows
        a.box(x - 2, 50, 24, 28, CREAM[3])
        a.box(x + 1, 53, 18, 21, GLASS[1])
        a.glint(x + 3, 55, 14, 16)
        a.v_(x + 10, 54, 19, CREAM[2])
        a.h_(x + 2, 63, 16, CREAM[2])
        a.box(x - 4, 76, 28, 4, CREAM[4])
    title = "Y.V.R.R."
    text.write(a, 104 - text.width(title) // 2, 58, title, GOLD[3], R[0])
    a.h_(86, 68, 37, GOLD[1])
    a.box(72, 8, 64, 28, R[2])                           # cupola
    for x in (82, 108):
        a.box(x - 2, 14, 22, 17, CREAM[3])
        a.box(x, 16, 18, 13, GLASS[1])
        a.glint(x + 2, 17, 14, 11)
        a.v_(x + 9, 17, 11, CREAM[2])
    for x, y, w, h in ((66, 2, 76, 9), (20, 29, 168, 12)):   # roofs
        a.box(x, y, w, h, STEEL[1], r=4)
        a.h_(x + 3, y + 1, w - 6, STEEL[3])
        a.h_(x + 2, y + 2, w - 4, STEEL[2])
        a.h_(x + 2, y + h - 2, w - 4, STEEL[0])
        for s in range(x + 14, x + w - 6, 16):
            a.v_(s, y + 2, h - 4, STEEL[0])
    a.box(150, 18, 7, 12, STEEL[1])                      # stovepipe
    a.box(148, 15, 11, 4, STEEL[2])
    a.box(34, 99, 140, 7, rgb("2b2a35"))                 # frame and trucks
    for x0 in (36, 134):
        a.box(x0, 101, 38, 6, STEEL[0])
    for cx in (44, 66, 142, 164):
        a.wheel(cx, 108, 10)
    a.outline()
    return a


def helicopter():
    a = Art(240, 100)
    C, R = CREAM, ramp("c8463a")
    a.line([(42, 93), (156, 93)], INK, 5)                # skids
    a.line([(43, 92), (155, 92)], STEEL[2], 1)
    a.line([(42, 93), (34, 86)], INK, 4)
    for x in (66, 130):
        a.line([(x, 78), (x - 4, 92)], INK, 4)
        a.line([(x, 78), (x - 4, 91)], STEEL[2], 1)
    a.poly([(140, 46), (214, 45), (216, 56), (150, 68)], C[3], INK)   # boom
    a.line([(143, 47), (212, 46)], C[4], 2)
    a.line([(152, 63), (214, 55)], R[2], 3)
    a.line([(152, 66), (213, 57)], C[1])
    a.poly([(206, 46), (220, 18), (232, 18), (226, 62), (208, 62)], R[2], INK)  # fin
    a.line([(221, 20), (209, 45)], R[4], 2)
    a.box(196, 58, 22, 5, R[1], r=2)
    a.line([(229, 24), (229, 68)], INK, 3)               # tail rotor
    a.ellipse(225, 42, 9, 9, STEEL[2], INK)
    a.poly([(14, 62), (22, 48), (42, 35), (70, 30), (132, 30), (146, 44), (156, 52), (154, 70), (128, 82),
            (56, 82), (26, 76)], C[3], INK)              # cabin
    a.line([(72, 32), (128, 32)], C[4], 2)
    a.line([(30, 74), (58, 79), (126, 79), (150, 68)], C[2], 4)
    a.rect(18, 64, 137, 6, R[2])
    a.h_(18, 64, 137, R[4])
    a.h_(18, 69, 137, R[0])
    a.poly([(20, 58), (27, 48), (45, 37), (68, 34), (68, 62), (24, 62)], GLASS[1], INK)
    a.line([(24, 58), (66, 58)], GLASS[0], 5)
    a.line([(30, 50), (46, 39), (60, 37)], GLASS[3], 2)
    a.line([(34, 58), (54, 40)], GLASS[4], 2)
    a.v_(50, 36, 26, INK)
    a.box(74, 36, 30, 26, C[3], edge=C[1], r=3)
    pane(a, 78, 40, 22, 18, r=3)
    a.box(108, 36, 26, 42, C[3], edge=C[1], r=3)         # side door
    pane(a, 112, 40, 18, 18, r=3)
    a.h_(111, 61, 6, STEEL[1])
    a.rect(92, 68, 4, 9, R[2])                           # rescue cross
    a.rect(90, 71, 9, 3, R[2])
    a.box(100, 20, 36, 12, C[2], r=4)                    # engine cowl
    a.h_(103, 22, 30, C[4])
    for x in range(122, 132, 3):
        a.v_(x, 24, 5, STEEL[0])
    a.box(92, 8, 8, 14, STEEL[1])                        # mast and rotor
    a.box(86, 5, 20, 7, STEEL[2], r=3)
    a.rect(1, 7, 190, 4, INK)
    a.h_(2, 8, 86, STEEL[1])
    a.h_(104, 8, 86, STEEL[1])
    a.rect(2, 7, 10, 3, GOLD[2])
    a.rect(180, 7, 10, 3, GOLD[2])
    a.outline()
    return a


def bike(a, x, y, colour):
    """A bicycle 52 wide and 32 tall, its wheels' tops at y + 11."""
    P = ramp(colour)
    for cx in (x + 10, x + 41):
        a.d.ellipse([cx - 10, y + 11, cx + 10, y + 31], outline=INK, width=3)
        a.d.ellipse([cx - 9, y + 12, cx + 9, y + 30], outline=RUBBER[2])
        for dx, dy in ((0, -7), (6, -4), (6, 4), (0, 7), (-6, 4), (-6, -4)):
            a.line([(cx, y + 21), (cx + dx, y + 21 + dy)], STEEL[2])
        a.ellipse(cx - 2, y + 19, 5, 5, STEEL[3], INK)
    rear, front, bb = (x + 10, y + 21), (x + 41, y + 21), (x + 24, y + 22)
    seat, head = (x + 19, y + 8), (x + 35, y + 8)
    for p, q in ((rear, seat), (rear, bb), (bb, seat), (seat, head), (bb, head), (head, front)):
        a.line([p, q], INK, 4)
    for p, q in ((rear, seat), (rear, bb), (bb, seat), (seat, head), (bb, head), (head, front)):
        a.line([p, q], P[2], 2)
    a.line([(seat[0], seat[1] - 1), (head[0] - 1, head[1] - 1)], P[4])
    a.box(x + 13, y + 4, 12, 4, rgb("4a2c22"), r=1)      # saddle
    a.line([head, (x + 33, y + 3), (x + 39, y + 2), (x + 41, y + 5)], INK, 2)
    a.ellipse(bb[0] - 4, bb[1] - 4, 9, 9, STEEL[1], INK)
    a.line([bb, (bb[0] + 4, bb[1] + 6), (bb[0] + 7, bb[1] + 6)], INK, 2)


def bicycle():
    a = Art(52, 34)
    bike(a, 0, 0, "c23c32")
    return a


def bike_rack():
    """Two bikes slotted into a steel rack on a concrete pad."""
    a = Art(108, 44)
    a.rrect(2, 36, 104, 7, 3, STEEL[2])
    a.h_(4, 37, 100, STEEL[3])
    bike(a, 1, 8, "3a78a8")
    bike(a, 55, 8, "d8a030")
    for x in (8, 30, 53, 78, 100):                      # the rack's hoops
        a.d.arc([x - 3, 25, x + 5, 37], 180, 360, fill=INK, width=3)
        a.d.arc([x - 2, 26, x + 4, 36], 180, 360, fill=STEEL[3])
        a.v_(x - 3, 30, 9, INK)
        a.v_(x + 5, 30, 9, INK)
    a.outline()
    return a


PICTURES = {
    "wawona/grove_shuttle": shuttle,
    "buildings/camp4_van": camp4_van,
    "wawona/stagecoach": stagecoach,
    "el_portal/caboose": caboose,
    "crane_flat/helicopter": helicopter,
    "clutter/bicycle": bicycle,
    "curry/bike_rack": bike_rack,
}


def caboose_snow():
    from bridges import drift
    a = caboose()
    drift(a, 67, 1, 74, 7, 1)
    drift(a, 21, 28, 166, 8, 2)
    a.outline()
    return a


PICTURES["el_portal/seasons/caboose_snow"] = caboose_snow


def model_a():
    """A Model A rusting where it was left, grass coming up through it."""
    a = Art(*MODEL_A)
    w, h = MODEL_A
    R = ramp("8a4e2a")
    base = h - 6
    a.box(int(w * .13), int(h * .28), int(w * .13), int(h * .34), rgb("3a3a48"), r=3)     # radiator
    a.ellipse(int(w * .12), int(h * .22), 5, 5, STEEL[3], INK)
    a.box(int(w * .24), int(h * .12), int(w * .50), int(h * .64), R[2], r=4)             # cab
    a.box(int(w * .22), int(h * .05), int(w * .54), int(h * .11), R[1], r=4)             # roof
    a.h_(int(w * .26), int(h * .05) + 2, int(w * .46), R[3])
    for x in (int(w * .29), int(w * .52)):                                                # empty windows
        a.box(x, int(h * .22), int(w * .18), int(h * .23), rgb("1c1a2a"), r=1)
        a.h_(x + 2, int(h * .22) + int(h * .23) - 2, int(w * .18) - 4, rgb("34324a"))
    a.line([(int(w * .31), int(h * .24)), (int(w * .38), int(h * .34)), (int(w * .35), int(h * .42))], STEEL[2])
    a.v_(int(w * .50), int(h * .48), int(h * .24), R[0])
    a.h_(int(w * .53), int(h * .54), 5, STEEL[1])
    for i in range(70):                                                                   # rust and old paint
        x = int(w * .26) + int(h2(i, 5) * w * .44)
        y = int(h * .46) + int(h2(i, 6) * h * .26)
        a.rect(x, y, 2 + i % 3, 1 + i % 2, (R[3], R[1], R[0], rgb("4a6a5c"))[i % 4])
    a.rect(int(w * .20), int(h * .72), int(w * .60), 4, R[0])                             # running board
    for cx, r in ((int(w * .22), 10), (int(w * .78), 9)):
        a.d.pieslice([cx - r - 4, base - 2 * r - 6, cx + r + 4, base + 2], 180, 360, fill=R[1], outline=INK)
        a.wheel(cx, base - r + 4, r, rim=[R[0], R[1], R[2], R[3], R[4]])
    grass = [rgb(c) for c in ("2e7549", "58a04f", "8ebf56", "c9a86a")]
    for i in range(46):
        x = 3 + int(h2(i, 9) * (w - 6))
        tall = 3 + int(h2(i, 10) * 9)
        a.line([(x, h - 2), (x + int(h2(i, 11) * 5) - 2, h - 2 - tall)], grass[i % 4])
    a.outline()
    return a


def shuttle_stop():
    """The Valley shuttle's stop sign: a green plate with a bus on it."""
    a = Art(32, 60)
    a.ellipse(7, 50, 20, 9, SHADOW)
    a.box(10, 51, 12, 8, STEEL[3], r=3)
    a.box(13, 22, 6, 31, STEEL[2])
    a.v_(14, 23, 29, STEEL[4])
    a.box(2, 1, 28, 24, GREEN[2], r=4)
    a.h_(5, 2, 22, GREEN[4])
    a.box(7, 6, 18, 13, CREAM[3], r=3)                                                    # a little bus
    for x in (9, 14, 19):
        a.rect(x, 8, 4, 4, GLASS[1])
        a.px(x + 1, 9, GLASS[3])
    a.h_(8, 14, 16, GREEN[2])
    for x in (9, 19):
        a.ellipse(x, 16, 5, 5, INK)
        a.px(x + 2, 18, STEEL[3])
    a.h_(8, 22, 16, CREAM[2])
    a.outline()
    return a


MODEL_A = (80, 56)
PICTURES["el_portal/model_a"] = model_a
PICTURES["buildings/shuttle_stop"] = shuttle_stop
