#!/usr/bin/env python3
"""Paints the edge of Half Dome's summit and the air past it: the sheet that
scenes/world/half_dome_view.tscn hangs round the dome, through which the vista
shader shows the view north over Tenaya Canyon (assets/sprites/half_dome/vista.png,
painted by tools/vistas/overlooks.py half_dome). The summit stands at the very top
of its map, so the sheet starts ABOVE it; a LandmarkView in the same scene tilts the
view up over it.

The dome's outline is tools/art32/ground32/dome.py's, which the ground painter
shapes the rock by: repaint both after changing it. The lip of broken granite and
the mist are the other overlooks' (tools/art32/views32.py).

  python3 tools/hubs/half_dome_view.py

Then tools/normals/normals.py on the picture, and Godot's --import. Needs Pillow,
numpy and scipy.
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "art32", "ground32"))
sys.path.insert(0, os.path.join(ROOT, "tools", "art32"))

import dome  # noqa: E402
import views32  # noqa: E402

NAME = "half_dome/summit_view"
# the map's size, how far over its top the sheet reaches, and how far down it
WIDTH, HEIGHT = 1792, 2048
ABOVE = 320
DOWN = 1064


def main() -> None:
    air = ~dome.rock(HEIGHT, WIDTH, ABOVE)[:ABOVE + DOWN]
    sheet = np.zeros(air.shape + (4,), np.uint8)
    sheet[air] = (*views32.HAZE, 255)
    sheet = views32.paint_drop(NAME, sheet)
    # the lip takes the light of the rock it's the edge of: the right shoulder
    # turns away from the sun
    gy, gx = np.gradient(dome.relief(HEIGHT, WIDTH))
    light = (gx * 0.55 + gy * 0.45 + 0.7) / np.sqrt(1.0 + gx * gx + gy * gy)
    row, col = ndi.distance_transform_edt(air, return_distances=False, return_indices=True)
    light = light[np.clip(row - ABOVE, 0, HEIGHT - 1), col]
    lip = (sheet[..., 3] == 255) & (sheet[..., :3] != views32.HAZE).any(axis=-1)
    shade = np.clip(np.round((0.42 + light) * 8.0) / 8.0, 0.55, 1.0)[..., None]
    sheet[..., :3] = np.where(lip[..., None], sheet[..., :3] * shade, sheet[..., :3]).astype(np.uint8)
    out = os.path.join(ROOT, "assets", "sprites", NAME + ".png")
    Image.fromarray(sheet, "RGBA").save(out)
    print("painted", out)


if __name__ == "__main__":
    main()
