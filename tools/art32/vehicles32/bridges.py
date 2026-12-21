"""Footbridges, road bridges, the two masonry and covered bridges, hitch rails,
the railroad track and its freight platform. Every picture keeps its size and
footprint, so what can be walked on stays as it was."""
from __future__ import annotations

from draw import (Art, ASPHALT, CANVAS_, CREAM, GOLD, GLASS, INK, LAMP, OLDWOOD, SHADOW, STEEL, STONE, WOOD, h2,
                  ramp, rgb)

LEAF = [rgb(c) for c in ("1f4a3a", "2e7549", "58a04f", "8ebf56")]
# the region water's own teals, so the river under an arch runs on from the ground's
WATER = [rgb(c) for c in ("0a6070", "0d727e", "12848a", "2aa096", "8ad8c8", "e4f8f0")]


# ------------------------------------------------------------- footbridges
def footbridge(length: int, width: int, vertical: bool, seed: int = 0):
    """Planks laid across two log stringers, a rail down each side."""
    a = Art(width if vertical else length, length if vertical else width)

    def rect(along, across, l, w, c):
        if vertical:
            a.rect(across, along, w, l, c)
        else:
            a.rect(along, across, l, w, c)

    rail = 8
    rect(0, 0, length, width, WOOD[0])
    pos, k = 0, 0
    while pos < length:                                   # the planks
        w = 7 + int(h2(k, 3, seed) * 3)
        tone = 3 if h2(k, 5, seed) > 0.62 else 2
        rect(pos, rail, min(w - 1, length - pos), width - 2 * rail, WOOD[tone])
        rect(pos, rail, 1, width - 2 * rail, WOOD[min(tone + 1, 4)])
        for g in range(3):                                # grain
            x = rail + int(h2(k, g + 7, seed) * (width - 2 * rail - 14))
            y = pos + 2 + int(h2(k, g + 11, seed) * max(1, w - 4))
            if y < length:
                rect(y, x, 1, 6 + int(h2(k, g, seed) * 8), WOOD[tone - 1])
        for x in (rail + 2, width - rail - 4):            # nail heads
            if pos + 3 < length:
                rect(pos + 3, x, 2, 2, WOOD[0])
        if h2(k, 13, seed) > 0.78 and pos + 4 < length:   # a knot
            x = rail + 8 + int(h2(k, 17, seed) * (width - 2 * rail - 18))
            rect(pos + 2, x, 3, 4, WOOD[0])
            rect(pos + 3, x + 1, 1, 2, WOOD[1])
        pos += w
        k += 1
    for y0, lit in ((0, True), (width - rail, False)):   # rails
        rect(0, y0, length, rail, INK)
        rect(0, y0 + 1, length, rail - 3, WOOD[2] if lit else WOOD[1])
        rect(0, y0 + 1, length, 2, WOOD[4] if lit else WOOD[3])
        shade = rail if lit else -3
        rect(0, y0 + shade, length, 3, WOOD[1])           # the rail's shadow on the deck
        n = max(1, round((length - 8) / 34))
        for i in range(n + 1):                            # posts
            p = round(i * (length - 8) / n)
            rect(p, y0, 8, rail, INK)
            rect(p + 1, y0 + 1, 6, rail - 2, WOOD[2])
            rect(p + 1, y0 + 1, 6, 2, WOOD[4])
            rect(p + 1, y0 + 1, 2, rail - 2, WOOD[3])
    rect(0, 0, 1, width, INK)
    rect(length - 1, 0, 1, width, INK)
    return a


# ------------------------------------------------------------ road bridges
def blocks(a, x, y, w, h, seed, course=10, length=18, tones=(2, 3), mortar=STONE[0]):
    """Ashlar: courses of cut granite, each block bevelled by one pixel."""
    a.rect(x, y, w, h, mortar)
    row = 0
    for yy in range(y, y + h, course):
        xx = x - int(h2(row, 1, seed) * length)
        col = 0
        while xx < x + w:
            bw = length - 4 + int(h2(row, col + 3, seed) * 9)
            x0, x1 = max(xx, x), min(xx + bw - 1, x + w)
            hh = min(course - 1, y + h - yy)
            if x1 > x0 and hh > 0:
                t = tones[0] if h2(col, row, seed) < 0.55 else tones[1]
                a.rect(x0, yy, x1 - x0, hh, STONE[t])
                a.h_(x0, yy, x1 - x0, STONE[min(t + 1, 5)])
                if hh > 3:
                    a.h_(x0, yy + hh - 1, x1 - x0, STONE[t - 1])
                for s in range(3):                        # a few flecks of mica and moss
                    fx = x0 + int(h2(col * 7 + s, row, seed + 9) * max(1, x1 - x0))
                    fy = yy + 2 + int(h2(col, row * 5 + s, seed + 4) * max(1, hh - 4))
                    if fx < x1 and fy < yy + hh - 1:
                        a.h_(fx, fy, 2, STONE[t - 1] if s else STONE[t + 1])
            xx += bw
            col += 1
        row += 1


def road_bridge(h: int, seed: int = 0):
    """The Tioga-era road bridge over the Tuolumne: asphalt between low
    stone parapets."""
    a = Art(92, h)
    a.rect(0, 0, 82, h, ASPHALT[1])
    for y in range(h):
        for x in range(14, 68):
            n = h2(x, y // 2, seed)
            if n < 0.035:
                a.px(x, y, ASPHALT[0])
            elif n > 0.97:
                a.px(x, y, ASPHALT[2])
    for x in (25, 54):                                    # wheel tracks
        a.rect(x, 0, 6, h, ASPHALT[2])
    for x in (16, 65):
        a.v_(x, 0, h, CREAM[2])
    for y in range(4, h, 24):
        a.rect(40, y, 2, 13, GOLD[2])
    for x0, lit in ((0, True), (68, False)):
        a.rect(x0, 0, 14, h, INK)
        a.rect(x0 + 1, 0, 12, h, STONE[3])
        a.v_(x0 + 1, 0, h, STONE[5])
        a.v_(x0 + 2, 0, h, STONE[4])
        a.rect(x0 + 10, 0, 3, h, STONE[2])
        for y in range(0, h, 20):                         # cap stones
            a.h_(x0 + 1, y, 12, STONE[0])
            a.h_(x0 + 1, y + 1, 12, STONE[5])
    a.rect(82, 0, 10, h, (0, 0, 0, 0))
    a.rect(82, 3, 4, h - 6, SHADOW)
    for y0 in (0, h - 14):                                # end posts
        for x0 in (0, 68):
            a.box(x0, y0, 14, 14, STONE[3])
            a.box(x0 + 2, y0 + 2, 10, 10, STONE[4], edge=STONE[2])
    return a


def wawona_road_bridge():
    a = Art(106, 144)
    for x0 in (0, 86):
        a.rect(x0 + 14, 14, 4, 116, (20, 40, 46, 110))
        a.rect(x0, 0, 14, 144, INK)
        a.rect(x0 + 1, 1, 12, 142, STONE[3])
        a.v_(x0 + 1, 1, 142, STONE[5])
        a.v_(x0 + 2, 1, 142, STONE[4])
        a.rect(x0 + 10, 1, 3, 142, STONE[2])
        for k, y in enumerate(range(14, 130, 16)):
            a.h_(x0 + 1, y, 12, STONE[0])
            a.h_(x0 + 1, y + 1, 12, STONE[5])
            if h2(k, x0) > 0.5:
                a.rect(x0 + 5, y + 6, 3, 2, STONE[2])
        for y0 in (0, 130):
            a.box(x0, y0, 14, 14, STONE[3])
            a.box(x0 + 2, y0 + 2, 10, 10, STONE[4], edge=STONE[2])
    return a


# --------------------------------------------------------- covered bridge
def covered_bridge():
    """The far side of the Wawona covered bridge, looking in under its roof:
    shake roof, then timber posts, cross braces and windows onto the river."""
    a = Art(224, 116)
    a.rect(0, 0, 224, 44, INK)
    for row, y in enumerate(range(2, 42, 7)):
        x = -int(h2(row, 0) * 8)
        col = 0
        while x < 224:
            w = 6 + int(h2(row, col + 1) * 6)
            t = 1 + int(h2(col, row, 5) * 3)
            a.rect(x, y, w - 1, 7, OLDWOOD[t])
            a.h_(x, y + 6, w - 1, OLDWOOD[0])
            a.h_(x, y + 5, w - 1, OLDWOOD[min(t + 1, 4)])
            a.v_(x + 2, y + 1, 3, OLDWOOD[t - 1])
            x += w
            col += 1
    a.h_(0, 1, 224, OLDWOOD[4])
    for i in range(16):                                   # moss on the shakes
        x, y = int(h2(i, 40) * 214), 5 + int(h2(i, 41) * 32)
        a.rrect(x, y, 5 + i % 7, 3, 1, LEAF[2])
        a.h_(x + 1, y, 3, LEAF[3])
        a.h_(x + 1, y + 2, 4 + i % 5, LEAF[1])
    a.rect(0, 43, 224, 5, WOOD[3])
    a.h_(0, 43, 224, WOOD[4])
    a.h_(0, 47, 224, INK)
    a.rect(0, 48, 224, 60, WOOD[0])
    for x in range(0, 224, 7):                            # siding
        a.rect(x, 48, 6, 60, WOOD[1])
        a.v_(x + 1, 52, 50, rgb("5e3a28"))
    a.rect(0, 48, 224, 7, (30, 18, 24, 255))
    for x in range(19, 200, 42):                          # windows
        a.box(x, 60, 22, 18, GLASS[3], edge=INK)
        a.box(x + 1, 61, 20, 16, GLASS[3], edge=WOOD[3])
        a.rect(x + 2, 70, 18, 6, LEAF[1])
        for k in range(x + 2, x + 20, 4):
            a.poly([(k, 71), (k + 2, 65 + k % 3), (k + 4, 71)], LEAF[1])
        a.rect(x + 2, 74, 18, 2, WATER[2])
        a.h_(x, 78, 22, WOOD[4])
    for x in range(2, 224, 42):                           # posts and braces
        for x2 in (x + 9, x + 40):
            a.line([(x2, 80), (x + 25, 105)], INK, 4)
            a.line([(x2, 80), (x + 25, 105)], WOOD[3], 2)
        a.box(x, 48, 10, 60, WOOD[3])
        a.v_(x + 1, 49, 58, WOOD[4])
        a.v_(x + 7, 49, 58, WOOD[2])
        for y in (54, 100):
            a.rect(x + 3, y, 3, 3, INK)
    a.box(-1, 105, 226, 11, WOOD[3])
    a.h_(0, 106, 224, WOOD[4])
    a.rect(0, 111, 224, 3, WOOD[2])
    return a


def covered_bridge_front():
    a = Art(224, 24)
    a.rect(0, 2, 224, 22, INK)
    for x in range(0, 224, 8):
        a.rect(x, 5, 7, 16, WOOD[2])
        a.v_(x + 1, 6, 14, WOOD[3])
        a.px(x + 3, 9, WOOD[0])
    a.box(-1, 2, 226, 6, WOOD[3])
    a.h_(0, 3, 224, WOOD[4])
    a.h_(0, 8, 224, WOOD[0])
    a.h_(0, 21, 224, WOOD[1])
    for x in range(2, 224, 38):
        a.box(x, 0, 11, 24, WOOD[3])
        a.v_(x + 1, 1, 22, WOOD[4])
        a.v_(x + 8, 1, 22, WOOD[2])
    return a


# -------------------------------------------------------- Stoneman Bridge
def stoneman_back():
    """Granite over three arches, a gravel deck, and a lantern on each pier."""
    a = Art(640, 288)
    blocks(a, 0, 112, 640, 158, 7, course=17, length=36)
    a.rect(0, 112, 640, 3, STONE[1])
    for y in range(128, 152, 12):
        blocks(a, 0, y, 640, 12, 30 + y, course=12, length=30, tones=(2, 3))
    a.rect(0, 152, 640, 16, STONE[4])                     # string course
    a.h_(0, 152, 640, STONE[5])
    a.rect(0, 161, 640, 6, STONE[2])
    a.h_(0, 167, 640, STONE[0])
    for x in range(0, 640, 46):
        a.v_(x, 152, 15, STONE[1])
    for cx in (181, 321, 461):                            # the arches
        cy, r = 230, 62
        a.d.pieslice([cx - r, cy - r, cx + r, cy + r], 180, 360, fill=STONE[0])
        a.d.pieslice([cx - r + 2, cy - r + 2, cx + r - 2, cy + r - 2], 180, 360, fill=STONE[4])
        for k in range(1, 13):                            # voussoirs
            t = 180 + k * 180 / 13
            import math
            c, s = math.cos(math.radians(t)), math.sin(math.radians(t))
            a.line([(cx + 52 * c, cy + 52 * s), (cx + 61 * c, cy + 61 * s)], STONE[1])
        a.d.arc([cx - r + 3, cy - r + 3, cx + r - 3, cy + r - 3], 180, 280, fill=STONE[5])
        a.d.pieslice([cx - 53, cy - 53, cx + 53, cy + 53], 180, 360, fill=INK)
        a.d.pieslice([cx - 51, cy - 51, cx + 51, cy + 51], 180, 360, fill=STONE[0])
        a.d.pieslice([cx - 37, cy - 30, cx + 37, cy + 44], 180, 360, fill=WATER[4])
        a.d.pieslice([cx - 37, cy - 30, cx + 37, cy + 44], 205, 335, fill=LEAF[1])
        for k, dx in enumerate(range(-34, 30, 9)):          # pines on the far bank
            tall = 12 + int(h2(cx, k) * 12)
            a.poly([(cx + dx, cy - 9), (cx + dx + 4, cy - 9 - tall), (cx + dx + 8, cy - 9)], LEAF[k % 2])
        a.rect(cx - 36, cy - 12, 73, 13, WATER[3])
        for k in range(7):
            a.h_(cx - 30 + int(h2(k, cx + 3) * 46), cy - 11 + k, 10, WATER[4 if k % 2 else 2])
        a.rect(cx - 8, 154, 17, 18, INK)                  # keystone
        a.rect(cx - 7, 155, 15, 16, STONE[4])
        a.h_(cx - 7, 155, 15, STONE[5])
    a.rect(128, 230, 392, 48, WATER[1])                   # the river in front
    a.rect(128, 230, 392, 3, WATER[0])
    for i in range(330):
        x, y = 128 + int(h2(i, 50) * 374), 234 + int(h2(i, 51) * 43)
        a.h_(x, y, 6 + int(h2(i, 52) * 12), WATER[2 if i % 3 else 0])
    for cx in (181, 321, 461):
        for i in range(12):
            a.h_(cx - 24 + int(h2(i, cx) * 40), 238 + i * 3, 9, WATER[3])
    for x0 in (128, 248, 388, 500):                       # foam at the piers
        for i in range(34):
            x, y = x0 + int(h2(i, x0) * 34) - 6, 252 + int(h2(i, x0 + 1) * 24)
            if 128 <= x < 514:
                a.h_(x, y, 3 + i % 4, WATER[5 if i % 3 == 0 else 4])
    for x0, x1 in ((0, 128), (520, 640)):                 # banks
        for i in range(90):
            x = x0 + int(h2(i, x0 + 60) * (x1 - x0 - 8))
            y = 253 + int(h2(i, x0 + 61) * 17)
            a.rrect(x, y, 7, 4, 2, LEAF[1 if i % 3 else 2])
            a.h_(x + 2, y, 3, LEAF[3 if i % 3 == 0 else 2])
    for x0 in (8, 24, 36, 58, 76, 84, 556, 572, 588, 608, 624):   # hanging vines
        x = x0
        for j in range(14 + int(h2(x0, 9) * 36)):
            x = x0 + [0, 1, 2, 1, 0, -1, -1, 0][j // 2 % 8]
            a.px(x, 130 + j, LEAF[1])
            if j % 5 == 2:
                a.rect(x + (1 if j % 2 else -2), 129 + j, 2, 3, LEAF[2])
    # coping, deck, near coping
    a.rect(0, 80, 640, 32, rgb("c49a62"))
    for i in range(1300):
        x, y = int(h2(i, 70) * 638), 81 + int(h2(i, 71) * 30)
        a.h_(x, y, 1 + i % 2, rgb("a87c48" if i % 3 else "dcbc80"))
    a.rect(0, 80, 640, 5, rgb("8e6a46"))
    for y in (92, 104):
        a.h_(0, y, 640, rgb("b48a54"))
    for y0 in (64, 112):
        a.rect(0, y0, 640, 16, STONE[4])
        a.h_(0, y0, 640, STONE[0])
        a.h_(0, y0 + 1, 640, STONE[5])
        a.h_(0, y0 + 2, 640, STONE[5])
        a.rect(0, y0 + 11, 640, 4, STONE[2])
        a.h_(0, y0 + 15, 640, STONE[0])
        for x in range(12, 640, 28):
            a.v_(x, y0 + 1, 14, STONE[1])
    for x in (16, 600):                                   # piers and lanterns
        a.box(x, 20, 25, 62, STONE[3])
        blocks(a, x + 1, 21, 23, 60, x, course=10, length=14)
        a.box(x - 1, 18, 27, 7, STONE[4])
        a.box(x + 6, 4, 13, 15, LAMP)
        a.v_(x + 12, 5, 13, INK)
        a.box(x + 4, 2, 17, 4, rgb("2b2a35"))
        a.rect(x + 11, 0, 3, 3, INK)
    for x in (24, 592):
        a.box(x, 104, 24, 14, STONE[4], r=4)
    return a


def stoneman_front():
    a = Art(640, 176)
    a.im = stoneman_back().im.crop((0, 112, 640, 288))
    from PIL import ImageDraw
    a.d = ImageDraw.Draw(a.im)
    return a


# ---------------------------------------------------- rails, track, dock
def log_post(a, x, y, h, w=7):
    a.box(x, y, w, h, WOOD[2], r=2)
    a.v_(x + 1, y + 2, h - 4, WOOD[3])
    a.v_(x + w - 2, y + 2, h - 4, WOOD[1])
    a.h_(x + 1, y + 1, w - 2, WOOD[4])
    for k in range(y + 7, y + h - 3, 7):
        a.h_(x + 3, k, 2, WOOD[0])


def hitch(w: int, h: int, posts: int = 2, saddle: bool = False, rope: bool = False):
    a = Art(w, h)
    for i in range(posts):
        x = 3 + round(i * (w - 14) / (posts - 1))
        a.rrect(x - 2, h - 5, 12, 4, 2, SHADOW)
        log_post(a, x, 3, h - 5)
    a.box(1, 6, w - 2, 7, WOOD[3], r=3)
    a.h_(3, 7, w - 6, WOOD[4])
    a.h_(3, 11, w - 6, WOOD[1])
    for k in range(9, w - 9, 13):
        a.h_(k, 9, 4, WOOD[2])
    for i in range(posts):                                # lashings
        x = 3 + round(i * (w - 14) / (posts - 1))
        for dx in (1, 4):
            a.v_(x + dx, 6, 7, CANVAS_[1])
            a.v_(x + dx + 1, 6, 7, CANVAS_[3])
    if rope:
        for x0 in (w // 4, w * 5 // 8):                   # lead ropes left looped
            a.d.arc([x0, 8, x0 + 8, h - 8], 0, 360, fill=CANVAS_[2], width=2)
    if saddle:
        x = 14
        a.box(x + 2, 4, 20, 14, rgb("8a4a2c"), r=6)
        a.h_(x + 6, 6, 12, rgb("b06c3c"))
        a.box(x + 4, 15, 16, 7, rgb("a84438"), r=1)       # blanket
        a.h_(x + 5, 18, 14, CREAM[3])
        a.d.arc([x + 8, 20, x + 16, h - 3], 0, 180, fill=STEEL[3], width=2)
    return a


def track():
    a = Art(192, 24)
    a.rect(0, 2, 192, 20, rgb("8a7c70"))
    for i in range(520):
        x, y = int(h2(i, 80) * 190), 2 + int(h2(i, 81) * 19)
        a.rect(x, y, 2, 1 + i % 2, rgb(("6c6058", "a89a8a", "bcae9a")[i % 3]))
    for x in range(2, 192, 12):
        a.rect(x, 2, 7, 20, WOOD[0])
        a.rect(x + 1, 3, 5, 18, WOOD[1])
        a.v_(x + 1, 3, 18, WOOD[2])
    for y in (6, 16):
        a.rect(0, y, 192, 4, INK)
        a.h_(0, y, 192, STEEL[4])
        a.h_(0, y + 1, 192, STEEL[2])
        a.h_(0, y + 2, 192, STEEL[1])
        for x in range(5, 192, 12):
            a.px(x, y - 1, INK)
    return a


def freight_platform():
    a = Art(128, 52)
    for x in range(4, 122, 19):                           # piles
        log_post(a, x, 34, 16, 8)
    a.box(1, 24, 126, 14, WOOD[2])
    a.h_(2, 25, 124, WOOD[4])
    a.h_(2, 26, 124, WOOD[3])
    for x in range(12, 124, 11):
        a.v_(x, 25, 6, WOOD[0])
    a.h_(2, 31, 124, WOOD[0])
    a.h_(2, 33, 124, WOOD[1])
    a.box(10, 10, 24, 17, WOOD[3])                        # crate, sacks, barrel
    a.line([(12, 12), (31, 24)], WOOD[1], 2)
    a.d.rectangle([12, 12, 31, 24], outline=WOOD[1])
    a.box(32, 16, 18, 11, rgb("7a4f30"))
    a.h_(34, 18, 14, WOOD[4])
    for x, y in ((56, 16), (70, 16), (63, 10)):
        a.box(x, y, 15, 11, CANVAS_[3], r=5)
        a.h_(x + 4, y + 2, 7, CANVAS_[4])
        a.h_(x + 3, y + 8, 9, CANVAS_[2])
        a.v_(x + 7, y + 4, 4, CANVAS_[0])
    a.box(96, 7, 18, 20, WOOD[2], r=5)
    for y in (11, 21):
        a.h_(96, y, 18, STEEL[1])
        a.h_(97, y - 1, 16, STEEL[3])
    a.ellipse(98, 7, 14, 6, WOOD[3], INK)
    return a


PICTURES = {
    "tuolumne/footbridge": lambda: footbridge(160, 72, True, 1),
    "tuolumne/footbridge_72x88": lambda: footbridge(88, 72, True, 2),
    "tuolumne/footbridge_72x120": lambda: footbridge(120, 72, True, 3),
    "tuolumne/footbridge_72x248": lambda: footbridge(248, 72, True, 4),
    "tuolumne/glen_aulin_creek_bridge": lambda: footbridge(160, 48, False, 5),
    "tuolumne/glen_aulin_creek_bridge_72x48": lambda: footbridge(72, 48, False, 6),
    "lyell/footbridge_ew": lambda: footbridge(160, 48, False, 7),
    "lyell/footbridge_ew_64x48": lambda: footbridge(64, 48, False, 8),
    "tuolumne/road_bridge": lambda: road_bridge(160, 1),
    "tuolumne/road_bridge_92x216": lambda: road_bridge(216, 2),
    "wawona/road_bridge": wawona_road_bridge,
    "wawona/bridge_back": covered_bridge,
    "wawona/bridge_front": covered_bridge_front,
    "ahwahnee/stoneman_bridge_back": stoneman_back,
    "ahwahnee/stoneman_bridge_front": stoneman_front,
    "wawona/hitching_rail": lambda: hitch(68, 28),
    "may_lake/hitch_rail": lambda: hitch(112, 36, 3, saddle=True),
    "merced_lake/hitch_rail": lambda: hitch(112, 36, 3, rope=True),
    "vogelsang/hitch_rail": lambda: hitch(208, 48, 4, rope=True),
    "tuolumne/sunrise_hitch_rail": lambda: hitch(96, 40, 2, rope=True),
    "tuolumne/glen_aulin_hitch_rail": lambda: hitch(124, 36, 3, rope=True),
    "el_portal/track": track,
    "el_portal/freight_platform": freight_platform,
}


# ------------------------------------------------------------------- snow
SNOW = [rgb(c) for c in ("8ea2b6", "b0c0d2", "d0dce8", "e8eff5", "f8fbfd")]


def drift(a, x, y, w, h, seed=0):
    """Snow lying on a roof: a soft blanket with a bright ridge, a shaded lip
    and drips over the eave."""
    a.rrect(x, y, w, h, 4, SNOW[3])
    a.h_(x + 3, y, w - 6, SNOW[4])
    a.h_(x + 3, y + 1, w - 6, SNOW[4])
    a.rect(x + 1, y + h - 3, w - 2, 3, SNOW[2])
    a.h_(x + 2, y + h - 1, w - 4, SNOW[1])
    for k in range(x + 6, x + w - 9, 13):
        a.rrect(k + int(h2(k, seed) * 4), y + h - 2, 7, 4, 2, SNOW[2])
    for i in range(w * h // 90):
        sx, sy = x + 3 + int(h2(i, seed + 1) * (w - 12)), y + 4 + int(h2(i, seed + 2) * max(1, h - 10))
        a.h_(sx, sy, 5, SNOW[2])


def covered_bridge_snow():
    a = covered_bridge()
    drift(a, 0, 0, 224, 40, 3)
    return a


PICTURES["wawona/seasons/bridge_back_snow"] = covered_bridge_snow
