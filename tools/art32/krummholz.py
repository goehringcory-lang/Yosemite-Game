#!/usr/bin/env python3
"""Repaints the krummholz mats (wind-pruned dwarf conifers at the treeline).

The old pictures were three flat greens in a smooth heap, which read as dark
triangles on the pale granite of Gaylor Lakes, Tioga and Vogelsang. These keep
each picture's size and bottom edge but build the heap out of overlapping
lobes with a ragged needled edge, tufts of needles lit from the upper left, a
dark root shadow and a few bleached dead twigs (the bleached twigs the old art
had are kept where they still lie on the mat).

    python3 tools/art32/krummholz.py          # writes sprites for vogelsang + lyell
"""
import random
from PIL import Image

DARK = (18, 41, 29, 255)
MID = (29, 63, 43, 255)
LIGHT = (44, 92, 55, 255)
HI = (67, 127, 69, 255)
SHADE = (11, 27, 21, 255)
WARM = (70, 58, 36, 255)
CREAM = {(189, 184, 174, 255), (147, 145, 143, 255), (228, 221, 204, 255)}
DIRS = ("vogelsang", "lyell")


def paint(src: Image.Image, seed: int) -> Image.Image:
    rng = random.Random(seed)
    w, h = src.size
    px = src.load()
    # keep the old silhouette's lowest row and the bleached twigs
    cream = [(x, y) for y in range(h) for x in range(w) if px[x, y] in CREAM]
    rows = [y for y in range(h) for x in range(w) if px[x, y][3] and px[x, y] not in CREAM]
    top, bottom = min(rows), max(rows)
    cols = [x for y in range(h) for x in range(w) if px[x, y][3] and px[x, y] not in CREAM]
    left, right = min(cols), max(cols)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    o = out.load()
    span = right - left
    height = bottom - top
    # lobes: overlapping domes along the base, taller toward the middle
    lobes = []
    n = max(4, span // 17)
    for i in range(n):
        cx = left + span * (i + 0.5) / n + rng.uniform(-3, 3)
        mid = 1.0 - abs((cx - (left + right) / 2) / (span / 2)) ** 1.5 * 0.7
        ry = height * mid * rng.uniform(0.75, 1.2)
        rx = span / n * rng.uniform(0.9, 1.5)
        lobes.append((cx, bottom + 1, rx, ry))
    cover = {}
    wobble = {}
    walk = 0.0
    for x in range(left, right + 1):
        walk = max(-3.0, min(3.0, walk + rng.uniform(-1.2, 1.2)))
        wobble[x] = walk
    for y in range(top, bottom + 1):
        for x in range(left, right + 1):
            best = None
            for cx, cy, rx, ry in lobes:
                d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
                if d <= 1.0 and (best is None or d < best):
                    best = d
            u = abs((x - (left + right) / 2) / (span / 2))
            reach = height * (1.0 - u ** 3.0) + 1 + wobble[x]
            if best is not None and bottom - y <= reach:
                cover[(x, y)] = best
    # ragged needled edge: nibble some outline pixels, sprout a few
    for (x, y), d in list(cover.items()):
        if d > 0.8 and rng.random() < 0.35:
            del cover[(x, y)]
    for (x, y), d in list(cover.items()):
        if d > 0.55 and rng.random() < 0.2:
            cover.setdefault((x, y - 1), d + 0.1)
    for (x, y), d in cover.items():
        # lit from the upper left: lower d near the top-left of its lobe reads lighter
        lit = 1.0 - d
        light = lit * 0.9 + ((left + right) / 2 - x) / span * 0.35 + (bottom - y) / max(height, 1) * 0.35
        if light > 1.2:
            c = HI
        elif light > 0.85:
            c = LIGHT
        elif light > 0.4:
            c = MID
        else:
            c = DARK
        o[x, y] = c
    # needle tufts: short strokes pointing up and out
    for _ in range(span * height // 26):
        x = rng.randint(left + 2, right - 2)
        y = rng.randint(top + 1, bottom - 2)
        if (x, y) not in cover:
            continue
        k = rng.choice((HI, LIGHT, LIGHT, MID, DARK))
        for dx, dy in ((0, 0), (-1, 1), (1, 1)) if rng.random() < 0.5 else ((0, 0), (1, 1), (-1, 1), (0, 1)):
            if (x + dx, y + dy) in cover and rng.random() < 0.9:
                o[x + dx, y + dy] = k
    # root shadow along the bottom rows and a few dead brown twigs
    for (x, y) in cover:
        if y >= bottom - 1:
            o[x, y] = SHADE if rng.random() < 0.5 else DARK
    for _ in range(max(2, span // 28)):
        x = rng.randint(left + 3, right - 3)
        for y in range(bottom, min(bottom + 1, h)):
            if (x, y) in cover:
                o[x, y] = WARM
    for x, y in cream:
        if (x, y) in cover:
            o[x, y] = px[x, y]
    return out


def main() -> None:
    for i in range(3):
        base = Image.open(f"assets/sprites/vogelsang/krummholz_{i}.png").convert("RGBA")
        new = paint(base, 40 + i)
        for d in DIRS:
            new.save(f"assets/sprites/{d}/krummholz_{i}.png")


if __name__ == "__main__":
    main()
