"""Drawing on the art grid for the native prop painter.

Props are painted at half size, one cell per art pixel, in the Valley Days
palette's colors (named by ramp letter and step: "B0" is the darkest bark,
"G5" the lightest granite), then doubled with Scale2x like the rest of the
32px art, so they keep the same chunky pixel and rounded diagonals.

Ramp letters: G granite, T tan, P pine, M meadow, O oak, B bark, W Merced
water, A amber, X accents (X0 lupine, X1 shooting star, X2 poppy, X3 snow),
N night.
"""
from __future__ import annotations

import io
import os
import subprocess
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import palette as P  # noqa: E402
import pixel32 as K  # noqa: E402

_LETTER = {"granite": "G", "tan": "T", "pine": "P", "meadow": "M", "oak": "O", "bark": "B",
           "merced": "W", "amber": "A", "accent": "X", "night": "N"}
C: dict[str, tuple[int, int, int]] = {}
for _name, _hexes in P.RAMPS.items():
    for _i, _h in enumerate(_hexes):
        C[_LETTER[_name] + str(_i)] = (int(_h[0:2], 16), int(_h[2:4], 16), int(_h[4:6], 16))

ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))


def rgba(c: str) -> np.ndarray:
    return np.array(C[c] + (255,), np.uint8)


class Art:
    """A sprite on the art grid (half the size of the PNG it becomes)."""

    def __init__(self, w: int, h: int):
        self.w, self.h = w, h
        self.a = np.zeros((h, w, 4), np.uint8)

    # ------------------------------------------------------------ basics
    def put(self, x: int, y: int, c: str) -> None:
        if 0 <= x < self.w and 0 <= y < self.h:
            self.a[y, x] = rgba(c)

    def get(self, x: int, y: int) -> str | None:
        if not (0 <= x < self.w and 0 <= y < self.h) or self.a[y, x, 3] == 0:
            return None
        rgb = tuple(int(v) for v in self.a[y, x, :3])
        for k, v in C.items():
            if v == rgb:
                return k
        return None

    def clear(self, x: int, y: int) -> None:
        if 0 <= x < self.w and 0 <= y < self.h:
            self.a[y, x] = 0

    def rect(self, x: int, y: int, w: int, h: int, c: str) -> None:
        x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, self.w), min(y + h, self.h)
        if x1 > x0 and y1 > y0:
            self.a[y0:y1, x0:x1] = rgba(c)

    def hline(self, x0: int, x1: int, y: int, c: str) -> None:
        self.rect(min(x0, x1), y, abs(x1 - x0) + 1, 1, c)

    def vline(self, x: int, y0: int, y1: int, c: str) -> None:
        self.rect(x, min(y0, y1), 1, abs(y1 - y0) + 1, c)

    def box(self, x: int, y: int, w: int, h: int, fill: str, edge: str = "B0") -> None:
        """A filled rectangle with a one-pixel border."""
        self.rect(x, y, w, h, edge)
        if w > 2 and h > 2:
            self.rect(x + 1, y + 1, w - 2, h - 2, fill)

    def ellipse(self, cx: float, cy: float, rx: float, ry: float, c: str) -> None:
        ys, xs = np.mgrid[0:self.h, 0:self.w]
        m = ((xs + 0.5 - cx) / rx) ** 2 + ((ys + 0.5 - cy) / ry) ** 2 <= 1.0
        self.a[m] = rgba(c)

    def line(self, x0: int, y0: int, x1: int, y1: int, c: str) -> None:
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i in range(n + 1):
            self.put(round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n), c)

    def mask(self) -> np.ndarray:
        return self.a[..., 3] > 0

    def paint_mask(self, m: np.ndarray, c: str) -> None:
        self.a[m] = rgba(c)

    # ------------------------------------------------------------ finish
    def outline(self, c: str = "B0", diagonal: bool = False) -> None:
        """A dark edge just outside everything drawn so far."""
        m = self.mask()
        p = np.pad(m, 1)
        n = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
        if diagonal:
            n |= p[:-2, :-2] | p[:-2, 2:] | p[2:, :-2] | p[2:, 2:]
        self.a[~m & n] = rgba(c)

    def save(self, rel: str, size: tuple[int, int] | None = None) -> None:
        big = K.scale2x(self.a)
        if size is not None:
            assert big.shape[1::-1] == tuple(size), (rel, big.shape[1::-1], size)
        Image.fromarray(big, "RGBA").save(os.path.join(ROOT, rel))


def size_of(rel: str) -> tuple[int, int]:
    a = picture_at(rel)
    return a.shape[1], a.shape[0]


# the commit whose pictures the painter starts from (silhouettes, overlays),
# so a second run paints the same pictures as the first
SOURCE_REV = "57db2568"


def picture_at(rel: str, rev: str = SOURCE_REV) -> np.ndarray:
    data = subprocess.run(["git", "show", f"{rev}:{rel}"], cwd=ROOT, capture_output=True, check=True).stdout
    return np.array(Image.open(io.BytesIO(data)).convert("RGBA"))


def art_of(rel: str, rev: str = SOURCE_REV) -> np.ndarray:
    """The picture as it was at [param rev], brought back to the art grid:
    each 2x2 block's most common color (Scale2x only ever borrows a
    neighbour for a corner)."""
    a = picture_at(rel, rev)
    h, w = a.shape[0] // 2, a.shape[1] // 2
    blocks = a[:h * 2, :w * 2].reshape(h, 2, w, 2, 4).transpose(0, 2, 1, 3, 4).reshape(h, w, 4, 4)
    out = np.zeros((h, w, 4), np.uint8)
    keys = blocks.astype(np.int64)
    keys = (keys[..., 0] << 24) | (keys[..., 1] << 16) | (keys[..., 2] << 8) | keys[..., 3]
    for y in range(h):
        for x in range(w):
            vals, counts = np.unique(keys[y, x], return_counts=True)
            best = vals[np.argmax(counts)]
            i = int(np.where(keys[y, x] == best)[0][-1])
            out[y, x] = blocks[y, x, i]
    out[..., 3] = np.where(out[..., 3] >= 128, 255, 0)
    return out


def rng(name: str) -> np.random.Generator:
    return np.random.default_rng(sum(ord(c) * (i + 7) for i, c in enumerate(name)))
