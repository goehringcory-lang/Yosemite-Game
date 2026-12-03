#!/usr/bin/env python3
"""Where each road crosses a seam onto the next map, agreed by both maps.

Two maps laid side by side each trace their own roads from their own grids,
so a road running from one onto the other met it a few pixels (or two tiles)
off, at a slant, or one lane wide against two: the lines jumped and the
asphalt stepped at the seam. This traces every map's roads (without
anchors), pairs the ends that run off the edge at each seam, and writes the
crossing both should paint: halfway between the two, at the wider width.
paint.py (and own_roads.py, through it) bends each road's last stretch to it
(roads.anchor_end).

    godot --headless --path . res://tools/art32/ground32/dump.tscn -- /tmp/ground
    godot --headless --path . res://tools/trails/trail_dump.tscn -- /tmp/trails
    python3 tools/art32/ground32/road_seams.py /tmp/ground /tmp/trails

writes road_seams.json beside this script; repaint the maps it changes.
`--check` prints every pair's mismatch as the pictures stand (anchors on).
"""
from __future__ import annotations

import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, ".."))

import paint as P  # noqa: E402
import roads as RD  # noqa: E402

# The two-tile band the maps overlap in at a seam (Seam.OVERLAP).
BAND = 64.0
# Roads whose headings over the seam differ by more than this (degrees) are
# turned square to the edge instead of sharing a heading.
TURN = 20.0
# Ends further apart than this along the edge aren't the same road.
MATCH = 96.0


def edge_ends(dump: dict) -> tuple[list, float, float]:
    """(point, outward heading, width) of every road end running off the map,
    in game px."""
    p = P.Painter(dump)
    out = []
    if np.isin(p.grid, (P.ROAD, P.BRIDGE)).any():
        p._road_layout()
        for r in p.roads:
            pts = r.pts * 2.0
            for k in (0, 1):
                if r.ends[k] != "edge":
                    continue
                # where the line crosses the middle of the two-tile band the
                # maps overlap in (Seam.OVERLAP), and its heading over the band
                q = pts if k else pts[::-1]
                side = RD._side_of(q[-1], p.W * 2, p.H * 2)
                ax = 1 if side[0] != 0 else 0
                edge = 0.0 if (side[0] < 0 or side[1] < 0) else (p.W * 2 if ax == 1 else p.H * 2)
                depth = np.abs(q[:, 1 - ax] - edge)  # distance inside the edge
                e = _at_depth(q, depth, BAND / 2)
                d = _at_depth(q, depth, 0.0) - _at_depth(q, depth, BAND + 32)
                d = d / max(float(np.hypot(*d)), 1e-6)
                out.append((e, d, r.end_width[k]))
    return out, p.W * 2.0, p.H * 2.0


def _at_depth(q: np.ndarray, depth: np.ndarray, want: float) -> np.ndarray:
    """The point on the line's last stretch lying [param want] px inside the
    edge (q runs toward the edge, so depth falls along it)."""
    for i in range(len(q) - 1, 0, -1):
        if depth[i - 1] >= want >= depth[i] or depth[i - 1] <= want <= depth[i]:
            t = (want - depth[i]) / (depth[i - 1] - depth[i]) if depth[i - 1] != depth[i] else 0.0
            return q[i] + (q[i - 1] - q[i]) * t
    return q[-1]


def on_side(e, W, H, side) -> bool:
    m = BAND / 2 + 8
    if side[0] > 0:
        return e[0] > W - m
    if side[0] < 0:
        return e[0] < m
    if side[1] > 0:
        return e[1] > H - m
    return e[1] < m


def pairs(ground: str, trails: str):
    """Every road crossing a seam: (a, b, side, offset, a's end, b's end)."""
    cache: dict = {}

    def ends(rid):
        if rid not in cache:
            f = os.path.join(ground, rid + ".json")
            cache[rid] = edge_ends(json.load(open(f))) if os.path.exists(f) else None
        return cache[rid]

    seen = set()
    for name in sorted(os.listdir(trails)):
        t = json.load(open(os.path.join(trails, name)))
        a = t["id"]
        for ex in t["exits"]:
            s = ex.get("seam")
            b = ex.get("target_region", "")
            if not s or not b:
                continue
            side = tuple(int(v) for v in s["side"])
            key = (a, b, side) if a < b else (b, a, (-side[0], -side[1]))
            if key in seen:
                continue
            seen.add(key)
            ea, eb = ends(a), ends(b)
            if not ea or not eb:
                continue
            off = np.array(s["offset"], float)
            ax = 1 if side[0] != 0 else 0
            lo, hi = s["span"]
            A = [x for x in ea[0] if on_side(x[0], ea[1], ea[2], side) and lo - 32 <= x[0][ax] <= hi + 32]
            B = [x for x in eb[0] if on_side(x[0], eb[1], eb[2], (-side[0], -side[1]))
                 and lo - 32 <= x[0][ax] + off[ax] <= hi + 32]
            for x in A:
                m = min(B, key=lambda y: abs(y[0][ax] + off[ax] - x[0][ax]), default=None)
                if m is None or abs(m[0][ax] + off[ax] - x[0][ax]) > MATCH:
                    yield a, b, side, off, x, None
                    continue
                yield a, b, side, off, x, m
            for y in B:
                if not any(abs(y[0][ax] + off[ax] - x[0][ax]) <= MATCH for x in A):
                    yield b, a, (-side[0], -side[1]), -off, y, None


def main() -> None:
    args = sys.argv[1:]
    check = "--check" in args
    args = [a for a in args if a != "--check"]
    ground, trails = args[:2]
    if not check:
        P.ROAD_SEAMS.clear()
    regions: dict = {}
    bad = 0
    for a, b, side, off, x, m in pairs(ground, trails):
        ax = 1 if side[0] != 0 else 0
        if m is None:
            print(f"lone  {a} -> {b}: road at {x[0][ax]:.0f} meets no road")
            continue
        at_a = x[0][ax]
        at_b = m[0][ax] + off[ax]
        bend = float(np.degrees(np.arccos(np.clip(-(x[1] @ m[1]), -1.0, 1.0))))
        flag = abs(at_a - at_b) > 2.0 or x[2] != m[2] or bend > 6.0
        bad += flag
        print(f"{'BAD ' if flag else 'ok  '}  {a} -> {b}: {at_a:.0f} vs {at_b:.0f} (gap {at_b - at_a:+.0f}) "
              f"w{x[2]}/w{m[2]} bend {bend:.0f} deg")
        mid = round((at_a + at_b) / 2.0)
        w = max(x[2], m[2])
        ea = {"side": list(side), "at": mid, "width": w, "to": b}
        eb = {"side": [-side[0], -side[1]], "at": mid - off[ax], "width": w, "to": a}
        # Roads that already head the same way over the seam keep that
        # heading (only the line is shared); ones that don't run square.
        if bend <= TURN:
            d = x[1] - m[1]
            d = d / max(float(np.hypot(*d)), 1e-6)
            ea["dir"] = [round(float(d[0]), 4), round(float(d[1]), 4)]
            eb["dir"] = [-ea["dir"][0], -ea["dir"][1]]
        regions.setdefault(a, []).append(ea)
        regions.setdefault(b, []).append(eb)
    if check:
        print(f"{bad} bad")
        sys.exit(1 if bad else 0)
    for v in regions.values():
        v.sort(key=lambda d: (d["to"], d["side"], d["at"]))
        for d in v:
            d["at"] = round(float(d["at"]), 1)
    out = {"_note": "Where each road crosses a seam onto the next map, agreed by both maps (game px along the "
                    "edge, in the map's own frame). Written by road_seams.py; paint.py bends roads to meet them.",
           "regions": dict(sorted(regions.items()))}
    with open(os.path.join(HERE, "road_seams.json"), "w") as f:
        json.dump(out, f, indent=1)
        f.write("\n")
    print("wrote road_seams.json:", sum(len(v) for v in regions.values()) // 2, "crossings")


if __name__ == "__main__":
    main()
