"""The squares of ground modelled and lit in Blender (tools/blender/
ground_tiles.py), laid out over an area. Each square wraps, is wider than the
screen, and starts at a spot of its own in every area.
"""
from __future__ import annotations

import os
from functools import lru_cache

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
MIDDLE = 8  # the ground's own middle tone in the pictures (ground_tiles.MIDDLE)
# What lies on the ground (ground_model.CLASSES), in its colours dark to light.
THINGS = {
    1: ("cone_dk", "cone", "cone_hi"),
    2: ("cone_dk", "twig", "twig_hi"),
    3: ("peb_sh", "peb_c", "peb_b", "peb_a", "peb_d"),
    4: ("leaf_dk", "leaf_oak2", "leaf_oak"),
    5: ("manz_leaf2", "manz_leaf"),
    6: ("wolf_dk", "wolf"),
    7: ("seed_dk", "seed"),
    8: ("grus_dk", "grus", "grus_hi"),
    9: ("lichen_dk", "lichen"),
}


@lru_cache(maxsize=None)
def _square(name: str) -> np.ndarray:
    return np.asarray(Image.open(os.path.join(HERE, "tiles", name + ".png")).convert("RGB"))[..., :2]


def square(name: str, h: int, w: int, seed: int) -> tuple[np.ndarray, np.ndarray]:
    """(what lies at each pixel, its tone) over [h] x [w] pixels. The ground's
    own tone is steps from its middle."""
    a = _square(name)
    n = a.shape[0]
    rng = np.random.default_rng(seed * 31 + sum(map(ord, name)))
    ys, xs = (np.arange(h) + rng.integers(n)) % n, (np.arange(w) + rng.integers(n)) % n
    out = a[ys[:, None], xs[None, :]]
    thing = out[..., 0]
    return thing, np.where(thing == 0, out[..., 1].astype(np.int32) - MIDDLE, out[..., 1])
