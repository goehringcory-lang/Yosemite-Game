#!/usr/bin/env python3
"""Paints the Guardian's cave (assets/sprites/cave/cave_room.png) natively at
32px in the clean style of docs/LOOK_TEST.md: rounded talus blocks in flat
planes, lit from the upper left, round a floor of trodden sand with no speckle
in it, and daylight from the gap in front and down the chimney at the back.

The layout is cave_art.gd's (the walls' depth, the gap, where the light
falls), so the scene's tiles, the mirror and the finale's crowd all still fit.
Run after tools/hubs/build_guardian_cave.tscn, which draws the room at 16px:

    python3 tools/hubs/cave_room.py
"""
from __future__ import annotations

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "ahwahnee32"))

from kit import Canvas, ROOT, hash2, lerp, noise, np, radial, step  # noqa: E402

OUT = os.path.join(ROOT, "assets", "sprites", "cave", "cave_room.png")
W, H = 960, 544
FLOOR_Y = 160
SIDE = 32
GAP = (24, 23, 32)
ROCKS = [(98, 98, 110), (108, 105, 113), (88, 92, 106), (112, 106, 106)]
SAND = (134, 108, 82)


def boulder(cv: Canvas, cx: float, cy: float, rx: float, ry: float, sd: int, far: float = 0.0) -> None:
    """One fallen block: a dark gap behind it, a body, a lit top plane and a
    small highlight, and on some a crack. far (0..1) sinks it into the dark."""
    base = lerp(ROCKS[int(hash2(sd, 1, 3) * len(ROCKS))], GAP, far * 0.5)
    cv.ellipse(cx, cy + 2, rx + 2, ry + 2, GAP)
    cv.ellipse(cx, cy, rx, ry, step(base, -1.3))
    cv.ellipse(cx - rx * 0.05, cy - ry * 0.12, rx * 0.95, ry * 0.86, base)
    cv.ellipse(cx - rx * 0.16, cy - ry * 0.32, rx * 0.72, ry * 0.56, lerp(base, (190, 186, 184), 0.24))
    cv.ellipse(cx - rx * 0.28, cy - ry * 0.5, rx * 0.4, ry * 0.26, lerp(base, (206, 200, 192), 0.46))
    if hash2(sd, 2, 3) > 0.55 and rx > 18:
        x, y = cx + rx * (0.1 + 0.3 * hash2(sd, 3, 3)), cy - ry * 0.55
        for k in range(4):
            nx, ny = x + (hash2(sd, k, 7) - 0.4) * 9, y + ry * 0.24
            cv.line(x, y, nx, ny, step(base, -1.6))
            x, y = nx, ny


def talus(cv: Canvas, x0: int, y0: int, w: int, h: int, size: float, sd: int, skip=None, far: float = 0.0) -> None:
    """Piled blocks over the rectangle, the nearer ones drawn last."""
    stones = []
    for j, y in enumerate(np.arange(y0, y0 + h + 1, size * 0.8)):
        for i, x in enumerate(np.arange(x0 - (j % 2) * size * 0.7, x0 + w + size, size * 1.45)):
            cx = x + (hash2(i, j, sd) - 0.5) * size * 0.7
            cy = y + (hash2(j, i, sd + 1) - 0.5) * size * 0.4
            if skip and skip[0] <= cx <= skip[1]:
                continue
            stones.append((cy, cx, size * (0.75 + 0.5 * hash2(i, j, sd + 2)), sd + i * 7 + j * 131))
    for cy, cx, r, s in sorted(stones):
        depth = far * (1 - (cy - y0) / max(1, h))
        boulder(cv, cx, cy, r, r * 0.72, s, depth)


def floor(cv: Canvas) -> None:
    """Trodden sand: one calm tone, falling into shade toward the walls in
    clean bands, with a few low pebbles in clusters by the rocks."""
    cv.rect(0, FLOOR_Y - 20, W, H - FLOOR_Y + 20, SAND)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    edge = np.minimum(np.minimum(xx - SIDE, W - SIDE - xx), np.minimum(yy - FLOOR_Y, H - 32 - yy))
    edge = edge + (noise(H, W, 26, 41) - 0.5) * 34
    cv.tone(np.where(yy < FLOOR_Y - 20, 0.0, np.where(edge < 10, -1.34, np.where(edge < 30, -0.67, np.where(edge < 58, -0.34, 0.0)))))
    # a paler path worn from the gap to the mirror
    path = np.abs(xx - W / 2 + 10 * np.sin(yy * 0.02)) < 44 + 10 * np.sin(yy * 0.05)
    cv.tone(np.where(path & (yy > FLOOR_Y + 40), 0.34, 0.0))
    for k in range(46):
        x, y = 60 + int(hash2(k, 1, 5) * (W - 120)), FLOOR_Y + 26 + int(hash2(k, 2, 5) * (H - FLOOR_Y - 80))
        if 430 < x < 530:
            continue
        for p in range(1 + int(hash2(k, 3, 5) * 3)):
            px, py = x + p * 7, y + int(hash2(k, p, 6) * 6)
            cv.rect(px, py, 4, 3, (112, 104, 100))
            cv.hline(px, py, 3, (150, 142, 134))
            cv.hline(px, py + 3, 4, step(SAND, -0.8))


def room() -> Canvas:
    cv = Canvas(W, H, GAP)
    floor(cv)
    talus(cv, 0, 6, W, FLOOR_Y - 40, 46, 11, far=1.0)
    talus(cv, 0, FLOOR_Y - 34, W, 22, 28, 23)
    for x, sd in ((-6, 31), (W - 14, 37)):
        talus(cv, x, FLOOR_Y, 18, H - FLOOR_Y, 20, sd)
    talus(cv, 0, H - 16, W, 16, 20, 43, skip=(428, 532))
    # the gap: daylight between two leaning blocks
    cv.rect(452, H - 32, 56, 32, (239, 226, 184))
    cv.rect(452, H - 32, 56, 6, (214, 196, 148))
    boulder(cv, 430, H - 16, 26, 20, 51)
    boulder(cv, 530, H - 16, 26, 20, 57)
    d = np.zeros((H, W), np.float32)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    # daylight spilling in from the gap, and a shaft down the chimney
    reach = np.clip((yy - (H - 172)) / 140, 0, 1)
    d += np.where((yy < H - 32) & (np.abs(xx - W / 2) < 26 + reach * 58), 1.1 * reach, 0.0)
    half = 13 + yy * 0.14
    d += np.where((yy < FLOOR_Y + 84) & (np.abs(xx - W / 2) < half), 0.67, 0.0)
    d += 1.2 * radial(H, W, W / 2, FLOOR_Y + 84, 78, 26)
    cv.tone(d)
    return cv


if __name__ == "__main__":
    room().save(OUT)
    print("painted", os.path.relpath(OUT, ROOT))
