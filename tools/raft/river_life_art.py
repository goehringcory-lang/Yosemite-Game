#!/usr/bin/env python3
"""Paints what goes by on the Merced for the raft trips and isn't in the game's
wildlife sheet yet: a hen merganser (from the drake that is there, in her own
grey with a rusty head), her ducklings, and a straw hat gone downriver.

  python3 tools/raft/river_life_art.py           # assets/sprites/raft/river_life.png
  python3 tools/raft/river_life_art.py look.png  # and a big copy to check

Cells are 48x32 with the waterline on row 30, facing right (RiverCompany.LIFE):
row 0 the hen (0 and 1 swimming, 2 to 5 a wingbeat), row 1 a duckling (0 and 1
swimming, 2 and 3 pattering), row 2 the hat (0 and 1 bobbing, 2 out of the
water), row 3 the dead branch a kingfisher fishes from, row 4 what people have
lost in the river (RiverGlint.IDS).
"""
from __future__ import annotations

import colorsys
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SHEET = os.path.join(ROOT, "assets", "sprites", "wildlife.png")
OUT = os.path.join(ROOT, "assets", "sprites", "raft", "river_life.png")
CW, CH = 48, 32
DRAKE = 45  # WildlifeSheet.ROWS

INK = (42, 28, 38, 255)
RUST = [(74, 36, 30), (122, 62, 40), (166, 92, 54), (200, 128, 78)]
SLATE = [(62, 68, 80), (98, 106, 118), (134, 142, 150), (172, 178, 182)]
PALE = [(150, 154, 158), (190, 192, 190), (220, 220, 212), (240, 238, 228)]


def tone(ramp, light, lo, hi):
    t = 0.0 if hi <= lo else (light - lo) / (hi - lo)
    return ramp[min(int(t * len(ramp)), len(ramp) - 1)] + (255,)


def hen(cell: Image.Image) -> Image.Image:
    a = np.asarray(cell).copy()
    out = a.copy()
    kinds = {}
    for y, x in zip(*np.nonzero(a[..., 3] > 0)):
        r, g, b = (int(v) for v in a[y, x, :3])
        h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
        if s > 0.25 and 0.3 < h < 0.52:
            kinds[y, x] = ("head", l)
        elif s > 0.45 and (h < 0.08 or h > 0.95) and l > 0.3:
            continue  # the bill
        elif l > 0.6:
            kinds[y, x] = ("side", l)
        elif 0.1 < l <= 0.6 and (r, g, b) != INK[:3]:
            kinds[y, x] = ("back", l)
    for kind, ramp in (("head", RUST), ("side", PALE), ("back", SLATE)):
        lights = [l for k, l in kinds.values() if k == kind]
        if not lights:
            continue
        lo, hi = min(lights), max(lights) + 1e-6
        for (y, x), (k, l) in kinds.items():
            if k == kind:
                out[y, x] = tone(ramp, l, lo, hi)
    return Image.fromarray(out)


def pixels(rows, colours) -> Image.Image:
    im = Image.new("RGBA", (len(rows[0]), len(rows)), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != ".":
                im.putpixel((x, y), colours[ch])
    return im


DUCK = {"k": INK, "h": (166, 92, 54, 255), "H": (122, 62, 40, 255), "c": (246, 230, 184, 255), "b": (120, 96, 78, 255),
        "B": (86, 66, 58, 255), "l": (164, 138, 108, 255), "o": (214, 130, 70, 255), "w": (240, 238, 228, 255)}
DUCKLING = [
    [
        "......kkk.",
        ".....kHhhk",
        ".....kHkcko",
        ".kk..khcck.",
        "kbbkkkllk..",
        "kBbbbblck..",
        ".kBBbbck...",
        "..kkkkk....",
    ],
    [
        "...........",
        "......kkk..",
        ".....kHhhk.",
        ".kk..kHkcko",
        "kbbkkkhcck.",
        "kBbbbbllk..",
        ".kBBbbck...",
        "..kkkkk....",
    ],
    [
        "......kkk..",
        ".....kHhhk.",
        "..k..kHkcko",
        ".kbk.khcck.",
        "kbBbkkllk..",
        ".kbbbblck..",
        "w.kkkkkk.w.",
        ".ww.w.ww...",
    ],
]
STRAW = {"k": INK, "s": (236, 210, 142, 255), "S": (206, 170, 98, 255), "d": (160, 120, 66, 255), "l": (250, 234, 184, 255),
         "r": (200, 80, 58, 255), "R": (150, 52, 46, 255), "w": (226, 244, 240, 255)}
HAT = [
    "........kkkkkk........",
    ".......kllsssSk.......",
    "......klssssssSk......",
    "......klssssssSk......",
    "......krrrrrrrRk......",
    "..kkkkkrrrrrrrRkkkkk..",
    ".kllllssddddddsssssSk.",
    "kllssssssssssssssSSSdk",
    ".kdSSssssssssssSSSddk.",
    "..kkkkddddddddddkkkk..",
    "......kkkkkkkkkk......",
]


# what people lose out of rafts, in RiverGlint.IDS's order
THINGS = {"k": INK, "r": (200, 80, 58, 255), "R": (150, 52, 46, 255), "p": (232, 124, 88, 255),
          "t": (206, 170, 118, 255), "T": (160, 122, 80, 255), "l": (236, 208, 158, 255),
          "y": (224, 176, 64, 255), "Y": (168, 120, 36, 255), "z": (244, 214, 112, 255),
          "o": (184, 122, 62, 255), "O": (222, 160, 90, 255),
          "s": (190, 196, 200, 255), "S": (134, 142, 150, 255), "L": (238, 242, 240, 255),
          "b": (58, 92, 122, 255), "B": (40, 60, 84, 255), "c": (128, 178, 198, 255),
          "d": (112, 74, 48, 255), "D": (78, 50, 38, 255), "g": (226, 180, 84, 255), "G": (166, 118, 50, 255),
          "w": (246, 240, 222, 255), "W": (206, 198, 182, 255), "m": (72, 134, 128, 255), "M": (46, 98, 98, 255), "n": (112, 176, 162, 255)}
LOST = [
    [  # a sandal
        "......kkkkkkkkk.....",
        "...kkkllllllttTkk...",
        "..klllkpprkttttttTk.",
        ".klltkprtrRkttttttTk",
        ".kltkprttttrRktttttk",
        ".kltkrtttttkrRkttTTk",
        "..kttktttttttkttTTk.",
        "...kkTTTTTTTTTTkkk..",
        ".....kkkkkkkkkk.....",
    ],
    [  # one of Wade's paddles
        "........................kkkkkkk..",
        "kkkk..................kkzzzzyyYk.",
        "kOOkkkkkkkkkkkkkkkkkkkkzzyyyyyyYk",
        "kooOOOoOOOoOOOoOOOoOOOyyyyyyyyyYk",
        "kookkkkkkkkkkkkkkkkkkkkyyyyyyyYYk",
        "kkkk..................kkyyyyYYYk.",
        "........................kkkkkkk..",
    ],
    [  # a spoon, bent
        ".kkkk............",
        "kLLssk...........",
        "kLsssSk..........",
        "ksssSSk..........",
        ".kSSSSkk.........",
        "..kkkksSk........",
        "......kLSk.......",
        ".......kLSk......",
        "........kLSkkkkk.",
        ".........kLssssSk",
        "..........kSSSSSk",
        "...........kkkkk.",
    ],
    [  # sunglasses, one lens in
        "k..................k",
        "kk................kk",
        "kkkkkkkkk..kkkkkkkkk",
        ".kbcbbbkkkkk......k.",
        ".kcbbbbkk.kk......k.",
        ".kbbbbBk...k......k.",
        "..kbBBk.....k....k..",
        "...kkk.......kkkk...",
    ],
    [  # a wristwatch
        "....kkkkkk....",
        "....kddDDk....",
        "....kdDDDk....",
        "...kkkkkkkk...",
        "..kggggggGGk..",
        ".kggwwwwwwGGk.",
        ".kgwwwkwwwwGkk",
        ".kgwwwkwwwwGgk",
        ".kgwwwkkkwwGkk",
        ".kggwwwwwwGGk.",
        "..kgGGGGGGGk..",
        "...kkkkkkkk...",
        "....kddDDk....",
        "....kdDDDk....",
        "....kkkkkk....",
    ],
    [  # a mitten
        "......kkkkkk...",
        ".....knnmmmMk..",
        "..kkkknmmmmMMk.",
        ".knnmknmmmmmMk.",
        ".knmmknmmmmmMk.",
        ".kmmmmmmmmmmMk.",
        "..kmmmmmmmmmMk.",
        "...kmmmmmmmMMk.",
        "....kmMMMMMMk..",
        "....kwWwWwWWk..",
        "....kwWwWwWWk..",
        "....kkkkkkkkk..",
    ],
]


WOOD = [(70, 50, 48), (112, 88, 80), (150, 128, 114), (188, 170, 150), (216, 204, 184)]


def branch() -> Image.Image:
    """Bare gray wood leaning out from the bank, its top at (15, 8)."""
    im = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
    wood = {}
    limbs = [((25.0, 31.0), (15.0, 8.0), 2.2, 0.9), ((20.6, 21.0), (27.0, 13.5), 1.2, 0.5), ((18.0, 15.0), (10.5, 13.0), 1.0, 0.5),
             ((23.4, 27.0), (16.5, 24.0), 1.0, 0.5)]
    for (x0, y0), (x1, y1), r0, r1 in limbs:
        n = 60
        length = max(((x1 - x0) ** 2 + (y1 - y0) ** 2) ** 0.5, 1.0)
        nx, ny = -(y1 - y0) / length, (x1 - x0) / length
        if nx > 0:
            nx, ny = -nx, -ny
        for i in range(n + 1):
            t = i / n
            bend = np.sin(t * np.pi) * 1.2
            cx, cy, r = x0 + (x1 - x0) * t + bend, y0 + (y1 - y0) * t, r0 + (r1 - r0) * t
            for k in range(-10, 11):
                off = k / 10 * r
                px, py = int(round(cx + nx * off)), int(round(cy + ny * off))
                light = 0.5 + 0.5 * (off / max(r, 0.01))  # lit from the upper left
                grain = 0.12 if (px * 3 + py * 5) % 7 == 0 else 0.0
                wood[px, py] = max(wood.get((px, py), 0.0), light - grain)
    for (px, py), light in wood.items():
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = (px + dx, py + dy)
            if q not in wood and 0 <= q[0] < CW and 0 <= q[1] < CH:
                im.putpixel(q, INK)
    for (px, py), light in wood.items():
        if 0 <= px < CW and 0 <= py < CH:
            im.putpixel((px, py), WOOD[min(int(max(light, 0.0) * len(WOOD)), len(WOOD) - 1)] + (255,))
    return im


def main():
    sheet = Image.open(SHEET).convert("RGBA")
    out = Image.new("RGBA", (CW * 6, CH * 5), (0, 0, 0, 0))
    for i, frame in enumerate((0, 6, 8, 9, 10, 11)):
        if i == 1:  # the second swimming frame sits a pixel lower in front
            cell = hen(sheet.crop((0, DRAKE * CH, CW, (DRAKE + 1) * CH)))
            head = cell.crop((30, 0, CW, CH))
            cell.paste((0, 0, 0, 0), (30, 0, CW, CH))
            cell.alpha_composite(head, (30, 1))
        else:
            cell = hen(sheet.crop((frame * CW, DRAKE * CH, (frame + 1) * CW, (DRAKE + 1) * CH)))
        out.alpha_composite(cell, (i * CW, 0))
    for i, rows in enumerate(DUCKLING):
        rows = [r.ljust(11, ".") for r in rows]
        im = pixels(rows, DUCK)
        out.alpha_composite(im, (i * CW + 18, CH + 31 - im.height))
        if i == 2:
            flip = [r for r in rows[:6]] + ["..wkkkkkkw.", "w..ww.w..w."]
            im = pixels(flip, DUCK)
            out.alpha_composite(im, (3 * CW + 18, CH + 31 - im.height))
    hat = pixels(HAT, STRAW)
    for i in range(2):
        cell = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
        cell.alpha_composite(hat, (13, 31 - 9 + i))
        cell.paste((0, 0, 0, 0), (0, 31, CW, CH))
        for x in range(11 + i, 38 - i):  # where the water laps the brim
            if (x + i) % 5 < 3:
                cell.putpixel((x, 30), STRAW["w"])
        out.alpha_composite(cell, (i * CW, CH * 2))
    out.alpha_composite(hat, (CW * 2 + 13, CH * 2 + 20))
    out.alpha_composite(branch(), (0, CH * 3))
    for i, rows in enumerate(LOST):
        im = pixels([r.ljust(max(map(len, rows)), ".") for r in rows], THINGS)
        out.alpha_composite(im, (i * CW + (CW - im.width) // 2, CH * 4 + 30 - im.height))
    out.save(OUT)
    if len(sys.argv) > 1:
        look = Image.new("RGBA", out.size, (52, 124, 132, 255))
        look.alpha_composite(out)
        look.resize((look.width * 5, look.height * 5), Image.NEAREST).save(sys.argv[1])


if __name__ == "__main__":
    main()
