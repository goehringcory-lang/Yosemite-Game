"""Candidate C's trees, rocks and props: the same clean colour planes the
quiet ground and the new people have. Checkerboard dither and lone speckles
inside a sprite become flat colour (tidy.dedither), at the art-pixel grain,
so foliage reads as clumps and rocks as planes, and nothing fizzes next to a
person. Shapes, sizes and feet are unchanged."""
from __future__ import annotations

import os

import numpy as np

import tidy

PREFIXES = ("tree_", "rock_", "log_", "stump", "snag", "boulder", "shrub_", "bush")
SKIP = ("assets/sprites/npcs/", "assets/sprites/portraits/", "assets/sprites/player", "assets/ui/")


def apply(rel: str, arr: np.ndarray) -> np.ndarray | None:
    base = os.path.basename(rel)
    if any(rel.startswith(s) for s in SKIP) or base.startswith("ground_"):
        return None
    if not base.startswith(PREFIXES) or arr.shape[0] % 2 or arr.shape[1] % 2:
        return None
    return tidy.up(tidy.dedither(tidy.to_art(arr), passes=1))


def after_colour(rel: str, arr: np.ndarray) -> np.ndarray | None:
    return None
