"""The night-glow and season pictures that go with some props, made from the
new paintings so they line up with them pixel for pixel."""
from __future__ import annotations

import os

import numpy as np
from PIL import Image

from draw import RAMPS, grown, noise, rgba

WARM = np.array([255, 204, 96, 255], np.uint8)


def _of(a, ramp, steps=range(6)):
    m = np.zeros(a.shape[:2], bool)
    for i in steps:
        m |= (a == np.array(rgba(ramp, i), np.uint8)).all(axis=-1)
    return m


def glow(a: np.ndarray, name: str) -> np.ndarray:
    """What the picture adds after dark: its flames and panes, or for a tent
    a lantern behind the door."""
    g = np.zeros_like(a)
    if "tent" in name:
        h, w = a.shape[:2]
        ys, xs = np.mgrid[0:h, 0:w]
        al = a[..., 3] > 0
        foot = np.where(al.any(axis=1))[0].max() - 3
        m = (((xs - w / 2) / (w * 0.055)) ** 2 + ((ys - foot + h * 0.16) / (h * 0.11)) ** 2 <= 1) & al
        g[m] = (WARM[0], 170, 64, 190)
    else:
        g[_of(a, "glow", (2, 3, 4, 5))] = WARM
    return g


def snow(a: np.ndarray, deep: int = 7) -> np.ndarray:
    """Snow lying on whatever faces the sky."""
    out = a.copy()
    al = a[..., 3] > 0
    h, w = al.shape
    for x in range(w):
        depth = 0
        for y in range(h):
            if al[y, x] and (y == 0 or not al[y - 1, x]):
                depth = deep + int(noise(x // 3, 1) * (deep // 2 + 1))
            if not al[y, x]:
                depth = 0
            elif depth > 0:
                out[y, x] = rgba("white", 5 if depth > 5 else 4 if depth > 2 else 2)
                depth -= 1
    return out


def turn(a: np.ndarray, ramp: str, drop: float = 0.0, under: str | None = None) -> np.ndarray:
    """Leaves turned to another ramp; `drop` of them fallen."""
    out = a.copy()
    for i in range(6):
        m = _of(a, "leaf", (i,))
        out[m] = rgba(ramp, i)
    if drop:
        leaves = _of(a, "leaf")
        h, w = leaves.shape
        for y in range(0, h, 3):
            for x in range(0, w, 3):
                if noise(x, y, 11) < drop:
                    cell = np.zeros_like(leaves)
                    cell[y:y + 3, x:x + 3] = True
                    out[cell & leaves] = rgba(under) if under else 0
    return out


def make(root: str, sprites: str, name: str, img: Image.Image) -> list[str]:
    """Write whichever of glow and season pictures already exist for `name`."""
    a = np.array(img)
    folder, leaf = os.path.split(name)
    done = []
    for rel, made in (
            (f"{folder}/{leaf}_glow.png", lambda: glow(a, leaf)),
            (f"{folder}/seasons/{leaf}_snow.png", lambda: snow(a)),
            (f"{folder}/seasons/{leaf}_fall.png", lambda: turn(a, "gold" if "arbor" in leaf else "orange")),
            (f"{folder}/seasons/{leaf}_winter.png", lambda: snow(turn(a, "oldwood", 0.35, "soil2" if "flowerbed" in leaf else None), 2))):
        path = os.path.join(root, sprites + rel.lstrip("/"))
        if os.path.exists(path):
            Image.fromarray(made(), "RGBA").save(path)
            done.append(sprites + rel.lstrip("/"))
    return done
