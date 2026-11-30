#!/usr/bin/env python3
"""Takes up the trees whose picture stands across a road (found by
road_trees.tscn), from the area scenes and from the flora plant.py added.

The builders kept tree spots clear of the road tiles, but the view looks down
from the south, so a tall pine a tile or two below a road paints its trunk and
crown right across the asphalt (more of them since tools/art32/stand_props.py
stood the pictures on their spots). Real roads run through a cleared strip,
so these trees go, with their collision.

    godot --headless --path . res://tools/flora/road_trees.tscn -- /tmp/road_trees.json
    python3 tools/flora/road_trees.py /tmp/road_trees.json

Then repaint the grounds of the areas it changed, so the contact shadows
painted under the trees go too: dump the areas (ground32/dump.tscn) before and
after, paint both with ground32/paint.py --out, and where the committed ground
still equals the "before" painting take the "after" one. Tuolumne Meadows and
Tenaya Lake take their roads from tools/art32/ground32/own_roads.py instead.
"""
from __future__ import annotations

import json
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
HEADER = re.compile(r'^\[node name="([^"]+)"')
PARENT = re.compile(r' parent="([^"]*)"')


def drop(path: str, nodes: set[str]) -> int:
    """Removes nodes (paths relative to the scene root) and their children."""
    lines = open(path).read().split("\n")
    out = []
    skipping = False
    gone = 0
    for line in lines:
        if line.startswith("["):
            skipping = False
            m = HEADER.match(line)
            if m:
                pm = PARENT.search(line)
                name, parent = m.group(1), pm.group(1) if pm else None
                full = name if parent in (None, ".") else parent + "/" + name
                if parent is not None and (full in nodes or any(full.startswith(n + "/") for n in nodes)):
                    skipping = True
                    if full in nodes:
                        gone += 1
        if not skipping:
            out.append(line)
    # a removed block leaves its blank separator behind; collapse doubles
    text = re.sub(r"\n{3,}", "\n\n", "\n".join(out))
    open(path, "w").write(text)
    return gone


def main() -> None:
    found = json.load(open(sys.argv[1]))
    by_file: dict[str, set[str]] = {}
    for t in found:
        rel = ("scenes/regions/dressing/flora/%s.tscn" if t["file"] == "flora" else "scenes/regions/%s.tscn") % t["region"]
        by_file.setdefault(rel, set()).add(t["node"])
    for rel, nodes in sorted(by_file.items()):
        gone = drop(os.path.join(ROOT, rel), nodes)
        print(f"{rel}: took up {gone} of {len(nodes)} trees")


if __name__ == "__main__":
    main()
