#!/usr/bin/env python3
"""Paints the sealed gap in the talus (assets/sprites/cave/cave_mouth_sealed.png)
from the open one (cave_mouth.png): the dark gap between the two fallen blocks
is stacked shut with talus stones, a thin dark crack left at the top where the
cold air comes out. GuardianGap shows it until Clark sends you in.

    python3 tools/hubs/paint_cave_seal.py
"""
import random
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "assets/sprites/cave/cave_mouth.png"
OUT = ROOT / "assets/sprites/cave/cave_mouth_sealed.png"

GAP = (21, 20, 28)        # the dark of the gap
CHINK = (31, 30, 38)      # shadow between stacked stones
EDGE = (43, 42, 48)       # a stone's outline
SHADE = (71, 70, 77)
BASE = (106, 106, 112)
LIGHT = (147, 145, 143)
SHINE = (189, 184, 174)
MOSS = (92, 143, 60)
# The top rows of the gap stay dark: the crack the cold air breathes out of.
CRACK_ROWS = 7


def main() -> None:
    im = Image.open(SRC).convert("RGBA")
    w, h = im.size
    px = im.load()
    gap = {(x, y) for y in range(h) for x in range(w)
           if px[x, y][3] > 0 and px[x, y][:3] == GAP}
    top = min(y for _, y in gap)
    rng = random.Random(7)
    # Rows of stones, bigger at the bottom, packed so they overlap a little.
    stones = []
    y = h + 3
    row = 0
    while y > top + CRACK_ROWS + 3:
        size_h = 10 if row == 0 else (8 if row < 3 else 6)
        xs = [x for x, yy in gap if yy == min(h - 1, max(top, y - size_h // 2))]
        if xs:
            left, right = min(xs), max(xs)
            x = left - 2 + (row % 2) * 3
            while x < right + 2:
                size_w = rng.randint(size_h + 1, size_h + 5)
                stones.append((x + size_w / 2, y - size_h / 2, size_w / 2, size_h / 2))
                x += size_w - 1
        y -= size_h - 1
        row += 1
    # Draw back to front: higher stones first, so lower ones sit over them.
    for cx, cy, rx, ry in sorted(stones, key=lambda s: s[1]):
        for (x, yy) in gap:
            if yy < top + CRACK_ROWS:
                continue
            dx = (x + 0.5 - cx) / rx
            dy = (yy + 0.5 - cy) / ry
            d = dx * dx + dy * dy
            if d > 1.0:
                continue
            if d > 0.72:
                color = EDGE
            elif dx + dy < -0.75:
                color = SHINE if dx + dy < -1.05 else LIGHT
            elif dx + dy > 0.55:
                color = SHADE
            else:
                color = BASE
            px[x, yy] = (*color, 255)
    # Chinks left between stones read as shadow, not open dark.
    for (x, yy) in gap:
        if yy >= top + CRACK_ROWS + 2 and px[x, yy][:3] == GAP:
            px[x, yy] = (*CHINK, 255)
    # A little moss on a couple of the bottom stones: they've been there a while.
    for (x, yy) in [(34, h - 6), (35, h - 6), (46, h - 9), (47, h - 9), (47, h - 8)]:
        if (x, yy) in gap and px[x, yy][:3] in (BASE, LIGHT):
            px[x, yy] = (*MOSS, 255)
    im.save(OUT)
    print("wrote", OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
