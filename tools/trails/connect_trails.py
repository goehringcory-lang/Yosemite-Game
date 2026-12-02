#!/usr/bin/env python3
"""Joins up the worn trails in every outdoor area's terrain grid, so the
trails painted from it (tools/art32/ground32/paint.py) run unbroken from
one way out to the next.

The builders drew trails as single tiles stepping in stairs where a trail
runs on a slant, and many steps only touch at a corner. The painter rounds
each tile off, so a stair that only touches at corners came out as a string
of separate blobs. The wilderness use trails dropped tiles at random as they
faded, which left scattered scraps. And a few trails stopped a tile or three
short of the exit or trail post they lead to. This:

1. fills the corner of every stair step whose tiles only touch diagonally
   (the side that isn't blocked, water or rock),
2. closes gaps of up to GAP tiles between pieces of trail (and between a
   trail and a road, walk or bridge), and takes up scraps of trail too small
   to follow that lie on their own,
3. runs the trail on to every trail exit, seam and trail post it stops
   short of (A* over the ground, round blocked cells, water and the feet of
   trees and rocks).

It only ever changes tiles to TRAIL (or a scrap of TRAIL back to the ground
round it), in the Ground layer of scenes/regions/<id>.tscn. Running it again
changes nothing. tests/trail_paths_test.gd checks the result.

    godot --headless --path . res://tools/trails/trail_dump.tscn -- DUMP_DIR
    godot --headless --path . res://tools/art32/ground32/dump.tscn -- GROUND_DUMP_DIR
    python3 tools/trails/connect_trails.py DUMP_DIR GROUND_DUMP_DIR [--dry] [region ids]

Then repaint the changed grounds (see docs/TRAILS.md).
"""
from __future__ import annotations

import base64
import heapq
import json
import os
import re
import struct
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))

(FOREST, MEADOW, WET_MEADOW, FOOTHILL, FIR, SUBALPINE, SCRUB, GRANITE, CLIFF, TALUS, SCREE,
 RIVER, LAKE, CREEK, FALLS, SAND, ROAD, PARKING, BRIDGE, TRAIL, PAVED, CAMP, SNOW, ALPINE,
 LAWN, BUILT) = range(26)
PATH = (ROAD, PARKING, BRIDGE, TRAIL, PAVED, CAMP, BUILT)
# What the painter draws as a way you follow (camp and built ground is a plaza
# you cross, not a way): pieces of these have to join up on their own.
STRICT = (ROAD, PARKING, BRIDGE, TRAIL, PAVED)
# A piece of way this big (tiles) is long enough to show, so it's joined on.
PIECE = 6
SOLID = (CLIFF, TALUS, SCREE, RIVER, LAKE, FALLS)
WATER = (RIVER, LAKE, CREEK, FALLS)
GAP = 3
SCRAP = 3
# How far (path cost) a parking lot's driveway may run to reach a road.
LOT_REACH = 14.0
# Areas whose trails are drawn by their own painter from their builder's
# layout, which this keeps in step by changing the same tiles.
WORDS = ("Trail", "trail", "Path", "path", "JMT", "Muir")


def is_trail_way(e: dict) -> bool:
    """Does this way out leave by a trail (rather than a road or a door)?"""
    if e.get("drive_to") or e.get("travel_to") or e.get("stop_region"):
        return False
    text = e.get("label", "") + " " + e.get("name", "")
    return any(w in text for w in WORDS)


class Area:
    def __init__(self, d: dict, sprites: list):
        self.d = d
        self.id = d["id"]
        self.w, self.h, self.T = d["w"], d["h"], d["tile"]
        self.g = np.array(d["kinds"], np.int32).reshape(self.h, self.w)
        self.orig = self.g.copy()
        self.blocked = np.array(d["blocked"], bool).reshape(self.h, self.w)
        # where a tree, rock or building stands (its foot), which a new trail goes round
        self.feet = np.zeros((self.h, self.w), bool)
        for s in sprites:
            if not s.get("visible", True) or s.get("z", 0) < -5:
                continue
            tx, ty = int(s["x"] // self.T), int(s["y"] // self.T)
            if 0 <= tx < self.w and 0 <= ty < self.h:
                self.feet[ty, tx] = True
        self.log: list[str] = []

    # ------------------------------------------------------------ helpers

    def path(self) -> np.ndarray:
        return np.isin(self.g, PATH)

    def can_be_trail(self, y: int, x: int) -> bool:
        return (0 <= y < self.h and 0 <= x < self.w and not self.blocked[y, x]
                and self.g[y, x] not in SOLID + WATER) or self.ford(y, x)

    def ford(self, y: int, x: int) -> bool:
        """A shallow creek a trail can cross (as a footbridge or stones)."""
        return 0 <= y < self.h and 0 <= x < self.w and not self.blocked[y, x] and self.g[y, x] == CREEK

    def cost(self, y: int, x: int) -> float:
        k = self.g[y, x]
        if k in PATH:
            return 0.3
        c = 1.0
        if k in (WET_MEADOW, MEADOW):
            c = 1.6
        if k in (GRANITE, SNOW):
            c = 1.3
        if k == CREEK:
            c = 8.0
        if self.feet[y, x]:
            c += 12.0
        # a new way shouldn't hug the map's edge
        if min(x, y, self.w - 1 - x, self.h - 1 - y) < 2:
            c += 1.2
        # keep a tile off blocked ground where there's room
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            yy, xx = y + dy, x + dx
            if 0 <= yy < self.h and 0 <= xx < self.w and (self.blocked[yy, xx] or self.g[yy, xx] in SOLID):
                c += 0.6
        return c

    def components(self, mask: np.ndarray) -> tuple[np.ndarray, int]:
        lab = np.zeros(mask.shape, np.int32)
        n = 0
        for y, x in zip(*np.nonzero(mask)):
            if lab[y, x]:
                continue
            n += 1
            stack = [(y, x)]
            lab[y, x] = n
            while stack:
                cy, cx = stack.pop()
                for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
                    yy, xx = cy + dy, cx + dx
                    if 0 <= yy < self.h and 0 <= xx < self.w and mask[yy, xx] and not lab[yy, xx]:
                        lab[yy, xx] = n
                        stack.append((yy, xx))
        return lab, n

    def astar(self, starts: list, goal: np.ndarray, limit: float) -> list | None:
        """Cheapest 4-connected way from any start cell to any goal cell,
        over cells that can be trail (and the starts and goals themselves)."""
        gy, gx = np.nonzero(goal)
        if len(gy) == 0:
            return None
        goals = set(zip(gy.tolist(), gx.tolist()))
        best = {}
        prev = {}
        heap = []
        for s in starts:
            best[s] = 0.0
            heapq.heappush(heap, (0.0, s))
        while heap:
            c, cur = heapq.heappop(heap)
            if c > best.get(cur, 1e18) or c > limit:
                continue
            if cur in goals and cur not in starts:
                out = [cur]
                while out[-1] in prev:
                    out.append(prev[out[-1]])
                return out[::-1]
            y, x = cur
            for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
                nb = (y + dy, x + dx)
                if not (0 <= nb[0] < self.h and 0 <= nb[1] < self.w):
                    continue
                if nb not in goals and not self.can_be_trail(*nb):
                    continue
                nc = c + self.cost(*nb)
                if nc < best.get(nb, 1e18):
                    best[nb] = nc
                    prev[nb] = cur
                    heapq.heappush(heap, (nc, nb))
        return None

    def lay(self, cells, why: str, kind: int = TRAIL) -> int:
        n = 0
        for y, x in cells:
            if self.g[y, x] not in PATH and self.can_be_trail(y, x):
                self.g[y, x] = BRIDGE if self.g[y, x] == CREEK else kind
                n += 1
        if n:
            self.log.append(f"{why}: {n} tiles")
        return n

    # ------------------------------------------------------------ passes

    def fill_corners(self) -> None:
        added = 0
        for _ in range(4):
            p = self.path()
            t = self.g == TRAIL
            changed = False
            for y in range(self.h - 1):
                for x in range(self.w):
                    for dx in (1, -1):
                        x2 = x + dx
                        if not (0 <= x2 < self.w):
                            continue
                        a, b = (y, x), (y + 1, x2)
                        if not (p[a] and p[b]) or not (t[a] or t[b]):
                            continue
                        c1, c2 = (y, x2), (y + 1, x)
                        if p[c1] or p[c2]:
                            continue
                        opts = [c for c in (c1, c2) if self.can_be_trail(*c)]
                        if not opts:
                            continue
                        c = min(opts, key=lambda q: (self.cost(*q), q))
                        self.g[c] = BRIDGE if self.g[c] == CREEK else TRAIL
                        p[c] = True
                        added += 1
                        changed = True
            if not changed:
                break
        if added:
            self.log.append(f"stair corners: {added} tiles")

    def close_gaps(self) -> None:
        for _ in range(300):
            p = self.path()
            lab, n = self.components(p)
            if n < 2:
                return
            done = False
            # smallest trail pieces first
            sizes = np.bincount(lab.ravel(), minlength=n + 1)
            order = sorted(range(1, n + 1), key=lambda i: sizes[i])
            for i in order:
                mine = lab == i
                if not (mine & (self.g == TRAIL)).any():
                    continue
                others = p & ~mine
                # only near neighbours: a ring of GAP + 1 around this piece
                near = _dilate(mine, GAP + 1) & others
                if not near.any():
                    continue
                # from the piece's loose ends only, so a trail running beside
                # a road isn't stitched to it all along
                P = np.pad(p, 1)
                deg = P[:-2, 1:-1].astype(int) + P[2:, 1:-1] + P[1:-1, :-2] + P[1:-1, 2:]
                ys, xs = np.nonzero(mine & (deg <= 1) & _dilate(near, GAP + 1))
                if len(ys) == 0:
                    continue
                way = self.astar(list(zip(ys.tolist(), xs.tolist())), near, GAP + 1.5 + 12)
                if way is None:
                    continue
                new = [c for c in way if not p[c]]
                if 0 < len(new) <= GAP + 1 and self.lay(new, "gap"):
                    done = True
                    break
            if not done:
                return

    def drop_scraps(self, keep: np.ndarray) -> None:
        p = self.path()
        lab, n = self.components(p)
        dropped = 0
        for i in range(1, n + 1):
            mine = lab == i
            if mine.sum() > SCRAP or (mine & keep).any() or not (self.g[mine] == TRAIL).all():
                continue
            if (_dilate(mine, GAP + 1) & p & ~mine).any():
                continue
            for y, x in zip(*np.nonzero(mine)):
                self.g[y, x] = self._ground_round(y, x)
                dropped += 1
        if dropped:
            self.log.append(f"scraps taken up: {dropped} tiles")

    def _ground_round(self, y: int, x: int) -> int:
        votes = {}
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                yy, xx = y + dy, x + dx
                if 0 <= yy < self.h and 0 <= xx < self.w:
                    k = int(self.orig[yy, xx])
                    if k not in PATH and k not in WATER + SOLID:
                        votes[k] = votes.get(k, 0) + 1
        return max(votes, key=votes.get) if votes else int(self.orig[y, x]) if self.orig[y, x] != TRAIL else FOREST

    def ways(self) -> list[dict]:
        """Every way out that a trail should reach: the cells it covers."""
        out = []
        T = self.T
        for e in self.d["exits"]:
            seam = "seam" in e
            if not seam and not is_trail_way(e):
                continue
            if seam and not is_trail_way(e):
                continue
            x, y, w, h = e["rect"]
            x0, y0 = int(max(0, x) // T), int(max(0, y) // T)
            x1, y1 = int(np.ceil(min(self.w * T, x + w) / T)), int(np.ceil(min(self.h * T, y + h) / T))
            cells = np.zeros((self.h, self.w), bool)
            cells[max(0, min(y0, self.h - 1)):max(y1, y0 + 1), max(0, min(x0, self.w - 1)):max(x1, x0 + 1)] = True
            out.append({"name": e["name"], "cells": cells, "reach": 1})
        for dr in self.d["doors"]:
            if not is_trail_way(dr):
                continue
            tx, ty = int(dr["x"] // T), int(dr["y"] // T)
            cells = np.zeros((self.h, self.w), bool)
            cells[max(0, ty - 1):ty + 2, max(0, tx - 1):tx + 2] = True
            out.append({"name": dr["name"], "cells": cells, "reach": 1})
        return out

    def reach_ways(self) -> None:
        for way in self.ways():
            cells = way["cells"]
            p = self.path()
            if (_dilate(cells, way["reach"]) & p).any():
                continue
            starts = [c for c in zip(*[a.tolist() for a in np.nonzero(cells)]) if self.can_be_trail(*c)]
            if not starts:
                self.log.append(f"{way['name']}: no ground to lay a trail on")
                continue
            route = self.astar(starts, p, 60.0)
            if route is None:
                self.log.append(f"{way['name']}: no way to the trails")
                continue
            self.lay([c for c in route if not p[c]], f"trail on to {way['name']}")

    def join_ways(self) -> None:
        """Every way out on the same network: a piece of trail that leads to
        an exit but not on to the rest is joined to the nearest of it."""
        for _ in range(8):
            p = self.path()
            lab, n = self.components(p)
            if n < 2:
                return
            sizes = np.bincount(lab.ravel(), minlength=n + 1)
            sizes[0] = 0
            main = int(np.argmax(sizes))
            loose = set()
            for way in self.ways():
                hit = set(np.unique(lab[_dilate(way["cells"], 1)]).tolist()) - {0}
                if hit and main not in hit:
                    loose |= hit
            if not loose:
                return
            i = min(loose, key=lambda k: sizes[k])
            mine = lab == i
            ys, xs = np.nonzero(mine)
            route = self.astar(list(zip(ys.tolist(), xs.tolist())), p & ~mine, 40.0)
            if route is None:
                self.log.append(f"piece of {sizes[i]} tiles: no way to the rest")
                return
            if not self.lay([c for c in route if not p[c]], "joined to the network"):
                return

    def link_lots(self) -> None:
        """A parking lot, or a lot's trailhead, that touches no road gets a
        short driveway (a few tiles of ROAD, which the painter keeps as an
        asphalt apron) out to the nearest road; a lot with no road near gets
        trail to the nearest path instead."""
        for _ in range(12):
            lab, n = self.components(self.g == PARKING)
            road = self.g == ROAD
            done = False
            for i in range(1, n + 1):
                mine = lab == i
                if (_dilate(mine, 1) & road).any():
                    continue
                ys, xs = np.nonzero(mine)
                starts = list(zip(ys.tolist(), xs.tolist()))
                route = self.astar(starts, road & ~mine, LOT_REACH) if road.any() else None
                kind = ROAD
                if route is None:
                    p = self.path() & ~mine
                    if (_dilate(mine, 1) & p).any():
                        continue
                    route = self.astar(starts, p, LOT_REACH)
                    kind = TRAIL
                if route is None:
                    self.log.append(f"parking lot at ({xs.min()}, {ys.min()}): no road or path within reach")
                    continue
                new = [c for c in route if not self.path()[c]]
                # The painter only draws a road tile as asphalt where it touches
                # a lot or lies on a traced road, so a driveway of more than
                # one tile is laid as parking (a strip of the lot).
                if kind == ROAD and len(new) > 1:
                    kind = PARKING
                if not new and kind != TRAIL:
                    # the way to the road is a bit of trail: make it the driveway
                    new = [c for c in route if self.g[c] == TRAIL]
                    for c in new:
                        self.g[c] = ROAD if len(new) == 1 else PARKING
                    if new:
                        self.log.append(f"driveway from a parking lot: {len(new)} trail tiles made road")
                        done = True
                        break
                    continue
                if self.lay(new, "driveway from a parking lot" if kind != TRAIL else "trail from a parking lot", kind):
                    done = True
                    break
            if not done:
                return


    # ---------------------------------------------------- roads and lots

    def strict(self) -> np.ndarray:
        return np.isin(self.g, STRICT)

    def lay_as(self, cells, kind: int, why: str) -> int:
        """Lay [param kind] on the cells (over camp and built ground too,
        which a way crosses) that aren't already a way. A creek becomes a
        footbridge."""
        n = 0
        for y, x in cells:
            if self.g[y, x] in STRICT or self.blocked[y, x] or self.g[y, x] in SOLID:
                continue
            self.g[y, x] = BRIDGE if self.g[y, x] == CREEK and kind == TRAIL else kind
            n += 1
        if n:
            self.log.append(f"{why}: {n} tiles")
        return n

    def reach_lots(self) -> None:
        """A parking lot touches its road: a lot that stops short of the road
        it belongs to is grown out to it (two tiles wide, like a drive in)."""
        for _ in range(12):
            lab, n = self.components(self.g == PARKING)
            road = np.isin(self.g, (ROAD, PAVED))
            if not road.any():
                return
            done = False
            for i in range(1, n + 1):
                mine = lab == i
                if (_dilate(mine, 1) & road).any():
                    continue
                if not (_dilate(mine, 8) & road).any():
                    continue
                ys, xs = np.nonzero(mine)
                route = self.astar(list(zip(ys.tolist(), xs.tolist())), road, 14.0)
                if route is None:
                    continue
                cells = [c for c in route if not mine[c] and not road[c]]
                wide = set(cells)
                # a second row beside the drive, on the side away from blocked ground
                for y, x in cells:
                    for dy, dx in ((0, 1), (1, 0)):
                        c = (y + dy, x + dx)
                        if len(cells) and 0 <= c[0] < self.h and 0 <= c[1] < self.w and self.can_be_trail(*c) \
                                and self.g[c] not in WATER and not road[c]:
                            wide.add(c)
                            break
                if self.lay_as(sorted(wide), PARKING, "lot grown out to its road"):
                    done = True
                    break
            if not done:
                return

    def join_pieces(self) -> None:
        """Every piece of road or trail long enough to see (PIECE tiles), or
        leading to a way out, is on the one network: a piece that stands
        apart is joined to the nearest of the rest, over camp and built
        ground and across a creek by footbridge."""
        for _ in range(16):
            lab, n = self.components(self.strict())
            if n < 2:
                return
            sizes = np.bincount(lab.ravel(), minlength=n + 1)
            sizes[0] = 0
            with_way = set()
            for way in self.ways():
                with_way |= set(np.unique(lab[_dilate(way["cells"], 1)]).tolist()) - {0}
            wanted = {i for i in range(1, n + 1) if sizes[i] >= PIECE or i in with_way}
            if len(wanted) < 2:
                return
            # the network is the biggest piece; the rest join onto it
            main = max(wanted, key=lambda k: sizes[k])
            lone = sorted(wanted - {main}, key=lambda k: sizes[k])
            progressed = False
            for i in lone:
                mine = lab == i
                goal = self.strict() & ~mine
                ys, xs = np.nonzero(mine)
                route = self.astar(list(zip(ys.tolist(), xs.tolist())), goal, 45.0)
                if route is None:
                    self.log.append(f"piece of {sizes[i]} tiles at {ys[0]},{xs[0]}: no way to the rest")
                    continue
                kind = PARKING if (self.g[mine] == PARKING).all() else TRAIL
                if self.lay_as([c for c in route if not self.strict()[c]], kind, f"piece of {sizes[i]} tiles joined on"):
                    progressed = True
                    break
            if not progressed:
                return

    def keep_mask(self) -> np.ndarray:
        keep = np.zeros((self.h, self.w), bool)
        for way in self.ways():
            keep |= _dilate(way["cells"], 2)
        return keep

    def run(self) -> None:
        self.fill_corners()
        self.close_gaps()
        self.drop_scraps(self.keep_mask())
        self.reach_ways()
        self.join_ways()
        self.link_lots()
        self.fill_corners()
        self.reach_lots()
        self.join_pieces()
        self.fill_corners()


def _edge_cells(a: Area, side, lo: float, hi: float, depth: int = 2) -> list[tuple[float, int, int]]:
    """Way tiles in the outer [param depth] tiles of [param a] on [param side],
    between lo and hi along the edge (pixels): (along, y, x)."""
    out = []
    T = a.T
    for k in range(depth):
        for i in range(a.h if side[0] else a.w):
            y, x = (i, a.w - 1 - k if side[0] > 0 else k) if side[0] else (a.h - 1 - k if side[1] > 0 else k, i)
            c = (i + 0.5) * T
            if lo <= c <= hi and a.g[y, x] in PATH:
                out.append((c, y, x))
    return out


def _cluster(cells, near: float) -> float | None:
    """The middle of the run of way tiles nearest [param near]."""
    if not cells:
        return None
    cs = sorted({c for c, _, _ in cells})
    runs, cur = [], [cs[0]]
    for c in cs[1:]:
        if c - cur[-1] <= 40:
            cur.append(c)
        else:
            runs.append(cur)
            cur = [c]
    runs.append(cur)
    best = min(runs, key=lambda r: abs((r[0] + r[-1]) / 2 - near))
    return (best[0] + best[-1]) / 2


def align_seams(areas: dict) -> None:
    """Where a trail runs over a seam onto the next map, the two maps' trails
    meet at the same spot along the edge: the later map's last tiles are
    moved over to meet the first's."""
    for aid in sorted(areas):
        a = areas[aid]
        for e in a.d["exits"]:
            seam = e.get("seam")
            bid = e.get("target_region", "")
            if not seam or bid not in areas or bid < aid or not is_trail_way(e):
                continue
            b = areas[bid]
            side = tuple(seam["side"])
            axis = 1 if side[0] else 0  # along: y on an east/west edge
            at = seam["point"][axis]
            off = seam["offset"][axis]
            ca = _cluster(_edge_cells(a, side, at - 200, at + 200), at)
            bcells = _edge_cells(b, (-side[0], -side[1]), at - off - 260, at - off + 260)
            cb = _cluster(bcells, at - off)
            if ca is None or cb is None:
                continue
            shift = int(round((ca - (cb + off)) / b.T))
            if shift == 0:
                continue
            bside = (-side[0], -side[1])
            moved = [(y, x) for c, y, x in _edge_cells(b, bside, cb - 48, cb + 48, 3) if b.g[y, x] == TRAIL]
            for y, x in moved:
                b.g[y, x] = b._ground_round(y, x)
            for y, x in moved:
                yy, xx = (y + shift, x) if side[0] else (y, x + shift)
                if b.can_be_trail(yy, xx):
                    b.g[yy, xx] = BRIDGE if b.g[yy, xx] == CREEK else TRAIL
            b.log.append(f"seam with {aid}: last tiles moved {shift} to meet its trail")
            b.fill_corners()
            b.close_gaps()


LINE = (ROAD, PARKING, BRIDGE, TRAIL, PAVED)
SEAM_SLACK = 20.0
# Areas drawn as one picture of their own (the homestead's yard paths are not the grid).
SKIP = ("lamon_homestead",)


def _runs(a: Area, side, lo: float, hi: float) -> list[tuple[float, float]]:
    """Runs of trail, road, walk or bridge tiles in the outer two tiles of
    [param a] on [param side], between lo and hi along the edge (pixels):
    (start, end) of each, joined across gaps of one tile."""
    T = a.T
    along = set()
    for k in range(2):
        for i in range(a.h if side[0] else a.w):
            y, x = (i, a.w - 1 - k if side[0] > 0 else k) if side[0] else (a.h - 1 - k if side[1] > 0 else k, i)
            c = (i + 0.5) * T
            if lo <= c <= hi and a.g[y, x] in LINE:
                along.add(c)
    runs: list[list[float]] = []
    for c in sorted(along):
        if runs and c - runs[-1][1] <= 40:
            runs[-1][1] = c
        else:
            runs.append([c, c])
    return [(r[0], r[1]) for r in runs]


def _overlap(p, q) -> bool:
    return p[0] - SEAM_SLACK <= q[1] and q[0] - SEAM_SLACK <= p[1]


def mate_seams(areas: dict) -> None:
    """Every trail, road or walk that runs to the edge of a map at a seam
    carries on over it: where one map has a way at the edge and the next has
    none at that spot, the next map's way is laid from the edge on to its
    nearest trail, road or walk."""
    for aid in sorted(areas):
        a = areas[aid]
        if aid in SKIP:
            continue
        for e in a.d["exits"]:
            seam = e.get("seam")
            bid = e.get("target_region", "")
            if not seam or bid not in areas or bid in SKIP or bid < aid:
                continue
            b = areas[bid]
            side = tuple(seam["side"])
            bside = (-side[0], -side[1])
            axis = 1 if side[0] else 0
            off = seam["offset"][axis]
            lo, hi = seam["span"]
            ra = _runs(a, side, lo, hi)
            rb = [(x + off, y + off) for x, y in _runs(b, bside, lo - off, hi - off)]
            for src, dst, runs_src, runs_dst, d_side, d_off in ((a, b, ra, rb, bside, off), (b, a, rb, ra, side, 0.0)):
                for run in runs_src:
                    if any(_overlap(run, q) for q in runs_dst):
                        continue
                    dst.carry_on(src.id, d_side, run[0] - d_off, run[1] - d_off, e.get("name", ""))


def _carry_on(self: Area, other: str, side, lo: float, hi: float, name: str) -> None:
    """Lay a way in the outer tiles of this area on [param side] from lo to hi
    (pixels along the edge) and on to the nearest way."""
    T = self.T
    starts = []
    cells = []
    for i in range(self.h if side[0] else self.w):
        c = (i + 0.5) * T
        if not lo - T / 2 + 1 <= c <= hi + T / 2 - 1:
            continue
        for k in range(2):
            y, x = (i, self.w - 1 - k if side[0] > 0 else k) if side[0] else (self.h - 1 - k if side[1] > 0 else k, i)
            cells.append((y, x))
            if k == 1 and self.can_be_trail(y, x):
                starts.append((y, x))
    if not starts:
        self.log.append(f"seam with {other} ({name}): its way has no ground to carry on over")
        return
    n = self.lay(cells, f"seam with {other}: way carried on over the edge")
    p = self.path()
    own = np.zeros((self.h, self.w), bool)
    for c in cells:
        own[c] = True
    goal = p & ~_dilate(own, 1)
    route = self.astar(starts, goal, 120.0)
    if route is None:
        self.log.append(f"seam with {other} ({name}): no way on to the trails")
        return
    self.lay([c for c in route if not self.path()[c]], f"seam with {other}: way on to the trails")


Area.carry_on = _carry_on


def _dilate(m: np.ndarray, r: int) -> np.ndarray:
    out = m.copy()
    for _ in range(r):
        P = np.pad(out, 1)
        out = out | P[:-2, 1:-1] | P[2:, 1:-1] | P[1:-1, :-2] | P[1:-1, 2:] | P[:-2, :-2] | P[:-2, 2:] | P[2:, :-2] | P[2:, 2:]
    return out


def write_scene(rid: str, g: np.ndarray, orig: np.ndarray) -> bool:
    path = os.path.join(ROOT, "scenes", "regions", rid + ".tscn")
    text = open(path, encoding="utf-8").read()
    at = text.index('[node name="Ground"')
    m = re.compile(r'tile_map_data = PackedByteArray\("([^"]*)"\)').search(text, at)
    raw = bytearray(base64.b64decode(m.group(1)))
    changed = 0
    for k in range(2, len(raw), 12):
        x, y, src, ax, ay, alt = struct.unpack_from("<hhHHHH", raw, k)
        if 0 <= y < g.shape[0] and 0 <= x < g.shape[1] and g[y, x] != orig[y, x] and ay == orig[y, x]:
            struct.pack_into("<hhHHHH", raw, k, x, y, src, (x * 7 + y * 13) % 4, int(g[y, x]), alt)
            changed += 1
    if not changed:
        return False
    data = base64.b64encode(bytes(raw)).decode()
    text = text[:m.start(1)] + data + text[m.end(1):]
    open(path, "w", encoding="utf-8").write(text)
    return True


def main() -> None:
    args = sys.argv[1:]
    dry = "--dry" in args
    args = [a for a in args if a != "--dry"]
    if len(args) < 2:
        print(__doc__)
        sys.exit(1)
    dump_dir, ground_dir = args[0], args[1]
    wanted = set(args[2:])
    changed = []
    areas = {}
    for name in sorted(os.listdir(dump_dir)):
        if not name.endswith(".json"):
            continue
        rid = name[:-5]
        d = json.load(open(os.path.join(dump_dir, name)))
        gp = os.path.join(ground_dir, name)
        sprites = json.load(open(gp))["sprites"] if os.path.exists(gp) else []
        a = Area(d, sprites)
        a.run()
        areas[rid] = a
    align_seams(areas)
    mate_seams(areas)
    for a in areas.values():
        a.fill_corners()
    for rid, a in areas.items():
        if wanted and rid not in wanted:
            continue
        if (a.g != a.orig).any():
            print(rid)
            for line in a.log:
                print("   ", line)
            if not dry and write_scene(rid, a.g, a.orig):
                changed.append(rid)
    print("changed:", " ".join(changed))


if __name__ == "__main__":
    main()
