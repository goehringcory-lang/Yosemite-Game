#!/usr/bin/env python3
"""Finds where the painted rivers, creeks and lakes of two areas laid side by
side don't meet: for each seam (from tools/seams/export_seams.tscn), looks
along the line where one map's picture ends over the other (each map's own
edge, both ways round) and counts how far along it one picture shows water
and the other doesn't.

    godot --headless --path . res://tools/seams/export_seams.tscn -- /tmp/seams.json
    python3 tools/seams/water_paint_audit.py /tmp/seams.json [--min 16] [--json out.json]

Prints the pairs worst first: px of edge with water, px where they disagree,
and the stretches (in the first area's pixels along the edge). Water is told
from the ground picture's colour (blue-green over red), so a blue-grey rock
or a lake's ice can count; it is a guide for where to look.
"""

from __future__ import annotations

import json
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
import morph_seams as ms  # noqa: E402

# How far in from each map's edge the line looked at sits (px).
INSET = 6


def water_mask(rgb: np.ndarray) -> np.ndarray:
    r, g, b = (rgb[..., i].astype(int) for i in range(3))
    return (b > r + 25) & (g > r + 10)


_pics: dict = {}


def picture(area: str) -> np.ndarray:
    if area not in _pics:
        text = open(ms.scene_path(area)).read()
        _pics[area] = water_mask(np.array(Image.open(ms.art_path(text)).convert("RGB")))
    return _pics[area]


def sample(mask: np.ndarray, xs: np.ndarray, ys: np.ndarray) -> np.ndarray:
    h, w = mask.shape
    ok = (xs >= 0) & (xs < w) & (ys >= 0) & (ys < h)
    out = np.full(xs.shape, -1, dtype=int)
    out[ok] = mask[ys[ok], xs[ok]]
    return out


def compare(seam: dict) -> dict:
    a, b = seam["region"], seam["neighbor"]
    A, B = picture(a), picture(b)
    sx, sy = seam["side"]
    ox, oy = seam["offset"]
    bx, by, bw, bh = seam["bounds"]
    nx, ny, nw, nh = seam["neighbor_bounds"]
    vertical = sx != 0
    lo = max(by, ny) if vertical else max(bx, nx)
    hi = min(by + bh, ny + nh) if vertical else min(bx + bw, nx + nw)
    t = np.arange(int(lo), int(hi))
    lines = []
    # A's own edge, and B's own edge, each a little inside its map
    edge_a = (bx + bw if sx > 0 else bx) if vertical else (by + bh if sy > 0 else by)
    edge_b = (nx if sx > 0 else nx + nw) if vertical else (ny if sy > 0 else ny + nh)
    step = sx if vertical else sy
    for across in (edge_a - step * INSET - (1 if step > 0 else 0), edge_b + step * INSET - (1 if step < 0 else 0)):
        if vertical:
            xs, ys = np.full(t.shape, int(across)), t
        else:
            xs, ys = t, np.full(t.shape, int(across))
        wa = sample(A, xs, ys)
        wb = sample(B, xs - int(ox), ys - int(oy))
        both = (wa >= 0) & (wb >= 0)
        lines.append((wa, wb, both))
    water = 0
    bad = np.zeros(t.shape, dtype=bool)
    for wa, wb, both in lines:
        water = max(water, int((both & ((wa == 1) | (wb == 1))).sum()))
        bad |= both & (wa != wb)
    # stretches, ignoring specks shorter than 4 px
    runs = []
    i = 0
    while i < len(t):
        if bad[i]:
            j = i
            while j < len(t) and bad[j]:
                j += 1
            if j - i >= 4:
                runs.append((int(t[i]), int(t[j - 1])))
            i = j
        else:
            i += 1
    return {"pair": "%s > %s" % (a, b), "region": a, "neighbor": b, "side": [sx, sy],
            "water": water, "bad": int(sum(r[1] - r[0] + 1 for r in runs)), "runs": runs}


def main() -> None:
    args = sys.argv[1:]
    seams = json.load(open(args[0]))
    least = int(args[args.index("--min") + 1]) if "--min" in args else 16
    done = set()
    results = []
    for s in seams:
        key = tuple(sorted((s["region"], s["neighbor"])))
        if key in done:
            continue
        done.add(key)
        res = compare(s)
        if res["water"] > 0:
            results.append(res)
    results.sort(key=lambda r: -r["bad"])
    for r in results:
        if r["bad"] >= least:
            side = {(-1, 0): "west", (1, 0): "east", (0, -1): "north", (0, 1): "south"}[tuple(r["side"])]
            print("%-46s %-5s water %4d  off %4d  %s" % (r["pair"], side, r["water"], r["bad"],
                  " ".join("%d-%d" % x for x in r["runs"][:6])))
    print("total off: %d px over %d pairs with water at the edge" % (sum(r["bad"] for r in results), len(results)))
    if "--json" in args:
        json.dump(results, open(args[args.index("--json") + 1], "w"), indent=1)


if __name__ == "__main__":
    main()
