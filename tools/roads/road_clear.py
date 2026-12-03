#!/usr/bin/env python3
"""Clears the roads: applies the plan tools/roads/road_clear.tscn writes
(tests/road_clear.gd finds what stands on the painted asphalt).

    godot --headless --path . res://tools/roads/road_clear.tscn -- /tmp/road_clear.json [areas...]
    python3 tools/roads/road_clear.py /tmp/road_clear.json

A plant or tree on the road is taken out of the scene it was saved in (the
area's scene, or the understory tools/flora/plant.py planted). Anything else
moves to the roadside: a node in its scene (a person by their offset from
their spot), a find, rock note, sketch spot or vista by its "pos" in
data/park/. Entries marked "none" (made in code, or no open ground near)
are printed for fixing by hand. Run the scan again afterwards: it should
find nothing.
"""
from __future__ import annotations

import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "flora"))
import clear_spots as CS  # noqa: E402
import road_trees as RT  # noqa: E402


def move_trailhead(e: dict, dx: float, dy: float) -> None:
    """Moves a trailhead sign by its "pos" in data/park/trailheads.json."""
    path = os.path.join(CS.ROOT, "data/park/trailheads.json")
    text = open(path).read()
    pid = e["spot"][len("Trailhead_"):]
    line = re.search(r'^.*"id":\s*"%s".*$' % re.escape(pid), text, re.M)
    p = re.search(r'"pos":\s*\[([-\d.]+),\s*([-\d.]+)\]', line.group(0))
    x, y = float(p.group(1)) + dx, float(p.group(2)) + dy
    new = line.group(0)[:p.start()] + '"pos":[%.1f,%.1f]' % (x, y) + line.group(0)[p.end():]
    open(path, "w").write(text[:line.start()] + new + text[line.end():])


def main() -> None:
    plan = json.load(open(sys.argv[1]))
    for e in plan:
        what = "%s %s (%s)" % (e["region"], e["path"], e["tex"])
        if e["fix"] == "none":
            print("%s: no fix found, fix by hand" % what)
            continue
        if e["fix"] == "remove":
            gone = RT.drop(CS.res(e["src"]), {e["in_src"]})
            print("%s: took out of %s (%d)" % (what, e["src"].split("/")[-1], gone))
            continue
        dx, dy = e["dx"], e["dy"]
        if e["class"] == "TrailheadSign":
            move_trailhead(e, dx, dy)
            print("%s: moved %+d, %+d (trailheads.json)" % (what, dx, dy))
            continue
        if "src" not in e:
            # a find, rock note, sketch spot or vista (data/park), or a node
            # a story overlay moved into the area
            try:
                where = CS.move_spot(e)
            except SystemExit as err:
                print("%s: %s, fix by hand" % (what, err))
                continue
            print("%s: moved %+d, %+d (%s)" % (what, dx, dy, where.split("/")[-1]))
            continue
        path = CS.res(e["src"])
        name = e["in_src"].split("/")[-1]
        parent = e["in_src"].rsplit("/", 1)[0] if "/" in e["in_src"] else "."
        key = "offset" if e["class"] == "NPC" else "position"
        out = CS.move_node(open(path).read(), name, parent, dx, dy, key)
        if out is None:
            print("%s: not found in %s, fix by hand" % (what, e["src"]))
            continue
        open(path, "w").write(out)
        print("%s: moved %+d, %+d (%s)" % (what, dx, dy, e["src"].split("/")[-1]))


if __name__ == "__main__":
    main()
