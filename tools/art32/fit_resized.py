#!/usr/bin/env python3
"""Keeps props standing where they stood after their picture was redrawn at a
new size.

    python3 tools/art32/fit_resized.py assets/sprites/wawona/stagecoach.png ...

For each named PNG, compares its size now with its size at git HEAD (or
--base REV) and, in every scene under scenes/ that uses it, moves the
Sprite2D's offset so the picture's foot stays on the same line (its bottom
edge keeps its distance from the node), moves a top-left anchored
(`centered = false`) overlay such as a night glow so its bottom centre stays
put, and widens the sibling
CollisionShape2D's rectangle by the same factor as the picture's width (and
its position.y by the height factor), so the footprint follows the picture.
Only a body's footprint (between half and all of the picture's width) is
widened; a sign's post or a footprint wider than its picture stays put.
A collision shape shared by several nodes is changed once.
"""
from __future__ import annotations

import io
import os
import re
import subprocess
import sys

from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))


def head_size(path: str, rev: str) -> tuple[int, int]:
    data = subprocess.run(["git", "show", f"{rev}:{path}"], cwd=ROOT, capture_output=True, check=True).stdout
    return Image.open(io.BytesIO(data)).size


def main() -> None:
    args = sys.argv[1:]
    rev = "HEAD"
    if args[:1] == ["--base"]:
        rev, args = args[1], args[2:]
    for png in args:
        rel = os.path.relpath(os.path.abspath(png), ROOT)
        ow, oh = head_size(rel, rev)
        nw, nh = Image.open(os.path.join(ROOT, rel)).size
        if (ow, oh) == (nw, nh):
            continue
        for dirpath, _, files in os.walk(os.path.join(ROOT, "scenes")):
            for f in files:
                if f.endswith(".tscn"):
                    fit(os.path.join(dirpath, f), rel, (ow, oh), (nw, nh))


def fit(scene: str, rel: str, old: tuple[int, int], new: tuple[int, int]) -> None:
    text = open(scene, encoding="utf-8").read()
    ids = re.findall(r'\[ext_resource type="Texture2D"[^\]]*path="res://%s"[^\]]*id="([^"]+)"\]' % re.escape(rel), text)
    if not ids:
        return
    blocks = re.split(r"(?=\n\[)", text)
    fx = new[0] / old[0]
    fy = new[1] / old[1]
    parents = set()
    for i, b in enumerate(blocks):
        if not b.startswith("\n[node") or not any(f'ExtResource("{x}")' in b for x in ids):
            continue
        m = re.search(r'parent="([^"]+)"', b)
        if "\ncentered = false" in b:
            # a top-left anchored overlay (a building's night glow): keep its
            # bottom centre where it was
            pos = re.search(r"\nposition = Vector2\(([-\d.]+), ([-\d.]+)\)", b)
            if pos:
                px = float(pos.group(1)) - (new[0] - old[0]) / 2.0
                py = float(pos.group(2)) - (new[1] - old[1])
                blocks[i] = b[:pos.start()] + f"\nposition = Vector2({_n(px)}, {_n(py)})" + b[pos.end():]
            continue
        parents.add(m.group(1) if m else ".")
        off = re.search(r"\noffset = Vector2\(([-\d.]+), ([-\d.]+)\)", b)
        ox, oy = (float(off.group(1)), float(off.group(2))) if off else (0.0, 0.0)
        oy = oy - (new[1] - old[1]) / 2.0
        line = f"\noffset = Vector2({_n(ox)}, {_n(oy)})"
        b = b[:off.start()] + line + b[off.end():] if off else re.sub(r"(texture = [^\n]+)", r"\1" + line, b, count=1)
        blocks[i] = b
    shapes = set()
    for i, b in enumerate(blocks):
        if not b.startswith("\n[node") or "CollisionShape2D" not in b.split("\n")[1]:
            continue
        m = re.search(r'parent="([^"]+)"', b)
        if not m or m.group(1) not in parents:
            continue
        pos = re.search(r"\nposition = Vector2\(([-\d.]+), ([-\d.]+)\)", b)
        if pos:
            b = b[:pos.start()] + f"\nposition = Vector2({_n(float(pos.group(1)) * fx)}, {_n(float(pos.group(2)) * fy)})" + b[pos.end():]
            blocks[i] = b
        s = re.search(r'shape = SubResource\("([^"]+)"\)', b)
        if s:
            shapes.add(s.group(1))
    for i, b in enumerate(blocks):
        m = re.match(r'\n\[sub_resource type="RectangleShape2D" id="([^"]+)"\]', b)
        if m and m.group(1) in shapes:
            sz = re.search(r"size = Vector2\(([-\d.]+), ([-\d.]+)\)", b)
            # a post's or a rail's footprint (narrower than the picture, or
            # wider than it) stays as it is: only a body's footprint grows
            if sz and 0.5 * old[0] <= float(sz.group(1)) <= old[0]:
                blocks[i] = b[:sz.start()] + f"size = Vector2({_n(float(sz.group(1)) * fx)}, {_n(float(sz.group(2)) * fx)})" + b[sz.end():]
    out = "".join(blocks)
    if out != text:
        open(scene, "w", encoding="utf-8").write(out)
        print(os.path.relpath(scene, ROOT), rel, old, "->", new)


def _n(v: float) -> str:
    r = round(v, 4)
    return str(int(r)) if r == int(r) else str(r)


if __name__ == "__main__":
    main()
