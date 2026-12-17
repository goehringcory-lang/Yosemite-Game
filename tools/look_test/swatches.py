#!/usr/bin/env python3
"""The palette swatches, current against candidate A's, as one picture.

    python3 tools/look_test/swatches.py docs/look_test_palette.png

Top: the 46 house colours (tools/art32/palette.py), ramp by ramp. Below: the
ground's own ramps (tools/art32/ground32/ramps.py) that cover most of the
screen. Each ramp is drawn twice, current on the left, new on the right.
"""
from __future__ import annotations

import os
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import vivid  # noqa: E402

sys.path.insert(0, os.path.join(vivid.ROOT, "tools", "art32"))
sys.path.insert(0, os.path.join(vivid.ROOT, "tools", "art32", "ground32"))
import palette as P  # noqa: E402
import ramps as GR  # noqa: E402

FONT = os.path.join(vivid.ROOT, "assets", "fonts", "NotoSans-Regular.ttf")
GROUND = ["grass", "sedge", "alpine", "duff", "trail", "sand", "camp", "granite", "asphalt", "concrete",
          "water", "lake", "straw", "litter"]


def _rgb(h: str) -> tuple[int, int, int]:
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


def main(out: str) -> None:
    cell, gap, label_w = 34, 2, 120
    rows = [("House palette", None)] + [(n, h) for n, h in P.RAMPS.items()]
    rows += [("Ground ramps", None)] + [(n, GR.RAMPS[n]) for n in GROUND]
    max_n = max(len(h) for _n, h in rows if h)
    half = max_n * (cell + gap)
    W = label_w + half * 2 + 60
    H = 70 + len(rows) * (cell + 8) + 10
    img = Image.new("RGB", (W, H), (250, 246, 236))
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype(FONT, 18)
    fb = ImageFont.truetype(FONT, 22)
    x_old, x_new = label_w, label_w + half + 40
    d.text((x_old, 18), "Current", font=fb, fill=(40, 30, 24))
    d.text((x_new, 18), "Candidate A (vivid)", font=fb, fill=(40, 30, 24))
    y = 64
    for name, hexes in rows:
        if hexes is None:
            d.text((12, y + 6), name, font=fb, fill=(120, 80, 40))
            y += cell + 8
            continue
        d.text((12, y + 6), name, font=f, fill=(40, 30, 24))
        for i, h in enumerate(hexes):
            d.rectangle([x_old + i * (cell + gap), y, x_old + i * (cell + gap) + cell - 1, y + cell - 1], fill=_rgb(h))
            d.rectangle([x_new + i * (cell + gap), y, x_new + i * (cell + gap) + cell - 1, y + cell - 1],
                        fill=_rgb(vivid.vivid_hex(h)))
        y += cell + 8
    img.save(out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "/tmp/look_test_palette.png")
