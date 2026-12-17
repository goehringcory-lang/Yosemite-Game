#!/usr/bin/env python3
"""Applies the body fixes snag_sweep.gd wrote (SNAG_FIX=fixes.json): sets
each named collision shape's position and gives it its own RectangleShape2D
of the new size (shapes in a scene are often shared between nodes).

  godot --headless --path . res://tools/audit/snag_sweep.tscn  (SNAG_FIX=/tmp/fix.json)
  python3 tools/audit/snag_fix.py /tmp/fix.json
"""
import json
import re
import sys
from collections import defaultdict


def fmt(v):
    s = ("%.2f" % v).rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def main():
    fixes = json.load(open(sys.argv[1]))
    by_scene = defaultdict(dict)
    for f in fixes:
        by_scene[f["scene"]][(f["body"], f["shape"])] = f
    changed = 0
    for scene, items in by_scene.items():
        path = scene.replace("res://", "")
        text = open(path).read()
        lines = text.split("\n")
        new_subs = {}
        out = []
        i = 0
        while i < len(lines):
            line = lines[i]
            m = re.match(r'\[node name="([^"]+)" type="CollisionShape2D" parent="([^"]+)"', line)
            key = (m.group(2), m.group(1)) if m else None
            if key in items:
                f = items[key]
                size = (round(f["w"], 2), round(f["h"], 2))
                sid = new_subs.setdefault(size, "RectangleShape2D_snag%d" % (len(new_subs) + 1))
                out.append(line)
                i += 1
                seen_pos = False
                while i < len(lines) and lines[i].strip() != "" and not lines[i].startswith("["):
                    if lines[i].startswith("position = "):
                        out.append("position = Vector2(%s, %s)" % (fmt(f["x"]), fmt(f["y"])))
                        seen_pos = True
                    elif lines[i].startswith("shape = "):
                        if not seen_pos:
                            out.append("position = Vector2(%s, %s)" % (fmt(f["x"]), fmt(f["y"])))
                            seen_pos = True
                        out.append('shape = SubResource("%s")' % sid)
                    else:
                        out.append(lines[i])
                    i += 1
                changed += 1
                continue
            out.append(line)
            i += 1
        if not new_subs:
            continue
        # sub_resource definitions go before the first node
        first_node = next(n for n, l in enumerate(out) if l.startswith("[node "))
        defs = []
        for (w, h), sid in new_subs.items():
            defs += ['[sub_resource type="RectangleShape2D" id="%s"]' % sid, "size = Vector2(%s, %s)" % (fmt(w), fmt(h)), ""]
        out[first_node:first_node] = defs
        open(path, "w").write("\n".join(out))
    print("%d collision shapes fitted in %d scenes" % (changed, len(by_scene)))


main()
