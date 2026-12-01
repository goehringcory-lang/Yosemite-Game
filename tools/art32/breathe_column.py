#!/usr/bin/env python3
"""Adds the breathing column (CharacterSheet.Col.BREATHE) to people's sheets.

The frame is the standing frame with everything above the knees one pixel
lower and the feet left where they were, so someone standing about rises and
falls a pixel as they breathe without their feet leaving the ground or the
picture being scaled. Sheets that already have it are left alone, so it is
safe to run over everything after a regeneration (tools/npcgen, then
tools/art32/upgrade.py and keep_old_columns.py):

    python3 tools/art32/breathe_column.py assets/sprites/npcs/*.png
"""
from __future__ import annotations

import sys

import numpy as np
from PIL import Image

FRAME_W = 32
FRAME_H = 48
POSES = 13  # stand ... talk (tools/npcgen/npcgen.gd COLUMNS)
## Rows from here down (the legs and feet) stay put.
KNEES = 37


def breathe(stand: np.ndarray) -> np.ndarray:
    out = stand.copy()
    out[1:KNEES] = stand[0:KNEES - 1]
    out[0] = 0
    return out


def main() -> None:
    for path in sys.argv[1:]:
        sheet = np.array(Image.open(path).convert("RGBA"))
        h, w = sheet.shape[:2]
        if h != FRAME_H * 4 or w != FRAME_W * POSES:
            continue  # three-column, hand-drawn or already done
        col = np.zeros((h, FRAME_W, 4), dtype=sheet.dtype)
        for row in range(4):
            y = row * FRAME_H
            col[y:y + FRAME_H] = breathe(sheet[y:y + FRAME_H, 0:FRAME_W])
        Image.fromarray(np.concatenate([sheet, col], axis=1)).save(path)
        print("breathing added:", path)


if __name__ == "__main__":
    main()
