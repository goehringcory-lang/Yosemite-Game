"""Roads for the native 32px ground painter, traced from the terrain grid.

The grid draws a road as a strip of tiles: one or two wide, stepping in
stairs where it runs on a slant, widening for a tile where a driveway or a
pull-out joins it. Blurring that mask gave lumpy roads that bulged at every
driveway, with a stray scrap of double yellow line in each bulge. Here the
road is traced instead: the tile mask is thinned to its middle line, short
spurs (driveways, pull-outs) are cut off, the rest is joined into one line per
road through bends and T junctions and smoothed, and each road is painted at
one steady width (one or two tiles, whichever it mostly is) round that line.
Road tiles the traced road doesn't cover are kept as plain asphalt aprons.

Where a road runs off the map onto the next one (a seam), both maps must
paint it crossing the edge at the same place, at the same width and square
to the edge, or the lines jump and the asphalt steps where they meet. The
grids can't promise that (seam offsets aren't whole tiles, and one map may
draw a road one tile wide that the next draws two), so road_seams.json
(written by road_seams.py) gives each map the crossing both agree on, and
``anchor_end`` bends the last stretch of the traced line to it.

Pure numpy; coordinates are in pixels (x, y), ``T`` pixels to a tile.
"""
from __future__ import annotations

import numpy as np

import field as F

Q = 4  # thinning grid: pixels per tile
SPUR = 2.5  # spurs shorter than this many tiles are driveways, not roads


def _nbrs(P: np.ndarray):
    """The eight neighbours of every pixel of a 0/1 array padded by one,
    clockwise from north."""
    return (P[:-2, 1:-1], P[:-2, 2:], P[1:-1, 2:], P[2:, 2:],
            P[2:, 1:-1], P[2:, :-2], P[1:-1, :-2], P[:-2, :-2])


def thin(mask: np.ndarray) -> np.ndarray:
    """Zhang-Suen thinning to an 8-connected line one pixel wide."""
    img = mask.astype(np.uint8)
    while True:
        changed = False
        for step in (0, 1):
            n = _nbrs(np.pad(img, 1))
            b = sum(v.astype(np.int32) for v in n)
            a = sum(((n[i] == 0) & (n[(i + 1) % 8] == 1)).astype(np.int32) for i in range(8))
            p2, p4, p6, p8 = n[0], n[2], n[4], n[6]
            if step == 0:
                c = ((p2 & p4 & p6) == 0) & ((p4 & p6 & p8) == 0)
            else:
                c = ((p2 & p4 & p8) == 0) & ((p2 & p6 & p8) == 0)
            rm = (img == 1) & (b >= 2) & (b <= 6) & (a == 1) & c
            if rm.any():
                img[rm] = 0
                changed = True
        if not changed:
            break
    # Corners of stairs: a pixel on the inside of an L whose neighbours stay
    # joined without it (8-connectivity number 1) carries nothing; take them
    # out one orientation at a time so a stair keeps one of each pair.
    changed = True
    while changed:
        changed = False
        for i in (0, 2, 4, 6):
            n = _nbrs(np.pad(img, 1))
            b = sum(v.astype(np.int32) for v in n)
            # n is N, NE, E, SE, S, SW, W, NW; Yokoi's number on the complement
            c = [1 - v.astype(np.int32) for v in n]
            nc = sum(c[k] - c[k] * c[(k + 1) % 8] * c[(k + 2) % 8] for k in (0, 2, 4, 6))
            rm = (img == 1) & (b >= 2) & (nc == 1) & (n[i] == 1) & (n[(i + 2) % 8] == 1)
            if rm.any():
                img[rm] = 0
                changed = True
    return img.astype(bool)


def erosion_depth(mask: np.ndarray) -> np.ndarray:
    """How many 4-neighbour erosions each pixel survives, plus one."""
    d = np.zeros(mask.shape, np.int32)
    cur = mask.copy()
    k = 0
    while cur.any():
        k += 1
        d[cur] = k
        P = np.pad(cur, 1, mode="edge")
        cur = cur & P[:-2, 1:-1] & P[2:, 1:-1] & P[1:-1, :-2] & P[1:-1, 2:]
    return d


def _components(mask: np.ndarray) -> list[list[tuple[int, int]]]:
    """8-connected pixel groups of a sparse mask."""
    pts = set(zip(*np.nonzero(mask)))
    out = []
    while pts:
        seed = pts.pop()
        comp = [seed]
        stack = [seed]
        while stack:
            y, x = stack.pop()
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    p = (y + dy, x + dx)
                    if p in pts:
                        pts.remove(p)
                        comp.append(p)
                        stack.append(p)
        out.append(comp)
    return out


def _order(comp: list[tuple[int, int]]) -> list[tuple[int, int]]:
    """A chain's pixels in order from one end."""
    s = set(comp)

    def nb(p):
        return [(p[0] + dy, p[1] + dx) for dy in (-1, 0, 1) for dx in (-1, 0, 1)
                if (dy or dx) and (p[0] + dy, p[1] + dx) in s]

    ends = [p for p in comp if len(nb(p)) <= 1]
    cur = ends[0] if ends else comp[0]
    path = [cur]
    seen = {cur}
    while True:
        nxt = [q for q in nb(cur) if q not in seen]
        if not nxt:
            break
        # straight neighbours first, so stairs aren't skipped
        nxt.sort(key=lambda q: abs(q[0] - cur[0]) + abs(q[1] - cur[1]))
        cur = nxt[0]
        seen.add(cur)
        path.append(cur)
    return path


class Road:
    """One traced road: a polyline (art pixels, x/y), its width in tiles, and
    what each end does: "edge" (runs off the map), "dead" (stops), or a
    junction ("join", with the half width of the road it meets)."""

    def __init__(self, pts: np.ndarray, width: int):
        self.pts = pts
        self.width = width
        # the width at each end where it meets the next map's road (a road
        # one lane wide here, two there, widens toward the seam: radii())
        self.end_width = [width, width]
        self.ends = ["dead", "dead"]
        self.meet = [0.0, 0.0]


def trace(carriage: np.ndarray, T: int, anchors: list | None = None) -> list[Road]:
    """The roads in a tile mask of road (and road bridge) tiles. [param anchors]
    are seam crossings ({"side": [sx, sy], "at": art px along the edge,
    "width": tiles}) that roads running off the map are bent to meet."""
    th, tw = carriage.shape
    pad = 3 * Q
    m = F.upsample(carriage.astype(np.uint8), Q).astype(bool)
    # Roads running off the map keep going in the padding, so their lines
    # reach the edge instead of stopping short of it.
    mp = np.pad(m, pad, mode="edge")
    # Round off the stairs first, so a slanting road thins to one line.
    mp = F.blur(mp.astype(np.float32), Q) > 0.5
    sk = thin(mp)[pad:-pad, pad:-pad]
    depth = erosion_depth(mp)[pad:-pad, pad:-pad]
    H, W = sk.shape
    n = _nbrs(np.pad(sk.astype(np.uint8), 1))
    cnt = sum(v.astype(np.int32) for v in n)
    junc = sk & (cnt >= 3)
    jd = F.box_blur(junc.astype(np.float32), 1) > 0
    groups = _components(sk & jd)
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

    # chains: [path (q pixels), node or None at each end]
    chains = []
    for comp in _components(sk & ~jd):
        path = _order(comp)
        a, b = node_at(path[0]), node_at(path[-1])
        if len(path) == 1 and a is None:
            continue
        chains.append([path, a, b])

    # Junction groups a pixel or two apart (where a thick bend thinned to a
    # small knot) are one junction.
    parent = list(range(len(nodes)))

    def root(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    for path, a, b in chains:
        if a is not None and b is not None and len(path) < Q:
            parent[root(a)] = root(b)
    merged = {}
    for i in range(len(nodes)):
        merged.setdefault(root(i), []).append(nodes[i])
    nodes = [np.mean(merged[root(i)], axis=0) if root(i) == i else None for i in range(len(nodes))]
    for i in range(len(nodes)):
        nodes[i] = np.mean(merged[root(i)], axis=0)
    chains = [[p, None if a is None else root(a), None if b is None else root(b)] for p, a, b in chains
              if not (a is not None and b is not None and (len(p) < Q or root(a) == root(b) and len(p) < 4 * Q))]

    def on_edge(p):
        return p[0] <= 1 or p[1] <= 1 or p[0] >= H - 2 or p[1] >= W - 2

    # Cut off short spurs (driveways and pull-outs), then join roads through
    # the junctions they leave with only two roads in them, and through the
    # straight side of a T.
    for _ in range(3):
        deg = {}
        for c in chains:
            for k in (1, 2):
                if c[k] is not None:
                    deg[c[k]] = deg.get(c[k], 0) + 1
        keep = []
        for c in chains:
            path, a, b = c
            free = [x is None and not on_edge(p) for x, p in ((a, path[0]), (b, path[-1]))]
            spur = (free[0] and b is not None and deg.get(b, 0) >= 3) or (free[1] and a is not None and deg.get(a, 0) >= 3)
            if spur and len(path) < SPUR * Q:
                continue
            keep.append(c)
        chains = keep
        chains = _join(chains, nodes)

    roads = []
    joined_at = {}
    for path, a, b in chains:
        # Through a junction the thinned line bends toward the side road;
        # leave out a road's width either side and run straight across.
        gap = 2 * Q
        drop = set()
        for i, p in enumerate(path):
            if p is None:
                drop.update(range(i - gap, i + gap + 1))
        path = [p for i, p in enumerate(path) if p is not None and (i not in drop or i in (0, len(path) - 1))]
        # A stopping end thins to a curl; cut its last tile and run it on
        # straight instead.
        cut = [x is None and not on_edge(p) and len(path) > 4 * Q for x, p in ((a, path[0]), (b, path[-1]))]
        path = path[Q if cut[0] else 0:len(path) - (Q if cut[1] else 0)]
        yx = np.array(path, np.float32)
        for k in (0, 1):
            if cut[k]:
                e = yx[-1] if k else yx[0]
                f = yx[-1 - 2 * Q] if k else yx[2 * Q]
                d = (e - f) / max(float(np.hypot(*(e - f))), 1e-6)
                ext = e[None, :] + d[None, :] * np.arange(1, Q + 1)[:, None]
                yx = np.vstack([yx, ext]) if k else np.vstack([ext[::-1], yx])
        # node centres at junction ends
        if a is not None:
            yx = np.vstack([nodes[a][None, :], yx])
        if b is not None:
            yx = np.vstack([yx, nodes[b][None, :]])
        dep = np.array([depth[p] for p in path], np.float32)
        wt = 2 if np.median(dep) >= 0.75 * Q else 1
        pts = (yx[:, ::-1] + 0.5) * (T / Q)
        r = Road(_smooth(_resample(pts, 1.0), T * 3), wt)
        for k, (x, p) in enumerate(((a, path[0]), (b, path[-1]))):
            if x is not None:
                r.ends[k] = "join"
                joined_at.setdefault(x, []).append((r, k))
            elif on_edge(p):
                r.ends[k] = "edge"
                anchor_end(r, k, anchors or [], W * T / Q, H * T / Q, T)
                # carry the line on past the map's edge
                d = r.pts[-1] - r.pts[-2] if k else r.pts[0] - r.pts[1]
                d = d / max(np.hypot(*d), 1e-6)
                ext = (r.pts[-1] if k else r.pts[0]) + d * T
                r.pts = np.vstack([r.pts, ext]) if k else np.vstack([ext, r.pts])
        roads.append(r)
    for ends in joined_at.values():
        widest = max(rr.width for rr, _ in ends)
        for rr, k in ends:
            rr.meet[k] = widest * T / 2.0
    return roads


def _side_of(e: np.ndarray, W: float, H: float) -> tuple[int, int]:
    """The map edge a point lies on (the nearest one)."""
    d = {(-1, 0): e[0], (1, 0): W - e[0], (0, -1): e[1], (0, 1): H - e[1]}
    return min(d, key=d.get)


# The maps overlap by two tiles at a seam and the ground shader blends both
# pictures across that band, so a road must already be straight, square to
# the edge and on the agreed line for this far inside the edge (art px, in
# tiles), not only at the edge itself.
STRAIGHT = 3.5
# The middle of the overlap band, in px inside the edge (Seam.OVERLAP / 2),
# where road_seams.py measures the crossing.
MID = 32.0


def anchor_end(r: Road, k: int, anchors: list, W: float, H: float, T: int) -> None:
    """Bends end k of a road running off the map to the seam crossing agreed
    with the next map (if one is near): it runs square to the edge on the
    agreed line for the last STRAIGHT tiles, joined to the traced line by a
    smooth curve, and the road takes the agreed width."""
    pts = r.pts if k else r.pts[::-1]
    e = pts[-1]
    side = _side_of(e, W, H)
    ax = 1 if side[0] != 0 else 0  # along-the-edge coordinate
    best = None
    for a in anchors:
        if tuple(a["side"]) != side:
            continue
        shift = a["at"] - e[ax]
        if abs(shift) <= 3.0 * T and (best is None or abs(shift) < abs(best[1])):
            best = (a, shift)
    if best is None:
        return
    a, shift = best
    r.end_width[k] = max(r.width, int(a["width"]))
    r.pts = bend_to(r.pts, k, a, shift, side, W, H, T, STRAIGHT, 4.0)


def bend_to(pts: np.ndarray, k: int, a: dict, shift: float, side: tuple, W: float, H: float, T: int,
            straight: float, ease: float) -> np.ndarray:
    """A line whose end [param k] runs off the map at [param side], bent to
    the seam crossing [param a] ([param shift] px along the edge from where
    the line crosses it now): straight on the agreed line for the last
    [param straight] tiles, joined to the rest by a curve at least
    [param ease] tiles long. Shared by roads, trails and creeks."""
    pts = pts if k else pts[::-1]
    ax = 1 if side[0] != 0 else 0
    # The agreed line: through the crossing in the middle of the overlap band
    # (MID art px inside the edge), heading the way both maps' lines head
    # there (or square to the edge where they disagree).
    out = np.array(a.get("dir", side), np.float32)
    out = out / max(float(np.hypot(*out)), 1e-6)
    edge = 0.0 if side[1 - ax] < 0 else (W if ax == 1 else H)
    mid = np.zeros(2, np.float32)
    mid[ax] = a["at"]
    mid[1 - ax] = edge - side[1 - ax] * MID
    end = mid + out * (MID / max(abs(float(out[1 - ax])), 0.2))
    stub0 = end - out * straight * T
    # how far back the bend starts: long enough that the turn stays gentle
    L = straight * T + max(ease * T, 5.0 * abs(shift))
    s = arc_length(pts)
    i0 = max(int(np.searchsorted(s, s[-1] - L)), 1)
    p0 = pts[i0]
    t0 = pts[min(i0 + 2, len(pts) - 1)] - pts[max(i0 - 2, 0)]
    t0 = t0 / max(float(np.hypot(*t0)), 1e-6)
    chord = float(np.hypot(*(stub0 - p0)))
    u = np.linspace(0.0, 1.0, max(int(chord), 2))[:, None]
    h00 = 2 * u ** 3 - 3 * u ** 2 + 1
    h10 = u ** 3 - 2 * u ** 2 + u
    h01 = -2 * u ** 3 + 3 * u ** 2
    h11 = u ** 3 - u ** 2
    curve = h00 * p0 + h10 * (t0 * chord) + h01 * stub0 + h11 * (out * chord)
    stub = stub0[None, :] + out[None, :] * np.arange(1.0, straight * T + 0.5)[:, None]
    pts = np.vstack([pts[:i0], curve, stub])
    return pts if k else pts[::-1]


# A road widening to meet a wider one at a seam does it over this many
# tiles before the straight run square to the edge.
TAPER = 12.0


def radii(r: Road, T: int) -> np.ndarray:
    """Half the asphalt's width at each point of a road: its own width, eased
    out to the agreed width toward an end that meets a wider road at a seam
    (full width over the last STRAIGHT tiles, the overlap band and more)."""
    rad = np.full(len(r.pts), r.width * T / 2.0, np.float32)
    s = arc_length(r.pts)
    for k in (0, 1):
        if r.end_width[k] <= r.width:
            continue
        d = (s[-1] - s) if k else s  # distance from this end
        u = np.clip((STRAIGHT * T + TAPER * T - d) / (TAPER * T), 0.0, 1.0)
        u = u * u * (3 - 2 * u)
        rad = np.maximum(rad, r.width * T / 2.0 + (r.end_width[k] - r.width) * T / 2.0 * u)
    return rad


def stamp_road(shape, r: Road, T: int, part: np.ndarray | None = None) -> np.ndarray:
    """The asphalt of a road (or of the [param part] of its points): disks
    along its line, as wide as radii() says."""
    rad = radii(r, T)
    out = np.zeros(shape, bool)
    q = np.round(rad * 2.0) / 2.0  # stamp each half-pixel width once
    if part is not None:
        q = np.where(part, q, -1.0)
    for v in np.unique(q[q >= 0.0]):
        out |= stamp_disks(shape, r.pts[q == v], float(v))
    return out


def _dir(path, nodes, end) -> np.ndarray:
    path = [p for p in path if p is not None]
    p = np.array(path[0] if end == 0 else path[-1], np.float32)
    q = np.array(path[min(2 * Q, len(path) - 1)] if end == 0 else path[max(len(path) - 1 - 2 * Q, 0)], np.float32)
    d = q - p
    return d / max(np.hypot(*d), 1e-6)


def _join(chains, nodes):
    """Join chains that pass straight through a junction into one."""
    while True:
        at = {}
        for i, c in enumerate(chains):
            for k in (1, 2):
                if c[k] is not None:
                    at.setdefault(c[k], []).append((i, k))
        pair = None
        for node, ends in at.items():
            if len(ends) == 2 and ends[0][0] != ends[1][0]:
                pair = ends
            elif len(ends) == 3:
                best = None
                for x in range(3):
                    for y in range(x + 1, 3):
                        (i, ki), (j, kj) = ends[x], ends[y]
                        if i == j:
                            continue
                        di = _dir(chains[i][0], nodes, ki - 1)
                        dj = _dir(chains[j][0], nodes, kj - 1)
                        cos = float(di @ dj)
                        if cos < -0.85 and (best is None or cos < best[0]):
                            best = (cos, [ends[x], ends[y]])
                if best:
                    pair = best[1]
            if pair:
                break
        if not pair:
            return chains
        (i, ki), (j, kj) = pair
        pi, pj = chains[i][0], chains[j][0]
        # orient: i runs into the node, j runs out of it
        if ki == 1:
            pi = pi[::-1]
            ai = chains[i][2]
        else:
            ai = chains[i][1]
        if kj == 2:
            pj = pj[::-1]
            bj = chains[j][1]
        else:
            bj = chains[j][2]
        # None marks the junction passed through, for trace() to straighten
        merged = [pi + [None] + pj, ai, bj]
        chains = [c for k, c in enumerate(chains) if k not in (i, j)] + [merged]


def _resample(pts: np.ndarray, step: float) -> np.ndarray:
    seg = np.hypot(*np.diff(pts, axis=0).T)
    s = np.concatenate([[0.0], np.cumsum(seg)])
    if s[-1] < step:
        return pts
    t = np.arange(0.0, s[-1], step)
    t = np.append(t, s[-1])
    return np.stack([np.interp(t, s, pts[:, 0]), np.interp(t, s, pts[:, 1])], axis=1)


def _smooth(pts: np.ndarray, win: int) -> np.ndarray:
    """A moving average along the line, three times over, ends held."""
    if len(pts) < 5:
        return pts
    out = pts.copy()
    h = win // 2
    for _ in range(3):
        c = np.vstack([np.zeros((1, 2)), np.cumsum(out, axis=0)])
        n = len(out)
        i = np.arange(n)
        r = np.minimum(np.minimum(i, n - 1 - i), h)
        out = (c[i + r + 1] - c[i - r]) / (2 * r + 1)[:, None]
    return out


def stamp_disks(shape, pts: np.ndarray, radius: float) -> np.ndarray:
    """Union of disks of a radius round each point."""
    H, W = shape
    out = np.zeros(shape, bool)
    r = int(np.ceil(radius))
    oy, ox = np.mgrid[-r:r + 1, -r:r + 1]
    keep = (oy + 0.5) ** 2 + (ox + 0.5) ** 2 <= radius ** 2
    oy, ox = oy[keep], ox[keep]
    # points closer than a pixel add nothing
    p = np.unique(np.floor(pts).astype(np.int32), axis=0)
    for chunk in range(0, len(p), 512):
        q = p[chunk:chunk + 512]
        ys = (q[:, 1][:, None] + oy[None, :]).ravel()
        xs = (q[:, 0][:, None] + ox[None, :]).ravel()
        ok = (ys >= 0) & (ys < H) & (xs >= 0) & (xs < W)
        out[ys[ok], xs[ok]] = True
    return out


def reach_lots(r: Road, lots: np.ndarray, T: int) -> None:
    """A road that stops just short of a lot (or a walk) runs on into it a
    tile, so it meets the lot square instead of ending in a round cap."""
    H, W = lots.shape
    for k in (0, 1):
        if r.ends[k] != "dead":
            continue
        end = r.pts[-1] if k else r.pts[0]
        d = end - (r.pts[-2] if k else r.pts[1])
        d = d / max(np.hypot(*d), 1e-6)
        hit = False
        for step in range(0, 3 * T):
            x, y = (end + d * step).astype(int)
            if 0 <= y < H and 0 <= x < W and lots[y, x]:
                hit = True
                break
        if not hit:
            continue
        ext = end[None, :] + d[None, :] * np.arange(1, T * 2 + 1)[:, None]
        r.pts = np.vstack([r.pts, ext]) if k else np.vstack([ext[::-1], r.pts])
        r.ends[k] = "lot"


def offset_line(pts: np.ndarray, d: float) -> np.ndarray:
    """The line moved sideways by d pixels (to its right, looking along it)."""
    t = np.gradient(pts, axis=0)
    t = t / np.maximum(np.hypot(t[:, 0], t[:, 1]), 1e-6)[:, None]
    nrm = np.stack([-t[:, 1], t[:, 0]], axis=1)
    return pts + nrm * d


def arc_length(pts: np.ndarray) -> np.ndarray:
    return np.concatenate([[0.0], np.cumsum(np.hypot(*np.diff(pts, axis=0).T))])
