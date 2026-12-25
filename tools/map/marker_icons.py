#!/usr/bin/env python3
"""Draws the park map's place markers (assets/map/markers.png) as one set,
by the icon set's rules (tools/icons/icon_set.py): one closed rim in bark
2a1b14, light from the upper left in three tones of the kind's own ramp,
palette colours only, no part-clear pixels.

Every marker is the same round 11x11 badge, so the kinds read as one family
the way an open-world map's do: the badge's colour says what kind of place it
is and a cream glyph in it says the same again for anyone who can't tell the
colours apart. Cells are 12x12, one column per kind (KINDS order, the order
MapMarkers.KINDS uses), and two rows: the plain badge, then the same badge
with the gold check that means done (a climb you've sent, a vista surveyed).

    python3 tools/map/marker_icons.py              # writes assets/map/markers.png
    python3 tools/map/marker_icons.py --preview x  # an 8x sheet to look at
"""
from __future__ import annotations

import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "art32"))
import palette as P  # noqa: E402

OUT = os.path.join(ROOT, "assets", "map", "markers.png")
CELL = 12
SIZE = 11


def hexrgb(h: str) -> tuple[int, int, int, int]:
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


R = {name: [hexrgb(h) for h in steps] for name, steps in P.RAMPS.items()}
RIM = hexrgb("2a1b14")
CREAM = R["accent"][3]
GOLD = R["oak"][3]
GOLD_DARK = R["oak"][1]

# kind -> (shade, middle, light) palette names and the glyph colour: the
# shade on the lower right, the light on the upper left.
KINDS = [
    ("giver", ("amber0", "amber1", "amber2"), CREAM),       # someone with a new quest: "!"
    ("home", ("oak0", "oak1", "oak2"), CREAM),              # your cabin
    ("camp", ("pine1", "pine2", "pine3"), CREAM),           # campgrounds and High Sierra Camps
    ("trailhead", ("bark1", "bark2", "bark3"), CREAM),      # a trailhead you can set out from
    ("parking", ("night0", "night1", "merced1"), CREAM),    # a car park you can drive to
    ("shuttle", ("pine2", "meadow0", "meadow1"), CREAM),    # a Valley shuttle stop
    ("climb", ("granite1", "granite2", "granite3"), CREAM), # a route's start
    ("vista", ("merced1", "merced2", "merced3"), CREAM),    # a high lookout
    ("shop", ("night1", "accent0", "accent0"), CREAM),      # a counter that trades
    ("blaze", ("bark0", "bark1", "bark2"), CREAM),          # an old blaze on a tree: "T"
    ("bikes", ("merced0", "merced1", "merced2"), CREAM),    # a Bike Share hub
]

# 7x7 glyphs, "#" = glyph colour, "x" = the badge's shade (for a cut line).
GLYPHS = {
    "giver": [
        "...#...",
        "..###..",
        "..###..",
        "...#...",
        "...#...",
        ".......",
        "...#...",
    ],
    "home": [
        "...#...",
        "..###..",
        ".#####.",
        "#######",
        ".##x##.",
        ".##x##.",
        ".#####.",
    ],
    "camp": [
        "...#...",
        "...#...",
        "..###..",
        "..#x#..",
        ".##x##.",
        ".#xxx#.",
        "#######",
    ],
    "trailhead": [
        "..#....",
        "######.",
        "#######",
        "######.",
        "..#....",
        "..#....",
        ".###...",
    ],
    "parking": [
        ".####..",
        ".##.##.",
        ".##.##.",
        ".####..",
        ".##....",
        ".##....",
        ".##....",
    ],
    "shuttle": [
        ".#####.",
        "#x#x#x#",
        "#x#x#x#",
        "#######",
        "#x###x#",
        "#######",
        ".#...#.",
    ],
    "climb": [
        "..###..",
        ".##.##.",
        ".#...#.",
        ".#.....",
        ".#..##.",
        ".##.##.",
        "..###..",
    ],
    "vista": [
        ".##.##.",
        "#xx#xx#",
        "#xx#xx#",
        "##.#.##",
        "##...##",
        "##...##",
        ".#...#.",
    ],
    "shop": [
        "..###..",
        "..#.#..",
        ".#####.",
        ".#xxx#.",
        ".#xxx#.",
        ".#xxx#.",
        ".#####.",
    ],
    "blaze": [
        ".......",
        "#######",
        "#######",
        "..###..",
        "..###..",
        "..###..",
        "..###..",
    ],
    "bikes": [
        "....##.",
        ".##..#.",
        "..####.",
        "..#.##.",
        "###.###",
        "#x#.#x#",
        "###.###",
    ],
}

# The badge: 11x11 with its corners rounded off.
SHAPE = [
    "...#####...",
    "..#######..",
    ".#########.",
    "###########",
    "###########",
    "###########",
    "###########",
    "###########",
    ".#########.",
    "..#######..",
    "...#####...",
]

CHECK = [
    "....#",
    "...##",
    "#.##.",
    "###..",
    ".#...",
]


def inside(x: int, y: int) -> bool:
    return 0 <= x < SIZE and 0 <= y < SIZE and SHAPE[y][x] == "#"


def named(name: str):
    return R[name[:-1]][int(name[-1])]


def badge(kind: str, tones, glyph_colour, done: bool) -> Image.Image:
    shade, mid, light = (named(t) for t in tones)
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    px = img.load()
    for y in range(SIZE):
        for x in range(SIZE):
            if not inside(x, y):
                continue
            edge = any(not inside(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            if edge:
                px[x, y] = RIM
                continue
            colour = mid
            # light on the upper left inner edge, shade on the lower right
            if not inside(x - 2, y) or not inside(x, y - 2):
                colour = light
            if not inside(x + 2, y) or not inside(x, y + 2):
                colour = shade
            px[x, y] = colour
    for gy, row in enumerate(GLYPHS[kind]):
        for gx, ch in enumerate(row):
            if ch == "#":
                px[2 + gx, 2 + gy] = glyph_colour
            elif ch == "x":
                px[2 + gx, 2 + gy] = shade
    if done:
        # a gold check on a bark chip, at the lower right, over the rim
        ox, oy = 6, 6
        for cy, row in enumerate(CHECK):
            for cx, ch in enumerate(row):
                if ch == "#":
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)):
                        x, y = ox + cx + dx, oy + cy + dy
                        if 0 <= x < CELL and 0 <= y < CELL and px[x, y] != GOLD:
                            px[x, y] = RIM
        for cy, row in enumerate(CHECK):
            for cx, ch in enumerate(row):
                if ch == "#":
                    px[ox + cx, oy + cy] = GOLD
    return img


def sheet() -> Image.Image:
    out = Image.new("RGBA", (CELL * len(KINDS), CELL * 2), (0, 0, 0, 0))
    for i, (kind, tones, glyph) in enumerate(KINDS):
        out.paste(badge(kind, tones, glyph, False), (i * CELL, 0))
        out.paste(badge(kind, tones, glyph, True), (i * CELL, CELL))
    return out


def main() -> None:
    img = sheet()
    if "--preview" in sys.argv:
        path = sys.argv[sys.argv.index("--preview") + 1]
        bg = Image.new("RGBA", img.size, hexrgb("d6bd88"))
        bg.alpha_composite(img)
        bg.resize((img.width * 8, img.height * 8), Image.NEAREST).save(path)
        print("wrote", path)
        return
    img.save(OUT)
    print("wrote", OUT, img.size)


if __name__ == "__main__":
    main()
