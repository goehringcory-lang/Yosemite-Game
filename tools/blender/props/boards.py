"""Name signs, notice boards and map boards. The boards are modelled; the
letters are painted on after, pixel by pixel, so they stay sharp."""
from __future__ import annotations

import math

from kit import BOX, prop
from studio import *  # noqa: F403
from signs import lines, paper, text, width  # the shared pixel letters

W, G = "white4", "gold4"


def board(x, z, w, h, y=0, ramp="darkwood", gain=1.0, frame="wood"):
    """Routed planks in a lighter frame, bolted at the corners. The planks
    keep quiet so the letters read."""
    n = max(2, round((h - 5) / 10))
    ph = (h - 5) / n
    m = Mat(ramp, SURFACE.get(ramp, "paint"), gain=gain * .92, scale=.7)
    box(x + 2, y + 1.8, z + 2, w - 4, 1.4, h - 4, Mat("darkwood", "matte", gain=.35), 0)
    for k in range(n):
        box(x + 2.4, y + .8, z + 2.5 + k * ph + .4, w - 4.8, 1.4, ph - .8, m, .4)
    for zz in (z, z + h - 3):
        plank(x, y, zz, w, 3, 3, frame, .7)
    for xx in (x, x + w - 3):
        box(xx, y + .1, z + 2.6, 3, 3, h - 5.2, frame + ":z", .5)
    for xx in (x + 5, x + w - 5):
        for zz in (z + 5.4, z + h - 5.4):
            lathe(xx, y + .5, [(1, zz - 1), (1, zz + 1)], "iron", 8)


def stones(x, z, w, h, y=0, d=8, row=8.5):
    """Coursed granite: each block its own size and its own face."""
    r = max(1, round(h / row))
    q = h / r
    box(x + .5, y + 1, z, w - 1, d - 1, h - .5, Mat("stone", gain=.3), 0)
    for j in range(r):
        a = x
        k = 0
        while a < x + w - .5:
            L = min(9 + rnd(j, k, x) * 9, x + w - a)
            if x + w - a - L < 5:
                L = x + w - a
            o = rnd(j, k, 8) * 1.4
            box(a + .3, y + o * .6, z + j * q + .3, L - .7, d, q - .7, Mat("stone", gain=.86 + .3 * rnd(j, k, 3)), 1.1)
            a += L
            k += 1


def rows(words, w, mid, gap=13):
    after(lambda cv: lines(cv, words, w // 2, mid, gap))


def posted(w, h, words, bh, rocks=False, ramp="darkwood", gain=1.0, gap=13):
    """A board on two peeled posts."""
    top = h - 3
    for x in (w / 6, w - w / 6):
        post(x, 5, 0, 3.9, h - 3.4)
        if rocks:
            for i, dx in enumerate((-8, 7, -1)):
                rock((x + dx * min(1, w / 96), 5 + (i == 2) * -2, 4.2), (6, 4.6, 4.6), "stone", i + int(x), flat=-.5)
    board(0, top - bh, w, bh, 0, ramp, gain)
    rows(words, w, int(h - top + bh / 2), gap)


@prop("ahwahnee/entrance_sign", fit=False)
def ahwahnee(w, h):
    for i, x in enumerate((14, w / 2, w - 14)):
        rock((x, 7, 7), (15.5, 8, 11), "stone", i + 2, .2)
    bh = h - 17
    board(7, h - bh - 1.5, w - 14, bh)
    after(lambda cv: [cv.rect(x, 6, 3, 2, ("red3", "teal4", "gold4")[i % 3]) for i, x in enumerate(range(15, w - 15, 11))])
    rows([("THE", G, 1), ("AHWAHNEE", W, 1)], w, bh // 2 + 4, 12)


@prop("buildings/camp4_sar_sign", fit=False)
def sar(w, h):
    posted(w, h, [("SAR", W, 1), ("RESCUE", G, 2), ("SITE", G, 1)], h - 18)


@prop("buildings/camp4_sign", fit=False)
def camp4(w, h):
    posted(w, h, [("CAMP 4", W, 2), ("WALK-IN", G, 1)], h - 22, rocks=True)


@prop("buildings/wahhoga_sign", fit=False)
def wahhoga(w, h):
    posted(w, h, [("WAHHOGA", W, 1)], h - 18, rocks=True)


@prop("curry/entrance_sign", fit=False)
def curry(w, h):
    bh = h * 54 // 100
    posted(w, h, [("CAMP CURRY", W, 2), ("EST 1899", G, 2)], bh, ramp="green", gain=.8)
    for x in (w / 6, w - w / 6):
        box(x - 7, -1, 0, 14, 12, 5, "stone", .9)
    for x in (w / 4, w - w / 4):
        rod((x, 1, h - bh - 6), (x, 1, h - bh - 2), .5, Mat("iron", thin=1.7), sides=5)
        box(x - 3.4, -1.4, h - bh - 13, 6.8, 5, 7, Mat("iron", "metal"), .6)
        box(x - 2, -1.9, h - bh - 12, 4, 1, 4.6, Mat("glow", light=.6), 0)


@prop("curry/trail_post_closed", fit=False)
def closed(w, h):
    post(w / 2, 4, 0, 3.7, h - 10)
    box(0, 0, h - 26, w, 2, 25, Mat("red", gain=1.1), 1)
    box(2.2, -.4, h - 23.6, w - 4.4, 1, 20.4, Mat("red", gain=.88), .4)
    after(lambda cv: text(cv, "CLOSED", w // 2, 9, W, bold=True))


@prop("el_portal/park_sign", fit=False)
def park(w, h):
    for x in (0, w - 22):
        stones(x, 0, 22, h - 5, 3, 9)
        box(x - .3, 2, h - 5.6, 22.6, 11, 1.6, "stone", .6)
    board(18, 8, w - 36, h - 14, 0)
    rows([("YOSEMITE", W, 2), ("NATIONAL PARK", W, 1)], w, 4 + (h - 14) // 2 + 2, 11)


@prop("tuolumne/entrance_sign", fit=False)
def tuolumne(w, h):
    stones(1, 0, w - 2, 18, 2, 9)
    board(0, 15, w, h - 17)
    rows([("TUOLUMNE MEADOWS", W, 1), ("ELEV 8600 FT", G, 1)], w, (h - 16) // 2 + 1, 14)


@prop("tuolumne/sunrise_camp_sign", fit=False)
def sunrise(w, h):
    stones(7, 0, w - 14, 11, 2, 9)
    for x in (12, w - 12):
        post(x, 6, 8, 3.9, 14, top=False)
    board(0, 17, w, h - 19)
    rows([("SUNRISE", W, 1), ("HIGH SIERRA CAMP", W, 1), ("ELEV 9400", G, 1)], w, (h - 18) // 2 + 1)


@prop("tuolumne/glen_aulin_camp_sign", fit=False, words=[("GLEN AULIN", W, 2), ("HIGH SIERRA CAMP", G, 1)])
@prop("may_lake/camp_sign", fit=False, words=[("MAY LAKE", W, 2), ("H.S.C. 9270", G, 1)])
@prop("vogelsang/camp_sign", fit=False, words=[("VOGELSANG", W, 2), ("HIGH SIERRA CAMP", G, 1)])
@prop("lyell/boundary_sign", fit=False, words=[("DONOHUE PASS 11056", W, 1), ("YOSEMITE NATL PARK", G, 1), ("ANSEL ADAMS WILD.", G, 1)])
def named(w, h, words):
    posted(w, h, words, h - 14)


@prop("sign_raid/vogelsang_board", fit=False)
def raid_board(w, h):
    board(0, 0, w, h - 1.5)
    rows([("VOGELSANG", W, 1), ("HIGH SIERRA CAMP", G, 1)], w, h // 2 + 1, 12)


@prop("sign_raid/vogelsang_posts")
def raid_posts(w, h):
    for x in (3.4, w - 3.4):
        post(x, 4, 0, 3.3, h - 3, "darkwood:z")
        lathe(x, .5, [(1, h - 12), (1, h - 10)], "steel", 8)


@prop("tuolumne/sunrise_meadow_sign", fit=False)
def meadow(w, h):
    post(w / 2, 5, 0, 3.8, h - 8)
    board(0, h - 24, w, 22.5)
    after(lambda cv: text(cv, "CAMP", w // 2, 8, W, bold=True))


@prop("may_lake/water_sign", fit=False)
def water(w, h):
    post(w / 2, 5, 0, 3.8, h - 8)
    board(0, h - 36, w, 34.5)
    after(lambda cv: (text(cv, "NO SWIM", w // 2, 8, W, bold=True), text(cv, "WATER", w // 2, 20, W, bold=True)))


def steel_plate(x, z, w, h, y=0):
    """The park's trail sign: a rusted steel plate (TrailSignArt's colours)."""
    box(x, y, z, w, 1.6, h, Mat("rust", "rusty", gain=.72, scale=.9), .7)


@prop("sunrise_lakes/saddle_sign", fit=False)
def saddle(w, h):
    al = BOX["old"][BOX["y"]:BOX["y"] + BOX["h"], BOX["x"]:BOX["x"] + BOX["w"], 3] > 0
    px = int((al.sum(axis=0) > h * .6).argmax())
    box(px, 2, 0, 5, 3, h - 3, Mat("rust", "rusty", gain=.5), .7)
    for i, (words, edge, way) in enumerate(((("SUNRISE LAKES TR", "SUNRISE HSC 2.5"), px - 1, 1), (("CLOUDS REST 2.4", "TENAYA LAKE 2.6"), px + 6, -1))):
        pw = max(width(t) for t in words) + 8
        x = edge if way > 0 else edge - pw
        top = i * (h // 3)
        steel_plate(x, h - top - 22.6, pw, 22)
        def cut(cv, words=words, x=x, pw=pw, top=top):
            for j, t in enumerate(words):
                text(cv, t, x + pw // 2, top + 3 + j * 10, (234, 223, 196, 255), shadow=(46, 23, 15, 255))
        after(cut)


# ---------------------------------------------------------------- notice boards
def shakes(x, y, z, w, d, rise, ramp="oldwood", moss=True):
    """A little split-shake roof, eave toward you."""
    n = int(w / 5)
    for j in range(3):
        t0, t1 = j / 3, (j + 1) / 3 + .1
        for k in range(n + 1):
            a = x + (k - (j % 2) * .5) * w / n
            b = min(a + w / n - .5, x + w)
            a = max(a, x)
            if b - a < 1:
                continue
            o = rnd(j, k) * 1.2
            v = [(a, y + d * t0 - o, z + rise * t0 + .8), (b, y + d * t0 - o, z + rise * t0 + .8), (b, y + d * t1, z + rise * t1), (a, y + d * t1, z + rise * t1)]
            v += [(p, q, r + 1.3) for p, q, r in v]
            import studio  # noqa: PLC0415
            studio._object(v, [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7), (3, 2, 1, 0)],
                           Mat("leaf", "bark", axis="y", gain=.6) if moss and rnd(j, k, 7) > .93 else ramp + ":y")


@prop("buildings/camp4_board", fit=False, title="CAMP 4")
@prop("buildings/trailhead_board", fit=False, title="TRAILS")
def notice_board(w, h, title):
    """A roofed notice board crowded with pinned paper."""
    for x in (12, w - 12):
        post(x, 6, 0, 3.9, h - 12, "darkwood:z", False)
    foot = 19
    box(5, 3, foot, w - 10, 2, h - foot - 28, Mat("oldwood", "earth", gain=.95), 0)
    for z in (foot - 1, h - 31):
        plank(3, 0, z, w - 6, 4, 4, "wood")
    for x in (3, w - 7):
        box(x, 0, foot, 4, 4, h - foot - 28, "wood:z", .6)
    plank(5, -.4, h - 28, w - 10, 3, 18, Mat("darkwood").ramp)
    shakes(0, -3, h - 11, w, 13, 3.4)
    after(lambda cv: text(cv, title, w // 2, 16, W, bold=True))
    bw = (w - 18) // 3
    spots = [(0, 0, 4, "white", "red"), (1, 3, -4, "white", "blue"), (2, 0, -10, "gold", "red"),
             (0, 28, -10, "white", "green"), (1, 24, -2, "canvas", "gold"), (2, 18, 2, "white", "blue")]

    def pin(cv):
        for col, dy, dh, tint, p in spots:
            ph = min(24 + dh, h - 23 - (31 + dy))
            if ph >= 9:
                paper(cv, 9 + col * bw, 31 + dy, bw - 3, ph, tint, p)
    after(pin)


@prop("info_sign", fit=False)
def info(w, h):
    for x in (5, w - 5):
        box(x - 1.8, 3, 0, 3.6, 3, h - 5, "darkwood:z", .4)
    z = 7
    box(1, 1, z, w - 2, 2.4, h - z - 5, "wood", .7)
    box(3.4, .6, z + 2.4, w - 6.8, 1, h - z - 10.4, Mat("darkwood", gain=.7), 0)
    side([(-2.5, h - 7), (8, h - 5.5), (8, h - 4), (-2.5, h - 4.6)], -.4, w + .8, "green", .4)

    def art(cv):
        b = h - z - 3
        cv.rect(5, 9, 8, b - 9, "white4")
        cv.hl(7, 11, 4, "red3")
        for y in range(14, b - 1, 3):
            cv.hl(6, y, 6, "iron2")
        cv.rect(15, 9, w - 20, b - 12, "blue4")
        cv.poly([(15, b - 4), (19, 11), (22, b - 6), (w - 8, 13), (w - 6, b - 4)], "green3")
        cv.hl(15, b - 1, w - 22, "iron2")
    after(art)


@prop("map_kiosk", fit=False)
def map_kiosk(w, h):
    for x in (4, w - 4):
        box(x - 1.8, 4, 0, 3.6, 3, h - 12, "darkwood:z", .4)
    z = 11
    box(0, 1, z, w, 3, h - z - 8, "wood", .8)
    for s in (0, 1):
        q = [(0, h - 9), (w / 2, h - 2.5), (w / 2, h - .5), (0, h - 7)]
        plate([(w - x if s else x, zz) for x, zz in q], -2, 9, "oldwood", .3)

    def chart(cv):
        t, b = 10, h - z - 3
        cv.rect(3, t, w - 6, b - t, "canvas4")
        cv.poly([(3, t), (12, t), (3, t + 9)], "leaf4")
        cv.poly([(w - 4, b - 1), (w - 4, t + 5), (w - 13, b - 1)], "leaf4")
        pts = [(4, 17), (9, 15), (13, 18), (17, 13), (w - 5, 14)]
        for p, q in zip(pts, pts[1:]):
            cv.line(*p, *q, "blue3")
        for i in range(5):
            cv.px(6 + i * 4, 23 - i, "red3")
        cv.rect(w - 10, 17, 3, 3, "red3")
    after(chart)


@prop("trailhead", fit=False)
def trailhead(w, h):
    post(w / 2, 5, 0, 3, h - 3)
    for i, (top, d) in enumerate(((3, 1), (17, -1))):
        q = [(0, 0), (w - 7, 0), (w - .5, 5), (w - 7, 10), (0, 10)]
        plate([((x if d > 0 else w - x), h - top - 11 + z) for x, z in q], 0, 2, "wood", .7)
    def dots(cv):
        for top, d in ((3, 1), (17, -1)):
            for x in range(6, w - 9, 5):
                cv.rect(x if d > 0 else x + 3, top + 5, 3, 2, "white4")
    after(dots)
