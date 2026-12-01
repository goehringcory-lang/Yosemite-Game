#!/usr/bin/env python3
"""After a rebuild (tools/hubs/rebuild_interiors.sh), puts back what the
builder can't know about the room scenes it rewrote, so their diffs show only
the real change:

  - each node's unique_id, from the committed scene (matched by name and
    parent), so Godot's ids don't churn;
  - the region's geo_anchor, which was set by hand after the rooms were
    first built.

    python3 tools/hubs/interiors32/keep_ids.py scenes/regions/degnans.tscn ...

The rebuild also rewrites every room and scenes/story/doors/; restore the
ones you didn't mean to change with git checkout (the doors were hand-edited
since: don't commit the builder's copies).
"""
from __future__ import annotations

import re
import subprocess
import sys


def ids(text: str) -> dict[tuple[str, str], str]:
    out = {}
    for line in text.splitlines():
        if line.startswith("[node "):
            name = re.search(r'name="([^"]+)"', line).group(1)
            parent = re.search(r'parent="([^"]*)"', line)
            uid = re.search(r"unique_id=(\d+)", line)
            if uid:
                out[(name, parent.group(1) if parent else "")] = uid.group(1)
    return out


def fix(path: str) -> None:
    old = subprocess.run(["git", "show", "HEAD:" + path], capture_output=True, text=True).stdout
    if not old:
        print("new:", path)
        return
    keep = ids(old)
    geo = re.search(r"^geo_anchor = .*$", old, re.M)
    lines = []
    for line in open(path).read().splitlines():
        if line.startswith("[node ") and "unique_id=" in line:
            name = re.search(r'name="([^"]+)"', line).group(1)
            parent = re.search(r'parent="([^"]*)"', line)
            key = (name, parent.group(1) if parent else "")
            if key in keep:
                line = re.sub(r"unique_id=\d+", "unique_id=" + keep[key], line)
        if geo and line.startswith("geo_anchor = "):
            line = geo.group(0)
        lines.append(line)
    open(path, "w").write("\n".join(lines) + "\n")
    print("kept ids:", path)


if __name__ == "__main__":
    for p in sys.argv[1:]:
        fix(p)
