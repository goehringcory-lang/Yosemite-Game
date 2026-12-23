"""The Valley Days palette: 42 colors drawn from Yosemite's own tones.

Every asset is mapped onto this one table, so a granite wall, a pine, the
river and a lantern all share the same family of colors. Ramps run dark to
light and the light always comes from the upper left (golden-hour sun low in
the southwest), so a lit edge steps one color up its ramp and a shaded edge
steps one down.

    python3 tools/art32/palette.py     # writes the .gpl, the swatch PNG, and checks the size
"""
from __future__ import annotations

import os
import sys

from PIL import Image

# name -> list of hex colors, dark to light (Look Test C Stage 1 OKLCh pass).
RAMPS: dict[str, list[str]] = {
    # Half Dome, El Capitan, the Valley's cliffs: cool to warm granite.
    "granite": ["2b2c36", "4c4c56", "797980", "a29f9d", "c5beb0", "e7dfc7"],
    # Sandstone, trails, talus, cabin plaster: warm tans.
    "tan": ["735844", "9f7a50", "c1a157", "d8c182"],
    # Ponderosa and incense cedar, shaded forest floor.
    "pine": ["0a2d24", "1a4e3b", "2e7549", "51964f"],
    # Valley meadows in June.
    "meadow": ["6ca449", "8ebf56", "b0d367", "d0e885"],
    # Black oak, dry grass, aspen in fall, the lantern glow.
    "oak": ["9b6217", "c08c21", "dab33f", "f1cf6a"],
    # Bark, cabin wood, soil.
    "bark": ["2c1b1a", "4c3222", "865532", "ae7939"],
    # The Merced and Bridalveil, deep to foam.
    "merced": ["16334f", "306890", "4b98bb", "6dbecd", "a7dbd5", "d9f2e9"],
    # Alpenglow, firefall, sunset on the rim: golden-hour amber.
    "amber": ["bf5d30", "e8863d", "faae51", "ffd87e"],
    # Wildflowers and the few accents: lupine, shooting star, poppy, snow.
    "accent": ["826bc0", "e783a7", "c64f43", "f8eeda"],
    # Night: the shadow color, never pure black.
    "night": ["14141f", "31365d"],
}

# Which ramp reads as "shadow-cast" for a given ramp, used by the light pass.
SHADOW_OF = {
    "granite": "night", "tan": "bark", "pine": "night", "meadow": "pine",
    "oak": "bark", "bark": "night", "merced": "night", "amber": "bark",
    "accent": "night", "night": "night",
}


def _rgb(h: str) -> tuple[int, int, int]:
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


COLORS: list[tuple[int, int, int]] = []
RAMP_OF: list[tuple[str, int]] = []  # color index -> (ramp, step)
for _name, _hexes in RAMPS.items():
    for _i, _h in enumerate(_hexes):
        COLORS.append(_rgb(_h))
        RAMP_OF.append((_name, _i))
assert 32 <= len(COLORS) <= 48, len(COLORS)


def _lab(rgb: tuple[int, int, int]) -> tuple[float, float, float]:
    def lin(c: float) -> float:
        c /= 255.0
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    r, g, b = (lin(c) for c in rgb)
    x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
    y = 0.2126 * r + 0.7152 * g + 0.0722 * b
    z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883

    def f(t: float) -> float:
        return t ** (1 / 3) if t > 0.008856 else 7.787 * t + 16 / 116
    fx, fy, fz = f(x), f(y), f(z)
    return 116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz)


LABS = [_lab(c) for c in COLORS]
_CACHE: dict[tuple[int, int, int], int] = {}


def nearest(rgb: tuple[int, int, int]) -> int:
    """Index of the palette color closest to rgb (CIE Lab distance)."""
    hit = _CACHE.get(rgb)
    if hit is not None:
        return hit
    lab = _lab(rgb)
    best, best_d = 0, 1e18
    for i, p in enumerate(LABS):
        d = (lab[0] - p[0]) ** 2 * 1.2 + (lab[1] - p[1]) ** 2 + (lab[2] - p[2]) ** 2
        if d < best_d:
            best, best_d = i, d
    _CACHE[rgb] = best
    return best


def step(index: int, delta: int) -> int:
    """The color delta steps up (+) or down (-) the same ramp, clamped."""
    ramp, i = RAMP_OF[index]
    members = [k for k, (r, _s) in enumerate(RAMP_OF) if r == ramp]
    return members[max(0, min(len(members) - 1, i + delta))]


def write_gpl(path: str) -> None:
    with open(path, "w") as f:
        f.write("GIMP Palette\nName: Valley Days (Yosemite)\nColumns: 8\n#\n")
        for (r, g, b), (ramp, i) in zip(COLORS, RAMP_OF):
            f.write(f"{r:3d} {g:3d} {b:3d}\t{ramp} {i + 1}\n")


def write_swatch(path: str) -> None:
    cell = 16
    cols = 8
    rows = (len(COLORS) + cols - 1) // cols
    img = Image.new("RGBA", (cols * cell, rows * cell), (0, 0, 0, 0))
    for i, c in enumerate(COLORS):
        for y in range(cell):
            for x in range(cell):
                img.putpixel(((i % cols) * cell + x, (i // cols) * cell + y), (*c, 255))
    img.save(path)


if __name__ == "__main__":
    root = os.path.dirname(os.path.abspath(__file__))
    write_gpl(os.path.join(root, "valley_days.gpl"))
    write_swatch(os.path.join(root, "valley_days_palette.png"))
    print(len(COLORS), "colors")
    sys.exit(0)
