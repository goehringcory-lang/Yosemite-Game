"""Candidate C's HUD: lighter, friendlier panels.

The clock, the place name and the message line sit on a warm cream card
with a honey-oak rim and soft rounded corners instead of dark planks, and
their text turns a deep warm brown. Same 32x32 nine-slice pictures, same
margins, so every panel keeps its size and place.
"""
from __future__ import annotations

import json
import os

import numpy as np
from PIL import Image

OUTLINE = (92, 58, 34)
RIM = (201, 138, 64)
RIM_HI = (236, 186, 102)
RIM_LO = (160, 100, 48)
INNER = (250, 230, 186)
CARD = (246, 236, 210)
CARD_LO = (240, 228, 204)
SHADOW = (20, 16, 24, 70)


def card(size: int = 32, rim: int = 3) -> np.ndarray:
    a = np.zeros((size, size, 4), dtype=np.uint8)
    s = size - 2           # leave room for the drop shadow
    def inside(x: int, y: int, inset: int, r: int) -> bool:
        x0, y0, x1, y1 = inset, inset, s - 1 - inset, s - 1 - inset
        if not (x0 <= x <= x1 and y0 <= y <= y1):
            return False
        for cx, cy in ((x0 + r, y0 + r), (x1 - r, y0 + r), (x0 + r, y1 - r), (x1 - r, y1 - r)):
            if (x < x0 + r or x > x1 - r) and (y < y0 + r or y > y1 - r):
                if (x - cx) ** 2 + (y - cy) ** 2 > r * r + r:
                    return False
        return True
    for y in range(size):
        for x in range(size):
            if inside(x - 2, y - 2, 0, 3) and not inside(x, y, 0, 3):
                a[y, x] = SHADOW
            if inside(x, y, 0, 3):
                a[y, x] = (*OUTLINE, 255)
            if inside(x, y, 1, 2):
                # the rim, lit from the upper left
                c = RIM
                if not inside(x - 1, y - 1, 1, 2):
                    c = RIM_HI
                elif not inside(x + 1, y + 1, 1, 2):
                    c = RIM_LO
                a[y, x] = (*c, 255)
            if inside(x, y, 1 + rim, 1):
                a[y, x] = (*INNER, 255)
            if inside(x, y, 2 + rim, 1):
                a[y, x] = (*(CARD if y < s - 2 - rim - 2 else CARD_LO), 255)
    return a


THEME = {"Label/font_color": "#3a2a22", "Label/font_shadow_color": "#ffffff00", "Label/font_outline_color": "#3a2a2200",
         "_slot": "#ead9b4", "_slot_border": "#b88a4c", "_slot_text": "#3a2a22"}


def write_all(out_root: str) -> None:
    for name in ("plaque.png", "panel.png"):
        dst = os.path.join(out_root, "assets", "ui", name)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        Image.fromarray(card(), "RGBA").save(dst)
    with open(os.path.join(out_root, "hud_theme.json"), "w") as f:
        json.dump(THEME, f, indent=1)


if __name__ == "__main__":
    Image.fromarray(card()).resize((256, 256), Image.NEAREST).save("/tmp/hud_card.png")
