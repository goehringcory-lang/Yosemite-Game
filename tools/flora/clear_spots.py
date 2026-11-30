#!/usr/bin/env python3
"""Uncovers the things you can use that scenery is drawn over: applies the
plan tools/flora/clear_spots.tscn writes (tests/hidden_spots.gd finds them).

    godot --headless --path . res://tools/flora/clear_spots.tscn -- /tmp/hidden.json
    python3 tools/flora/clear_spots.py /tmp/hidden.json

A low plant in front of a spot is taken out of the scene it's in (the area's
scene, or the understory tools/flora/plant.py planted). A spot hidden by a
tree or a rock moves instead (the ground's painted shadows stay true): a
sign, door or climb in its scene, a person by their offset from their spot,
and a find, rock note, sketch spot or vista by its "pos" in data/park/.
Run the scan again afterwards: it should find nothing.
"""
from __future__ import annotations

import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DATA = {"FindSpot": ("finds.json", "Find_"), "RockSpot": ("rock_notes.json", "Rock_"),
        "ChallengeSpot": ("challenges.json", "Challenge_"), "VistaSpot": ("vistas.json", "Vista_")}
OVERLAYS = ("scenes/story/content", "scenes/story/doors", "scenes/story/dressing")


def res(path: str) -> str:
    return os.path.join(ROOT, path.replace("res://", ""))


def node_re(name: str, parent: str) -> re.Pattern:
    return re.compile(r'\[node name="%s"[^\]]*parent="%s"[^\]]*\]\n' % (re.escape(name), re.escape(parent)))


def remove_node(text: str, name: str, parent: str) -> str:
    """Takes node [name] under [parent] and everything under it out of a scene."""
    m = node_re(name, parent).search(text)
    if not m:
        raise SystemExit("no node %s/%s" % (parent, name))
    own = name if parent == "." else parent + "/" + name
    start = m.start()
    end = text.find("\n[", m.end())
    end = len(text) if end < 0 else end + 1
    # its children follow it
    while True:
        c = re.match(r'\[node name="[^"]+"[^\]]*parent="%s(?:/[^"]*)?"[^\]]*\]\n' % re.escape(own), text[end:])
        if not c:
            break
        nxt = text.find("\n[", end + c.end())
        end = len(text) if nxt < 0 else nxt + 1
    return text[:start] + text[end:]


def _fmt(v: float) -> str:
    return ("%d" % v) if v == int(v) else ("%g" % v)


def move_node(text: str, name: str, parent: str, dx: float, dy: float, key: str = "position") -> str | None:
    m = node_re(name, parent).search(text)
    if not m:
        return None
    end = text.find("\n[", m.end())
    end = len(text) if end < 0 else end
    block = text[m.end():end]
    p = re.search(r'^%s = Vector2\(([-\d.e]+), ([-\d.e]+)\)$' % key, block, re.M)
    if p:
        x, y = float(p.group(1)) + dx, float(p.group(2)) + dy
        block = block[:p.start()] + "%s = Vector2(%s, %s)" % (key, _fmt(x), _fmt(y)) + block[p.end():]
    else:
        block = "%s = Vector2(%s, %s)\n" % (key, _fmt(dx), _fmt(dy)) + block
    return text[:m.end()] + block + text[end:]


def move_data(cls: str, spot: str, region: str, dx: float, dy: float) -> None:
    fname, prefix = DATA[cls]
    path = os.path.join(ROOT, "data/park", fname)
    text = open(path).read()
    # the entry with that id in that area (a vista's targets have ids too)
    i = -1
    for m in re.finditer(r'"id": "%s"' % re.escape(spot[len(prefix):]), text):
        r = re.compile(r'"region": "([^"]+)"').search(text, m.end())
        if r and r.group(1) == region and r.start() - m.end() < 80:
            i = m.start()
            break
    if i < 0:
        raise SystemExit("no %s in %s" % (spot, fname))
    p = re.compile(r'"pos": \[(\s*)([-\d.]+),(\s*)([-\d.]+)(\s*)\]').search(text, i)
    x, y = float(p.group(2)) + dx, float(p.group(4)) + dy
    text = text[:p.start()] + '"pos": [%s%.1f,%s%.1f%s]' % (p.group(1), x, p.group(3), y, p.group(5)) + text[p.end():]
    open(path, "w").write(text)


def move_spot(e: dict) -> str:
    dx, dy = e["dx"], e["dy"]
    if e["class"] in DATA:
        move_data(e["class"], e["spot"], e["region"], dx, dy)
        return "data/park/" + DATA[e["class"]][0]
    # the area's own scene, then the story's scenes laid over it
    files = [("scenes/regions/%s.tscn" % e["region"], e["parent"])]
    files += [("%s/%s.tscn" % (d, e["region"]), ".") for d in OVERLAYS]
    for path, parent in files:
        if not os.path.exists(res(path)):
            continue
        text = open(res(path)).read()
        if e["class"] == "NPC" and parent == ".":
            out = move_node(text, e["spot"], parent, dx, dy, "offset")
        else:
            out = move_node(text, e["spot"], parent, dx, dy)
        if out is not None:
            open(res(path), "w").write(out)
            return path
    raise SystemExit("can't find %s in %s" % (e["spot"], e["region"]))


def main() -> None:
    plan = json.load(open(sys.argv[1]))
    for e in plan:
        if e["fix"] == "none":
            print("%s %s: no way found, fix by hand" % (e["region"], e["spot"]))
            continue
        for r in e.get("remove", []):
            path = res(r["src"])
            # a scene laid over the area: its own nodes hang off its root
            parent = r["parent"]
            if not r["src"].startswith("res://scenes/regions/%s.tscn" % e["region"]):
                parent = "."
            text = remove_node(open(path).read(), r["name"], parent)
            open(path, "w").write(text)
            print("%s %s: took out %s (%s)" % (e["region"], e["spot"], r["name"], r["src"].split("/")[-1]))
        if e["fix"] == "move":
            where = move_spot(e)
            print("%s %s: moved %+d, %+d (%s)" % (e["region"], e["spot"], e["dx"], e["dy"], where))


if __name__ == "__main__":
    main()
