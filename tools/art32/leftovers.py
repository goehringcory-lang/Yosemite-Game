#!/usr/bin/env python3
"""The last doubled pictures no art pass had taken: the coin viewer at the
overlooks and the terrain tile sheet (interior walls and floors, and the
ground the binoculars and vista pictures sample). Painted at 1 art pixel to a
game pixel.

    python3 tools/art32/leftovers.py
    godot --headless --path . --import
"""
from __future__ import annotations

import io
import os
import subprocess

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
# The tile sheet is repainted from this commit's, so running twice is safe.
SOURCE_REV = "19aa591d"
TILE = 32

# The overlook's coin viewer: a green twin-barrelled head on a steel post.
VIEWER_COLOURS = {
    "k": "2a1b1e", "d": "2b2c38", "e": "4a4c5a", "w": "c8c0b2", "s": "a29e9c",
    "h": "5a9a52", "g": "2f7446", "G": "1d5240", "y": "f2d06c", "Y": "b9822e",
    "p": "aeb0b8", "q": "7a7c86", "r": "55576a",
}
VIEWER = [
    "........................",
    "......kkkk....kkkk......",
    ".....kdeeik..kdeeik.....",
    "....kdeddddkkdeddddk....",
    "....kdddddddddddddkk....",
    "....kddddkkkkkkddddk....",
    "...kwwwwwsswwwwssssskk..",
    "..kwwssssssssssssssssk..",
    "..khhhhhhhgggggggggGGk..",
    "..khhgggggggggggggggGk..",
    "..khhgggggggyyggggggGk..",
    "..khggggggggyYggggggGk..",
    "..khgggggggggggggggGGk..",
    "..khggggkkkkkkkkggggGk..",
    "..kgggggggggggggggggGk..",
    "..kGGGGGGGGGGGGGGGGGGk..",
    "...kGGGGGGGGGGGGGGGGk...",
    "....kkkkkkkkkkkkkkkk....",
    ".......kkkkkkkkkk.......",
    ".........kpqqrk.........",
    ".........kpqqrk.........",
    ".........kpqqrk.........",
    ".........kpqqrk.........",
    ".........kpqqrk.........",
    ".........kpqqrk.........",
    ".........kpqqrk.........",
    "........kkkkkkkk........",
    "........kppqqrrk........",
    "........kkkkkkkk........",
    ".........kpqqrk.........",
    ".........kpqqrk.........",
    ".........kpqqrk.........",
    ".........kpqqrk.........",
    ".........kpqqrk.........",
    ".........kpqqrk.........",
    ".........kpqqrk.........",
    "........kkpqqrkk........",
    "......kkpppqqrrrkk......",
    "....kkppppqqqqqrrrkk....",
    "...kpwppppppqqqqqrrrk...",
    "...krqqqqqqqqqqqrrrrk...",
    "....kkrrrrrrrrrrrrkk....",
    "......kkkkkkkkkkkk......",
    "........................",
]


def _rgb(h: str) -> tuple[int, int, int]:
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def viewer() -> np.ndarray:
    a = np.zeros((44, 24, 4), np.uint8)
    for y, row in enumerate(VIEWER):
        assert len(row) == 24, (y, len(row))
        for x, c in enumerate(row):
            if c != ".":
                a[y, x] = (*_rgb(VIEWER_COLOURS.get(c, VIEWER_COLOURS["k"])), 255)
    return a


def _noise(seed: int, x: int, y: int) -> int:
    n = (x * 374761393 + y * 668265263 + seed * 2246822519) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return n ^ (n >> 16)


def tile(src: np.ndarray, seed: int) -> np.ndarray:
    """One 32 px tile: the old one's colours and layout, with the doubled
    specks redrawn as 1 px motifs and every edge between tones roughened by a
    pixel. It still wraps."""
    flat = [tuple(p) for p in src.reshape(-1, 4)]
    index = {c: i for i, c in enumerate(sorted(set(flat)))}
    colours = np.array(sorted(index, key=index.get), np.uint8)
    ids = np.array([index[c] for c in flat]).reshape(TILE, TILE)
    seen = np.zeros(ids.shape, bool)
    base = ids.copy()
    specks = []
    # lift the specks (groups of 8 px or fewer) off the broad patches
    for sy in range(TILE):
        for sx in range(TILE):
            if seen[sy, sx]:
                continue
            group, todo = [], [(sy, sx)]
            seen[sy, sx] = True
            while todo:
                y, x = todo.pop()
                group.append((y, x))
                for ny, nx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                    ny, nx = ny % TILE, nx % TILE
                    if not seen[ny, nx] and ids[ny, nx] == ids[sy, sx]:
                        seen[ny, nx] = True
                        todo.append((ny, nx))
            if len(group) <= 8:
                specks.append((int(ids[sy, sx]), sy, sx))
                for y, x in group:
                    around = [ids[(y + dy) % TILE, (x + dx) % TILE]
                              for dy, dx in ((-2, 0), (2, 0), (0, -2), (0, 2))]
                    base[y, x] = max(around, key=around.count)
    out = base.copy()
    # roughen: here and there a pixel on an edge takes its neighbour's tone
    for y in range(TILE):
        for x in range(TILE):
            n = _noise(seed, x, y)
            dy, dx = ((-1, 0), (1, 0), (0, -1), (0, 1))[n % 4]
            other = base[(y + dy) % TILE, (x + dx) % TILE]
            if other != base[y, x] and (n >> 3) % 100 < 30:
                out[y, x] = other
    # the specks again, a pixel at a time: blades, pebbles and single flecks
    shapes = (((0, 0), (1, 0), (2, 1)), ((0, 1), (1, 0), (2, 0)),
              ((0, 0), (0, 1)), ((0, 0), (1, 1)), ((0, 0),))
    for colour, y, x in specks:
        n = _noise(seed + 7, x, y)
        ox, oy = (n >> 4) % 3 - 1, (n >> 9) % 3 - 1
        for dy, dx in shapes[n % len(shapes)]:
            out[(y + oy + dy) % TILE, (x + ox + dx) % TILE] = colour
    return colours[out]


def terrain() -> np.ndarray:
    raw = subprocess.check_output(
        ["git", "-C", ROOT, "show", SOURCE_REV + ":assets/sprites/terrain.png"])
    src = np.array(Image.open(io.BytesIO(raw)).convert("RGBA"))
    out = src.copy()
    for ty in range(src.shape[0] // TILE):
        for tx in range(src.shape[1] // TILE):
            at = (slice(ty * TILE, (ty + 1) * TILE), slice(tx * TILE, (tx + 1) * TILE))
            out[at] = tile(src[at], ty * 17 + tx)
    return out


def main() -> None:
    for rel, art in (("glacier/viewer", viewer()), ("terrain", terrain())):
        Image.fromarray(art, "RGBA").save(os.path.join(ROOT, "assets", "sprites", rel + ".png"))
        print("painted", rel)


if __name__ == "__main__":
    main()
