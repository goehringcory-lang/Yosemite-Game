#!/usr/bin/env python3
"""Paints the skyline hung above Sunrise High Sierra Camp's north edge
(scenes/world/sunrise_skyline.tscn): what you see looking north up Long
Meadow from the camp.

West to east, left to right as the map runs: the slim leaning spike of
Columbia Finger, the broad crest of Tresidder Peak, the low notch of
Cathedral Pass where the John Muir Trail goes over, the cluster of granite
teeth that is Echo Peaks, and at the east end the long serrated blade of
Matthes Crest. The Clark Range, which the camp looks at too, is to the
south-east, so it is told by the dining tent's sign, not painted here.

Painted with tools/hubs/tuolumne_skyline.py's layers (far peaks with snow in
the gullies, a hazed forested middle ridge, the near lodgepole crowns),
summer and winter. Shapes are from photographs and maps, not measured: the
cloud sessions can't reach the USGS.

    python3 tools/hubs/sunrise_skyline.py
    godot --headless --path . --import
"""
from __future__ import annotations

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import tuolumne_skyline as sky  # noqa: E402

# art pixels (each 2x2 on screen): 3072 x 360, the map's width
sky.W = 1536
# [centre x, height above the foot, half-width, roundness, jag, rock]
sky.PEAKS = [
    (150, 92, 220, 1.6, 0.3, "granite"),     # the ridge running up to Columbia Finger
    (300, 100, 100, 1.3, 0.4, "granite"),    # Columbia Finger's west shoulder, so it leans
    (336, 122, 30, 0.8, 0.3, "granite"),     # Columbia Finger, a small thumb of rock
    (560, 132, 150, 1.25, 0.6, "granite"),   # Tresidder Peak
    (870, 118, 62, 0.9, 1.0, "granite"),     # Echo Peaks, a cluster of teeth
    (945, 136, 58, 0.85, 1.0, "granite"),
    (1015, 114, 62, 0.9, 1.0, "granite"),
    (1290, 104, 260, 7.0, 1.3, "granite"),   # Matthes Crest, a long, low, even sawtooth fin
]
OUT = os.path.join(sky.ROOT, "assets", "sprites", "tuolumne")


# The Cathedral Range is bare, warm pale granite by late summer: only a few
# streaks of old snow linger in the shaded gullies.
GRANITE = {"lit": [(0xC9, 0xC4, 0xB8), (0xB8, 0xB3, 0xA8)], "shade": [(0x8F, 0x8C, 0x86), (0x7E, 0x7C, 0x7A)]}
SUMMER_SNOW = {"lit": (0xE4, 0xE2, 0xDA), "shade": (0xA8, 0xA6, 0xA4), "edge": (0x9A, 0x98, 0x96)}


def main() -> None:
    winter_snow = sky.SNOW
    sky.GRANITE = GRANITE
    for name, winter in (("sunrise_skyline_summer", False), ("sunrise_skyline_winter", True)):
        sky.SNOW = winter_snow if winter else SUMMER_SNOW
        path = os.path.join(OUT, name + ".png")
        sky.paint(winter).save(path, optimize=True)
        print("painted", os.path.relpath(path, sky.ROOT))


if __name__ == "__main__":
    main()
