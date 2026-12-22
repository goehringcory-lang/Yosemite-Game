#!/usr/bin/env python3
"""Snow for the El Portal dev house, at full size. The house itself is drawn
by tools/hubs/dev_house_art.gd; this covers its roof slates and yard.

    python3 tools/art32/buildings32/dev_house_snow.py
"""
import os

import numpy as np
from PIL import Image

import kit as T

DIR = os.path.join(T.ROOT, "assets", "sprites", "el_portal")

a = np.array(Image.open(os.path.join(DIR, "dev_house.png")).convert("RGBA"))
h, w = a.shape[:2]
lum = a[..., :3].astype(int).sum(2)
solid = a[..., 3] == 255
blue = a[..., 2].astype(int) >= a[..., 0].astype(int)
roof = solid & blue & (lum > 130)
roof[58:] = False
snow = [T.RGB[("snow", i)] for i in range(5)]
out = a.copy()
# the courses stay as soft shadows under the snow
out[roof, :3] = snow[3]
out[roof & (lum < 190), :3] = snow[2]
top = roof & ~np.roll(roof, 2, 0)
out[top, :3] = snow[4]
for y, x in zip(*np.where(roof & ~np.roll(roof, -1, 0))):       # the lip and its drips
    out[y, x, :3] = snow[1]
    for k in range(1, (0, 0, 1, 2, 3, 2, 1, 0, 0, 0, 1, 0, 0)[x % 13] + 1):
        if y + k < h and solid[y + k, x]:
            out[y + k, x, :3] = snow[2]
# drifts along the yard's edge and the fence
yard = solid & (a[..., 1].astype(int) > a[..., 2].astype(int) + 30) & (a[..., 1].astype(int) >= a[..., 0].astype(int))
yard[:104] = False
yard[150:] = False
out[yard, :3] = snow[3]
out[yard & (lum < 300), :3] = snow[2]
Image.fromarray(out, "RGBA").save(os.path.join(DIR, "seasons", "dev_house_snow.png"))
