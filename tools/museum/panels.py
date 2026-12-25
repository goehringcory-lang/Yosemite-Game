#!/usr/bin/env python3
"""The Yosemite Museum's panel under a linen cloth, which stands for an exhibit
still "held" for tribal review (data/park/museum.json). The Blender model
(tools/blender/rooms, things.py's covered_panel) wears it.

    python3 tools/museum/panels.py       # writes tools/blender/rooms/art/panel_covered.png
"""
from __future__ import annotations

import os

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
ART = os.path.join(ROOT, "tools", "blender", "rooms", "art")
PAPER, INK = (232, 220, 192), (134, 82, 46)


def rgb(h: str) -> np.ndarray:
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)])


def covered(base: np.ndarray) -> np.ndarray:
    """A panel under a linen cloth, its folds hanging from the top edge."""
    a = base.copy()
    folds = np.array([0, 1, 1, 2, 1, 0, -1, -1, 0, 1])
    linen = [rgb(h) for h in ("a48c66", "c2ab82", "d9c6a0", "e8dabb", "f3ead2")]
    for x in range(2, 58):
        foot = 44 + int(round(1.6 * np.sin(x * 0.55) + 0.8 * np.sin(x * 1.3 + 1)))
        for y in range(0, foot):
            f = folds[(x + (y // 14)) % 10]
            t = 2 + f - (1 if y > foot - 3 else 0) + (1 if y < 2 else 0)
            a[y, x, :3] = linen[int(np.clip(t, 0, 4))]
            a[y, x, 3] = 255
        a[foot - 1, x, :3] = rgb("7a6446")
    # a card pinned to it
    a[15:27, 19:41, :3] = rgb("8a7048")
    a[15:26, 19:40, :3] = PAPER
    for i, n in enumerate((15, 12, 14)):
        a[18 + i * 3, 22:22 + n, :3] = INK
    a[14:16, 29:31, :3] = rgb("962a12")
    return a


if __name__ == "__main__":
    panel = np.asarray(Image.open(os.path.join(ART, "panel.png")).convert("RGBA"))
    Image.fromarray(covered(panel)).save(os.path.join(ART, "panel_covered.png"))
