#!/usr/bin/env python3
"""Stands the shared trees, plants, rocks and logs on their spots.

    python3 tools/art32/stand_props.py            # every area
    python3 tools/art32/stand_props.py may_lake   # just these
    python3 tools/art32/stand_props.py --report   # only count what is off

Every tree_, plant_, rock_ and log_ picture in assets/sprites/ahwahnee/ has
its ground line 6 px above the image bottom (3 px in the old 16px art), so a
prop standing at its node's position is drawn with
offset.y = -height / 2 + 6. The node's position is where the prop stands:
its collision, its y-sort line and the spot its builder chose (clear of
trails and water).

The hub builders lay scenes out in 16px and tools/art32/migrate_built.py
moves them to 32px. It used to halve the offset of every texture the builder
hadn't drawn itself, taking it for 32px art the builder had read as is; but
the builders redraw the shared flora at 16px while they run (load_flora), so
those offsets came out at half and the pictures stood about a quarter of
their height below their spots (a tall pine some 55 px, a rock 10 px). A few
props whose art was drawn at full size but sized as 16px stood as far above.
migrate_built.py now runs this on every scene it migrates, sizing the
pictures as committed.

A picture already drawn 0 to 6 px below its spot is left alone: that is the
ground line, or a stump or lamp set flush on purpose. Only the picture's
offset changes; nothing moves its node or collision. Running it again
changes nothing.
"""
from __future__ import annotations

import io
import os
import re
import subprocess
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
SHARED = "res://assets/sprites/ahwahnee/"
KINDS = ("tree_", "plant_", "rock_", "log_")
GROUND_LINE = 6

EXT = re.compile(r'\[ext_resource type="Texture2D"[^\]]*?path="([^"]+)" id="([^"]+)"\]')
# a sprite straight under one of the area's entities
SPRITE = re.compile(r'(\[node name="[^"]+" type="Sprite2D" parent="Entities/[^"/]+"[^\]]*\]\n)((?:[a-z_]+ = .*\n)*)')

_heights: dict[tuple[str, bool], int] = {}


def height(res_path: str, committed: bool = False) -> int:
    """The picture's height on disk, or as committed when [param committed]:
    while a builder runs, the shared flora on disk is its 16px redraw, put
    back only after the migration (a picture not committed yet is read from
    disk)."""
    key = (res_path, committed)
    if key not in _heights:
        rel = res_path.replace("res://", "")
        size = None
        if committed:
            try:
                data = subprocess.run(["git", "-C", ROOT, "show", "HEAD:" + rel], capture_output=True, check=True).stdout
                size = Image.open(io.BytesIO(data)).size
            except (subprocess.CalledProcessError, OSError):
                size = None
        if size is None:
            size = Image.open(os.path.join(ROOT, rel)).size
        _heights[key] = size[1]
    return _heights[key]


def stands_on(res_path: str) -> bool:
    return res_path.startswith(SHARED) and os.path.basename(res_path).startswith(KINDS)


def stand_text(text: str, committed: bool = False) -> tuple[str, int]:
    """[param text] with its shared props standing on their spots, and how
    many it moved. [param committed]: size pictures as committed (see
    [method height])."""
    ext = {m.group(2): m.group(1) for m in EXT.finditer(text)}
    moved = 0

    def fix(m: re.Match) -> str:
        nonlocal moved
        body = m.group(2)
        tm = re.search(r'^texture = ExtResource\("([^"]+)"\)$', body, re.M)
        if not tm or not stands_on(ext.get(tm.group(1), "")) or re.search(r"^centered = false$", body, re.M):
            return m.group(0)
        h = height(ext[tm.group(1)], committed)
        want = -h / 2.0 + GROUND_LINE
        om = re.search(r'^offset = Vector2\(([-\d.e]+), ([-\d.e]+)\)$', body, re.M)
        oy = float(om.group(2)) if om else 0.0
        below = oy + h / 2.0
        if 0.0 <= below <= GROUND_LINE:
            return m.group(0)
        line = "offset = Vector2(%s, %s)" % (_num(float(om.group(1)) if om else 0.0), _num(want))
        body = body.replace(om.group(0), line) if om else body + line + "\n"
        moved += 1
        return m.group(1) + body

    return SPRITE.sub(fix, text), moved


def _num(v: float) -> str:
    return str(int(v)) if v == int(v) else "%g" % v


def stand_scene(path: str, report_only: bool = False) -> int:
    text = open(path).read()
    new, moved = stand_text(text)
    if moved and not report_only:
        open(path, "w").write(new)
    return moved


def main() -> None:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    report = "--report" in sys.argv
    folder = os.path.join(ROOT, "scenes/regions")
    areas = args or sorted(f[:-5] for f in os.listdir(folder) if f.endswith(".tscn"))
    total = 0
    for area in areas:
        moved = stand_scene(os.path.join(folder, area + ".tscn"), report)
        if moved:
            print("%-24s %5d %s" % (area, moved, "off" if report else "stood on their spots"))
        total += moved
    print("%d props %s" % (total, "off their spots" if report else "moved"))


if __name__ == "__main__":
    main()
