"""Name signs, notice boards and map boards, lettered at one cell per pixel."""
from __future__ import annotations

from draw import noise, rgba
from paint import prop

# 5 wide, 7 tall
_F = {
    "A": "01110 10001 10001 11111 10001 10001 10001", "B": "11110 10001 10001 11110 10001 10001 11110",
    "C": "01110 10001 10000 10000 10000 10001 01110", "D": "11110 10001 10001 10001 10001 10001 11110",
    "E": "11111 10000 10000 11110 10000 10000 11111", "F": "11111 10000 10000 11110 10000 10000 10000",
    "G": "01110 10001 10000 10111 10001 10001 01111", "H": "10001 10001 10001 11111 10001 10001 10001",
    "I": "111 010 010 010 010 010 111", "J": "00111 00010 00010 00010 00010 10010 01100",
    "K": "10001 10010 10100 11000 10100 10010 10001", "L": "10000 10000 10000 10000 10000 10000 11111",
    "M": "10001 11011 10101 10101 10001 10001 10001", "N": "10001 11001 11001 10101 10011 10011 10001",
    "O": "01110 10001 10001 10001 10001 10001 01110", "P": "11110 10001 10001 11110 10000 10000 10000",
    "Q": "01110 10001 10001 10001 10101 10010 01101", "R": "11110 10001 10001 11110 10100 10010 10001",
    "S": "01111 10000 10000 01110 00001 00001 11110", "T": "11111 00100 00100 00100 00100 00100 00100",
    "U": "10001 10001 10001 10001 10001 10001 01110", "V": "10001 10001 10001 10001 10001 01010 00100",
    "W": "10001 10001 10001 10101 10101 11011 10001", "X": "10001 10001 01010 00100 01010 10001 10001",
    "Y": "10001 10001 01010 00100 00100 00100 00100", "Z": "11111 00001 00010 00100 01000 10000 11111",
    "0": "01110 10001 10011 10101 11001 10001 01110", "1": "00100 01100 00100 00100 00100 00100 01110",
    "2": "01110 10001 00001 00010 00100 01000 11111", "3": "11110 00001 00001 01110 00001 00001 11110",
    "4": "00010 00110 01010 10010 11111 00010 00010", "5": "11111 10000 11110 00001 00001 10001 01110",
    "6": "00110 01000 10000 11110 10001 10001 01110", "7": "11111 00001 00010 00100 01000 01000 01000",
    "8": "01110 10001 10001 01110 10001 10001 01110", "9": "01110 10001 10001 01111 00001 00010 01100",
    ".": "0 0 0 0 0 0 1", "-": "000 000 000 111 000 000 000", "'": "1 1 0 0 0 0 0", "&": "01100 10010 10100 01000 10101 10010 01101",
    " ": "00 00 00 00 00 00 00",
}
FONT = {k: v.split() for k, v in _F.items()}


def width(s: str, bold: bool = False) -> int:
    return sum(len(FONT[c][0]) + (1 if bold else 0) + 1 for c in s) - 1


def text(cv, s: str, cx: int, y: int, col: str, bold: bool = False, shadow: str | None = "ink", scale: int = 1) -> None:
    """`s` centred on cx. Bold thickens each upright by one pixel. `scale`
    makes big headline letters, drawn with a bevel so they stay crisp."""
    x = cx - width(s, bold) * scale // 2
    marks = []
    for ch in s:
        g = FONT[ch]
        for j, row in enumerate(g):
            for i, bit in enumerate(row):
                if bit == "1":
                    marks.append((x + i * scale, y + j * scale))
                    if bold:
                        marks.append((x + (i + 1) * scale, y + j * scale))
        x += (len(g[0]) + (1 if bold else 0) + 1) * scale
    cells = set()
    for mx, my in marks:
        for dy in range(scale):
            for dx in range(scale):
                cells.add((mx + dx, my + dy))
    if shadow:
        for mx, my in cells:
            if (mx, my + 1) not in cells:
                cv.px(mx, my + 1, shadow)
    for mx, my in cells:
        cv.px(mx, my, col)


def board(cv, x, y, w, h, ramp="darkwood", base=2, frame="wood"):
    """A routed wooden sign board: planks in a lighter frame."""
    cv.box(x, y, w, h, frame, 3)
    cv.rect(x + 3, y + 3, w - 6, h - 6, rgba(ramp, base))
    cv.hl(x + 3, y + 3, w - 6, rgba(ramp, base - 1))
    cv.vl(x + 3, y + 3, h - 6, rgba(ramp, base - 1))
    cv.hl(x + 3, y + h - 3, w - 6, rgba(frame, 4))
    for yy in range(y + 11, y + h - 5, 11):
        cv.hl(x + 4, yy, w - 8, rgba(ramp, base - 1))
        cv.hl(x + 4, yy + 1, w - 8, rgba(ramp, base + 1))
    for i in range(w * h // 90):                        # grain
        sx = x + 5 + int(noise(i, 1, cv.seed) * (w - 16))
        sy = y + 5 + int(noise(i, 2, cv.seed) * (h - 10))
        cv.hl(sx, sy, 2 + i % 5, rgba(ramp, base - 1 if i % 3 else base + 1))
    for bx in (x + 5, x + w - 7):
        cv.rect(bx, y + 5, 2, 2, "iron3")
        cv.rect(bx, y + h - 7, 2, 2, "iron3")


def lines(cv, rows, cx, cy, gap=13):
    """Rows of (text, colour, scale) centred on cy."""
    heights = [7 * s for _, _, s in rows]
    spare = gap - 7
    total = sum(heights) + spare * (len(rows) - 1)
    y = cy - total // 2
    for (t, col, s), hh in zip(rows, heights):
        text(cv, t, cx, y, col, bold=True, scale=s)
        y += hh + spare


def stone_base(cv, x, y, w, h):
    cv.rect(x, y, w, h, "ink")
    row_h = 9
    for row, yy in enumerate(range(y + 1, y + h - 1, row_h)):
        xx = x + 1 - (row % 2) * 6
        while xx < x + w - 1:
            bw = 11 + int(noise(xx, row, cv.seed) * 9)
            a, b = max(xx, x + 1), min(xx + bw, x + w - 1)
            rh = min(row_h, y + h - 1 - yy)
            if b - a > 2:
                cv.box(a, yy, b - a, rh, "stone", 3 if noise(a, yy, 5) < 0.55 else 2, edge=False)
                cv.vl(b - 1, yy, rh, "stone0")
                cv.hl(a, yy + rh - 1, b - a, "stone0")
            xx += bw


def posted(cv, x0, y0, w, h, rows, bh=None, posts=True, rocks=False, ramp="darkwood", lamps=False):
    """A board on two posts."""
    bh = bh or h - 16
    if posts:
        for px in (x0 + w // 6 - 5, x0 + w - w // 6 - 5):
            cv.pole(px, y0, 10, h, "wood")
            if rocks:
                for i, dx in enumerate((-3, 7, 14)):
                    cv.stone(px + dx, y0 + h - 5 - (i == 1) * 2, 6, 4, "stone", 3, i + px)
    board(cv, x0, y0 + 4, w, bh, ramp)
    lines(cv, rows, x0 + w // 2, y0 + 4 + bh // 2)
    if lamps:
        for lx in (x0 + w // 4, x0 + w - w // 4):
            cv.vl(lx, y0 + bh + 4, 3, "iron2")
            cv.box(lx - 4, y0 + bh + 7, 9, 9, "iron", 2)
            cv.rect(lx - 2, y0 + bh + 9, 5, 5, "glow3")
            cv.px(lx, y0 + bh + 11, "glow5")


W, G = "white4", "gold4"


@prop("ahwahnee/entrance_sign")
def ahwahnee(cv, x0, y0, w, h):
    for i, cx in enumerate((x0 + 14, x0 + w // 2, x0 + w - 15)):
        cv.stone(cx, y0 + h - 11, 17, 11, "stone", 3, i)
    board(cv, x0 + 8, y0, w - 16, h - 16, "darkwood")
    for i, xx in enumerate(range(x0 + 16, x0 + w - 16, 11)):
        cv.rect(xx, y0 + 6, 3, 2, ("red3", "teal4", "gold4")[i % 3])
    lines(cv, [("THE", G, 1), ("AHWAHNEE", W, 1)], x0 + w // 2, y0 + (h - 16) // 2 + 3, 12)


@prop("buildings/camp4_sar_sign")
def sar_sign(cv, x0, y0, w, h):
    posted(cv, x0, y0, w, h, [("SAR", W, 1), ("RESCUE", G, 2), ("SITE", G, 1)], bh=h - 18)


@prop("buildings/camp4_sign")
def camp4_sign(cv, x0, y0, w, h):
    posted(cv, x0, y0, w, h - 1, [("CAMP 4", W, 2), ("WALK-IN", G, 1)], bh=h - 22, rocks=True)


@prop("buildings/wahhoga_sign")
def wahhoga_sign(cv, x0, y0, w, h):
    posted(cv, x0, y0, w, h - 1, [("WAHHOGA", W, 1)], bh=h - 18, rocks=True)


@prop("curry/entrance_sign")
def curry_sign(cv, x0, y0, w, h):
    posted(cv, x0, y0, w, h, [("CAMP CURRY", W, 2), ("EST 1899", G, 2)], bh=h * 54 // 100, ramp="green", lamps=True)
    for px in (x0 + w // 6 - 8, x0 + w - w // 6 - 8):
        cv.box(px, y0 + h - 8, 16, 8, "stone", 3)


@prop("curry/trail_post_closed")
def closed(cv, x0, y0, w, h):
    cv.pole(x0 + w // 2 - 5, y0 + 16, 10, h - 16, "wood", cap=False)
    cv.box(x0, y0, w, 26, "red", 2)
    cv.rect(x0 + 3, y0 + 3, w - 6, 20, "red3")
    text(cv, "CLOSED", x0 + w // 2, y0 + 9, W, bold=True)


@prop("el_portal/park_sign")
def park_sign(cv, x0, y0, w, h):
    for px in (x0, x0 + w - 24):
        stone_base(cv, px, y0, 24, h)
    board(cv, x0 + 20, y0 + 4, w - 40, h - 14, "darkwood")
    lines(cv, [("YOSEMITE", W, 2), ("NATIONAL PARK", W, 1)], x0 + w // 2, y0 + 4 + (h - 14) // 2, 11)


@prop("tuolumne/entrance_sign")
def tuolumne_sign(cv, x0, y0, w, h):
    stone_base(cv, x0 + 2, y0 + h - 18, w - 4, 18)
    board(cv, x0, y0, w, h - 16, "darkwood")
    lines(cv, [("TUOLUMNE MEADOWS", W, 1), ("ELEV 8600 FT", G, 1)], x0 + w // 2, y0 + (h - 16) // 2, 14)


@prop("tuolumne/sunrise_camp_sign")
def sunrise_sign(cv, x0, y0, w, h):
    stone_base(cv, x0 + 8, y0 + h - 12, w - 16, 12)
    for px in (x0 + 8, x0 + w - 18):
        cv.pole(px, y0 + h - 24, 10, 14, "wood", cap=False)
    board(cv, x0, y0, w, h - 18, "darkwood")
    lines(cv, [("SUNRISE", W, 1), ("HIGH SIERRA CAMP", W, 1), ("ELEV 9400", G, 1)], x0 + w // 2,
          y0 + (h - 18) // 2, 13)


@prop("tuolumne/glen_aulin_camp_sign")
def glen_aulin_sign(cv, x0, y0, w, h):
    posted(cv, x0, y0, w, h, [("GLEN AULIN", W, 2), ("HIGH SIERRA CAMP", G, 1)], bh=h - 14)


@prop("may_lake/camp_sign")
def may_lake_sign(cv, x0, y0, w, h):
    posted(cv, x0, y0, w, h, [("MAY LAKE", W, 2), ("H.S.C. 9270", G, 1)], bh=h - 14)


@prop("vogelsang/camp_sign")
def vogelsang_sign(cv, x0, y0, w, h):
    posted(cv, x0, y0, w, h, [("VOGELSANG", W, 2), ("HIGH SIERRA CAMP", G, 1)], bh=h - 14)


@prop("sign_raid/vogelsang_board")
def vogelsang_board(cv, x0, y0, w, h):
    board(cv, x0, y0, w, h, "darkwood")
    lines(cv, [("VOGELSANG", W, 1), ("HIGH SIERRA CAMP", G, 1)], x0 + w // 2, y0 + h // 2 + 1, 12)


@prop("sign_raid/vogelsang_posts")
def vogelsang_posts(cv, x0, y0, w, h):
    for px in (x0, x0 + w - 8):
        cv.pole(px, y0, 8, h, "darkwood")
        cv.rect(px + 2, y0 + 8, 2, 2, "iron4")


@prop("lyell/boundary_sign")
def boundary(cv, x0, y0, w, h):
    posted(cv, x0, y0, w, h, [("DONOHUE PASS 11056", W, 1), ("YOSEMITE NATL PARK", G, 1), ("ANSEL ADAMS WILD.", G, 1)],
           bh=h - 14)


@prop("tuolumne/sunrise_meadow_sign", words="CAMP")
def small_post_sign(cv, x0, y0, w, h, words):
    cv.pole(x0 + w // 2 - 5, y0 + 16, 10, h - 16, "wood", cap=False)
    board(cv, x0, y0, w, 24, "darkwood")
    text(cv, words, x0 + w // 2, y0 + 8, W, bold=True)


def paper(cv, x, y, w, h, tint="white", pin="red"):
    cv.rect(x + 1, y + 1, w, h, "darkwood1")
    cv.box(x, y, w, h, tint, 4)
    for i, yy in enumerate(range(y + 5, y + h - 2, 3)):
        cv.hl(x + 2, yy, w - 4 - int(noise(x, i, 3) * 5), "iron3" if i else "iron1")
    cv.rect(x + w // 2 - 1, y + 1, 3, 3, rgba(pin, 3))
    cv.px(x + w // 2 - 1, y + 1, rgba(pin, 5))


@prop("buildings/camp4_board", title="CAMP 4")
@prop("buildings/trailhead_board", title="TRAILS")
def notice_board(cv, x0, y0, w, h, title):
    """A roofed notice board crowded with pinned paper."""
    for px in (x0 + 8, x0 + w - 16):
        cv.pole(px, y0 + 14, 9, h - 14, "darkwood", cap=False)
    cv.box(x0 + 6, y0 + 10, w - 12, 18, "darkwood", 2)
    cv.box(x0 + 4, y0 + 26, w - 8, h - 46, "wood", 2)
    cv.rect(x0 + 8, y0 + 30, w - 16, h - 54, "oldwood3")
    for i in range(90):
        cv.px(x0 + 9 + int(noise(i, 1, cv.seed) * (w - 19)), y0 + 31 + int(noise(i, 2, cv.seed) * (h - 57)),
              "oldwood2" if i % 2 else "oldwood4")
    for i in range(w):                                  # shake roof
        cv.vl(x0 + i, y0 + 1, 10, "ink")
    for x in range(x0 + 1, x0 + w - 1):
        k = (x - x0) % 7
        cv.vl(x, y0 + 2, 8, rgba("oldwood", 1 if k == 0 else 4 if k == 1 else 3 if k < 5 else 2))
        cv.px(x, y0 + 2, "oldwood5")
        if k in (2, 3):
            cv.px(x, y0 + 8, "leaf2")
    cv.hl(x0 + 1, y0 + 9, w - 2, "oldwood1")
    text(cv, title, x0 + w // 2, y0 + 15, W, bold=True)
    bw = (w - 20) // 3
    spots = [(0, 0, 4, "white", "red"), (1, 3, -4, "white", "blue"), (2, 0, -10, "gold", "red"),
             (0, 28, -10, "white", "green"), (1, 24, -2, "canvas", "gold"), (2, 18, 2, "white", "blue")]
    for col, dy, dh, tint, pin in spots:
        ph = min(24 + dh, y0 + h - 25 - (y0 + 32 + dy))
        if ph >= 9:
            paper(cv, x0 + 10 + col * bw, y0 + 32 + dy, bw - 3, ph, tint, pin)


@prop("info_sign")
def info_sign(cv, x0, y0, w, h):
    for px in (x0 + 3, x0 + w - 8):
        cv.pole(px, y0 + 6, 5, h - 6, "darkwood", cap=False)
    cv.box(x0, y0, w, 7, "green", 2)
    cv.hl(x0 + 2, y0 + 2, w - 4, "green4")
    cv.box(x0 + 1, y0 + 6, w - 2, h - 13, "wood", 3)
    cv.rect(x0 + 4, y0 + 9, w - 8, h - 19, "darkwood2")
    cv.rect(x0 + 6, y0 + 10, 9, h - 22, "white4")
    cv.hl(x0 + 8, y0 + 12, 5, "red3")
    for yy in range(y0 + 15, y0 + h - 13, 3):
        cv.hl(x0 + 7, yy, 7, "iron2")
    cv.rect(x0 + 17, y0 + 10, w - 23, 8, "blue4")
    cv.poly([(x0 + 17, y0 + 17), (x0 + 21, y0 + 12), (x0 + w - 7, y0 + 17)], "green3")


@prop("map_kiosk")
def map_kiosk(cv, x0, y0, w, h):
    for px in (x0 + 2, x0 + w - 7):
        cv.pole(px, y0 + 10, 5, h - 10, "darkwood", cap=False)
    cv.poly([(x0, y0 + 9), (x0 + w // 2, y0), (x0 + w - 1, y0 + 9)], "ink")
    cv.poly([(x0 + 3, y0 + 8), (x0 + w // 2, y0 + 2), (x0 + w - 4, y0 + 8)], "oldwood3")
    cv.line(x0 + 3, y0 + 7, x0 + w // 2, y0 + 1, "oldwood5")
    cv.box(x0, y0 + 8, w, h - 20, "wood", 3)
    mh = h - 26
    cv.rect(x0 + 3, y0 + 11, w - 6, mh, "canvas4")
    cv.poly([(x0 + 3, y0 + 11), (x0 + 12, y0 + 11), (x0 + 3, y0 + 20)], "leaf4")
    cv.poly([(x0 + w - 4, y0 + 11 + mh - 1), (x0 + w - 4, y0 + 15), (x0 + w - 13, y0 + 11 + mh - 1)], "leaf4")
    pts = [(4, 18), (9, 16), (13, 19), (17, 14), (22, 16), (w - 5, 13)]
    for a, b in zip(pts, pts[1:]):
        cv.line(x0 + a[0], y0 + a[1], x0 + min(b[0], w - 5), y0 + b[1], "blue3")
    for i in range(5):
        cv.px(x0 + 6 + i * 4, y0 + 24 - i, "red3")
    cv.rect(x0 + w - 11, y0 + 18, 3, 3, "red3")


@prop("trailhead")
def trailhead_marker(cv, x0, y0, w, h):
    cx = x0 + w // 2
    cv.pole(cx - 4, y0 + 2, 8, h - 2, "wood")
    for i, (dy, d) in enumerate(((4, 1), (18, -1))):
        a, b = x0 + (2 if d > 0 else 0), x0 + w - (0 if d > 0 else 2) - 1
        tip = b if d > 0 else a
        body = [(a if d > 0 else a + 6, y0 + dy), (b - 6 if d > 0 else b, y0 + dy),
                (tip, y0 + dy + 5) if d > 0 else (b, y0 + dy + 10),
                (b - 6 if d > 0 else a + 6, y0 + dy + 10), (a, y0 + dy + 10) if d > 0 else (tip, y0 + dy + 5)]
        cv.poly([(x, y - 1) for x, y in body], "ink")
        cv.poly([(x, y + 1) for x, y in body], "ink")
        cv.poly(body, "wood3")
        cv.hl(a + 6, y0 + dy + 1, b - a - 12, "wood5")
        for xx in range(a + 7, b - 8, 5):
            cv.rect(xx, y0 + dy + 4, 3, 2, "white4")
