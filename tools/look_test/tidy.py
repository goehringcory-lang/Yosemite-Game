"""Small clean-up passes on sprites, at the art-pixel grain (2x2 screen px).

- dedither: checkerboard dither and lone speckles become flat colour, so a
  plant or a prop reads as a few clean shapes;
- shorten: the tall meadow plants (grass, lupine, corn lily) lose evenly
  spread rows from their upper part, so they stand about knee to hip high
  next to a person instead of shoulder high, on the same canvas and foot;
- outline: a one-art-pixel dark outline of the sprite's own darkest tone
  where it is missing, so props have the same edge the people have.
"""
from __future__ import annotations

import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "art32"))
from pixel32 import scale2x  # noqa: E402


def to_art(arr: np.ndarray) -> np.ndarray:
    a = arr[0::2, 0::2]
    b, c, d = arr[0::2, 1::2], arr[1::2, 0::2], arr[1::2, 1::2]
    agree = np.all(b == c, -1) & np.all(c == d, -1) & ~np.all(a == b, -1)
    out = a.copy()
    out[agree] = b[agree]
    return out


def _lum(a: np.ndarray) -> np.ndarray:
    return a[..., 0] * 0.299 + a[..., 1] * 0.587 + a[..., 2] * 0.114


def _eq(x: np.ndarray, y: np.ndarray) -> np.ndarray:
    return np.all(x == y, axis=-1)


def dedither(art: np.ndarray, passes: int = 2) -> np.ndarray:
    out = art.copy()
    for _ in range(passes):
        p = np.pad(out, ((1, 1), (1, 1), (0, 0)), mode="edge")
        c = p[1:-1, 1:-1]
        up, dn, lf, rt = p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]
        ul, ur, dl, dr = p[:-2, :-2], p[:-2, 2:], p[2:, :-2], p[2:, 2:]
        opaque = c[..., 3] > 0
        # checker: the four sides agree with each other, the corners with me
        checker = _eq(up, dn) & _eq(lf, rt) & _eq(up, lf) & ~_eq(c, up) & _eq(ul, c) & _eq(dr, c) & (up[..., 3] > 0)
        # take the darker of the two, so stems and shaded parts stay shaded
        darker = _lum(up.astype(np.float64)) < _lum(c.astype(np.float64))
        m = opaque & checker & darker
        out = np.where(m[..., None], up, out)
        # lone speckle: all eight neighbours agree on another colour
        p = np.pad(out, ((1, 1), (1, 1), (0, 0)), mode="edge")
        c = p[1:-1, 1:-1]
        up, dn, lf, rt = p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]
        lone = _eq(up, dn) & _eq(lf, rt) & _eq(up, lf) & ~_eq(c, up) & (up[..., 3] > 0) & (c[..., 3] > 0)
        out = np.where(lone[..., None], up, out)
    return out


def shorten(art: np.ndarray, keep: float) -> np.ndarray:
    """Drop evenly spread rows from the upper 75% of the drawing (art px),
    keeping the foot where it is."""
    rows = np.nonzero(art[..., 3].max(axis=1) > 0)[0]
    if len(rows) < 6:
        return art
    top, bot = rows[0], rows[-1]
    height = bot - top + 1
    drop_n = int(round(height * (1.0 - keep)))
    upper = np.arange(top, top + int(height * 0.75))
    if drop_n <= 0 or len(upper) <= drop_n:
        return art
    drop = set(upper[np.linspace(1, len(upper) - 2, drop_n).astype(int)].tolist())
    kept = [r for r in range(art.shape[0]) if r not in drop]
    body = art[kept]
    out = np.zeros_like(art)
    out[art.shape[0] - body.shape[0]:] = body
    return out


def outline(art: np.ndarray, color: tuple[int, int, int]) -> np.ndarray:
    a = art[..., 3] > 0
    p = np.pad(a, 1)
    near = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
    ring = near & ~a
    out = art.copy()
    out[ring] = (*color, 255)
    return out


def edge_darken(art: np.ndarray, amount: float = 0.55) -> np.ndarray:
    """The sprite's own edge pixels pulled toward a dark, slightly cool tone
    where they are lighter than that: a crisp silhouette without growing it."""
    a = art[..., 3] > 0
    p = np.pad(a, 1)
    edge = a & ~(p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:])
    out = art.astype(np.float64)
    dark = np.array([34.0, 30.0, 38.0])
    out[edge, :3] = out[edge, :3] * (1 - amount) + dark * amount
    return np.clip(np.round(out), 0, 255).astype(np.uint8)


def up(art: np.ndarray) -> np.ndarray:
    return scale2x(art)
