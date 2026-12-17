#!/usr/bin/env python3
"""Upgrades one new 16px frame of the press book's plant sheet to 32px.

upgrade.py upgrades a freshly drawn sheet against its 16px original from
build.BASE_REV, which a shallow clone (a cloud session) doesn't have. For a
plant added at the end of Herbarium.PLANTS only its own frame is new, so this
runs the same pass on that frame alone and pastes it into the 32px sheet.

    # draw the 16px sheet over the 32px one, then put the 32px one back:
    cp assets/sprites/plants.png /tmp/plants32.png
    godot --headless --path . res://tools/plants/plant_art.tscn
    python3 tools/art32/upgrade_frame.py assets/sprites/plants.png /tmp/plants32.png INDEX...

INDEX is the plant's place in Herbarium.PLANTS (0-based). The 32px result is
written back to the first file. A frame upgraded on its own matches the
whole-sheet pass (checked on the last frame of the sheet).
"""
from __future__ import annotations

import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import passes  # noqa: E402

COLUMNS = 8
SHEET = "assets/sprites/plants.png"


def main() -> None:
    if len(sys.argv) < 4:
        print(__doc__)
        sys.exit(1)
    fresh_path, old_path = sys.argv[1], sys.argv[2]
    fresh = Image.open(fresh_path).convert("RGBA")
    old = Image.open(old_path).convert("RGBA")
    rows = max(old.height // 32, (max(int(i) for i in sys.argv[3:]) // COLUMNS) + 1)
    out = Image.new("RGBA", (COLUMNS * 32, rows * 32))
    out.paste(old, (0, 0))
    for arg in sys.argv[3:]:
        index = int(arg)
        col, row = index % COLUMNS, index // COLUMNS
        frame = fresh.crop((col * 16, row * 16, col * 16 + 16, row * 16 + 16))
        up = Image.fromarray(passes.run("props", SHEET, np.array(frame)))
        out.paste(up, (col * 32, row * 32))
    out.save(fresh_path)
    print("upgraded", len(sys.argv) - 3, "frame(s)")


if __name__ == "__main__":
    main()
