"""Trails for the native 32px ground painter, traced from the terrain grid.

The grid draws a trail as a line of single tiles, stepping in stairs where it
runs on a slant. Blurring that mask (as the painter did) rounded every step
off on its own, so a slanting trail came out as a chain of blobs, pinched or
broken where two steps only touched at a corner, and a trail on sand, the
same tan as the tread, barely showed at all. Here the trail is traced like a
road (see roads.py): the tile mask is rounded off and thinned to its middle
line, split into stretches between junctions, smoothed, and painted at one
steady width round that line, so a stair becomes one clean slanting path
that runs on through its junctions, off the map's edge where it leaves,
into the road or walk it meets, and tapers out where it stops.

Wide trail ground (a trailhead's apron, three tiles or more across) keeps
the rounded tile mask.

Pure numpy; coordinates are in art pixels (x, y), ``T`` art pixels to a tile.
"""
from __future__ import annotations

import numpy as np

import field as F
import roads as RD

Q = 4  # thinning grid: pixels per tile
HALF = 5.6  # half the tread's width, in art pixels (a tile is 16)
EDGE = 1.6  # the worn, darker rim inside the tread's edge
TAPER = 22.0  # a trail that stops narrows over this many pixels


class Trail:
    """One traced stretch of trail: a polyline (art pixels, x/y) and what each
    end does: "edge" (runs off the map), "join" (meets another stretch or
    a road), or "dead" (stops)."""

    def __init__(self, pts: np.ndarray, wide: bool = False):
        self.pts = pts
        self.ends = ["dead", "dead"]
        # two tiles wide in the grid (the Valley's broad paths): a broader tread
        self.half = HALF * (1.55 if wide else 1.0)


def trace(trail: np.ndarray, anchors: np.ndarray, T: int) -> list[Trail]:
    """The trails in a tile mask of trail tiles. [param anchors]: tiles of
    other ways (roads, walks, bridges, camps) a trail can run into."""
    th, tw = trail.shape
    pad = 3 * Q
    m = F.upsample(trail.astype(np.uint8), Q).astype(bool)
    mp = np.pad(m, pad, mode="edge")
    mp = F.blur(mp.astype(np.float32), Q) > 0.42
    sk = RD.thin(mp)[pad:-pad, pad:-pad]
    depth = RD.erosion_depth(F.upsample(trail.astype(np.uint8), Q).astype(bool))
    H, W = sk.shape
    n = RD._nbrs(np.pad(sk.astype(np.uint8), 1))
    cnt = sum(v.astype(np.int32) for v in n)
    junc = sk & (cnt >= 3)
    jd = F.box_blur(junc.astype(np.float32), 1) > 0
    groups = RD._components(sk & jd)
    nodes = [np.mean(c, axis=0) for c in groups]
    node_px = {}
    for i, c in enumerate(groups):
        for p in c:
            node_px[p] = i

    def node_at(p):
        for dy in (-2, -1, 0, 1, 2):
            for dx in (-2, -1, 0, 1, 2):
                q = (p[0] + dy, p[1] + dx)
                if q in node_px:
                    return node_px[q]
        return None

    def on_edge(p):
        return p[0] <= 1 or p[1] <= 1 or p[0] >= H - 2 or p[1] >= W - 2

    chains = []
    for comp in RD._components(sk & ~jd):
        path = RD._order(comp)
        chains.append([path, node_at(path[0]), node_at(path[-1])])
    # Thinning leaves whiskers at the corners of fat bends: a stretch with
    # one loose end shorter than a tile, off a junction, is one.
    deg = {}
    for _, a, b in chains:
        for x in (a, b):
            if x is not None:
                deg[x] = deg.get(x, 0) + 1
    keep = []
    for c in chains:
        path, a, b = c
        loose = [x is None and not on_edge(p) for x, p in ((a, path[0]), (b, path[-1]))]
        if any(loose) and (a is not None or b is not None) and len(path) < 1.5 * Q:
            continue
        keep.append(c)
    chains = keep
    # A junction left with only two stretches is a bend: join them.
    chains = RD._join(chains, nodes)

    anchor_px = F.upsample(anchors.astype(np.uint8), T).astype(bool)
    out = []
    for path, a, b in chains:
        path = [p for p in path if p is not None]
        if not path:
            continue
        yx = np.array(path, np.float32)
        if a is not None:
            yx = np.vstack([nodes[a][None, :], yx])
        if b is not None:
            yx = np.vstack([yx, nodes[b][None, :]])
        if len(yx) == 1 and a is None and b is None:
            continue
        pts = (yx[:, ::-1] + 0.5) * (T / Q)
        pts = RD._resample(pts, 1.0)
        dep = np.array([depth[p] for p in path], np.float32)
        tr = Trail(RD._smooth(pts, int(T * 2.5)) if len(pts) >= 5 else pts, float(np.median(dep)) >= 0.75 * Q)
        for k, (x, p) in enumerate(((a, path[0]), (b, path[-1]))):
            if x is not None:
                tr.ends[k] = "join"
            elif on_edge(p):
                tr.ends[k] = "edge"
                _extend(tr, k, T * 2)
        for k in (0, 1):
            if tr.ends[k] != "dead":
                continue
            if _runs_into(tr, k, anchor_px, T):
                tr.ends[k] = "join"
            else:
                # thinning eats into a stopping end: give it back
                _extend(tr, k, T * 0.5)
        out.append(tr)
    return out


def _end_dir(tr: Trail, k: int) -> np.ndarray:
    pts = tr.pts
    if len(pts) < 2:
        return np.array([1.0, 0.0])
    j = min(8, len(pts) - 1)
    d = pts[-1] - pts[-1 - j] if k else pts[0] - pts[j]
    return d / max(float(np.hypot(*d)), 1e-6)


def _extend(tr: Trail, k: int, length: float) -> None:
    d = _end_dir(tr, k)
    end = tr.pts[-1] if k else tr.pts[0]
    ext = end[None, :] + d[None, :] * np.arange(1, int(length) + 1)[:, None]
    tr.pts = np.vstack([tr.pts, ext]) if k else np.vstack([ext[::-1], tr.pts])


def _runs_into(tr: Trail, k: int, anchor_px: np.ndarray, T: int) -> bool:
    """A trail that stops at a road, walk or bridge runs on into it."""
    H, W = anchor_px.shape
    d = _end_dir(tr, k)
    end = tr.pts[-1] if k else tr.pts[0]
    for step in range(0, int(T * 2.2)):
        x, y = (end + d * step).astype(int)
        if 0 <= y < H and 0 <= x < W and anchor_px[y, x]:
            _extend(tr, k, step + 4)
            return True
    # or beside it
    x, y = end.astype(int)
    r = int(T * 0.9)
    if anchor_px[max(0, y - r):y + r + 1, max(0, x - r):x + r + 1].any():
        return True
    return False


def paint_mask(trails: list[Trail], tiles: np.ndarray, T: int, shape, wobble: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Where the tread is, and how far across it each pixel lies (0 on the
    middle line, 1 at the edge). [param wobble]: a slow field (0..1) that
    widens and narrows the tread a little."""
    H, W = shape
    across = np.full((H, W), 9.0, np.float32)
    for tr in trails:
        pts = tr.pts
        if len(pts) == 0:
            continue
        s = RD.arc_length(pts)
        L = s[-1]
        half = np.full(len(pts), tr.half, np.float32)
        for k in (0, 1):
            if tr.ends[k] != "dead":
                continue
            from_end = (L - s) if k else s
            t = np.clip(from_end / TAPER, 0.0, 1.0)
            half = np.minimum(half, tr.half * (0.45 + 0.55 * t))
        ix = np.clip(pts[:, 0].astype(int), 0, W - 1)
        iy = np.clip(pts[:, 1].astype(int), 0, H - 1)
        half = half * (0.9 + 0.2 * wobble[iy, ix])
        _stamp(across, pts, half)
    tread = across <= 1.0
    # Wide trail ground (aprons three tiles across) keeps its rounded tiles.
    P = np.pad(tiles, 1)
    full = tiles.copy()
    for dy in (0, 1, 2):
        for dx in (0, 1, 2):
            full &= P[dy:dy + tiles.shape[0], dx:dx + tiles.shape[1]]
    if full.any():
        grow = full.copy()
        P = np.pad(full, 1)
        for dy in (0, 1, 2):
            for dx in (0, 1, 2):
                grow |= P[dy:dy + tiles.shape[0], dx:dx + tiles.shape[1]]
        wide = F.blur(F.upsample((grow & tiles).astype(np.float32), T), 6) > 0.5
        across = np.where(wide & ~tread, 0.5, across)
        tread |= wide
    return tread, np.clip(across, 0.0, 1.0)


def _stamp(across: np.ndarray, pts: np.ndarray, half: np.ndarray) -> None:
    """For each pixel within [param half] of the line, the least share of
    the way out to the edge, across every point of the line."""
    H, W = across.shape
    r = int(np.ceil(half.max())) + 1
    oy, ox = np.mgrid[-r:r + 1, -r:r + 1]
    oy = oy.ravel()
    ox = ox.ravel()
    q = np.floor(pts).astype(np.int32)
    _, first = np.unique(q, axis=0, return_index=True)
    first.sort()
    for chunk in range(0, len(first), 256):
        idx = first[chunk:chunk + 256]
        px = pts[idx]
        hh = half[idx]
        ys = (q[idx, 1][:, None] + oy[None, :])
        xs = (q[idx, 0][:, None] + ox[None, :])
        d = np.hypot(xs + 0.5 - px[:, 0:1], ys + 0.5 - px[:, 1:2]) / hh[:, None]
        ok = (ys >= 0) & (ys < H) & (xs >= 0) & (xs < W) & (d <= 1.0)
        ys, xs, d = ys[ok], xs[ok], d[ok].astype(np.float32)
        np.minimum.at(across, (ys, xs), d)
