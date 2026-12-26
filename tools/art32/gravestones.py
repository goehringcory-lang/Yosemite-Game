#!/usr/bin/env python3
"""Paints the gravestones the Register's people leave (Memorials), in the
colors of the Yosemite Cemetery's headstones: assets/sprites/buildings/
gravestone_0.png (a round-topped slab with a dome cut in it), _1 (a peaked
one with a pine) and _2 (rough granite with a flower). Then run the import.
Usage: python3 tools/art32/gravestones.py
"""
import random
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "assets/sprites/buildings"
W, H = 34, 44
INK, MID, LIGHT, HI = (42, 28, 38), (153, 149, 143), (187, 180, 166), (220, 212, 190)
SHADE, DARK, CUT = (118, 115, 122), (84, 82, 92), (84, 82, 92)
LEAF, LEAF_MID, LEAF_DARK = (75, 154, 72), (47, 117, 66), (29, 80, 54)
BASE = 39  # the row the stone meets the ground

EMBLEMS = [
    ["....#####...", "...#.....#..", "..#......#..", ".#.......#..", "##########.#"],  # the dome
    [".....#.....", "....###....", "...#####...", "....###....", "...#####...", "..#######..", ".....#.....", ".....#....."],  # a pine
    [".##.##.", "###.###", ".##.##.", "###.###", ".##.##.", "...#...", "...#.##", ".#.###.", ".###..."],  # a flower
]


def half_width(kind: int, y: int) -> float:
    """Half the slab's width at row y (0 at its top)."""
    if kind == 0:  # a round top
        r = 12.5
        return r if y >= r else (r * r - (r - y) ** 2) ** 0.5
    if kind == 1:  # a peak, with shoulders
        return min(12.5, 2.0 + y * 1.35)
    rough = [5, 6.5, 9, 9.5, 11.5, 11.5, 12.5]  # split granite
    return rough[y] if y < len(rough) else 13


def paint(kind: int) -> Image.Image:
    rng = random.Random(kind + 7)
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    top = 3
    cx = W / 2 - 1
    solid = set()
    for y in range(top, BASE):
        half = half_width(kind, y - top)
        for x in range(W):
            if abs(x + 0.5 - cx) <= half:
                solid.add((x, y))
    # the slab's right side, turned away from the light
    side = {(x + d, y) for x, y in solid for d in (1, 2, 3)} - solid
    for x, y in side:
        px[x, y] = (*(DARK if (x + 1, y) in side or (x + 1, y) in solid else (53, 52, 63)), 255)
    for x, y in solid:
        c = MID
        if (x - 2, y) not in solid or (x, y - 2) not in solid:
            c = LIGHT
        elif (x + 2, y) not in solid or y > BASE - 5:
            c = SHADE
        px[x, y] = (*c, 255)
    # light on the shoulder, and grain
    for x, y in solid:
        if 5 <= x <= 12 and top + 5 <= y <= top + 11 and (x + y) % 9 < 3 and px[x, y][:3] == MID:
            px[x, y] = (*(HI if x < 9 else LIGHT), 255)
    for _ in range(16):
        x, y = rng.choice(sorted(solid))
        if px[x, y][:3] == MID:
            px[x, y] = (*rng.choice([LIGHT, SHADE]), 255)
    # what's cut in it: an emblem, then lines of lettering
    art = EMBLEMS[kind]
    y0, x0 = top + 8, round(cx - len(art[0]) / 2)
    for r, row in enumerate(art):
        for i, ch in enumerate(row):
            if ch == "#":
                px[x0 + i, y0 + r] = (*CUT, 255)
                if (x0 + i, y0 + r + 1) in solid and (r + 1 >= len(art) or i >= len(art[r + 1]) or art[r + 1][i] != "#"):
                    px[x0 + i, y0 + r + 1] = (*LIGHT, 255)
    for r, w in enumerate((15, 11, 7)):
        y = top + 20 + r * 4
        for x in range(round(cx - w / 2), round(cx + w / 2)):
            if (x + r) % 5 != 4:
                px[x, y] = (*CUT, 255)
                px[x, y + 1] = (*LIGHT, 255)
    # moss up one side
    for y in range(BASE - 12, BASE):
        for d in range(rng.randint(0, 1 + (y - BASE + 12) // 4)):
            x = max(p for p, q in solid if q == y) - d
            px[x, y] = (*rng.choice([LEAF, LEAF_MID]), 255)
    # the outline, then grass at the foot
    filled = {(x, y) for x in range(W) for y in range(H) if px[x, y][3]}
    for x, y in list(filled):
        for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = (x + a, y + b)
            if q not in filled and 0 <= q[0] < W and 0 <= q[1] < H:
                px[q] = (*INK, 255)
    blades = {}
    for x in range(1, W - 1):
        tall = rng.choice([2, 3, 3, 4, 5, 6])
        for y in range(BASE + 2 - tall, BASE + 3):
            blades[x, y] = LEAF if y < BASE else rng.choice([LEAF, LEAF_MID, LEAF_DARK])
    for x, y in blades:
        for a, b in ((1, 0), (-1, 0), (0, 1)):
            q = (x + a, y + b)
            if q not in blades and 0 <= q[0] < W and 0 <= q[1] < H and not px[q][3]:
                px[q] = (*INK, 255)
    for (x, y), c in blades.items():
        px[x, y] = (*c, 255)
    return im


if __name__ == "__main__":
    for kind in range(3):
        paint(kind).save(OUT / f"gravestone_{kind}.png")
