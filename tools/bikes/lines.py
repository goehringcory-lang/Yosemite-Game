"""The Valley's bike paths as lines (data/park/bike_paths.json): the smooth
line through each path's knots, and the tiles it covers. Shared by the tool
that lays the tiles (lay_bike_paths.py) and the ground painter
(tools/art32/ground32/paint.py), so the paint and the tiles agree."""
from __future__ import annotations

import json
import os

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
DATA = os.path.join(ROOT, "data", "park", "bike_paths.json")

# How far from a knot its bend begins, at most (px).
BEND = 128.0
# A tile belongs to a path when its middle is this near the line: every tile
# the line runs through, and the corner of each step on a slant.
TILE_REACH = 31.0


def load() -> dict:
    with open(DATA, encoding="utf-8") as f:
        return json.load(f)


def resample(pts: np.ndarray, step: float) -> np.ndarray:
    """The polyline [param pts] as points [param step] px apart."""
    seg = np.hypot(*np.diff(pts, axis=0).T)
    s = np.concatenate([[0.0], np.cumsum(seg)])
    n = max(int(round(s[-1] / step)), 1)
    want = np.linspace(0.0, s[-1], n + 1)
    return np.stack([np.interp(want, s, pts[:, k]) for k in (0, 1)], axis=1)


def curve(knots: list, step: float = 1.0) -> np.ndarray:
    """The line through [param knots] with each bend eased: it leaves the
    straight up to BEND px before a knot (never past the middle of the
    stretch) and swings round to the next."""
    p = np.array(knots, np.float64)
    out = [p[0]]
    for i in range(1, len(p) - 1):
        a, b, c = p[i - 1], p[i], p[i + 1]
        la, lc = np.hypot(*(a - b)), np.hypot(*(c - b))
        r = min(BEND, la / 2.0, lc / 2.0)
        start = b + (a - b) / la * r
        end = b + (c - b) / lc * r
        for t in np.linspace(0.0, 1.0, 24):
            out.append(start * (1 - t) ** 2 + b * 2 * t * (1 - t) + end * t ** 2)
    out.append(p[-1])
    pts = np.array(out)
    keep = np.concatenate([[True], np.hypot(*np.diff(pts, axis=0).T) > 1e-6])
    return resample(pts[keep], step)


def distance(line: np.ndarray, x: np.ndarray, y: np.ndarray) -> np.ndarray:
    """How far each point (x, y) is from [param line] (points close together)."""
    best = np.full(x.shape, np.inf)
    for px, py in line:
        best = np.minimum(best, np.hypot(x - px, y - py))
    return best


def tiles(line: np.ndarray, w: int, h: int, T: int = 32) -> np.ndarray:
    """The tiles of a map [param w] by [param h] that a path covers."""
    ty, tx = np.mgrid[0:h, 0:w]
    out = distance(line[::4], (tx + 0.5) * T, (ty + 0.5) * T) <= TILE_REACH
    for px, py in line:
        x, y = int(px // T), int(py // T)
        if 0 <= x < w and 0 <= y < h:
            out[y, x] = True
    return out


def runs(mask: np.ndarray) -> list:
    """A tile mask as [row, first, last] runs."""
    out = []
    for y in range(mask.shape[0]):
        xs = np.nonzero(mask[y])[0]
        if len(xs):
            for run in np.split(xs, np.nonzero(np.diff(xs) > 1)[0] + 1):
                out.append([int(y), int(run[0]), int(run[-1])])
    return out


def mask(rows: list, w: int, h: int) -> np.ndarray:
    out = np.zeros((h, w), bool)
    for y, a, b in rows:
        out[y, a:b + 1] = True
    return out
