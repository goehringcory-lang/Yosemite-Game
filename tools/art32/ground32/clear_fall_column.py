#!/usr/bin/env python3
"""Takes the old painted water off the cliffs behind the falls.

Two grounds once carried their waterfall themselves: a band of river running
up the cliff behind Lower Yosemite Fall in the Village, and one down the wall
for Sentinel Fall at the Four Mile trailhead. The falls are sprites now
(SeasonalFalls). Where a fall's veil or the ice beside it is thin the painted
band showed through, it stayed when the fall ran dry, and WaterSurface took
the fall's own blues for it and ran a current over them. This lays the granite
and talus beside each band over it, with a ragged edge at its foot. Safe to
run twice.

    python3 tools/art32/ground32/clear_fall_column.py
    python3 tools/normals/normals.py GROUND...     # the ground's relief
    python3 tools/perf/water_cells.py
"""
import os
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..", "..", "..")
GROUNDS = os.path.join(ROOT, "assets", "sprites", "ahwahnee")
# ground: the band's left and right, its lip and its foot, and how far to the
# left the granite to copy lies
BANDS = {
    "ground_yosemite_village.png": (1366, 1482, 0, 206, 124),
    "ground_four_mile_trailhead.png": (442, 488, 1152, 896, 72),
}


def water(px):
    r, g, b = (px[..., i].astype(int) for i in range(3))
    teal = (g > r + 14) & (b > r + 8)
    foam = (g >= r) & (b >= r - 6) & (r + g + b > 560)
    return teal | foam


def clear(name, left, right, lip, foot, shift):
    path = os.path.join(GROUNDS, name)
    im = Image.open(path)
    px = np.array(im.convert("RGBA"))
    down = 1 if foot > lip else -1
    middle = px[min(lip, foot) + 14:max(lip, foot) - 14, left + 14:right - 14]
    if water(middle).mean() < 0.3:
        print("already cleared", name)
        return
    rng = np.random.default_rng(1850)
    ragged = np.repeat(rng.integers(-6, 7, (right - left) // 4 + 1) * 2, 4)[:right - left]
    rows = np.arange(px.shape[0])[:, None]
    take = (rows - foot) * down < ragged[None, :]
    take &= (rows - lip) * down >= 0 if down > 0 else rows < lip
    band = px[:, left:right]
    px[:, left:right] = np.where(take[..., None], px[:, left - shift:right - shift], band)
    Image.fromarray(px).convert(im.mode).save(path)
    print("cleared", name)


def main():
    for name, band in BANDS.items():
        clear(name, *band)


if __name__ == "__main__":
    main()
