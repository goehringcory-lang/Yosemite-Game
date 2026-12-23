"""Creeks for the native 32px ground painter, traced from the terrain grid.

The grid draws a creek as a line of single tiles, many of them touching only
at their corners. Rounding that mask off pinched the water at every corner,
so a creek came out as a string of beads with grass between them. Here a
creek is traced the way a trail is (see trails.py): the tiles are thinned to
their middle line, the line is smoothed, and the water is laid along it as
one ribbon that swells into pools and narrows through riffles. It runs on
into the river or lake it joins, up to the road or trail it passes under, and
straight off the map's edge, where the next area's half carries on.

Creek ground four tiles across or more (a braided flat, a big pool) keeps its
tiles, rounded well off.

Pure numpy; coordinates are in art pixels (x, y), ``T`` art pixels to a tile.
"""
from __future__ import annotations

import numpy as np

import field as F
import roads as RD
import trails as TR

HALF = 14.5  # half the water's width, in pixels (a tile is 32)
SWELL = 0.7  # how much wider a pool runs than a riffle, as a share of HALF
RAGGED = 0.34  # how far the banks wander in and out, as a share of HALF
POOL = 1.5  # how much wider again it runs through a pool of the grid's
EDGE_RUN = 56.0  # over this many pixels by the map's edge the width is HALF


def trace(creek: np.ndarray, into: np.ndarray, T: int) -> list[TR.Trail]:
    """The creeks in a tile mask of creek tiles. [param into]: tiles a creek
    runs up to and under (rivers, lakes, roads, trails)."""
    H, W = creek.shape[0] * T, creek.shape[1] * T
    out = TR.trace(creek, into, T, tight=True)
    for c in out:
        for k in (0, 1):
            if c.ends[k] == "edge":
                _square_to_edge(c, k, W, H, T)
    return out


def _square_to_edge(c: TR.Trail, k: int, W: int, H: int, T: int) -> None:
    """Turns the last tile of a creek that leaves the map to run straight at
    the edge, through the middle of the tile it leaves by: the next map's
    creek is traced from its own tiles and meets this one there."""
    pts = c.pts if k else c.pts[::-1]
    inside = (pts[:, 0] >= 0) & (pts[:, 0] < W) & (pts[:, 1] >= 0) & (pts[:, 1] < H)
    if inside.sum() < 4:
        return
    last = int(np.nonzero(inside)[0][-1])
    x, y = pts[last]
    gaps = {(-1, 0): x, (1, 0): W - x, (0, -1): y, (0, 1): H - y}
    dx, dy = min(gaps, key=gaps.get)
    mid = (np.floor(pts[last] / T) + 0.5) * T
    back = max(last - int(T * 1.5), 0)
    n = T * 2
    # out along the edge's own line, from a tile inside it to a tile beyond
    gate = np.array([W if dx > 0 else 0.0 if dx < 0 else mid[0], H if dy > 0 else 0.0 if dy < 0 else mid[1]])
    run = gate[None, :] + np.array([dx, dy])[None, :] * np.linspace(-T * 0.5, T * 1.5, n)[:, None]
    body = np.vstack([pts[:back + 1], run])
    body = RD._smooth(RD._resample(body, 1.0), int(T * 0.9))
    c.pts = body if k else body[::-1]


def water(creeks: list[TR.Trail], tiles: np.ndarray, T: int, shape, slow: np.ndarray,
          quick: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Where the creeks' water is, and how far in from its bank each pixel
    lies (0 at the bank, 1 on the middle line). [param slow], [param quick]:
    two noise fields (0..1) that swell the ribbon into pools and fray its
    banks."""
    H, W = shape
    # A pool in the grid is a block of three tiles by three or so: the ribbon
    # swells to about its size and back, rather than the block showing.
    crowd = F.blur(F.upsample(tiles.astype(np.float32), T), 40)
    pool = np.clip((crowd - 0.38) * 3.2, 0.0, 1.0)
    across = np.full((H, W), 9.0, np.float32)
    for c in creeks:
        pts = c.pts
        if len(pts) == 0:
            continue
        s = RD.arc_length(pts)
        L = s[-1]
        ix = np.clip(pts[:, 0].astype(int), 0, W - 1)
        iy = np.clip(pts[:, 1].astype(int), 0, H - 1)
        rim = np.minimum(np.minimum(pts[:, 0], W - pts[:, 0]), np.minimum(pts[:, 1], H - pts[:, 1]))
        free = np.clip(rim / EDGE_RUN, 0.0, 1.0)
        half = HALF * (1.0 + (slow[iy, ix] - 0.5) * SWELL * free) * (1.0 + pool[iy, ix] * POOL)
        for k in (0, 1):
            if c.ends[k] != "dead":
                continue
            # a creek that starts or sinks narrows away over a tile and a half
            from_end = (L - s) if k else s
            half = half * np.sqrt(np.clip((from_end + 6.0) / (T * 1.5), 0.0, 1.0))
        # stamped wide enough for the banks to wander, then cut back to them
        half = np.maximum(half, 1.5) * (1.0 + RAGGED * 0.5)
        r = int(half.max()) + 2
        x0, y0 = np.clip(pts.min(axis=0).astype(int) - r, 0, (W - 1, H - 1))
        x1, y1 = np.clip(pts.max(axis=0).astype(int) + r + 1, 1, (W, H))
        one = np.full((y1 - y0, x1 - x0), 9.0, np.float32)
        TR._stamp(one, pts - (x0, y0), half)
        sub = across[y0:y1, x0:x1]
        np.minimum(sub, one * (1.0 + RAGGED * 0.5), out=sub)
    yy, xx = np.ogrid[0:H, 0:W]
    edge = np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy)).astype(np.float32)
    fray = (quick - 0.5) * RAGGED * np.clip(edge / 40.0, 0.0, 1.0)
    wet = across <= 1.0 + fray
    # Creek ground four tiles or more both ways (a braided flat) keeps its
    # tiles, rounded well off.
    P = np.pad(tiles, 1)
    full = tiles.copy()
    for dy in (0, 1, 2):
        for dx in (0, 1, 2):
            full &= P[dy:dy + tiles.shape[0], dx:dx + tiles.shape[1]]
    square = full[:-1, :-1] & full[1:, :-1] & full[:-1, 1:] & full[1:, 1:]
    if square.any():
        grow = np.zeros_like(tiles)
        for ty, tx in zip(*np.nonzero(square)):
            grow[max(ty - 1, 0):ty + 3, max(tx - 1, 0):tx + 3] = True
        flat = F.blur(F.upsample((grow & tiles).astype(np.float32), T), 26) - fray * 0.4
        wet |= flat > 0.5
        across = np.where(flat > 0.5, np.minimum(across, 2.0 - 2.0 * flat), across)
    # rounds in the corners where two creeks meet, no pinholes left between
    wet |= F.blur(wet.astype(np.float32), 5) > 0.5
    inner = np.clip(1.0 - across / np.maximum(1.0 + fray, 0.1), 0.0, 1.0)
    return wet, np.where(wet, inner, 0.0).astype(np.float32)
